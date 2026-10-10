local M = {}

local marker = "heefoo_julia_repl"
local provider = {
	ensure_float_window = nil,
	ensure_split_window = nil,
	float_state_alive = nil,
	split_state_alive = nil,
}
local log_state = {
	buf = nil,
	win = nil,
}

local commands_registered = false

local function termcodes(keys)
	return vim.api.nvim_replace_termcodes(keys, true, false, true)
end

local function trim_blank_edges(text)
	text = text or ""
	text = text:gsub("^%s*\n", "")
	text = text:gsub("\n%s*$", "")
	return text
end

local function lines_to_text(lines)
	return trim_blank_edges(table.concat(lines or {}, "\n"))
end

local function get_text(bufnr, start_row, start_col, end_row, end_col)
	local lines = vim.api.nvim_buf_get_text(bufnr, start_row, start_col, end_row, end_col, {})
	return lines_to_text(lines)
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
		"Sent code is recorded here for quick review.",
	})
	log_state.buf = buf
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

local function show_log_window(enter)
	local buf = ensure_log_buffer()
	local win = find_log_win()
	if win and vim.api.nvim_win_is_valid(win) then
		log_state.win = win
		if enter then
			vim.api.nvim_set_current_win(win)
		end
		return win
	end
	vim.cmd("botright 12split")
	win = vim.api.nvim_get_current_win()
	vim.api.nvim_win_set_buf(win, buf)
	vim.api.nvim_set_option_value("number", false, { win = win })
	vim.api.nvim_set_option_value("relativenumber", false, { win = win })
	vim.api.nvim_set_option_value("wrap", false, { win = win })
	log_state.win = win
	if not enter then
		vim.cmd("wincmd p")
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
end

local function get_visual_text(bufnr)
	local start_pos = vim.api.nvim_buf_get_mark(bufnr, "<")
	local end_pos = vim.api.nvim_buf_get_mark(bufnr, ">")
	if start_pos[1] == 0 or end_pos[1] == 0 then
		return ""
	end
	local start_row = start_pos[1] - 1
	local start_col = start_pos[2]
	local end_row = end_pos[1] - 1
	local end_col = end_pos[2] + 1
	if end_row < start_row or (end_row == start_row and end_col < start_col) then
		start_row, end_row = end_row, start_row
		start_col, end_col = end_col - 1, start_col + 1
	end
	return get_text(bufnr, start_row, start_col, end_row, end_col)
end

local function get_current_line_text(bufnr)
	return lines_to_text({ vim.api.nvim_get_current_line() })
end

local function get_buffer_text(bufnr)
	return lines_to_text(vim.api.nvim_buf_get_lines(bufnr, 0, -1, false))
end

-- Line range (1-based) of the node under the cursor, widened until its parent
-- satisfies stop(parent, root).
local function get_form_range(bufnr, stop)
	local cursor = vim.api.nvim_win_get_cursor(0)
	local row = cursor[1] - 1
	-- On leading whitespace, start from the first token of the line.
	local col = math.max(cursor[2], vim.fn.indent(cursor[1]))
	local ok, parser = pcall(vim.treesitter.get_parser, bufnr, vim.bo[bufnr].filetype)
	if not ok or not parser then
		return nil
	end
	local tree = parser:parse()[1]
	if not tree then
		return nil
	end
	local root = tree:root()
	local candidate = root:named_descendant_for_range(row, col, row, col)
	while candidate and candidate:id() ~= root:id() do
		local parent = candidate:parent()
		if not parent or stop(parent, root) then
			local start_row, _, end_row, _ = candidate:range()
			return start_row + 1, end_row + 1
		end
		candidate = parent
	end
	return nil
end

local function get_root_form_range(bufnr)
	return get_form_range(bufnr, function(parent, root)
		return parent:id() == root:id()
	end)
end

-- Innermost statement: a direct child of the file or of any body block.
local function get_statement_range(bufnr)
	return get_form_range(bufnr, function(parent, root)
		return parent:id() == root:id() or parent:type() == "block"
	end)
end

