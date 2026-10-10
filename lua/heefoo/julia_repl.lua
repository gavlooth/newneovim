local M = {}

local uv = vim.uv
local marker = "heefoo_julia_repl"

-- Terminal hosting, supplied by init.lua via M.register_provider().
local provider = {
	open = nil, -- open(layout, enter, root): start or reshow the project's hosted REPL
	show = nil, -- show(root, enter): reshow the project's hosted REPL; nil if none
	is_running = nil, -- is_running(root): the project's hosted REPL process is alive
}
local log_state = {
	buf = nil,
	win = nil,
}

-- Sends issued before the buffer is connected: bufnr -> { root, items }.
local pending = {}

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

local function lines_to_text(lines)
	return trim_blank_edges(table.concat(lines or {}, "\n"))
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
		desc = "Toggle showing the Julia REPL window on every send",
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

local function deliver(bufnr, text)
	vim.api.nvim_buf_call(bufnr, function()
		_G.julia_repl_send(text)
	end)
	vim.defer_fn(M.scroll_repl_to_bottom, 60)
end

local function flush_pending(bufnr)
	local entry = pending[bufnr]
	pending[bufnr] = nil
	if not entry or not vim.api.nvim_buf_is_valid(bufnr) then
		return
	end
	for _, text in ipairs(entry.items) do
		deliver(bufnr, text)
	end
end

-- Queue text until bufnr's project REPL accepts connections. Starts the
-- nvim-hosted REPL (without taking focus) if none is running.
local function wait_and_send(bufnr, text)
	local entry = pending[bufnr]
	if entry then
		table.insert(entry.items, text)
		return
	end
	local root = M.project_root(bufnr)
	pending[bufnr] = { items = { text } }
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
					provider.open(M.is_in_buffer() and "split" or M.preferred_layout(), false, root)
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

local function julia_string_literal(text)
	return '"' .. text:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("%$", "\\$") .. '"'
end

-- Wrap code from inside `module X ... end` so it evaluates in X (falling back
-- to Main with a warning when X is not loaded).
local function in_module(code, path, top)
	return ('include_string(isdefined(Main, :%s) ? %s : (@warn("%s is not loaded (run `using %s`); evaluating in Main"); Main), %s)'):format(
		top,
		path,
		top,
		top,
		julia_string_literal(code)
	)
end

-- Send rows [srow, erow] (0-based) of bufnr, or explicit text from them.
local function send_region(bufnr, srow, erow, kind, text)
	text = trim_blank_edges(text or lines_to_text(vim.api.nvim_buf_get_lines(bufnr, srow, erow + 1, false)))
	if text == "" then
		vim.notify("Nothing to send.", vim.log.levels.WARN)
		return
	end
	append_log_entry(kind, text)
	local path, top = enclosing_module(bufnr, srow, erow)
	if path then
		text = in_module(text, path, top)
	end
	if is_connected(bufnr) then
		if M.autoshow_enabled() and provider.show then
			provider.show(M.project_root(bufnr), false)
		end
		deliver(bufnr, text)
	else
		wait_and_send(bufnr, text)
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

-- Line range (0-based) of the node under the cursor, widened until its parent
-- satisfies stop(parent, root).
local function form_range(bufnr, stop)
	local cursor = vim.api.nvim_win_get_cursor(0)
	local row = cursor[1] - 1
	-- On leading whitespace, start from the first token of the line.
	local col = math.max(cursor[2], vim.fn.indent(cursor[1]))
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
	while candidate and candidate:id() ~= root:id() do
		local parent = candidate:parent()
		if not parent or stop(parent, root) then
			local srow, _, erow, _ = candidate:range()
			return srow, erow
		end
		candidate = parent
	end
	return nil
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

-- Innermost statement: a direct child of the file or of any body block.
function M.send_current_form()
	local bufnr = vim.api.nvim_get_current_buf()
	local srow, erow = form_range(bufnr, function(parent, root)
		return parent:id() == root:id() or parent:type() == "block"
	end)
	if not srow then
		vim.notify("Julia expression not found under cursor.", vim.log.levels.WARN)
		return
	end
	send_region(bufnr, srow, erow, "Form")
end

function M.send_root_form()
	local bufnr = vim.api.nvim_get_current_buf()
	local srow, erow = form_range(bufnr, function(parent, root)
		return parent:id() == root:id()
	end)
	if not srow then
		vim.notify("Julia root form not found near cursor.", vim.log.levels.WARN)
		return
	end
	send_region(bufnr, srow, erow, "Root Form")
end

function M.send_textobject(query)
	local bufnr = vim.api.nvim_get_current_buf()
	local ok, ts_select = pcall(require, "nvim-treesitter-textobjects.select")
	if not ok then
		vim.notify("nvim-treesitter-textobjects not available.", vim.log.levels.ERROR)
		return
	end
	ts_select.select_textobject(query, "textobjects")
	local text, srow, erow = take_visual(bufnr)
	if not text then
		vim.notify("No " .. query .. " under cursor.", vim.log.levels.WARN)
		return
	end
	send_region(bufnr, srow, erow, "Textobject (" .. query .. ")", text)
end

return M
