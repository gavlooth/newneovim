-- Run with: nvim --clean --headless -l ~/.config/nvim/tests/memex.lua
-- All note edits take place in a temporary notebook.
local root = vim.fn.tempname()
vim.fn.mkdir(root .. "/ref", "p")
vim.fn.mkdir(root .. "/log", "p")
vim.env.MEMEX_NOTES_DIR = root
vim.opt.rtp:prepend(vim.fn.stdpath("config"))
vim.o.hidden = true
local memex = require("memex")
local checks = 0
local function check(value, message)
	assert(value, message)
	checks = checks + 1
end
local function lines()
	return vim.api.nvim_buf_get_lines(0, 0, -1, false)
end
local function edit(path)
	vim.cmd.edit(vim.fn.fnameescape(path))
end
local function put_link(text, col)
	vim.cmd.enew()
	vim.api.nvim_buf_set_lines(0, 0, -1, false, { text })
	vim.api.nvim_win_set_cursor(0, { 1, col or 3 })
end
local input, select, notify = vim.fn.input, vim.ui.select, vim.notify
local notices = {}
vim.notify = function(message)
	table.insert(notices, message)
end
local ok, err = xpcall(function()
	memex.log()
	vim.api.nvim_buf_set_lines(0, -1, -1, false, { "An unsaved thought" })
	local captured = lines()
	memex.log()
	check(vim.deep_equal(lines(), captured), "Reopening an unsaved log duplicated or changed its entries")
	vim.cmd.write()
	memex.log()
	check(vim.deep_equal(lines(), captured), "Reopening a saved log changed it")
	local getftime = vim.fn.getftime
	vim.fn.getftime = function()
		return os.time() - 31 * 60
	end
	memex.log()
	check(lines()[#lines() - 3] == "---" and lines()[#lines() - 1]:match("^### %d%d:%d%d — Reading note %-$"),
		"A spaced log entry has no timed separator")
	local separated = lines()
	memex.log()
	check(vim.deep_equal(lines(), separated), "Reopening an unsaved separator duplicated it")
	vim.cmd.write()
	memex.log()
	check(vim.deep_equal(lines(), separated), "Reopening an existing separator duplicated it")
	vim.fn.getftime = getftime
	vim.api.nvim_buf_set_lines(0, #captured, -1, false, {})
	vim.cmd.write()
	memex.log()
	check(vim.deep_equal(lines(), captured), "A manual deletion was immediately undone")

	vim.fn.input = function()
		return "A concept"
	end
	memex.ref()
	vim.api.nvim_buf_set_lines(0, -1, -1, false, { "Unsaved reference text" })
	local reference = lines()
	memex.ref()
	check(vim.deep_equal(lines(), reference), "Reopening a new reference erased unsaved text")
	vim.cmd.write()

	put_link("See [[A concept]] here", 9)
	local source = vim.api.nvim_get_current_buf()
	memex.follow_link()
	check(vim.api.nvim_buf_get_name(0) == root .. "/ref/A concept.md", "Wiki-link opened the wrong note")
	vim.cmd("normal! \15")
	check(vim.api.nvim_get_current_buf() == source, "Ctrl-O did not return to the link source")

	put_link("[[missing]]")
	source = vim.api.nvim_get_current_buf()
	memex.follow_link()
	check(vim.api.nvim_get_current_buf() == source, "Missing link changed buffers")
	check(vim.fn.filereadable(root .. "/ref/missing.md") == 0, "Missing link unexpectedly created a note")
	put_link("[[../outside]]")
	source = vim.api.nvim_get_current_buf()
	memex.follow_link()
	check(vim.api.nvim_get_current_buf() == source, "Link escaped the notebook")

	vim.fn.writefile({ "# Duplicate concept" }, root .. "/log/A concept.md")
	vim.ui.select = function(items, _, done)
		check(#items == 2, "Ambiguous names were not offered for selection")
		done(root .. "/ref/A concept.md")
	end
	put_link("[[A concept]]")
	memex.follow_link()
	check(vim.api.nvim_buf_get_name(0) == root .. "/ref/A concept.md", "Ambiguous selection was ignored")
	vim.ui.select = select

	-- Exercise the installed picker and ripgrep, including literal-name matching.
	vim.opt.rtp:append(vim.fn.stdpath("data") .. "/site/pack/core/opt/snacks.nvim")
	require("snacks").setup({ picker = { enabled = true } })
	vim.fn.writefile({ "# a.b" }, root .. "/ref/a.b.md")
	vim.fn.writefile({
		"[[a.b]]",
		"[[axb]]",
		"[[A.B]]",
		"[[ref/a.b]]",
		"[[ref/a.b#Heading|display]]",
		"[[a.b.md|display]]",
		"[[ref/axb]]",
		"[[ref/A.B]]",
	}, root .. "/ref/source.md")
	vim.fn.writefile({ "[[a.b]]" }, root .. "/ignored.txt")
	edit(root .. "/ref/a.b.md")
	local picker
	local grep = Snacks.picker.grep
	Snacks.picker.grep = function(opts)
		picker = grep(opts)
		return picker
	end
	memex.backlinks()
	Snacks.picker.grep = grep
	check(
		vim.wait(5000, function()
			return picker and not picker:is_active()
		end, 20),
		"Backlink search timed out"
	)
	local items = picker:items()
	check(#items == 4, "Backlinks missed qualified/aliased links or matched another name/case/non-Markdown file")
	check(items[1].pos[1] == 1 and items[1].file:match("source%.md$"), "Backlink result has the wrong location")
	picker:close()
	vim.wait(50, function()
		return false
	end)

	local files = Snacks.picker.files
	Snacks.picker.files = function(opts)
		picker = files(opts)
		return picker
	end
	memex.find_notes()
	Snacks.picker.files = files
	check(
		vim.wait(5000, function()
			return picker and not picker:is_active()
		end, 20),
		"Note picker timed out"
	)
	items = picker:items()
	check(#items == 5, "Note picker did not list exactly the five Markdown notes")
	picker:close()
	vim.wait(50, function()
		return false
	end)

	local confirm
	Snacks.picker.files = function(opts)
		confirm = opts.confirm
	end
	put_link("λtail", 0)
	memex.link()
	confirm({ close = function() end }, { file = root .. "/ref/A concept.md" })
	check(
		vim.wait(1000, function()
			return vim.api.nvim_get_current_line() == "λ[[ref/A concept]]tail"
		end, 10),
		"Normal-mode link insertion split a UTF-8 character or used the wrong position"
	)

	put_link("leftRIGHT", 4)
	local mode = vim.fn.mode
	vim.fn.mode = function()
		return "i"
	end
	memex.link()
	vim.fn.mode = mode
	confirm({ close = function() end }, { file = root .. "/ref/A concept.md" })
	check(
		vim.wait(1000, function()
			return vim.api.nvim_get_current_line() == "left[[ref/A concept]]RIGHT"
		end, 10),
		"Insert-mode link insertion moved past the insertion point"
	)
	vim.cmd.stopinsert()
	Snacks.picker.files = files

	local selected = false
	local find_notes = memex.find_notes
	memex.find_notes = function()
		selected = true
	end
	vim.ui.select = function(actions, opts, done)
		check(opts.format_item(actions[1]) == "Find a note by name", "Menu did not label its actions")
		done(actions[1])
	end
	memex.menu()
	check(
		vim.wait(1000, function()
			return selected
		end, 10),
		"Menu did not dispatch the selected action"
	)
	memex.find_notes = find_notes
end, debug.traceback)
vim.fn.input, vim.ui.select, vim.notify = input, select, notify
vim.fn.delete(root, "rf")
if not ok then
	io.stderr:write(err .. "\n")
	vim.cmd("cquit 1")
end
print("Memex: " .. checks .. " checks passed")
vim.cmd("qa!")
