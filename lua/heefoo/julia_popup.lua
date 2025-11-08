local M = {}

local julia_eval_ns = vim.api.nvim_create_namespace("heefoo_julia_eval")
local julia_popup_buf
local julia_popup_win
local julia_eval_capture_prefix = "__heefoo_julia_popup__"
local julia_repl_marker = "heefoo_julia_repl"

local function julia__maybe_show_repl(opts)
	if vim.g.heefoo_julia_repl_autoshow == false then
		return nil
	end
	if vim.g.heefoo_julia_repl_in_buffer then
		return nil
	end
	local api = _G.HeefooJulia
	if not api then
		return nil
	end
	if api.float_state_alive and not api.float_state_alive() then
		return nil
	end
	local fn = api.ensure_float_visible
	if type(fn) ~= "function" then
		return nil
	end
	local enter = false
	if opts and opts.enter ~= nil then
		enter = opts.enter and true or false
	end
	return fn({ enter = enter })
end

local function julia__virtual_text_enabled()
	local flag = vim.g.heefoo_julia_virtual_text
	if flag == nil then
		return false
	end
	return flag and true or false
end

local function julia__split_lines(str)
	if not str or str == "" then
		return { "" }
	end
	local clean = str:gsub("\r", "")
	local lines = vim.split(clean, "\n", { plain = true })
	if #lines == 0 then
		return { clean }
	end
	return lines
end

