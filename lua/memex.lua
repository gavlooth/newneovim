-- Minimal, search-first notes workflow. Notes stay plain Markdown so they can
-- be opened from Neovim, rg, a browser, or any other editor.
local M = {}

-- Share the notebook location with the indexer. Environment overrides are
-- useful for another machine or an isolated test notebook.
local settings = {}
local settings_file = vim.fn.expand(vim.env.MEMEX_CONFIG or "~/.config/memex/config.json")
if not vim.env.MEMEX_NOTES_DIR and vim.fn.filereadable(settings_file) == 1 then
	settings = vim.json.decode(table.concat(vim.fn.readfile(settings_file), "\n"))
end
local notes_dir = vim.fn.expand(vim.env.MEMEX_NOTES_DIR or settings.notes_dir or "~/notes")
local log_dir = notes_dir .. "/log"
local ref_dir = notes_dir .. "/ref"
local log_separator_gap = 30 * 60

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

-- Keep short names for unique notes; qualify duplicates so links stay precise.
function M.link_text(path, root)
	root = root or notes_dir
	local name = basename_without_ext(path)
	local count = 0
	for _, candidate in ipairs(vim.fn.globpath(root, "**/*.md", false, true)) do
		if basename_without_ext(candidate) == name then
			count = count + 1
		end
	end
	if count > 1 and path:sub(1, #root + 1) == root .. "/" then
		name = path:sub(#root + 2):gsub("%.md$", "")
	end
	return "[[" .. name .. "]]"
end

local function open_note(path)
	-- Reuse a loaded buffer, including unsaved notes, instead of re-editing it.
	for _, buf in ipairs(vim.api.nvim_list_bufs()) do
		if vim.api.nvim_buf_get_name(buf) == path then
			vim.cmd.buffer(buf)
			return
		end
	end
	vim.cmd.edit(vim.fn.fnameescape(path))
end

function M.log()
	ensure_dir(log_dir)

	local month = os.date("%Y-%m")
	local day = os.date("%Y-%m-%d")
	local file = log_dir .. "/" .. month .. ".md"
	local has_today = false
	local today_line

	open_note(file)
	-- Include unsaved entries when deciding whether today's heading exists.
	local current_lines = vim.api.nvim_buf_get_lines(0, 0, -1, false)
	for number, line in ipairs(current_lines) do
		if line:match("^##%s+" .. vim.pesc(day) .. "%f[%s]") or line:match("^##%s+" .. vim.pesc(day) .. "$") then
			has_today = true
			today_line = number
		end
	end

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
	else
		local has_content = false
		for number = today_line + 1, #current_lines do
			local line = current_lines[number]
			if line == "---" then
				has_content = false
			elseif line:match("%S") and not line:match("^#+%s") then
				has_content = true
		end
		end
		local last_edit = vim.fn.getftime(file)
		if has_content and last_edit > 0 and os.time() - last_edit >= log_separator_gap
			and not vim.bo.modified then
			local last_line = current_lines[#current_lines]
			local heading = "### " .. os.date("%H:%M") .. " — Reading note -"
			local separator = last_line == "" and { "---", "", heading, "" }
				or { "", "---", "", heading, "" }
			vim.api.nvim_buf_set_lines(0, -1, -1, false, separator)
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
	open_note(file)

	if is_new and vim.api.nvim_buf_line_count(0) == 1 and vim.api.nvim_get_current_line() == "" then
		vim.api.nvim_buf_set_lines(0, 0, -1, false, { "# " .. name, "", "" })
		vim.api.nvim_win_set_cursor(0, { 3, 0 })
	end
end

function M.find_notes()
	local ok_telescope, builtin = pcall(require, "telescope.builtin")
	if ok_telescope then
		builtin.find_files({
			cwd = notes_dir,
			prompt_title = "Memex notes",
			find_command = { "rg", "--files", "--glob", "*.md" },
		})
	elseif _G.Snacks and Snacks.picker then
		Snacks.picker.files({ cwd = notes_dir, title = "Memex notes", ft = "md" })
	else
		vim.notify("memex.find_notes needs Telescope or Snacks picker", vim.log.levels.ERROR)
	end
end

function M.follow_link()
	local line = vim.api.nvim_get_current_line()
	local col = vim.api.nvim_win_get_cursor(0)[2] + 1
	local target
	for first, name, last in line:gmatch("()%[%[([^%]]+)%]%]()") do
		if first <= col and col < last then
			target = trim(name)
			break
		end
	end
	if not target or target == "" then
		vim.notify("Place the cursor on a [[note-name]] link", vim.log.levels.INFO)
		return
	end
	target = trim(target:match("^[^|]+") or target)
	local anchor = target:match("#(.*)$")
	target = target:gsub("#.*$", ""):gsub("%.md$", "")

	-- Compare literal names against existing Markdown files. Link text is never
	-- interpreted as a shell command, a glob, or a path outside the notebook.
	local matches = {}
	for _, path in ipairs(vim.fn.globpath(notes_dir, "**/*.md", false, true)) do
		local relative = path:sub(#notes_dir + 2):gsub("%.md$", "")
		local matches_name = target:find("/", 1, true) and relative == target or basename_without_ext(path) == target
		if matches_name and vim.fn.filereadable(path) == 1 then
			table.insert(matches, path)
		end
	end
	local function open(path)
		if path then
			vim.cmd("normal! m'")
			open_note(path)
			if anchor then
				for number, text in ipairs(vim.api.nvim_buf_get_lines(0, 0, -1, false)) do
					local heading = text:match("^#+%s+(.+)$")
					if
						heading
						and (heading == anchor or heading:lower():gsub("[^%w%s_-]", ""):gsub("%s+", "-") == anchor)
					then
						vim.api.nvim_win_set_cursor(0, { number, 0 })
						break
					end
				end
			end
		end
	end
	if #matches == 1 then
		open(matches[1])
	elseif #matches > 1 then
		vim.ui.select(matches, {
			prompt = "Choose note: " .. target,
			format_item = function(path)
				return path:sub(#notes_dir + 2)
			end,
		}, open)
	else
		vim.notify("No note named " .. target .. ". Use <leader>nr to create a reference.", vim.log.levels.INFO)
	end
end

function M.link()
	ensure_dir(notes_dir)

	local resume_insert = vim.fn.mode():match("^[iR]") ~= nil
	local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
	local pos = vim.api.nvim_win_get_cursor(win)
	local row, col = pos[1] - 1, pos[2]
	local line = vim.api.nvim_get_current_line()
	if not resume_insert and col < #line then
		-- Normal-mode insertion goes after the current UTF-8 character.
		col = col + #(line:sub(col + 1):match("^.[\128-\191]*") or "")
	end
	local function insert_text(text)
		-- Picker teardown may leave Insert mode; resume only after it finishes.
		vim.schedule(function()
			if not vim.api.nvim_win_is_valid(win) or vim.api.nvim_win_get_buf(win) ~= buf then
				vim.notify("The original note window was closed; link insertion cancelled", vim.log.levels.WARN)
				return
			end
			vim.api.nvim_set_current_win(win)
			vim.api.nvim_buf_set_text(buf, row, col, row, col, { text })
			local updated = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
			local at_end = col + #text == #updated
			vim.api.nvim_win_set_cursor(win, { row + 1, math.min(col + #text, #updated - 1) })
			if resume_insert then
				vim.cmd.startinsert({ bang = at_end })
			end
		end)
	end
	if resume_insert then
		vim.cmd.stopinsert()
	end

	local ok_telescope, builtin = pcall(require, "telescope.builtin")
	if ok_telescope then
		local actions = require("telescope.actions")
		local action_state = require("telescope.actions.state")

		builtin.find_files({
			cwd = notes_dir,
			hidden = false,
			find_command = { "rg", "--files", "--glob", "*.md" },
			attach_mappings = function(prompt_bufnr)
				actions.select_default:replace(function()
					local entry = action_state.get_selected_entry()
					actions.close(prompt_bufnr)
					if entry then
						insert_text(M.link_text(entry.path or entry.filename or entry[1] or entry.value))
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
			ft = "md",
			confirm = function(picker, item)
				picker:close()
				if item then
					insert_text(M.link_text(item.file or item.path or item.text))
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

	local escape = function(text)
		return vim.fn.escape(text, [=[\.^$|?*+(){}[]]=])
	end
	local targets = { escape(current) }
	local path = vim.api.nvim_buf_get_name(0)
	if path:sub(1, #notes_dir + 1) == notes_dir .. "/" then
		table.insert(targets, escape(path:sub(#notes_dir + 2):gsub("%.md$", "")))
	end
	local search = [=[\[\[(?:]=] .. table.concat(targets, "|") .. [=[)(?:\.md)?(?:#[^\x5d|]*)?(?:\|[^\x5d]*)?\]\]]=]
	local ok_telescope, builtin = pcall(require, "telescope.builtin")
	if ok_telescope then
		builtin.grep_string({
			cwd = notes_dir,
			prompt_title = "Links to " .. current,
			search = search,
			use_regex = true,
			additional_args = { "--glob=*.md", "--case-sensitive" },
		})
	elseif _G.Snacks and Snacks.picker then
		Snacks.picker.grep({
			cwd = notes_dir,
			title = "Links to " .. current,
			search = search,
			regex = true,
			live = false,
			glob = "*.md",
			args = { "--case-sensitive" },
		})
	else
		vim.notify("memex.backlinks needs Telescope or Snacks picker", vim.log.levels.ERROR)
	end
end

function M.grep_notes()
	ensure_dir(notes_dir)

	local ok_telescope, builtin = pcall(require, "telescope.builtin")
	if ok_telescope then
		builtin.live_grep({ search_dirs = { notes_dir }, additional_args = { "--glob=*.md" } })
		return
	end

	if _G.Snacks and Snacks.picker then
		Snacks.picker.grep({ dirs = { notes_dir }, glob = "*.md" })
		return
	end

	vim.notify("memex.grep_notes needs Telescope or Snacks picker", vim.log.levels.ERROR)
end

local index_ready = false
function M.setup()
	require("memex_index").setup({ notes_dir = notes_dir })
	index_ready = true
end

for _, name in ipairs({ "semantic_search", "related_notes", "linked_notes", "index_notes", "index_status" }) do
	M[name] = function(...)
		if not index_ready then
			M.setup()
		end
		return require("memex_index")[name](...)
	end
end

function M.menu()
	local actions = {
		{ "Find a note by name", M.find_notes },
		{ "Search inside notes", M.grep_notes },
		{ "Search notes by meaning", M.semantic_search },
		{ "Related to this passage", M.related_notes },
		{ "Browse linked notes", M.linked_notes },
		{ "Open the monthly capture log", M.log },
		{ "Insert a link to a note", M.link },
		{ "Open the wiki-link under the cursor", M.follow_link },
		{ "Find links to this note", M.backlinks },
		{ "Create or open a reference note", M.ref },
		{ "Refresh note index", M.index_notes },
		{ "Show note index status", M.index_status },
	}
	vim.ui.select(actions, {
		prompt = "Notes",
		format_item = function(action)
			return action[1]
		end,
	}, function(action)
		if action then
			-- Let the menu restore the original window before opening a picker.
			vim.schedule(action[2])
		end
	end)
end

return M