local function get_root_form_text(bufnr)
	local start_row, end_row = get_root_form_range(bufnr)
	if not start_row or not end_row then
		return ""
	end
	return lines_to_text(vim.api.nvim_buf_get_lines(bufnr, start_row - 1, end_row, false))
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
end

local function register_commands()
	if commands_registered then
		return
	end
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
		desc = "Toggle automatic Julia REPL float visibility",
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

function M.setup(opts)
	ensure_defaults()
	if opts then
		M.register_provider(opts)
	end
	register_commands()
	_G.HeefooJulia = M
	return M
end

function M.register_provider(opts)
	if not opts then
		return
	end
	if opts.ensure_float_window then
		provider.ensure_float_window = opts.ensure_float_window
	end
	if opts.ensure_split_window then
		provider.ensure_split_window = opts.ensure_split_window
	end
	if opts.float_state_alive then
		provider.float_state_alive = opts.float_state_alive
	end
	if opts.split_state_alive then
		provider.split_state_alive = opts.split_state_alive
	end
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

local function state_alive(kind)
	local fn = provider[kind]
	if not fn then
		return false
	end
	local ok, alive = pcall(fn)
	if not ok then
		return false
	end
	return alive and true or false
end

function M.float_state_alive()
	return state_alive("float_state_alive")
end

function M.split_state_alive()
	return state_alive("split_state_alive")
end

local function ensure_window(layout, opts)
	opts = opts or {}
	local enter = opts.enter
	layout = layout or M.preferred_layout()

	-- 1) If a REPL window is already visible, just optionally jump into it.
	local win = find_repl_win()
	if win and vim.api.nvim_win_is_valid(win) then
		if enter then
			vim.api.nvim_set_current_win(win)
		end
		return win
	end

	-- 2) Otherwise, let JuliaReplTerm do its thing (it knows how to start/reopen)
	local cmd = (layout == "split") and "JuliaReplTerm split" or "JuliaReplTerm float"
	pcall(vim.cmd, cmd)

	-- 3) After that, try to find the window again
	win = find_repl_win()
	if win and vim.api.nvim_win_is_valid(win) then
		if enter then
			vim.api.nvim_set_current_win(win)
		end
		return win
	end

	return nil
end

function M.ensure_visible(opts)
	opts = opts or {}
	local layout = opts.layout
	if not layout then
		if M.is_in_buffer() then
			layout = "split"
		else
			layout = M.preferred_layout()
		end
	end
	return ensure_window(layout, opts)
end

function M.maybe_show_float(opts)
	if not M.autoshow_enabled() then
		return nil
	end
	return ensure_window("float", opts)
end

function M.scroll_repl_to_bottom()
	for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
		local ok, mark = pcall(vim.api.nvim_win_get_var, win, marker)
		if ok and mark then
			local buf = vim.api.nvim_win_get_buf(win)
			if vim.api.nvim_buf_is_loaded(buf) then
				local last = math.max(1, vim.api.nvim_buf_line_count(buf))
				vim.api.nvim_win_set_cursor(win, { last, 0 })
			end
			return
		end
	end
end

function M.show_log(opts)
	opts = opts or {}
	return show_log_window(opts.enter ~= false)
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
	vim.api.nvim_buf_set_lines(buf, 0, -1, false, {
		"# Julia Eval Log",
		"",
		"Sent code is recorded here for quick review.",
	})
end

local function reopen_existing_repl(layout, enter)
	enter = enter or false

	if layout == "split" then
		if M.split_state_alive() and provider.ensure_split_window then
			return provider.ensure_split_window(enter)
		end
	else
		-- default: float
		if M.float_state_alive() and provider.ensure_float_window then
			return provider.ensure_float_window(enter)
		end
	end

	return nil
end

-- julia-repl-vim keeps its socket in b:julia_repl, so every source buffer
-- connects on its first send.
local function ensure_connected()
	local current = vim.b.julia_repl
	if current ~= nil and current ~= vim.NIL then
		return true
	end
	pcall(vim.cmd, "JuliaREPLConnectHere")
	current = vim.b.julia_repl
	return current ~= nil and current ~= vim.NIL
end

