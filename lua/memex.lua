-- Minimal, search-first notes workflow. Notes stay plain Markdown so they can
-- be opened from Neovim, rg, a browser, or any other editor.
local M = {}

-- Keep the memex on the mounted Google Drive so the notes travel with it.
-- MEMEX_NOTES_DIR can override this for another machine or a test checkout.
local notes_dir = vim.fn.expand(vim.env.MEMEX_NOTES_DIR or "/mnt/gdrive.gavlooth/notes/memex")
local log_dir = notes_dir .. "/log"
local ref_dir = notes_dir .. "/ref"

local function ensure_dir(path)
	vim.fn.mkdir(path, "p")
end

local function trim(s)
	return (s:gsub("^%s+", ""):gsub("%s+$", ""))
end

local function sanitize_name(name)
	name = trim(name or "")
	name = name:gsub("%.md$", "")
	name = name:gsub("[/%z]", "-")
	name = trim(name)
	return name
end

local function basename_without_ext(path)
	local name = vim.fn.fnamemodify(path or "", ":t")
	return (name:gsub("%.md$", ""))
end

local function insert_text(text)
	vim.api.nvim_put({ text }, "c", true, true)
end

local function link_for_path(path)
	return "[[" .. basename_without_ext(path) .. "]]"
end

function M.log()
	ensure_dir(log_dir)

	local month = os.date("%Y-%m")
	local day = os.date("%Y-%m-%d")
	local file = log_dir .. "/" .. month .. ".md"
	local has_today = false

	if vim.fn.filereadable(file) == 1 then
		for _, line in ipairs(vim.fn.readfile(file)) do
			if line:match("^##%s+" .. vim.pesc(day) .. "%f[%s]") or line:match("^##%s+" .. vim.pesc(day) .. "$") then
				has_today = true
				break
			end
		end
	end

	vim.cmd.edit(vim.fn.fnameescape(file))

	if not has_today then
		local heading = os.date("## %Y-%m-%d %H:%M")
		local line_count = vim.api.nvim_buf_line_count(0)
		local last = vim.api.nvim_buf_get_lines(0, math.max(line_count - 1, 0), line_count, false)[1] or ""
		local lines = {}

		if line_count == 1 and last == "" then
			lines = { heading, "" }
			vim.api.nvim_buf_set_lines(0, 0, -1, false, lines)
		else
			if last ~= "" then
				table.insert(lines, "")
			end
			table.insert(lines, heading)
			table.insert(lines, "")
			vim.api.nvim_buf_set_lines(0, -1, -1, false, lines)
		end
	end

	local end_line = vim.api.nvim_buf_line_count(0)
	local final_line = vim.api.nvim_buf_get_lines(0, end_line - 1, end_line, false)[1] or ""
	vim.api.nvim_win_set_cursor(0, { end_line, #final_line })
end

function M.ref()
	ensure_dir(ref_dir)

	local name = sanitize_name(vim.fn.input("Ref: "))
	if name == "" then
		return
	end

	local file = ref_dir .. "/" .. name .. ".md"
	local is_new = vim.fn.filereadable(file) == 0
	vim.cmd.edit(vim.fn.fnameescape(file))

	if is_new then
		vim.api.nvim_buf_set_lines(0, 0, -1, false, { "# " .. name, "", "" })
		vim.api.nvim_win_set_cursor(0, { 3, 0 })
	end
end

function M.link()
	ensure_dir(notes_dir)

	if vim.fn.mode():match("^[iR]") then
		vim.cmd.stopinsert()
	end

	local ok_telescope, builtin = pcall(require, "telescope.builtin")
	if ok_telescope then
		local actions = require("telescope.actions")
		local action_state = require("telescope.actions.state")

		builtin.find_files({
			cwd = notes_dir,
			hidden = false,
			attach_mappings = function(prompt_bufnr)
				actions.select_default:replace(function()
					local entry = action_state.get_selected_entry()
					actions.close(prompt_bufnr)
					if entry then
						insert_text(link_for_path(entry.path or entry.filename or entry[1] or entry.value))
					end
				end)
				return true
			end,
		})
		return
	end

	if _G.Snacks and Snacks.picker then
		Snacks.picker.files({
			cwd = notes_dir,
			hidden = false,
			confirm = function(picker, item)
				picker:close()
				if item then
					insert_text(link_for_path(item.file or item.path or item.text))
				end
			end,
		})
		return
	end

	vim.notify("memex.link needs Telescope or Snacks picker", vim.log.levels.ERROR)
end

function M.backlinks()
	local current = basename_without_ext(vim.api.nvim_buf_get_name(0))
	if current == "" then
		vim.notify("Current buffer has no filename", vim.log.levels.WARN)
		return
	end

	vim.cmd.vsplit()
	vim.cmd.enew()
	vim.fn.termopen({ "rg", "--fixed-strings", "[[" .. current .. "]]", notes_dir })
	vim.cmd.startinsert()
end

function M.grep_notes()
	ensure_dir(notes_dir)

	local ok_telescope, builtin = pcall(require, "telescope.builtin")
	if ok_telescope then
		builtin.live_grep({ search_dirs = { notes_dir } })
		return
	end

	if _G.Snacks and Snacks.picker then
		Snacks.picker.grep({ dirs = { notes_dir } })
		return
	end

	vim.notify("memex.grep_notes needs Telescope or Snacks picker", vim.log.levels.ERROR)
end

return M
