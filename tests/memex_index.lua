-- nvim --clean --headless -l ~/.config/nvim/tests/memex_index.lua
-- Uses temporary notes and a fake backend; never edits the real notebook.
local root = vim.fn.tempname()
vim.fn.mkdir(root .. "/notes/ref", "p")
local notebook = root .. "/notes"
local source, target = notebook .. "/ref/source.md", notebook .. "/ref/target.md"
vim.fn.writefile({ "# Source", "", "An original idea" }, source)
vim.fn.writefile({ "# Target", "", "Useful passage", "More context" }, target)
vim.fn.writefile({ "private" }, root .. "/outside.md")
vim.uv.fs_symlink(root .. "/outside.md", notebook .. "/ref/escape.md")
local executable = root .. "/fake indexer"
vim.fn.writefile(
	vim.split(
		[=[#!/usr/bin/env python3
import json, pathlib, sys, time
args = sys.argv[1:]
root = pathlib.Path(__file__).parent
with (root / 'calls.jsonl').open('a') as f:
    f.write(json.dumps({'args': args, 'stdin': sys.stdin.read() if '--text-stdin' in args else ''}) + '\n')
command = args[2]
query = args[args.index('--query') + 1] if '--query' in args else ''
if query == 'error':
    print('Test backend unavailable', file=sys.stderr)
    sys.exit(2)
if query == 'invalid':
    print('not json')
    sys.exit(0)
if query == 'slow':
    time.sleep(1)
if command == 'index':
    time.sleep(0.1)
items = [
    {'file': str(root / 'notes/ref/target.md'), 'line': 3, 'title': 'Target', 'text': query or 'Meaningful passage', 'kind': 'semantic', 'score': 0.83, 'ambiguous': query == 'ambiguous'},
    {'file': str(root / 'outside.md'), 'line': 1, 'text': 'outside'},
    {'file': str(root / 'notes/ref/escape.md'), 'line': 1, 'text': 'symlink escape'},
    {'file': str(root / 'notes/../outside.md'), 'line': 1, 'text': 'traversal'},
    {'file': str(root / 'notes/ref/source.md'), 'line': 0, 'text': 'invalid line'}
]
print(json.dumps({'items': items, 'notes': 2, 'passages': 2}))
]=],
		"\n"
	),
	executable
)
vim.fn.setfperm(executable, "rwx------")
vim.opt.rtp:prepend(vim.fn.stdpath("config"))
vim.env.MEMEX_NOTES_DIR = notebook
vim.o.hidden = true
local index = require("memex_index")
index.setup({ notes_dir = notebook, executable = executable, debounce_ms = 30 })
local checks, notices, captured = 0, {}, nil
local notify, input, select = vim.notify, vim.ui.input, vim.ui.select
vim.notify = function(message)
	table.insert(notices, message)
end
local function check(value, message)
	assert(value, message)
	checks = checks + 1
end
local function wait(predicate, message)
	check(vim.wait(3000, predicate, 10), message)
end
local function edit(path)
	vim.cmd.edit(vim.fn.fnameescape(path))
end
local function search(query)
	captured = nil
	vim.ui.input = function(_, done)
		done(query)
	end
	index.semantic_search()
end
local function calls()
	local result = {}
	for _, line in ipairs(vim.fn.readfile(root .. "/calls.jsonl")) do
		table.insert(result, vim.json.decode(line))
	end
	return result
end
local function index_calls()
	local count = 0
	for _, call in ipairs(calls()) do
		if call.args[3] == "index" then
			count = count + 1
		end
	end
	return count
