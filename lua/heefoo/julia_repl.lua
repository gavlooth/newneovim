local M = {}

local uv = vim.uv
local marker = "heefoo_julia_repl"

-- Terminal hosting, supplied by init.lua via M.register_provider().
local provider = {
	open = nil, -- open(layout, enter, root, hidden): start or reshow the project's hosted REPL
	show = nil, -- show(root, enter): reshow the project's hosted REPL; nil if none
	is_running = nil, -- is_running(root): the project's hosted REPL process is alive
}
local log_state = {
	buf = nil,
	win = nil,
	sources = {},
}

-- Sends issued before the buffer is connected: bufnr -> { root, items }.
local pending = {}
-- Serialize input + result queries across buffers sharing a project REPL.
local deliveries = {}
local result_ns = vim.api.nvim_create_namespace("heefoo_julia_result")
local log_ns = vim.api.nvim_create_namespace("heefoo_julia_log_result")
local log_highlight_ns = vim.api.nvim_create_namespace("heefoo_julia_log_highlight")
local hud_ns = vim.api.nvim_create_namespace("heefoo_julia_hud_highlight")
local regions = {}
local hud = {}
local log_generation = 0
local last_result
local julia_base
local base_callbacks

local function highlight_error(buf, ns, first, count)
	for row = first, first + count - 1 do
		vim.api.nvim_buf_set_extmark(buf, ns, row, 0, {
			line_hl_group = row == first and "ErrorMsg" or "Comment",
			priority = 300,
		})
	end
end

local function result_lines(result)
	local output = (result.output or "")
		:gsub("\27%[[0-?]*[ -/]*[@-~]", "")
		:gsub("\r\n", "\n")
		:gsub("\r", "\n")
		:gsub("\n$", "")
	local lines = output ~= "" and vim.split(output, "\n", { plain = true }) or {}
	local value_start = #lines
	if result.text ~= "" or #lines == 0 then
		local value = vim.split(result.text == "" and "nothing" or result.text, "\n", { plain = true })
		value[1] = (result.is_error and "!! " or "=> ") .. value[1]
		vim.list_extend(lines, value)
	end
	return lines, value_start
end

local function source_window(win)
	while win and vim.api.nvim_win_is_valid(win) do
		local buf = vim.api.nvim_win_get_buf(win)
		if buf == log_state.buf then
			win = log_state.sources[win]
		elseif buf == hud.buf then
			win = hud.source_win
		else
			return win
		end
	end
end

local function with_julia_base(callback)
	if julia_base ~= nil then
		callback(julia_base)
		return
	end
	if base_callbacks then
		table.insert(base_callbacks, callback)
		return
	end
	base_callbacks = { callback }
	local julia = vim.fn.exepath("julia")
	if julia == "" then
		julia_base = false
	else
		vim.system({
			julia, "--startup-file=no", "-e",
			'print(normpath(joinpath(Sys.BINDIR, Base.DATAROOTDIR, "julia", "base")))',
		}, { text = true }, function(result)
			vim.schedule(function()
				julia_base = result.code == 0 and vim.trim(result.stdout) or false
				local callbacks = base_callbacks
				base_callbacks = nil
				for _, fn in ipairs(callbacks) do
					fn(julia_base)
				end
			end)
		end)
		return
	end
	local callbacks = base_callbacks
	base_callbacks = nil
	for _, fn in ipairs(callbacks) do
		fn(julia_base)
	end
end

function M.jump_stacktrace()
	local line = vim.api.nvim_get_current_line()
	if line:match("^%s*%[%d+%]") and not line:find("@", 1, true) then
		local row = vim.api.nvim_win_get_cursor(0)[1]
		line = vim.api.nvim_buf_get_lines(0, row, row + 1, false)[1] or line
	end
	line = line:gsub("%s*%[inlined%]%s*$", "")
	local location, row = line:match("@%s+(.+):(%d+)%s*$")
	if not location then
		vim.notify("No Julia stacktrace location on this line.", vim.log.levels.INFO)
		return
	end
	-- Top-level include_string frames can omit the module. An absolute path
	-- containing spaces must not lose its first word as if it were a module.
	local path = location
	if not location:match("^[/~.]") and not location:match("^%a:[/\\]") then
		path = location:match("^%S+%s+(.+)$") or location
	end
	if path:match("^REPL%[%d+%]$") then
		vim.notify("Julia REPL stack frames have no file to open.", vim.log.levels.INFO)
		return
	end
	local win = source_window(vim.api.nvim_get_current_win())
	if not win then
		vim.notify("No previous source window for this Julia stacktrace.", vim.log.levels.WARN)
		return
	end
	local function open_file(file)
		if not vim.api.nvim_win_is_valid(win) then
			return
		end
		if vim.fn.filereadable(file) ~= 1 then
			vim.notify("Julia stacktrace file not found: " .. file, vim.log.levels.WARN)
			return
		end
		if hud.focused then
			M.close_hud()
		end
		local buf = vim.fn.bufadd(file)
		-- A source jump reads Julia's installed files; it is not a sudo edit.
		if vim.fn.filewritable(file) ~= 1 and vim.g.suda_smart_edit == 1 then
			vim.b[buf].suda_smart_edit_checked = 1
		end
		vim.fn.bufload(buf)
		vim.api.nvim_set_current_win(win)
		vim.api.nvim_win_set_buf(win, buf)
		vim.api.nvim_win_set_cursor(win, { math.min(tonumber(row), vim.api.nvim_buf_line_count(buf)), 0 })
	end
	if path:sub(1, 2) == "./" then
		with_julia_base(function(base)
			if not base or base == "" then
				vim.notify("Cannot locate Julia's share/julia/base directory.", vim.log.levels.WARN)
				return
			end
			open_file(vim.fs.joinpath(base, path:sub(3)))
		end)
	else
		-- Julia shortens home paths with ~/; the rest is a literal filename,
		-- not an expression containing Vim environment-variable expansions.
		open_file(path:sub(1, 2) == "~/" and (uv.os_homedir() .. path:sub(2)) or path)
	end