local function julia__get_visual_selection()
	local bufnr = vim.api.nvim_get_current_buf()
	local start_pos = vim.fn.getpos("'<")
	local end_pos = vim.fn.getpos("'>")
	local start_line, start_col = start_pos[2], start_pos[3]
	local end_line, end_col = end_pos[2], end_pos[3]
	if start_line == 0 or end_line == 0 then
		return nil
	end
	if end_line < start_line or (end_line == start_line and end_col < start_col) then
		start_line, end_line = end_line, start_line
		start_col, end_col = end_col, start_col
	end
	local lines = vim.api.nvim_buf_get_lines(bufnr, start_line - 1, end_line, false)
	if vim.tbl_isempty(lines) then
		return nil
	end
	lines[1] = lines[1]:sub(start_col, -1)
	lines[#lines] = lines[#lines]:sub(1, end_col)
	return table.concat(lines, "\n")
end

local function julia__close_eval_window()
	if julia_popup_win and vim.api.nvim_win_is_valid(julia_popup_win) then
		vim.api.nvim_win_close(julia_popup_win, true)
	end
	julia_popup_win = nil
end

local function julia__ensure_eval_window(title, opts)
	opts = opts or {}
	local enter = opts.enter
	if enter == nil then
		enter = false
	end
	if not (julia_popup_buf and vim.api.nvim_buf_is_valid(julia_popup_buf)) then
		julia_popup_buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_buf_set_option(julia_popup_buf, "buftype", "nofile")
		vim.api.nvim_buf_set_option(julia_popup_buf, "bufhidden", "hide")
		vim.api.nvim_buf_set_option(julia_popup_buf, "filetype", "julia")
		vim.api.nvim_buf_set_lines(julia_popup_buf, 0, -1, false, {})
		local function map_close()
			julia__close_eval_window()
		end
		vim.keymap.set("n", "q", map_close, { buffer = julia_popup_buf, nowait = true, silent = true })
		vim.keymap.set("n", "<Esc>", map_close, { buffer = julia_popup_buf, nowait = true, silent = true })
	end
	local available_width = math.max(1, vim.o.columns - 4)
	local available_height = math.max(1, vim.o.lines - 4)
	local width = math.max(40, math.floor(vim.o.columns * 0.45))
	width = math.min(width, available_width)
	if width < 20 then
		width = available_width
	end
	local height = math.max(12, math.floor(vim.o.lines * 0.35))
	height = math.min(height, available_height)
	if height < 8 then
		height = available_height
	end
	local margin_row, margin_col = 1, 2
	local row = margin_row
	local col = math.max(margin_col, vim.o.columns - width - margin_col)
	local config = {
		relative = "editor",
		row = row,
		col = col,
		width = width,
		height = height,
		style = "minimal",
		border = "rounded",
		title = title or "julia evals",
		title_pos = "center",
		zindex = 80,
	}
	local current_win = julia_popup_win
	if current_win and vim.api.nvim_win_is_valid(current_win) then
		vim.api.nvim_win_set_config(current_win, config)
		if enter then
			vim.api.nvim_set_current_win(current_win)
		end
	else
		current_win = vim.api.nvim_open_win(julia_popup_buf, enter, config)
		vim.api.nvim_win_set_option(current_win, "winblend", 8)
	end
	julia_popup_win = current_win
	return julia_popup_buf, julia_popup_win
end

local function julia__scroll_repl_to_bottom()
	julia__maybe_show_repl({ enter = false })
	local wins = vim.api.nvim_tabpage_list_wins(0)
	for _, win in ipairs(wins) do
		local ok, mark = pcall(vim.api.nvim_win_get_var, win, julia_repl_marker)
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

local function julia__send_line_to_repl()
	if vim.fn.exists(":JuliaREPLSend") == 0 then
		vim.notify("Julia REPL send command not available.", vim.log.levels.ERROR)
		return
	end
	julia__maybe_show_repl({ enter = false })
	vim.cmd("JuliaREPLSend")
	vim.schedule(julia__scroll_repl_to_bottom)
	vim.defer_fn(julia__scroll_repl_to_bottom, 120)
end

local function julia__send_selection_to_repl()
	if vim.fn.exists(":JuliaREPLSendRegion") == 0 then
		vim.notify("Julia REPL selection send command not available.", vim.log.levels.ERROR)
		return
	end
	julia__maybe_show_repl({ enter = false })
	vim.cmd("JuliaREPLSendRegion")
	vim.schedule(julia__scroll_repl_to_bottom)
	vim.defer_fn(julia__scroll_repl_to_bottom, 120)
end

local function julia__center_footer(win, msg)
	if not win or not vim.api.nvim_win_is_valid(win) then
		return msg
	end
	local width = vim.api.nvim_win_get_width(win)
	local pad = math.max(0, math.floor((width - #msg) / 2))
	return string.rep(" ", pad) .. msg
end

local function julia__set_virtual_text(origin, status, payload)
	if not julia__virtual_text_enabled() then
		return
	end
	if not origin or not origin.buf or not vim.api.nvim_buf_is_valid(origin.buf) then
		return
	end
	local line = math.max(origin.line or 0, 0)
	local text = payload and payload[1] or ""
	text = vim.trim(text ~= "" and text or "<no output>")
	if #text > 80 then
		text = text:sub(1, 77) .. "..."
	end
	local symbol, hl = "", "Comment"
	if status == "error" then
		symbol, hl = "✖", "DiagnosticVirtualTextError"
	elseif status == "pending" then
		symbol, hl = "⌛", "DiagnosticVirtualTextWarn"
	else
		symbol, hl = "✔", "DiagnosticVirtualTextInfo"
	end
	vim.api.nvim_buf_clear_namespace(origin.buf, julia_eval_ns, line, line + 1)
	vim.api.nvim_buf_set_extmark(origin.buf, julia_eval_ns, line, 0, {
		virt_text = {
			{ " " .. symbol .. " ", hl },
			{ text, "Comment" },
		},
		virt_text_pos = "eol",
		hl_mode = "combine",
	})
end

local function julia__build_entry(preview_lines, status_label, result_lines, stdout_lines, win)
	if vim.tbl_isempty(preview_lines or {}) then
		preview_lines = { "<no code>" }
	end
	result_lines = result_lines or { "<pending>" }
	stdout_lines = stdout_lines or { "<none>" }
	local width = 60
	if win and vim.api.nvim_win_is_valid(win) then
		width = math.max(40, vim.api.nvim_win_get_width(win) - 2)
	end
	local sep = string.rep("─", math.max(20, width))
	local entry = {}
	entry[#entry + 1] = sep
	entry[#entry + 1] = os.date("%Y-%m-%d %H:%M:%S") .. "  " .. status_label
	entry[#entry + 1] = ""
	entry[#entry + 1] = "code:"
	entry[#entry + 1] = "  julia> " .. preview_lines[1]
	for i = 2, #preview_lines do
		entry[#entry + 1] = "         " .. preview_lines[i]
	end
	entry[#entry + 1] = ""
	entry[#entry + 1] = "result:"
	for _, line in ipairs(result_lines) do
		entry[#entry + 1] = "  " .. line
	end
	entry[#entry + 1] = ""
	entry[#entry + 1] = "stdout:"
	if vim.tbl_isempty(stdout_lines) then
		entry[#entry + 1] = "  <none>"
	else
		for _, line in ipairs(stdout_lines) do
			entry[#entry + 1] = "  " .. line
		end
	end
	local win_height = 20
	if win and vim.api.nvim_win_is_valid(win) then
		win_height = vim.api.nvim_win_get_height(win)
	end
	local target = math.max(1, math.floor(win_height * 0.8))
	while #entry < target do
		entry[#entry + 1] = ""
	end
	entry[#entry + 1] = julia__center_footer(win, "press q to close")
	entry[#entry + 1] = ""
	entry[#entry + 1] = ""
	return entry
end

local function julia__nr2char(codepoint)
	local ok, char = pcall(vim.fn.nr2char, codepoint)
	if ok and type(char) == "string" then
		return char
	end
	return ""
end

local function julia__unescape_literal(str)
	if not str or str == "" then
		return str or ""
	end
	local out = {}
	local i = 1
	while i <= #str do
		local ch = str:sub(i, i)
		if ch == "\\" and i < #str then
			local next_ch = str:sub(i + 1, i + 1)
			if next_ch == "n" then
				out[#out + 1] = "\n"
				i = i + 2
			elseif next_ch == "t" then
				out[#out + 1] = "\t"
				i = i + 2
			elseif next_ch == "r" then
				out[#out + 1] = "\r"
				i = i + 2
			elseif next_ch == "f" then
				out[#out + 1] = string.char(12)
				i = i + 2
			elseif next_ch == "b" then
				out[#out + 1] = string.char(8)
				i = i + 2
			elseif next_ch == "\\" then
				out[#out + 1] = "\\"
				i = i + 2
			elseif next_ch == '"' then
				out[#out + 1] = '"'
				i = i + 2
			elseif next_ch == "'" then
				out[#out + 1] = "'"
				i = i + 2
			elseif next_ch == "x" and i + 3 <= #str then
				local hex = str:sub(i + 2, i + 3)
				local byte = tonumber(hex, 16)
				if byte then
					out[#out + 1] = string.char(byte)
					i = i + 4
				else
					out[#out + 1] = next_ch
					i = i + 2
				end
			elseif next_ch == "u" and i + 5 <= #str then
				local hex = str:sub(i + 2, i + 5)
				local codepoint = tonumber(hex, 16)
				if codepoint then
					out[#out + 1] = julia__nr2char(codepoint)
					i = i + 6
				else
					out[#out + 1] = next_ch
					i = i + 2
				end
			elseif next_ch == "U" and i + 9 <= #str then
				local hex = str:sub(i + 2, i + 9)
				local codepoint = tonumber(hex, 16)
				if codepoint then
					out[#out + 1] = julia__nr2char(codepoint)
					i = i + 10
				else
					out[#out + 1] = next_ch
					i = i + 2
				end
			else
				out[#out + 1] = next_ch
				i = i + 2
			end
		else
			out[#out + 1] = ch
			i = i + 1
		end
	end
	return table.concat(out)
end

local function julia__sanitize_payload(payload)
	if payload == nil then
		return nil
	end
	if type(payload) ~= "string" then
		payload = tostring(payload)
	end
	payload = vim.trim(payload)
	if payload == "" then
		return payload
	end
	local struct_inner = payload:match("^__HeefooPopupPayload%((.*)%)$")
	if struct_inner then
		payload = struct_inner
	end
	local first = payload:sub(1, 1)
	local last = payload:sub(-1)
	if #payload >= 2 and ((first == '"' and last == '"') or (first == "'" and last == "'")) then
		payload = julia__unescape_literal(payload:sub(2, -2))
	end
	return payload
end

local function julia__decode_capture_payload(payload)
	payload = julia__sanitize_payload(payload)
	if type(payload) ~= "string" then
		return nil
	end
	if payload:sub(1, #julia_eval_capture_prefix) ~= julia_eval_capture_prefix then
		return nil
	end
	local cursor = #julia_eval_capture_prefix + 1
	local function read_until_colon()
		local idx = payload:find(":", cursor, true)
		if not idx then
			return nil
		end
		local segment = payload:sub(cursor, idx - 1)
		cursor = idx + 1
		return segment
	end
	local function read_length()
		local chunk = read_until_colon()
		if not chunk or chunk == "" then
			return nil
		end
		local value = tonumber(chunk, 10)
		if not value then
			return nil
		end
		return value
	end
	local status = read_until_colon()
	if not status or status == "" then
		return nil
	end
	local result_len = read_length()
	local stdout_len = read_length()
	local error_len = read_length()
	if not (result_len and stdout_len and error_len) then
		return nil
	end
	local function read_bytes(len)
		if len <= 0 then
			return ""
		end
		local stop = cursor + len - 1
		if stop > #payload then
			return nil
		end
		local segment = payload:sub(cursor, stop)
		cursor = stop + 1
		return segment
	end
	local result = read_bytes(result_len)
	if result == nil then
		return nil
	end
	local stdout = read_bytes(stdout_len)
	if stdout == nil then
		return nil
	end
	local err = read_bytes(error_len)
	if err == nil then
		return nil
	end
	return {
		status = status,
		result = result,
		stdout = stdout,
		error = err,
	}
end

local function julia__wrap_popup_eval_source(code)
	local quoted_code = string.format("%q", code)
	local quoted_prefix = string.format("%q", julia_eval_capture_prefix)
	local template = [[
	let __heefoo_source = %s
	    local __heefoo_prefix = %s
	    local __heefoo_mod = @__MODULE__
	    local __heefoo_value = nothing
	    local __heefoo_err = nothing
	    local __heefoo_bt = nothing
	    local __heefoo_stdout_path, __heefoo_stdout_io = Base.mktemp()
	    local __heefoo_stdout_str = ""
	    local function __heefoo_eval()
	        try
	            __heefoo_value = Base.eval(__heefoo_mod, Meta.parse(__heefoo_source))
	        catch err
	            __heefoo_err = err
	            __heefoo_bt = catch_backtrace()
	        end
	    end
	    local function __heefoo_run()
	        Base.redirect_stdout(() -> begin
	            Base.redirect_stderr(() -> begin
	                __heefoo_eval()
	            end, __heefoo_stdout_io)
	        end, __heefoo_stdout_io)
	    end
	    try
	        __heefoo_run()
	        Base.flush(__heefoo_stdout_io)
	        Base.seekstart(__heefoo_stdout_io)
	        __heefoo_stdout_str = Base.read(__heefoo_stdout_io, String)
	    finally
	        try
	            Base.close(__heefoo_stdout_io)
	        catch
	        end
	        try
	            Base.rm(__heefoo_stdout_path; force=true)
	        catch
	        end
	    end
    local __heefoo_result_str = ""
    if __heefoo_err === nothing && __heefoo_value !== nothing
        local __heefoo_show_buf = IOBuffer()
        Base.invokelatest(show, __heefoo_show_buf, MIME"text/plain"(), __heefoo_value)
        __heefoo_result_str = String(take!(__heefoo_show_buf))
    end
    local __heefoo_error_str = ""
    if __heefoo_err !== nothing
        local __heefoo_err_buf = IOBuffer()
        if __heefoo_bt === nothing
            Base.showerror(__heefoo_err_buf, __heefoo_err)
        else
            Base.showerror(__heefoo_err_buf, __heefoo_err, __heefoo_bt)
        end
        __heefoo_error_str = String(take!(__heefoo_err_buf))
    end
	    let __heefoo_status = (__heefoo_err === nothing) ? "ok" : "error"
	        let __heefoo_header = string(__heefoo_status, ":",
	                                     ncodeunits(__heefoo_result_str), ":",
	                                     ncodeunits(__heefoo_stdout_str), ":",
	                                     ncodeunits(__heefoo_error_str), ":")
	            local __heefoo_payload_sym = Symbol("__HeefooPopupPayload")
	            if !Base.isdefined(__heefoo_mod, __heefoo_payload_sym)
	                Base.eval(__heefoo_mod, quote
	                    struct __HeefooPopupPayload
	                        value::String
	                    end
	                    Base.show(io::IO, payload::__HeefooPopupPayload) = Base.print(io, payload.value)
	                    Base.show(io::IO, ::Base.MIME"text/plain"(), payload::__HeefooPopupPayload) = Base.print(io, payload.value)
	                end)
	            end
	            __heefoo_mod.__HeefooPopupPayload(__heefoo_prefix * __heefoo_header * __heefoo_result_str * __heefoo_stdout_str * __heefoo_error_str)
	        end
	    end
end
]]
	return string.format(template, quoted_code, quoted_prefix)
end

local function julia_eval_popup(code, opts)
	opts = opts or {}
	local trimmed = vim.trim(code or "")
	if trimmed == "" then
		vim.notify("No Julia code selected for evaluation.", vim.log.levels.WARN)
		return
	end
	local wrapped_ok, wrapped_code = pcall(julia__wrap_popup_eval_source, trimmed)
	if not wrapped_ok or type(wrapped_code) ~= "string" then
		vim.notify("Failed to prepare Julia eval payload.", vim.log.levels.ERROR)
		return
	end
	local repl = vim.b.julia_repl
	if not repl or repl == vim.NIL then
		vim.notify("Julia REPL not connected. Run :JuliaREPLConnectHere first.", vim.log.levels.WARN)
		return
	end
	local preview_lines = julia__split_lines(trimmed)
	local buf, win = julia__ensure_eval_window(opts.title, { enter = true })
	local pending_entry = julia__build_entry(preview_lines, "⏳ evaluating…", { "waiting for julia" }, { "<no stdout yet>" }, win)
	local start_idx = vim.api.nvim_buf_line_count(buf)
	vim.api.nvim_buf_set_lines(buf, -1, -1, false, pending_entry)
	local entry_span = { start = start_idx, count = #pending_entry }
	if julia_popup_win and vim.api.nvim_win_is_valid(julia_popup_win) then
		vim.api.nvim_win_set_cursor(julia_popup_win, { vim.api.nvim_buf_line_count(buf), 0 })
	end
	julia__set_virtual_text(opts.origin, "pending", { "evaluating…" })
	repl.eval(wrapped_code, function(response)
		vim.schedule(function()
			if not buf or not vim.api.nvim_buf_is_valid(buf) then
				return
			end
			if not (julia_popup_win and vim.api.nvim_win_is_valid(julia_popup_win)) then
				julia__ensure_eval_window(opts.title, { enter = false })
			end
			local active_win = julia_popup_win
			local status_label
			local result_lines
			local stdout_lines
			if response.error then
				local err_lines = julia__split_lines(tostring(response.error or "unknown error"))
				status_label = "✖ error"
				result_lines = err_lines
				stdout_lines = { "<none>" }
				julia__set_virtual_text(opts.origin, "error", err_lines)
			else
				local ok_payload = response.ok or ""
				local capture = julia__decode_capture_payload(ok_payload)
				if capture then
					local stdout_text = capture.stdout or ""
					if stdout_text ~= "" then
						stdout_lines = julia__split_lines(stdout_text)
					else
						stdout_lines = { "<none>" }
					end
					if capture.status ~= "ok" then
						local err_text = capture.error
						if not err_text or err_text == "" then
							err_text = "unknown error"
						end
						local err_lines = julia__split_lines(err_text)
						status_label = "✖ error"
						result_lines = err_lines
						julia__set_virtual_text(opts.origin, "error", err_lines)
					else
						local result_text = capture.result or ""
						if result_text == "" then
							result_lines = { "nothing" }
						else
							result_lines = julia__split_lines(result_text)
						end
						status_label = "✔ result"
						julia__set_virtual_text(opts.origin, "ok", result_lines)
					end
				else
					local raw_result = ok_payload
					local raw_stdout = nil
					if type(ok_payload) == "table" and ok_payload.result then
						raw_result = ok_payload.result
						raw_stdout = ok_payload.stdout
					end
					raw_result = raw_result or ""
					local value_lines
					if raw_result == "" then
						value_lines = { "nothing" }
					else
						value_lines = julia__split_lines(raw_result)
					end
					local out_lines = {}
					if raw_stdout and raw_stdout ~= "" then
						out_lines = julia__split_lines(raw_stdout)
					end
					status_label = "✔ result"
					result_lines = value_lines
					stdout_lines = (#out_lines > 0) and out_lines or { "<none>" }
					julia__set_virtual_text(opts.origin, "ok", value_lines)
				end
			end
			local final_entry = julia__build_entry(preview_lines, status_label, result_lines, stdout_lines, active_win)
			vim.api.nvim_buf_set_lines(buf, entry_span.start, entry_span.start + entry_span.count, false, final_entry)
			entry_span.count = #final_entry
			if active_win and vim.api.nvim_win_is_valid(active_win) then
				vim.api.nvim_win_set_cursor(active_win, { vim.api.nvim_buf_line_count(buf), 0 })
			end
		end)
	end)
end

local function julia_eval_line_popup()
	local buf = vim.api.nvim_get_current_buf()
	local cursor = vim.api.nvim_win_get_cursor(0)
	julia_eval_popup(vim.api.nvim_get_current_line(), {
		title = " Julia eval (line) ",
		origin = { buf = buf, line = cursor[1] - 1 },
	})
end

local function julia_eval_selection_popup()
	local code = julia__get_visual_selection()
	if not code or vim.trim(code) == "" then
		vim.notify("Select some Julia code first.", vim.log.levels.WARN)
		return
	end
	local bufnr = vim.api.nvim_get_current_buf()
	local start_line = vim.fn.getpos("'<")[2]
	local esc = vim.api.nvim_replace_termcodes("<Esc>", true, false, true)
	vim.api.nvim_feedkeys(esc, "nx", false)
	julia_eval_popup(code, {
		title = " Julia eval (selection) ",
		origin = { buf = bufnr, line = start_line - 1 },
	})
end

local function julia_eval_buffer_popup()
	local bufnr = vim.api.nvim_get_current_buf()
	local lines = vim.api.nvim_buf_get_lines(bufnr, 0, -1, false)
	julia_eval_popup(table.concat(lines, "\n"), {
		title = " Julia eval (buffer) ",
		origin = { buf = bufnr, line = 0 },
	})
end

local function set_julia_repl_keymaps(bufnr)
	local ok, mapped = pcall(vim.api.nvim_buf_get_var, bufnr, "heefoo_julia_repl_maps")
	if ok and mapped then
		return
	end
	local function map(mode, lhs, rhs, desc)
		vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
	end
	map("n", "<leader>je", julia__send_line_to_repl, "Julia REPL: send current line")
	map("x", "<leader>je", julia__send_selection_to_repl, "Julia REPL: send selection")
	map("n", "<leader>jee", "<cmd>%JuliaREPLSend<CR>", "Julia REPL: send buffer")
	map("n", "<leader>jp", julia_eval_line_popup, "Julia popup eval (line)")
	map("x", "<leader>jp", julia_eval_selection_popup, "Julia popup eval (selection)")
	map("n", "<leader>jpp", julia_eval_buffer_popup, "Julia popup eval (buffer)")
	map("n", "<leader>jt", "<cmd>JuliaReplTerm<CR>", "Open Julia REPL terminal (float)")
	map("n", "<leader>jtt", "<cmd>JuliaReplTerm split<CR>", "Open Julia REPL terminal (split)")
	map("n", "<leader>jth", "<cmd>JuliaReplTerm hide<CR>", "Hide Julia REPL terminal (keep alive)")
	vim.api.nvim_buf_set_var(bufnr, "heefoo_julia_repl_maps", true)
end

function M.eval_popup(code, opts)
	return julia_eval_popup(code, opts)
end

function M.eval_line_popup()
	return julia_eval_line_popup()
end

function M.eval_selection_popup()
	return julia_eval_selection_popup()
end

function M.eval_buffer_popup()
	return julia_eval_buffer_popup()
end

function M.setup()
	vim.api.nvim_create_user_command("JuliaEvalPopup", function(cmd)
		if vim.bo.filetype ~= "julia" then
			vim.notify("JuliaEvalPopup is only available in Julia buffers.", vim.log.levels.WARN)
			return
		end
		local start_line = cmd.line1 - 1
		local end_line = cmd.line2
		local lines = vim.api.nvim_buf_get_lines(0, start_line, end_line, false)
		julia_eval_popup(table.concat(lines, "\n"), {
			title = " Julia eval (:JuliaEvalPopup) ",
			origin = { buf = vim.api.nvim_get_current_buf(), line = start_line },
		})
	end, { range = true, desc = "Eval Julia code in a popup" })

	vim.api.nvim_create_autocmd("FileType", {
		pattern = "julia",
		desc = "Julia REPL helper keymaps",
		callback = function(args)
			set_julia_repl_keymaps(args.buf)
		end,
	})
end

return M
