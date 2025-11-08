local M = {}

local marker = "heefoo_julia_repl"
local provider = {
	ensure_float_window = nil,
	float_state_alive = nil,
}

local commands_registered = false

local function ensure_defaults()
	if vim.g.heefoo_julia_repl_autoshow == nil then
		vim.g.heefoo_julia_repl_autoshow = true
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
	if opts.float_state_alive then
		provider.float_state_alive = opts.float_state_alive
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

function M.mark_window(win)
	if not win or not vim.api.nvim_win_is_valid(win) then
		return
	end
	pcall(vim.api.nvim_win_set_var, win, marker, true)
end

function M.float_state_alive()
	local fn = provider.float_state_alive
	if not fn then
		return false
	end
	local ok, alive = pcall(fn)
	if not ok then
		return false
	end
	return alive and true or false
end

function M.ensure_float_visible(opts)
	local fn = provider.ensure_float_window
	if not fn then
		return nil
	end
	local enter = opts and opts.enter
	return fn(enter)
end

function M.maybe_show_float(opts)
	if not M.autoshow_enabled() then
		return nil
	end
	if M.is_in_buffer() then
		return nil
	end
	if not M.float_state_alive() then
		return nil
	end
	return M.ensure_float_visible(opts)
end

function M.scroll_repl_to_bottom()
	M.maybe_show_float({ enter = false })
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

return M