end

local function stacktrace_maps(buf)
	for _, key in ipairs({ "gf", "<CR>" }) do
		vim.keymap.set("n", key, M.jump_stacktrace, {
			buffer = buf, silent = true, desc = "Julia stacktrace: jump to source",
		})
	end
end

-- Seconds to wait for a REPL server to accept connections (Julia startup).
local CONNECT_TIMEOUT_MS = 60000
local CONNECT_POLL_MS = 250

local commands_registered = false

local function trim_blank_edges(text)
	text = text or ""
	text = text:gsub("^%s*\n", "")
	text = text:gsub("\n%s*$", "")
	return text
end

local function ensure_log_buffer()
	if log_state.buf and vim.api.nvim_buf_is_valid(log_state.buf) then
		return log_state.buf
	end
	local buf = vim.api.nvim_create_buf(false, true)
	vim.api.nvim_set_option_value("buftype", "nofile", { buf = buf })
	vim.api.nvim_set_option_value("bufhidden", "hide", { buf = buf })
	vim.api.nvim_set_option_value("swapfile", false, { buf = buf })
	vim.api.nvim_set_option_value("filetype", "markdown", { buf = buf })
	vim.api.nvim_buf_set_name(buf, "julia://eval-log")
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
		"# Julia Eval Log",
		"",
		"Sent code and results are recorded here for quick review.",
	})
	log_state.buf = buf
	stacktrace_maps(buf)
	pcall(vim.treesitter.start, buf, "markdown")
	return buf
end

local function find_log_win()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		if log_state.buf and vim.api.nvim_win_get_buf(win) == log_state.buf then
			return win
		end
	end
	return nil
end

local function show_log_window(enter, layout)
	local previous = source_window(vim.api.nvim_get_current_win())
	local buf = ensure_log_buffer()
	local win = find_log_win()
	if not win then
		if layout == "vertical" then
			vim.cmd("botright vsplit")
		elseif layout == "tab" then
			vim.cmd("tabnew")
		else
			vim.cmd("botright 12split")
		end
		win = vim.api.nvim_get_current_win()
		vim.api.nvim_win_set_buf(win, buf)
		vim.api.nvim_set_option_value("number", false, { win = win })
		vim.api.nvim_set_option_value("relativenumber", false, { win = win })
		vim.api.nvim_set_option_value("wrap", false, { win = win })
	end
	log_state.win = win
	if previous then
		log_state.sources[win] = previous
	end
	vim.api.nvim_win_set_cursor(win, { vim.api.nvim_buf_line_count(buf), 0 })
	if enter then
		vim.api.nvim_set_current_win(win)
	elseif previous then
		vim.api.nvim_set_current_win(previous)
	end
	return win
end

local function close_log_window()
	local win = find_log_win()
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_win_close(win, true)
	end
	log_state.win = nil
end

local function append_log_entry(kind, text)
	text = trim_blank_edges(text)
	if text == "" then
		return
	end
	local buf = ensure_log_buffer()
	local stamp = os.date("%Y-%m-%d %H:%M:%S")
	local lines = {
		"",
		("## %s  `%s`"):format(kind, stamp),
		"",
		"```julia",
	}
	for _, line in ipairs(vim.split(text, "\n", { plain = true })) do
		table.insert(lines, line)
	end
	table.insert(lines, "```")
	vim.api.nvim_buf_set_lines(buf, -1, -1, false, lines)
	return {
		mark = vim.api.nvim_buf_set_extmark(buf, log_ns, vim.api.nvim_buf_line_count(buf) - 1, 0, {}),
		generation = log_generation,
		code = text,
	}
end

