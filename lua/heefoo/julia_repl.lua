local M = {}

local marker = "heefoo_julia_repl"
local provider = {
	ensure_float_window = nil,
	ensure_split_window = nil,
	float_state_alive = nil,
	split_state_alive = nil,
}

local commands_registered = false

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

local function send_with(command)
	-- Where the eval was triggered
	local origin_win = vim.api.nvim_get_current_win()

	-- Ensure REPL is visible (this will reopen/start it via JuliaReplTerm)
	local layout = M.is_in_buffer() and "split" or M.preferred_layout()
	local repl_win = M.ensure_visible({ enter = false, layout = layout })

	-- Run JuliaREPLSend / JuliaREPLSendRegion / %JuliaREPLSend from the origin window
	if origin_win and vim.api.nvim_win_is_valid(origin_win) then
		vim.api.nvim_set_current_win(origin_win)
	end

	local ok, err = pcall(vim.cmd, command)
	if not ok then
		vim.notify("Julia send failed: " .. err, vim.log.levels.ERROR)
		return
	end

	-- After the REPL prints, scroll it to bottom, then restore focus
	vim.defer_fn(function()
		if repl_win and vim.api.nvim_win_is_valid(repl_win) then
			vim.api.nvim_set_current_win(repl_win)
			M.scroll_repl_to_bottom()
		end
		if origin_win and vim.api.nvim_win_is_valid(origin_win) then
			vim.api.nvim_set_current_win(origin_win)
		end
	end, 60)
end

function M.send_current_line()
	send_with("JuliaREPLSend")
end

function M.send_selection()
	send_with("JuliaREPLSendRegion")
end

function M.send_buffer()
	send_with("%JuliaREPLSend")
end

return M