-- Leave Visual mode (setting '< and '>) and send that region.
local function send_visual_region(tc)
	vim.api.nvim_feedkeys(tc("<Esc>"), "nx", false)
	vim.cmd("JuliaREPLSendRegion")
end

local function send_with(command, opts)
	opts = opts or {}
	-- Where the eval was triggered
	local origin_win = vim.api.nvim_get_current_win()
	local origin_pos
	if origin_win and vim.api.nvim_win_is_valid(origin_win) then
		origin_pos = { vim.api.nvim_win_get_cursor(origin_win)[1], vim.api.nvim_win_get_cursor(origin_win)[2] }
	end

	-- Ensure REPL is visible (this will reopen/start it via JuliaReplTerm)
	local layout = M.is_in_buffer() and "split" or M.preferred_layout()
	local repl_win = M.ensure_visible({ enter = false, layout = layout })

	-- Run JuliaREPLSend / JuliaREPLSendRegion / %JuliaREPLSend from the origin window
	if origin_win and vim.api.nvim_win_is_valid(origin_win) then
		vim.api.nvim_set_current_win(origin_win)
	end
	if not ensure_connected() then
		return
	end

	local run_sender
	if type(command) == "function" then
		run_sender = function()
			return command(termcodes)
		end
	else
		run_sender = function()
			return vim.cmd(command)
		end
	end

	local ok, err = pcall(run_sender)
	if not ok then
		vim.notify("Julia send failed: " .. err, vim.log.levels.ERROR)
		return
	end
	if opts.log_kind and opts.log_text then
		local text = opts.log_text
		if type(text) == "function" then
			local ok_text, resolved = pcall(text)
			if ok_text then
				text = resolved
			else
				text = ""
			end
		end
		append_log_entry(opts.log_kind, text)
	end

	-- After the REPL prints, scroll it to bottom without switching focus
	vim.defer_fn(function()
		M.scroll_repl_to_bottom()
	end, 60)
end

function M.send_current_line()
	local bufnr = vim.api.nvim_get_current_buf()
	send_with("JuliaREPLSend", { log_kind = "Line", log_text = get_current_line_text(bufnr) })
end

function M.send_selection()
	local bufnr = vim.api.nvim_get_current_buf()
	send_with(function(tc)
		send_visual_region(tc)
	end, { log_kind = "Selection", log_text = function()
		return get_visual_text(bufnr)
	end })
end

function M.send_buffer()
	local bufnr = vim.api.nvim_get_current_buf()
	send_with("%JuliaREPLSend", { log_kind = "Buffer", log_text = get_buffer_text(bufnr) })
end

function M.send_current_form()
	local bufnr = vim.api.nvim_get_current_buf()
	local start_row, end_row = get_statement_range(bufnr)
	if not start_row then
		vim.notify("Julia expression not found under cursor.", vim.log.levels.WARN)
		return
	end
	send_with(("%d,%dJuliaREPLSend"):format(start_row, end_row), {
		log_kind = "Form",
		log_text = lines_to_text(vim.api.nvim_buf_get_lines(bufnr, start_row - 1, end_row, false)),
	})
end

function M.send_textobject(query)
	local bufnr = vim.api.nvim_get_current_buf()
	local ok, ts_select = pcall(require, "nvim-treesitter-textobjects.select")
	if not ok then
		vim.notify("nvim-treesitter-textobjects not available.", vim.log.levels.ERROR)
		return
	end
	send_with(function(tc)
		vim.api.nvim_feedkeys(tc("<Esc>"), "nx", false)
		ts_select.select_textobject(query, "textobjects")
		send_visual_region(tc)
	end, { log_kind = "Textobject (" .. query .. ")", log_text = function()
		return get_visual_text(bufnr)
	end })
end

function M.send_root_form()
	local bufnr = vim.api.nvim_get_current_buf()
	local start_row, end_row = get_root_form_range(bufnr)
	if not start_row or not end_row then
		vim.notify("Julia root form not found near cursor.", vim.log.levels.WARN)
		return
	end
	send_with(("%d,%dJuliaREPLSend"):format(start_row, end_row), {
		log_kind = "Root Form",
		log_text = get_root_form_text(bufnr),
	})
end

return M