local function append_log_result(entry, result)
	if not entry or entry.generation ~= log_generation then
		return
	end
	local buf = ensure_log_buffer()
	local pos = vim.api.nvim_buf_get_extmark_by_id(buf, log_ns, entry.mark, {})
	if #pos == 0 then
		return
	end
	local lines = { "", result.is_error and "**!! Error**" or "**=> Result**", "", "```julia" }
	local output, value_start = result_lines(result)
	vim.list_extend(lines, output)
	table.insert(lines, "```")
	vim.api.nvim_buf_set_lines(buf, pos[1] + 1, pos[1] + 1, false, lines)
	if result.is_error then
		highlight_error(buf, log_highlight_ns, pos[1] + 5 + value_start, #output - value_start)
	end
	vim.api.nvim_buf_del_extmark(buf, log_ns, entry.mark)
end

local function hide_hud()
	local win = hud.win
	local previous = hud.source_win
	local focused = hud.focused
	hud.win = nil
	hud.source_win = nil
	hud.cursor = nil
	hud.focused = false
	if win and vim.api.nvim_win_is_valid(win) then
		vim.api.nvim_win_close(win, true)
	end
	if focused and previous and vim.api.nvim_win_is_valid(previous) then
		vim.api.nvim_set_current_win(previous)
	end
end

function M.close_hud()
	hide_hud()
end

-- Truncate by display cells, without cutting a UTF-8 character.
local function truncate(text, width)
	if vim.fn.strdisplaywidth(text) <= width then
		return text
	end
	local low, high = 0, math.min(vim.fn.strchars(text), width)
	while low < high do
		local mid = math.ceil((low + high) / 2)
		if vim.fn.strdisplaywidth(vim.fn.strcharpart(text, 0, mid)) <= width - 1 then
			low = mid
		else
			high = mid - 1
		end
	end
	return vim.fn.strcharpart(text, 0, low) .. "…"
end

local function hud_lines(entry, full)
	local lines = {}
	if vim.g.heefoo_julia_hud_style == "log" and entry.code ~= "" then
		local code = vim.split(entry.code, "\n", { plain = true })
		local count = full and #code or math.min(3, #code)
		vim.list_extend(lines, vim.list_slice(code, 1, count))
		if count < #code then
			table.insert(lines, "# …")
		end
		table.insert(lines, "")
	end
	local first = #lines
	local result, value_start = result_lines(entry.result)
	vim.list_extend(lines, result)
	return lines, first, first + value_start
end

local function set_hud_content(entry, full, max_width, max_height)
	local lines, first, value_start = hud_lines(entry, full)
	if not full and #lines > max_height then
		lines = vim.list_slice(lines, 1, max_height)
		lines[max_height] = "…"
	end
	local width = 1
	for index, line in ipairs(lines) do
		if not full then
			lines[index] = truncate(line, max_width)
		end
		width = math.max(width, math.min(max_width, vim.fn.strdisplaywidth(lines[index])))
	end
	vim.api.nvim_buf_clear_namespace(hud.buf, hud_ns, 0, -1)
	vim.api.nvim_buf_set_lines(hud.buf, 0, -1, false, lines)
	-- Parse code and output separately, excluding the HUD's non-Julia prefix.
	local ok, parser = pcall(vim.treesitter.get_parser, hud.buf, "julia")
	if ok and parser then
		local ranges = {}
		if value_start < #lines and #lines[value_start + 1] >= 3 then
			table.insert(ranges, { { value_start, 3, #lines - 1, #lines[#lines] } })
		end
		if first > 0 then
			local row = math.min(first - 1, #lines - 1)
			table.insert(ranges, 1, { { 0, 0, row, first < #lines and 0 or #lines[row + 1] } })
		end
		if #ranges > 0 then
			parser:set_included_regions(ranges)
			pcall(vim.treesitter.start, hud.buf, "julia")
		else
			vim.treesitter.stop(hud.buf)
		end
	end
	if entry.result.is_error and value_start < #lines then
		highlight_error(hud.buf, hud_ns, value_start, #lines - value_start)
	end
	return width, math.min(max_height, #lines)
end

local function show_hud(entry)
	hide_hud()
	if vim.g.heefoo_julia_hud == false then
		return
	end
	local max_width = math.min(80, vim.o.columns - 4)
	local max_height = math.min(12, vim.o.lines - vim.o.cmdheight - 4)
	if max_width < 4 or max_height < 1 then
		return
	end
	if not hud.buf or not vim.api.nvim_buf_is_valid(hud.buf) then
		hud.buf = vim.api.nvim_create_buf(false, true)
		vim.bo[hud.buf].bufhidden = "hide"
		stacktrace_maps(hud.buf)
		for _, key in ipairs({ "q", "<Esc>" }) do
			vim.keymap.set("n", key, M.close_hud, { buffer = hud.buf, silent = true, desc = "Close Julia result HUD" })
		end
	end
	hud.entry = entry
	local width, height = set_hud_content(entry, false, max_width, max_height)
	hud.win = vim.api.nvim_open_win(hud.buf, false, {
		relative = "editor", anchor = "NE", row = 1, col = vim.o.columns - 1,
		width = width, height = height, style = "minimal", border = "rounded",
		focusable = false, zindex = 60,
	})
	-- Results follow the current window, even after movement during evaluation.
	hud.source_win = vim.api.nvim_get_current_win()
	hud.cursor = vim.api.nvim_win_get_cursor(hud.source_win)
	vim.wo[hud.win].wrap = false
	vim.wo[hud.win].winhighlight = entry.result.is_error and "Normal:NormalFloat,FloatBorder:ErrorMsg"
		or "Normal:NormalFloat,FloatBorder:FloatBorder"
end

function M.on_crash(root, exit_code)
	-- EOF cannot finish the active capture; do not let it block future sends.
	deliveries[root] = nil
	last_result = {
		code = "",
		result = { text = ("Julia REPL crashed (exit %d)"):format(exit_code), is_error = true },
	}
	show_hud(last_result)
end

function M.reshow_result()
	if not last_result then
		vim.notify("No Julia result to show.", vim.log.levels.INFO)
		return
	end
	show_hud(last_result)
end

function M.focus_hud()
	if not hud.win or not vim.api.nvim_win_is_valid(hud.win) then
		vim.notify("No visible Julia result HUD to focus.", vim.log.levels.INFO)
		return
	end
	local width, height = set_hud_content(hud.entry, true, math.min(80, vim.o.columns - 4),
		math.min(12, vim.o.lines - vim.o.cmdheight - 4))
	vim.api.nvim_win_set_config(hud.win, { focusable = true, width = width, height = height })
	hud.focused = true
	vim.api.nvim_set_current_win(hud.win)
	vim.api.nvim_win_set_cursor(hud.win, { 1, 0 })
end

local function invalidate_region(item)
	item.valid = false
	if item.result_mark and vim.api.nvim_buf_is_valid(item.bufnr) then
		vim.api.nvim_buf_del_extmark(item.bufnr, result_ns, item.result_mark)
	end
end

local function track_region(bufnr, srow, erow)
	if not regions[bufnr] then
		regions[bufnr] = {}
		vim.api.nvim_buf_attach(bufnr, false, {
			on_lines = function(_, buf, _, first, last, new_last)
				local kept = {}
				for _, item in ipairs(regions[buf] or {}) do
					if first <= item.erow and (last > item.srow or first == last and first >= item.srow) then
						invalidate_region(item)
					else
						if last <= item.srow then
							item.srow = item.srow + new_last - last
							item.erow = item.erow + new_last - last
						end
						table.insert(kept, item)
					end
				end
				regions[buf] = kept
			end,
			on_detach = function(_, buf)
				for _, item in ipairs(regions[buf] or {}) do
					invalidate_region(item)
				end
				regions[buf] = nil
			end,
		})
	end
	local kept = {}
	for _, item in ipairs(regions[bufnr]) do
		if srow <= item.erow and erow >= item.srow then
			invalidate_region(item)
		else
			table.insert(kept, item)
		end
	end
	local item = {
		bufnr = bufnr, srow = srow, erow = erow, valid = true,
	}
	table.insert(kept, item)
	regions[bufnr] = kept
	hide_hud()
	return item
end

local function display_result(item, result)
	append_log_result(item.log, result)
	last_result = { code = item.log and item.log.code or item.text, result = result }
	if item.valid and vim.api.nvim_buf_is_valid(item.bufnr) and vim.g.heefoo_julia_inline ~= false then
		local first_line = result_lines(result)[1]
		item.result_mark = vim.api.nvim_buf_set_extmark(item.bufnr, result_ns, item.erow, 0, {
			virt_text = { {
				truncate(first_line, 80),
				result.is_error and "ErrorMsg" or "Comment",
			} },
			virt_text_pos = "eol",
		})
	end
	show_hud(last_result)
end

local function ensure_defaults()
	if vim.g.heefoo_julia_repl_autoshow == nil then
		vim.g.heefoo_julia_repl_autoshow = true
	end
	if vim.g.heefoo_julia_repl_layout == nil then
		vim.g.heefoo_julia_repl_layout = "float"
	end
	if vim.g.heefoo_julia_repl_in_buffer == nil then
		vim.g.heefoo_julia_repl_in_buffer = false
	end
	if vim.g.heefoo_julia_hud == nil then
		vim.g.heefoo_julia_hud = true
	end
	if vim.g.heefoo_julia_hud_style == nil then
		vim.g.heefoo_julia_hud_style = "minimal"
	end
	if vim.g.heefoo_julia_hud_autohide == nil then
		vim.g.heefoo_julia_hud_autohide = false
	end
	if vim.g.heefoo_julia_inline == nil then
		vim.g.heefoo_julia_inline = true
	end
end

local function register_commands()
	if commands_registered then
		return
	end
	vim.api.nvim_create_user_command("JuliaReplModule", function(cmd)
		M.set_module(cmd.args)
	end, {
		nargs = "?",
		complete = function()
			return { "auto", "scratch", "Main" }
		end,
		desc = "Show or set the Julia evaluation module for this buffer",
	})
	vim.api.nvim_create_user_command("JuliaReplAutoShow", function(cmd)
		local arg = string.lower(cmd.args or "")
		local desired
		if arg == "on" then
			desired = true
		elseif arg == "off" then
			desired = false
		elseif arg == "" then
			desired = not M.autoshow_enabled()
		else
			vim.notify("Usage: :JuliaReplAutoShow [on|off]", vim.log.levels.WARN)
			return
		end
		local enabled = M.toggle_autoshow(desired)
		vim.notify("Julia REPL auto-show " .. (enabled and "enabled" or "disabled"), vim.log.levels.INFO)
	end, {
		nargs = "?",
		complete = function()
			return { "on", "off" }
		end,
		desc = "Toggle showing the Julia REPL window on every send",
	})

	vim.api.nvim_create_user_command("JuliaReplHud", function(cmd)
		local arg = string.lower(cmd.args)
		local style = arg:match("^style%s+(%S+)$")
		if style == "minimal" or style == "log" then
			vim.g.heefoo_julia_hud_style = style
			if hud.win and vim.api.nvim_win_is_valid(hud.win) then
				show_hud(hud.entry)
			end
			vim.notify("Julia result HUD style: " .. style, vim.log.levels.INFO)
			return
		end
		if arg ~= "" and arg ~= "on" and arg ~= "off" then
			vim.notify("Usage: :JuliaReplHud [on|off|style minimal|style log]", vim.log.levels.WARN)
			return
		end
		vim.g.heefoo_julia_hud = arg == "on" or arg == "" and vim.g.heefoo_julia_hud == false
		if not vim.g.heefoo_julia_hud then
			hide_hud()
		end
		vim.notify("Julia result HUD " .. (vim.g.heefoo_julia_hud and "enabled" or "disabled"), vim.log.levels.INFO)
	end, {
		nargs = "*",
		complete = function(_, line)
			return line:match("JuliaReplHud%s+style%s") and { "minimal", "log" } or { "on", "off", "style" }
		end,
		desc = "Toggle the Julia result HUD or select its style",
	})

	vim.api.nvim_create_autocmd({ "CursorMoved", "InsertEnter", "BufLeave" }, {
		group = vim.api.nvim_create_augroup("HeefooJuliaResults", { clear = true }),
		callback = function(args)
			local win = vim.api.nvim_get_current_win()
			if hud.focused or hud.source_win ~= win then
				return
			end
			if args.event ~= "BufLeave" and not vim.g.heefoo_julia_hud_autohide then
				return
			end
			if args.event == "CursorMoved" then
				local cursor = vim.api.nvim_win_get_cursor(win)
				-- Ignore delayed events for the position where the HUD opened.
				if cursor[1] == hud.cursor[1] and cursor[2] == hud.cursor[2] then
					return
				end
			end
			hide_hud()
		end,
	})

	vim.api.nvim_create_user_command("JuliaReplLayout", function(cmd)
		local arg = string.lower(cmd.args or "")
		if arg == "" then
			vim.notify("Julia REPL layout: " .. M.preferred_layout(), vim.log.levels.INFO)
			return
		end
		if arg ~= "float" and arg ~= "split" then
			vim.notify("Usage: :JuliaReplLayout [float|split]", vim.log.levels.WARN)
			return
		end
		local layout = M.set_layout(arg)
		vim.notify("Julia REPL layout set to " .. layout, vim.log.levels.INFO)
	end, {
		nargs = "?",
		complete = function()
			return { "float", "split" }
		end,
		desc = "Select preferred Julia REPL window layout",
	})

	vim.api.nvim_create_user_command("JuliaReplLog", function(cmd)
		local arg = string.lower(cmd.args or "")
		if arg == "clear" then
			M.clear_log()
			return
		end
		if arg == "hide" then
			close_log_window()
			return
		end
		if arg == "show" or arg == "" then
			M.show_log({ enter = true })
			return
		end
		if arg == "toggle" then
			M.toggle_log()
			return
		end
		vim.notify("Usage: :JuliaReplLog [show|hide|toggle|clear]", vim.log.levels.WARN)
	end, {
		nargs = "?",
		complete = function()
			return { "show", "hide", "toggle", "clear" }
		end,
		desc = "Show or clear the Julia eval log buffer",
	})

	commands_registered = true
end

function M.setup()
	ensure_defaults()
	register_commands()
	_G.HeefooJulia = M
	return M
end

function M.register_provider(opts)
	provider.open = opts.open or provider.open
	provider.show = opts.show or provider.show
	provider.is_running = opts.is_running or provider.is_running
end

function M.marker_name()
	return marker
end

function M.autoshow_enabled()
	return vim.g.heefoo_julia_repl_autoshow ~= false
end

function M.toggle_autoshow(value)
	if value == nil then
		value = not M.autoshow_enabled()
	end
	vim.g.heefoo_julia_repl_autoshow = value and true or false
	return vim.g.heefoo_julia_repl_autoshow
end

function M.set_in_buffer(flag)
	vim.g.heefoo_julia_repl_in_buffer = flag and true or false
end

function M.is_in_buffer()
	return vim.g.heefoo_julia_repl_in_buffer and true or false
end

function M.preferred_layout()
	local layout = string.lower(tostring(vim.g.heefoo_julia_repl_layout or "float"))
	if layout ~= "split" then
		layout = "float"
	end
	return layout
end

function M.set_layout(layout)
	if layout ~= "split" then
		layout = "float"
	end
	vim.g.heefoo_julia_repl_layout = layout
	return layout
end

function M.mark_window(win)
	if not win or not vim.api.nvim_win_is_valid(win) then
		return
	end
	pcall(vim.api.nvim_win_set_var, win, marker, true)
end

local function find_repl_win()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local ok, mark = pcall(vim.api.nvim_win_get_var, win, marker)
		if ok and mark then
			return win
		end
	end
	return nil
end

-- Show (starting if needed) the current project's nvim-hosted REPL.
function M.ensure_visible(opts)
	opts = opts or {}
	if provider.open then
		provider.open(
			opts.layout or (M.is_in_buffer() and "split" or M.preferred_layout()),
			opts.enter,
			M.project_root(vim.api.nvim_get_current_buf())
		)
	end
end

function M.scroll_repl_to_bottom()
	local win = find_repl_win()
	if not win then
		return
	end
	local buf = vim.api.nvim_win_get_buf(win)
	if vim.api.nvim_buf_is_loaded(buf) then
		vim.api.nvim_win_set_cursor(win, { math.max(1, vim.api.nvim_buf_line_count(buf)), 0 })
	end
end

function M.show_log(opts)
	opts = opts or {}
	return show_log_window(opts.enter ~= false, opts.layout)
end

function M.toggle_log()
	local win = find_log_win()
	if win and vim.api.nvim_win_is_valid(win) then
		close_log_window()
		return false
	end
	show_log_window(true)
	return true
end

function M.clear_log()
	local buf = ensure_log_buffer()
	log_generation = log_generation + 1
	vim.api.nvim_buf_clear_namespace(buf, log_highlight_ns, 0, -1)
	vim.api.nvim_buf_clear_namespace(buf, log_ns, 0, -1)
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
		"# Julia Eval Log",
		"",
		"Sent code and results are recorded here for quick review.",
	})
end

-- ---------------------------------------------------------------------------
-- Project root, port, connection
-- ---------------------------------------------------------------------------

function M.project_root(bufnr)
	local path = vim.api.nvim_buf_get_name(bufnr or 0)
	if path == "" then
		path = uv.cwd() or vim.fn.getcwd()
	elseif vim.fn.isdirectory(path) == 0 then
		path = vim.fs.dirname(path)
	end
	local found = vim.fs.find({ "Project.toml", ".git" }, { upward = true, path = path, limit = 1 })[1]
	return found and vim.fs.dirname(found) or path
end

-- ~/.julia/repl_vim.jl writes "host:port pid" to <project>/.replvim-port; a
-- missing, malformed, or dead pid makes the file stale and ignored, since
-- its port may since belong to another process. Otherwise use
-- vim.g.heefoo_julia_repl_port (for REPLs started some other way). No
-- implicit default: a fixed port could reach another project's REPL.
function M.resolve_port(root)
	local file = io.open(root .. "/.replvim-port", "r")
	if file then
		local line = file:read("*l") or ""
		file:close()
		local port = tonumber(line:match(":(%d+)"))
		local pid = tonumber(line:match("^%S+%s+(%d+)%s*$"))
		if port and pid and uv.kill(pid, 0) == 0 then
			return port
		end
	end
	return tonumber(vim.g.heefoo_julia_repl_port)
end

local function is_connected(bufnr)
	local repl = vim.b[bufnr].julia_repl
	return repl ~= nil and repl ~= vim.NIL
end

-- Connect bufnr through julia-repl-vim (it stores the socket in b:julia_repl).
function M.connect(bufnr)
	bufnr = bufnr or vim.api.nvim_get_current_buf()
	local root = M.project_root(bufnr)
	local port = M.resolve_port(root)
	if not port then
		vim.notify("No .replvim-port in " .. root .. " and g:heefoo_julia_repl_port is unset.", vim.log.levels.ERROR)
		return false
	end
	vim.api.nvim_buf_call(bufnr, function()
		vim.cmd("JuliaREPLConnect " .. port)
	end)
	return is_connected(bufnr)
end

-- Async check whether something accepts TCP connections on port.
local function probe(port, callback)
	if not port then
		vim.schedule(function()
			callback(false)
		end)
		return
	end
	local tcp = uv.new_tcp()
	local ok = pcall(tcp.connect, tcp, "127.0.0.1", port, function(err)
		tcp:close()
		vim.schedule(function()
			callback(err == nil)
		end)
	end)
	if not ok then
		tcp:close()
		vim.schedule(function()
			callback(false)
		end)
	end
end

-- ---------------------------------------------------------------------------
-- Sending
-- ---------------------------------------------------------------------------

local function julia_string_literal(text)
	return '"'
		.. text:gsub("\\", "\\\\")
			:gsub('"', '\\"')
			:gsub("%$", "\\$")
			:gsub("\n", "\\n")
			:gsub("\r", "\\r")
			:gsub("\t", "\\t")
		.. '"'
end

-- The server runs a connection's commands on one task. Keep the prior error alive
-- there: reference identity cannot collide or be recycled like an objectid.
local before_input = ([[begin
	if !isdefined(HeefooReplServer, :capture_eval)
		Base.include(HeefooReplServer, %s)
	end
	HeefooReplServer.captured_output[] = ""
	task_local_storage(:heefoo_julia_previous_err, isdefined(Main, :err) ? Main.err : nothing)
	nothing
end]]):format(julia_string_literal(vim.fn.expand("~/.julia/repl_capture.jl")))
local after_input = [[let current_err = isdefined(Main, :err) ? Main.err : nothing
	fresh_error = current_err !== task_local_storage(:heefoo_julia_previous_err)
	is_error = Base.active_repl.waserror || fresh_error
	text = if fresh_error && current_err isa Base.ExceptionStack
		sprint(showerror, current_err[end].exception, current_err[end].backtrace)
	elseif is_error
		"error (details in the REPL terminal)"
	elseif Main.ans === nothing
		""
	else
		sprint(show, MIME"text/plain"(), Main.ans)
	end
	Text(HeefooReplServer.json_encode(Dict("text" => text, "is_error" => is_error, "retained" => fresh_error, "output" => HeefooReplServer.captured_output[])))
end]]

local function run_delivery(root)
	local queue = deliveries[root]
	local item = queue[1]
	if not item then
		deliveries[root] = nil
		return
	end
	local repl = item.repl
	local function finish(result)
		if result.is_error and result.retained == false and not M.autoshow_enabled() then
			result.text = result.text .. "; <leader>jt to view"
		end
		display_result(item, result)
		M.scroll_repl_to_bottom()
		table.remove(queue, 1)
		run_delivery(root)
	end
	repl.eval(before_input, function(before)
		if before.error then
			finish({ text = "Output capture setup: " .. before.error, is_error = true })
			return
		end
		repl.input(item.text, function(response)
			if before.error or response.error then
				finish({ text = before.error or response.error, is_error = true })
				return
			end
			repl.eval(after_input, function(data)
				if data.error then
					finish({ text = "Result capture: " .. data.error, is_error = true })
					return
				end
				local ok, result = pcall(vim.json.decode, data.ok)
				if not ok then
					finish({ text = "Result capture: " .. tostring(result), is_error = true })
					return
				end
				finish(result)
			end)
		end)
	end)
end

local function deliver(bufnr, item)
	local root = M.project_root(bufnr)
	item.repl = vim.b[bufnr].julia_repl
	local queue = deliveries[root]
	if queue then
		table.insert(queue, item)
	else
		deliveries[root] = { item }
		run_delivery(root)
	end
end

local function flush_pending(bufnr)
	local entry = pending[bufnr]
	pending[bufnr] = nil
	if not entry or not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end
	for _, item in ipairs(entry.items) do
		deliver(bufnr, item)
	end
end

-- Queue captured sends until bufnr's project REPL accepts connections. Starts
-- the hosted REPL without focus, and without a window when auto-show is off.
local function wait_and_send(bufnr, item)
	local entry = pending[bufnr]
	if entry then
		table.insert(entry.items, item)
		return
	end
	local root = M.project_root(bufnr)
	pending[bufnr] = { items = { item } }
	local started = false
	local deadline = uv.now() + CONNECT_TIMEOUT_MS
	local function attempt()
		if not pending[bufnr] then
			return
		end
		local port = M.resolve_port(root)
		probe(port, function(up)
			if not pending[bufnr] then
				return
			end
			if up then
				if M.connect(bufnr) then
					flush_pending(bufnr)
				else
					pending[bufnr] = nil
				end
				return
			end
			if not started then
				started = true
				if not (provider.is_running and provider.is_running(root)) and provider.open then
					provider.open(M.is_in_buffer() and "split" or M.preferred_layout(), false, root, not M.autoshow_enabled())
				end
				vim.notify("Julia REPL starting; the code will be sent when it is ready.", vim.log.levels.INFO)
			end
			if uv.now() >= deadline then
				pending[bufnr] = nil
				vim.notify(
					("No Julia REPL server for %s after %ds (port %s). Stale .replvim-port?"):format(
						root,
						CONNECT_TIMEOUT_MS / 1000,
						tostring(port)
					),
					vim.log.levels.ERROR
				)
				return
			end
			vim.defer_fn(attempt, CONNECT_POLL_MS)
		end)
	end
	attempt()
end

-- Name path ("A.B") of the modules strictly enclosing rows [srow, erow]
-- (0-based), or nil at top level.
local function enclosing_module(bufnr, srow, erow)
	local ok, parser = pcall(vim.treesitter.get_parser, bufnr, "julia")
	if not ok or not parser then
		return nil
	end
	local tree = parser:parse()[1]
	if not tree then
		return nil
	end
	local last_line = vim.api.nvim_buf_get_lines(bufnr, erow, erow + 1, false)[1] or ""
	local node = tree:root():named_descendant_for_range(srow, 0, erow, #last_line)
	local names = {}
	while node do
		if node:type() == "module_definition" then
			local s, _, e, _ = node:range()
			local name = node:field("name")[1]
			if name and (s < srow or e > erow) then
				table.insert(names, 1, vim.treesitter.get_node_text(name, bufnr))
			end
		end
		node = node:parent()
	end
	if #names == 0 then
		return nil
	end
	return table.concat(names, "."), names[1]
end


local function module_context(bufnr, srow, erow)
	local override = vim.b[bufnr].heefoo_julia_module
	local inferred = enclosing_module(bufnr, srow, erow)
	if override == "scratch" then
		return inferred or "Main", inferred and "scratch" or "exact"
	end
	if override then
		return override, "exact"
	end
	return inferred or "Main", inferred and "auto" or "exact"
end

function M.set_module(path)
	local buf = vim.api.nvim_get_current_buf()
	if vim.bo[buf].filetype ~= "julia" then
		vim.notify("Set the Julia module from a Julia source buffer.", vim.log.levels.WARN)
		return
	end
	if path == "auto" then
		vim.b[buf].heefoo_julia_module = nil
	elseif path == "scratch" then
		vim.b[buf].heefoo_julia_module = "scratch"
	elseif path ~= "" then
		-- Accept dotted names (including Unicode), never arbitrary Julia code.
		for _, part in ipairs(vim.split(path, ".", { plain = true })) do
			if not part:match("^[%a_\128-\255][%w_!\128-\255]*$") then
				vim.notify("Use a module path such as MyPackage.Submodule, Main, scratch, or auto.", vim.log.levels.WARN)
				return
			end
		end
		vim.b[buf].heefoo_julia_module = path
	end
	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	local current, mode = module_context(buf, row, row)
	vim.notify(
		"Julia module: "
			.. current
			.. " (" .. mode .. ")",
		vim.log.levels.INFO
	)
end

-- Preserve source locations and make the visible REPL use the same module as
-- source evaluation. Unloaded inferred modules use an isolated scratch module.
local function source_input(code, path, mode, filename, srow)
	local input = ([[Main.HeefooReplServer.capture_eval() do
let target = Main.HeefooReplServer.source_module(%s, %s)
	Main.HeefooReplServer.REPL.activate(target)
	Base.include_string(Main.HeefooReplServer.REPL.softscope, target, %s, %s)
end
end]]):format(
		julia_string_literal(path),
		julia_string_literal(mode),
		julia_string_literal(string.rep("\n", srow) .. code),
		julia_string_literal(filename)
	)
	return input .. (code:match(";%s*$") and ";" or "")
end

-- Send rows [srow, erow] (0-based) of bufnr, or explicit text from them.
local function send_region(bufnr, srow, erow, kind, text)
	text = text or table.concat(vim.api.nvim_buf_get_lines(bufnr, srow, erow + 1, false), "\n")
	if vim.trim(text) == "" then
		vim.notify("Nothing to send.", vim.log.levels.WARN)
		return
	end
	local item = track_region(bufnr, srow, erow)
	local path, mode = module_context(bufnr, srow, erow)
	local filename = vim.api.nvim_buf_get_name(bufnr)
	if filename == "" then
		filename = ("julia-buffer-%d"):format(bufnr)
	end
	item.log = append_log_entry(("%s · %s · %s:%d"):format(kind, path, filename, srow + 1), text)
	item.text = source_input(text, path, mode, filename, srow)
	if is_connected(bufnr) then
		if M.autoshow_enabled() and provider.show then
			provider.show(M.project_root(bufnr), false)
		end
		deliver(bufnr, item)
	else
		wait_and_send(bufnr, item)
	end
end

-- Leave Visual mode and return the selected text with its row span.
local function take_visual(bufnr)
	local mode = vim.fn.mode()
	if not mode:match("^[vV\22]") then
		return nil
	end
	vim.api.nvim_feedkeys(vim.keycode("<Esc>"), "nx", false)
	local spos, epos = vim.fn.getpos("'<"), vim.fn.getpos("'>")
	local lines = vim.fn.getregion(spos, epos, { type = vim.fn.visualmode() })
	return table.concat(lines, "\n"), spos[2] - 1, epos[2] - 1
end

-- Find a form at the cursor, stopping at the requested expression/statement.
local function form_node(bufnr, stop)
	local cursor = vim.api.nvim_win_get_cursor(0)
	local row = cursor[1] - 1
	local line = vim.api.nvim_buf_get_lines(bufnr, row, row + 1, false)[1] or ""
	if line:match("^%s*$") then
		return nil
	end
	-- On leading whitespace, start from the first token of the line.
	local col = math.max(cursor[2], #line:match("^%s*"))
	local ok, parser = pcall(vim.treesitter.get_parser, bufnr, "julia")
	if not ok or not parser then
		return nil
	end
	local tree = parser:parse()[1]
	if not tree then
		return nil
	end
	local root = tree:root()
	local candidate = root:named_descendant_for_range(row, col, row, col)
	if candidate and (candidate:type() == "block" or candidate:type():match("comment$")) then
		return nil
	end
	while candidate and candidate:id() ~= root:id() do
		local parent = candidate:parent()
		if not parent or stop(candidate, parent, root) then
			return candidate
		end
		candidate = parent
	end
	return nil
end

local function send_node(bufnr, node, kind)
	local srow, _, erow, ecol = node:range()
	local last_row = ecol == 0 and erow > srow and erow - 1 or erow
	send_region(bufnr, srow, last_row, kind, vim.treesitter.get_node_text(node, bufnr))
end

function M.send_current_line()
	local bufnr = vim.api.nvim_get_current_buf()
	local row = vim.api.nvim_win_get_cursor(0)[1] - 1
	send_region(bufnr, row, row, "Line")
end

function M.send_selection()
	local bufnr = vim.api.nvim_get_current_buf()
	local text, srow, erow = take_visual(bufnr)
	if text then
		send_region(bufnr, srow, erow, "Selection", text)
	end
end

function M.send_buffer()
	local bufnr = vim.api.nvim_get_current_buf()
	send_region(bufnr, 0, vim.api.nvim_buf_line_count(bufnr) - 1, "Buffer")
end

-- Nearest expression, retaining calls/operators instead of selecting a token.
function M.send_current_form()
	local bufnr = vim.api.nvim_get_current_buf()
	local node = form_node(bufnr, function(candidate, parent, root)
		local kind = candidate:type()
		-- A function signature is a definition, not a call to execute.
		if parent:type() == "signature"
			or (parent:type() == "assignment" and kind == "call_expression"
				and parent:named_child(0):id() == candidate:id()) then
			return false
		end
		return kind == "assignment" or kind:match("_expression$") or kind:match("_statement$")
			or kind:match("_definition$") or parent:id() == root:id() or parent:type() == "block"
	end)
	if not node then
		vim.notify("Julia expression not found under cursor.", vim.log.levels.WARN)
		return
	end
	send_node(bufnr, node, "Form")
end

-- Innermost statement: a direct child of the file or of any body block.
function M.send_current_statement()
	local bufnr = vim.api.nvim_get_current_buf()
	local node = form_node(bufnr, function(_, parent, root)
		return parent:id() == root:id() or parent:type() == "block"
	end)
	if not node then
		vim.notify("Julia statement not found under cursor.", vim.log.levels.WARN)
		return
	end
	send_node(bufnr, node, "Statement")
end

function M.send_root_form()
	local bufnr = vim.api.nvim_get_current_buf()
	local node = form_node(bufnr, function(_, parent, root)
		return parent:id() == root:id()
	end)
	if not node then
		vim.notify("Julia root form not found near cursor.", vim.log.levels.WARN)
		return
	end
	send_node(bufnr, node, "Root Form")
end

function M.send_textobject(query)
	local bufnr = vim.api.nvim_get_current_buf()
	local ok, ts_objects = pcall(require, "nvim-treesitter-textobjects.shared")
	if not ok then
		vim.notify("nvim-treesitter-textobjects not available.", vim.log.levels.ERROR)
		return
	end
	-- Read the exact capture without editing selections or jumping to a later
	-- object via the textobject plugin's lookahead/whitespace preferences.
	local range = ts_objects.textobject_at_point(query, "textobjects", bufnr, nil, {})
	if not range then
		vim.notify("No " .. query .. " under cursor.", vim.log.levels.WARN)
		return
	end
	local srow, scol, _, erow, ecol = unpack(range)
	local text = table.concat(vim.api.nvim_buf_get_text(bufnr, srow, scol, erow, ecol, {}), "\n")
	local last_row = ecol == 0 and erow > srow and erow - 1 or erow
	send_region(bufnr, srow, last_row, "Textobject (" .. query .. ")", text)
end

return M
