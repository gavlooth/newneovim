-- Live integration check. Run in a fresh Neovim using this config:
--   :luafile ~/.config/nvim/tests/julia_repl.lua
-- Uses an isolated temporary project and stops only its own hosted REPL.
local repl = require("heefoo.julia_repl")
local root = vim.fn.tempname()
vim.fn.mkdir(root, "p")
vim.fn.writefile({}, root .. "/Project.toml")
local filename = root .. "/source $λ.jl"
local job
local connection
local checks = 0
local function check(condition, message)
	assert(condition, message)
	checks = checks + 1
end
local function wait_for(predicate, message)
	assert(vim.wait(60000, predicate, 20), message)
end
local function log_text()
	local buf = vim.fn.bufnr("julia://eval-log")
	return buf >= 0 and table.concat(vim.api.nvim_buf_get_lines(buf, 0, -1, false), "\n") or ""
end
local function hud_text()
	for _, win in ipairs(vim.api.nvim_list_wins()) do
		if vim.api.nvim_win_get_config(win).zindex == 60 then
			return table.concat(vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false), "\n")
		end
	end
	return ""
end
local function query(code)
	local response
	vim.b.julia_repl.eval(code, function(data)
		response = data
	end)
	wait_for(function()
		return response ~= nil
	end, "query timed out")
	assert(not response.error, response.error)
	return response.ok
end
local function send(lines, row, method, col)
	repl.clear_log()
	vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
	vim.api.nvim_win_set_cursor(0, { row or 1, col or 0 })
	local win = vim.api.nvim_get_current_win()
	local send_fn = method or repl.send_buffer
	send_fn()
	wait_for(function()
		local text = log_text()
		return text:find("**=> Result**", 1, true) or text:find("**!! Error**", 1, true)
	end, "evaluation timed out")
	connection = vim.b.julia_repl
	check(vim.api.nvim_get_current_win() == win, "evaluation stole editor focus")
	return log_text()
end

local function mapped(suffix)
	return function()
		vim.api.nvim_feedkeys(vim.g.mapleader .. "e" .. suffix, "xt", false)
	end
end