end
local ok, err = xpcall(function()
	_G.Snacks = {
		picker = function(opts)
			captured = opts
		end,
	}
	edit(source)
	search("meaning $(touch /must-not-run) `false`")
	wait(function()
		return captured ~= nil
	end, "Search did not show a picker")
	check(#captured.items == 1, "Unsafe paths or invalid lines reached the picker")
	check(
		captured.items[1].pos[1] == 3 and captured.preview == "file",
		"Passage previews have no correct file location"
	)
	check(calls()[1].args[5] == "meaning $(touch /must-not-run) `false`", "Query was not passed literally")
	captured.confirm({ close = function() end }, captured.items[1])
	wait(function()
		return vim.api.nvim_buf_get_name(0) == target
	end, "Enter did not open the target")
	check(vim.api.nvim_win_get_cursor(0)[1] == 3, "Opening a passage did not jump to its line")
	vim.cmd("normal! \15")
	check(vim.api.nvim_buf_get_name(0) == source, "Jump list did not preserve source")

	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "λtail" })
	vim.api.nvim_win_set_cursor(0, { 1, 0 })
	search("link")
	wait(function()
		return captured ~= nil
	end, "Link picker not opened")
	captured.actions.memex_link({ close = function() end }, captured.items[1])
	wait(function()
		return vim.api.nvim_get_current_line() == "λ[[target]]tail"
	end, "UTF-8 link insertion was incorrect")

	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "leftRIGHT" })
	vim.api.nvim_win_set_cursor(0, { 1, 4 })
	local mode, startinsert = vim.fn.mode, vim.cmd.startinsert
	local resumed
	vim.fn.mode = function()
		return "i"
	end
	vim.cmd.startinsert = function(opts)
		resumed = opts
	end
	search("insert")
	vim.fn.mode = mode
	wait(function()
		return captured ~= nil
	end, "Insert context picker not opened")
	captured.actions.memex_link({ close = function() end }, captured.items[1])
	wait(function()
		return resumed ~= nil
	end, "Insert mode was not resumed")
	vim.cmd.startinsert = startinsert
	check(vim.api.nvim_get_current_line() == "left[[target]]RIGHT", "Insert-mode insertion offset was wrong")

	vim.fn.mkdir(notebook .. "/log", "p")
	vim.fn.writefile({ "# Other target" }, notebook .. "/log/target.md")
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "See " })
	vim.api.nvim_win_set_cursor(0, { 1, 3 })
	search("ambiguous")
	wait(function()
		return captured ~= nil
	end, "Duplicate-note picker not opened")
	check(captured.items[1].text:match("ambiguous name"), "Ambiguous graph destination has no warning")
	captured.actions.memex_link({ close = function() end }, captured.items[1])
	wait(function()
		return vim.api.nvim_get_current_line() == "See [[ref/target]]"
	end, "Duplicate name generated an ambiguous link")
	vim.api.nvim_win_set_cursor(0, { 1, 10 })
	require("memex").follow_link()
	check(vim.api.nvim_buf_get_name(0) == target, "Relative wiki-link opened the wrong duplicate")
	edit(source)
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "[[ref/target#Target|display name]]" })
	vim.api.nvim_win_set_cursor(0, { 1, 5 })
	require("memex").follow_link()
	check(
		vim.api.nvim_buf_get_name(0) == target and vim.api.nvim_win_get_cursor(0)[1] == 1,
		"Aliased path and heading link failed"
	)
	edit(source)
	vim.fn.delete(notebook .. "/log/target.md")
	captured = nil
	vim.ui.input = function()
		error("Explicit query unexpectedly prompted")
	end
	index.semantic_search("direct query")
	wait(function()
		return captured ~= nil
	end, "Explicit query did not run")
	check(calls()[#calls()].args[5] == "direct query", "Explicit query was lost")

	search("stale buffer")
	wait(function()
		return captured ~= nil
	end, "Stale-buffer picker not opened")
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "Edited while waiting" })
	captured.actions.memex_link({ close = function() end }, captured.items[1])
	wait(function()
		return notices[#notices]:match("changed while searching")
	end, "Changed source buffer was not protected")
	check(vim.api.nvim_get_current_line() == "Edited while waiting", "Changed buffer was modified")

	vim.api.nvim_buf_set_lines(0, 0, -1, false, { "# Unsaved heading", "", "Unsaved idea" })
	vim.api.nvim_win_set_cursor(0, { 3, 0 })
	captured = nil
	index.related_notes()
	wait(function()
		return captured ~= nil
	end, "Related notes did not run")
	local related_call = calls()[#calls()]
	check(related_call.stdin == "# Unsaved heading\n\nUnsaved idea", "Related query lost unsaved content")
	check(related_call.args[7] == "3", "Related query lost current line")

	captured = nil
	index.linked_notes()
	wait(function()
		return captured ~= nil
	end, "Linked-note query did not run")
	check(calls()[#calls()].args[3] == "links", "Linked notes used wrong backend command")

	search(nil)
	vim.wait(100, function()
		return false
	end)
	check(captured == nil, "Cancelled prompt opened a picker")
	search("error")
	wait(function()
		return notices[#notices]:match("Test backend unavailable")
	end, "Backend error was not reported")
	search("invalid")
	wait(function()
		return notices[#notices]:match("invalid JSON")
	end, "Invalid backend JSON was not reported")
	search("slow")
	search("newer")
	wait(function()
		return captured ~= nil
	end, "Latest query did not complete")
	check(captured.items[1].text:match("newer"), "Old search replaced a newer request")

	local count = index_calls()
	for _ = 1, 3 do
		vim.api.nvim_exec_autocmds("BufWritePost", { buffer = 0 })
	end
	wait(function()
		return index_calls() == count + 1
	end, "Save did not trigger one debounced refresh")
	vim.wait(200, function()
		return false
	end)
	check(index_calls() == count + 1, "Repeated saves launched redundant refreshes")
	edit(root .. "/outside.md")
	vim.api.nvim_exec_autocmds("BufWritePost", { buffer = 0 })
	vim.wait(100, function()
		return false
	end)
	check(index_calls() == count + 1, "A file outside notebook triggered indexing")

	-- Run the actual installed Snacks picker, including its file preview.
	_G.Snacks = nil
	vim.opt.rtp:append(vim.fn.stdpath("data") .. "/lazy/snacks.nvim")
	require("snacks").setup({ picker = { enabled = true } })
	local picker
	local original_picker = Snacks.picker
	Snacks.picker = setmetatable({}, {
		__index = original_picker,
		__call = function(_, opts)
			picker = original_picker(opts)
			return picker
		end,
	})
	edit(source)
	search("actual picker")
	wait(function()
		return picker and not picker:is_active()
	end, "Installed Snacks picker failed")
	check(#picker:items() == 1 and picker:items()[1].pos[1] == 3, "Installed picker lost passage location")
	wait(function()
		local buf = picker.preview.win.buf
		return buf
			and vim.api.nvim_buf_is_valid(buf)
			and vim.api.nvim_buf_get_lines(buf, 2, 3, false)[1] == "Useful passage"
	end, "Installed picker did not render the actual target passage")
	picker:close()
	Snacks.picker = original_picker
	vim.wait(50, function()
		return false
	end)

	-- Fallback works without any picker plugin and supports explicit actions.
	_G.Snacks = nil
	local restore_telescope = package.preload["telescope.pickers"]
	package.preload["telescope.pickers"] = function()
		error("not installed")
	end
	local selected = false
	vim.ui.select = function(items, opts, done)
		if opts.prompt == "Passage action" then
			done("Open passage")
		else
			selected = true
			done(items[1])
		end
	end
	search("fallback")
	wait(function()
		return selected and vim.api.nvim_buf_get_name(0) == target
	end, "Plain selection fallback failed")
	package.preload["telescope.pickers"] = restore_telescope
	vim.ui.select = function(actions)
		local found = {}
		for _, action in ipairs(actions) do
			found[action[1]] = true
		end
		check(
			found["Search notes by meaning"] and found["Related to this passage"] and found["Browse linked notes"],
			"New navigation actions are missing from Notes menu"
		)
	end
	require("memex").menu()
end, debug.traceback)
vim.notify, vim.ui.input, vim.ui.select = notify, input, select
vim.fn.delete(root, "rf")
if not ok then
	io.stderr:write(err .. "\n")
	vim.cmd("cquit 1")
end
print("Memex index: " .. checks .. " checks passed")
vim.cmd("qa!")