local ok, err = xpcall(function()
	vim.cmd.edit(vim.fn.fnameescape(filename))
	vim.bo.filetype = "julia"
	local source = vim.api.nvim_get_current_buf()
	local text = send({ "", "", "location() = (@__FILE__, @__LINE__)", "location()" })
	check(
		text:find("source \\$λ.jl", 1, true) ~= nil or text:find("source $λ.jl", 1, true) ~= nil,
		"filename not retained"
	)
	check(query("location()[2]") == "3", "leading blank lines changed source line")
	check(query("String(first(methods(location)).file) == " .. "location()[1]") == "true", "method filename differs")
	check(query("first(methods(location)).line") == "3", "method line differs")

	text = send({ "total = 0", "for i in 1:4", "    total += i", "end", "total" })
	check(text:find("\n=> 10\n", 1, true) ~= nil, "interactive loop soft scope failed")
	text = send({ "module ScratchContext", "value = 17", "end" }, 2, repl.send_current_form)
	check(not text:find("**!! Error**", 1, true), "unloaded source module did not evaluate")
	check(query('Main.HeefooReplServer.scratch_module("ScratchContext").value') == "17", "scratch module lost value")
	check(query('string(Base.active_module()) == "Main.ScratchContext_scratch"') == "true", "scratch prompt name is ambiguous")
	check(query("isdefined(Main, :ScratchContext)") == "false", "scratch module claimed the package name in Main")
	check(query('Base.active_module() === Main.HeefooReplServer.scratch_module("ScratchContext")') == "true", "REPL context did not follow source module")
	vim.cmd("JuliaReplModule scratch")
	text = send({ "module ScratchContext", "value = 18", "end" }, 2, repl.send_current_form)
	check(not text:find("**!! Error**", 1, true), "explicit scratch module did not evaluate")
	check(query('Main.HeefooReplServer.scratch_module("ScratchContext").value') == "18", "explicit scratch did not reuse module")
	vim.cmd("JuliaReplModule auto")
	send({ "module TestContext", "module Inner", "end", "end" })
	text = send({ "module TestContext", "module Inner", "answer = 42", "end", "end" }, 3, repl.send_current_form)
	check(query("TestContext.Inner.answer") == "42", "nested module inference failed")
	check(text:find("TestContext.Inner", 1, true) ~= nil, "module missing from log")
	vim.cmd("JuliaReplModule scratch")
	text = send({ "module TestContext", "module Inner", "answer = 70", "end", "end" }, 3, repl.send_current_form)
	check(not text:find("**!! Error**", 1, true), "scratch override failed beside loaded module: " .. text)
	check(query('Main.HeefooReplServer.scratch_module("TestContext.Inner").answer') == "70", "scratch override missed nested module")
	check(query("TestContext.Inner.answer") == "42", "scratch override changed loaded module")
	vim.cmd("JuliaReplModule auto")

	-- Exercise actual mappings: nested expressions and statements must differ.
	check(vim.fn.maparg(vim.g.mapleader .. "e", "n") == "", "unexpected plain leader-e alias")
	send({ "X = [-1 2; -3 4]", "result = :untouched" })
	local expression = "result = maximum(map(abs, X); dims=2)"
	text = send({ expression }, 1, mapped("e"), #"result = maximum(")
	check(text:find("```julia\nmap(abs, X)\n```", 1, true) ~= nil, "ee did not isolate nested call")
	check(query("result === :untouched") == "true", "ee evaluated the surrounding assignment")
	text = send({ expression }, 1, mapped("s"), #"result = maximum(")
	check(text:find("```julia\n" .. expression .. "\n```", 1, true) ~= nil, "es lost the whole statement")
	check(query("result == [2; 4;;]") == "true", "es did not evaluate the assignment")

	text = send({ "begin", "\tresult = maximum(", "\t\tmap(abs, X); dims=2)", "end" }, 3, mapped("e"))
	check(text:find("```julia\nmap(abs, X)\n```", 1, true) ~= nil, "ee failed on tab-indented nested call")
	text = send({ "left = 1; right = 2" }, 1, mapped("s"), #"left = 1; ")
	check(text:find("```julia\nright = 2\n```", 1, true) ~= nil, "es included adjacent statement on same line")
	text = send({ "function keymap_definition()", "    1 + 2", "end" }, 1, mapped("e"), #"function ")
	check(query("keymap_definition()") == "3", "ee executed a function signature instead of defining it")

	-- Textobjects use exact captures without moving the cursor or adding commas.
	for _, case in ipairs({
		{ "f", { "function keymap_function()", "    1 + 2", "end" }, 2, 4,
			"function keymap_function()\n    1 + 2\nend" },
		{ "i", { "function keymap_function()", "    1 + 2", "end" }, 2, 4, "1 + 2" },
		{ "c", { "struct KeymapStruct", "    x::Int", "end" }, 2, 4, "struct KeymapStruct\n    x::Int\nend" },
		{ "o", { "for n in 1:2", "    n + 1", "end" }, 2, 4, "for n in 1:2\n    n + 1\nend" },
		{ "a", { "tuple(10, 2 + 3)" }, 1, #"tuple(10, ", "2 + 3" },
		{ "a", { "identity(2 + 3)" }, 1, #"identity(", "2 + 3" },
		{ "k", { "begin", "    10 + 2", "end" }, 2, 4, "begin\n    10 + 2\nend" },
	}) do
		text = send(case[2], case[3], mapped(case[1]), case[4])
		check(text:find("```julia\n" .. case[5] .. "\n```", 1, true) ~= nil, "wrong textobject for e" .. case[1])
		check(not text:find("**!! Error**", 1, true), "textobject eval failed for e" .. case[1])
		check(vim.deep_equal(vim.api.nvim_win_get_cursor(0), { case[3], case[4] }), "textobject moved cursor")
	end

	-- Blank lines/comments and missing objects must not execute an outer/later block.
	for _, case in ipairs({
		{ "e", { "begin", "", "    error(\"must not run\")", "end" }, 2 },
		{ "e", { "begin", "    # comment", "    error(\"must not run\")", "end" }, 2 },
		{ "f", { "42", "function later_function()", "    error(\"must not run\")", "end" }, 1 },
	}) do
		repl.clear_log()
		vim.api.nvim_buf_set_lines(0, 0, -1, false, case[2])
		vim.api.nvim_win_set_cursor(0, { case[3], 0 })
		mapped(case[1])()
		check(not log_text():find("```julia", 1, true), "unexpected evaluation for missing e" .. case[1] .. " target")
	end

	vim.cmd("JuliaReplModule TestContext.Inner")
	send({ "answer = 43" })
	check(query("TestContext.Inner.answer") == "43", "included-file module override failed")
	check(query("isdefined(Main, :answer)") == "false", "override leaked into Main")
	vim.cmd("JuliaReplModule TestContext.NotLoadedTestModule")
	text = send({ "must_not_leak = 1" })
	check(text:find("is not loaded", 1, true) ~= nil, "missing module did not report useful error")
	check(query("isdefined(Main, :must_not_leak)") == "false", "missing module fell back to Main")
	vim.cmd("JuliaReplModule auto")
	check(vim.b.heefoo_julia_module == nil, "auto did not clear override")
	vim.cmd("JuliaReplModule Main;exit()")
	check(vim.b.heefoo_julia_module == nil, "invalid module path accepted")

	text = send({ "", "", "", 'error("source-jump-check")' }, 4, repl.send_current_line)
	check(text:find(filename .. ":4", 1, true) ~= nil, "error lost filename/line")
	vim.cmd.write()
	repl.show_log({ enter = true })
	local lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	local found
	for i, line in ipairs(lines) do
		if line:find("@", 1, true) and line:find(filename .. ":4", 1, true) then
			vim.api.nvim_win_set_cursor(0, { i, 0 })
			found = true
			break
		end
	end
	check(found, "no clickable stack frame")
	repl.jump_stacktrace()
	check(vim.api.nvim_get_current_buf() == source, "stack jump opened wrong buffer")
	check(vim.api.nvim_win_get_cursor(0)[1] == 4, "stack jump opened wrong line")

	text = send({ [[literal = "\n and \"quotes\" and \$money and λ"]], "literal" })
	check(not text:find("**!! Error**", 1, true), "string escaping changed evaluated source")
	text = send({ "99;" })
	check(text:find("\n=> 99\n", 1, true) ~= nil, "semicolon lost captured value")

	check(not repl.autoshow_enabled(), "test requires hidden-terminal default")
	text = send({ '@info "HUD info check" count=3' })
	check(hud_text():find("Info: HUD info check", 1, true) ~= nil, "@info missing from HUD")
	check(hud_text():find("count = 3", 1, true) ~= nil, "structured log data missing")
	check(not hud_text():find("=> nothing", 1, true), "output-only HUD has redundant nothing")
	check(text:find("Info: HUD info check", 1, true) ~= nil, "@info missing from log")
	repl.close_hud()
	repl.reshow_result()
	check(hud_text():find("HUD info check", 1, true) ~= nil, "cannot re-show output-only result")

	text = send({ 'println("stdout check")', 'println(stderr, "stderr check")', '@warn "warning check"', "42" })
	for _, expected in ipairs({ "stdout check", "stderr check", "Warn", "warning check", "=> 42" }) do
		check(hud_text():find(expected, 1, true) ~= nil, expected .. " missing from combined HUD")
		check(text:find(expected, 1, true) ~= nil, expected .. " missing from combined log")
	end
	text = send({ 'println("before failure")', 'error("after output")' })
	check(hud_text():find("before failure", 1, true) ~= nil, "error discarded earlier output")
	check(text:find("after output", 1, true) ~= nil, "error details missing after output")
	send({ "nothing" })
	check(hud_text() == "=> nothing", "silent evaluation not acknowledged or output leaked")

	-- Editing during an evaluation must invalidate inline text, not the HUD/log.
	repl.clear_log()
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { 'sleep(0.3); @info "finished after edit"' })
	repl.send_buffer()
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "# edited while Julia is working", "" })
	wait_for(function()
		return log_text():find("**=> Result**", 1, true)
	end, "pending eval timed out")
	check(hud_text():find("finished after edit", 1, true) ~= nil, "edit suppressed completed HUD")
	local ns = vim.api.nvim_get_namespaces().heefoo_julia_result
	check(#vim.api.nvim_buf_get_extmarks(0, ns, 0, -1, {}) == 0, "stale inline result after edit")
	vim.api.nvim_win_set_cursor(0, { 2, 0 })
	vim.api.nvim_exec_autocmds("CursorMoved", { buffer = source })
	vim.api.nvim_exec_autocmds("InsertEnter", { buffer = source })
	check(hud_text() ~= "", "moving/typing dismissed persistent HUD")
	vim.g.heefoo_julia_hud_autohide = true
	vim.api.nvim_exec_autocmds("CursorMoved", { buffer = source })
	check(hud_text() == "", "optional movement auto-hide failed")
	vim.g.heefoo_julia_hud_autohide = false
	repl.reshow_result()
	repl.focus_hud()
	check(vim.api.nvim_get_current_buf() ~= source, "cannot focus output HUD")
	repl.close_hud()
	check(vim.api.nvim_get_current_buf() == source, "closing HUD did not restore source")
end, debug.traceback)

-- Find and stop just the terminal launched for our temporary project.
for _, buf in ipairs(vim.api.nvim_list_bufs()) do
	if
		vim.api.nvim_buf_is_valid(buf)
		and vim.bo[buf].buftype == "terminal"
		and vim.api.nvim_buf_get_name(buf):find(root, 1, true)
	then
		job = vim.b[buf].terminal_job_id
		if job then
			pcall(function()
				connection.eval("exit()", function() end)
			end)
			if vim.fn.jobwait({ job }, 5000)[1] == -1 then
				pcall(vim.fn.jobstop, job)
			end
		end
	end
end
vim.fn.delete(root, "rf")
local report = ok and ("PASS: " .. checks .. " Julia integration checks") or ("FAIL: " .. tostring(err))
vim.g.heefoo_julia_test_result = report
print(report)
