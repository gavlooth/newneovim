-- Optional, rebuildable local index. Markdown remains the source of truth.
local M = {}
local config = {}
local jobs, serial = {}, {}
local debounce = 0
local index_pending = false

local function notify(message, level)
	vim.notify("Memex: " .. message, level or vim.log.levels.INFO)
end

local function inside(path)
	if type(path) ~= "string" or not path:match("%.md$") then
		return false
	end
	local root = vim.uv.fs_realpath(config.notes_dir)
	local real = vim.uv.fs_realpath(path)
	return root and real and real:sub(1, #root + 1) == root .. "/"
end

local function context()
	local win, buf = vim.api.nvim_get_current_win(), vim.api.nvim_get_current_buf()
	local pos = vim.api.nvim_win_get_cursor(win)
	local insert = vim.fn.mode():match("^[iR]") ~= nil
	local col = pos[2]
	local line = vim.api.nvim_get_current_line()
	if not insert and col < #line then
		col = col + #(line:sub(col + 1):match("^.[\128-\191]*") or "")
	end
	return {
		win = win,
		buf = buf,
		row = pos[1] - 1,
		col = col,
		insert = insert,
		tick = vim.api.nvim_buf_get_changedtick(buf),
	}
end

local function insert_link(ctx, item)
	vim.schedule(function()
		if
			not vim.api.nvim_win_is_valid(ctx.win)
			or not vim.api.nvim_buf_is_valid(ctx.buf)
			or vim.api.nvim_win_get_buf(ctx.win) ~= ctx.buf
		then
			notify("The original note window was closed or changed; link insertion cancelled", vim.log.levels.WARN)
			return
		end
		if vim.api.nvim_buf_get_changedtick(ctx.buf) ~= ctx.tick or not vim.bo[ctx.buf].modifiable then
			notify(
				"The original note changed while searching; run the picker again to insert a link",
				vim.log.levels.WARN
			)
			return
		end
		local text = require("memex").link_text(item.file, config.notes_dir)
		vim.api.nvim_set_current_win(ctx.win)
		vim.api.nvim_buf_set_text(ctx.buf, ctx.row, ctx.col, ctx.row, ctx.col, { text })
		local updated = vim.api.nvim_buf_get_lines(ctx.buf, ctx.row, ctx.row + 1, false)[1]
		local at_end = ctx.col + #text == #updated
		vim.api.nvim_win_set_cursor(ctx.win, { ctx.row + 1, math.min(ctx.col + #text, #updated - 1) })
		if ctx.insert then
			vim.cmd.startinsert({ bang = at_end })
		end
	end)
end

local function open_item(ctx, item)
	vim.schedule(function()
		if not vim.api.nvim_win_is_valid(ctx.win) or not inside(item.file) then
			return
		end
		vim.api.nvim_set_current_win(ctx.win)
		vim.cmd("normal! m'")
		local buf = vim.fn.bufnr(item.file)
		if buf >= 0 and vim.api.nvim_buf_is_loaded(buf) then
			vim.cmd.buffer(buf)
		else
			vim.cmd.edit(vim.fn.fnameescape(item.file))
		end
		vim.api.nvim_win_set_cursor(0, { math.min(item.line, vim.api.nvim_buf_line_count(0)), 0 })
		vim.cmd("normal! zvzz")
	end)
end

local function results(data, title, ctx)
	local items = {}
	for _, item in ipairs(type(data.items) == "table" and data.items or {}) do
		if inside(item.file) and type(item.line) == "number" and item.line >= 1 then
			local kind = item.kind == "outgoing" and "links to"
				or item.kind == "backlink" and "linked from"
				or "related"
			if item.ambiguous then
				kind = kind .. "; ambiguous name"
			end
			local label = string.format(
				"%s:%d [%s] %s — %s",
				item.file:sub(#config.notes_dir + 2),
				item.line,
				kind,
				item.title or "",
				(item.text or ""):gsub("%s+", " ")
			)
			table.insert(items, {
				file = item.file,
				line = math.floor(item.line),
				pos = { math.floor(item.line), 0 },
				text = label,
				title = item.title,
				kind = item.kind,
				semantic_score = item.score,
			})
		end
	end
	if #items == 0 then
		notify("No matching passages or linked notes found")
		return
	end
	if _G.Snacks and Snacks.picker then
		Snacks.picker({
			title = title .. " · Enter: open · Ctrl-l: insert link",
			items = items,
			format = "text",
			preview = "file",
			cwd = config.notes_dir,
			sort = { fields = { "score:desc", "idx" } },
			confirm = function(picker, item)
				picker:close()
				if item then
					open_item(ctx, item)
				end
			end,
			actions = {
				memex_link = function(picker, item)
					item = item or picker:current()
					picker:close()
					if item then
						insert_link(ctx, item)
					end
				end,
			},
			win = {
				input = { keys = { ["<C-l>"] = { "memex_link", mode = { "i", "n" }, desc = "Insert wiki-link" } } },
				list = { keys = { ["<C-l>"] = { "memex_link", desc = "Insert wiki-link" } } },
			},
		})
		return
	end
	local ok, pickers = pcall(require, "telescope.pickers")
	if ok then
		local actions, state = require("telescope.actions"), require("telescope.actions.state")
		pickers
			.new({}, {
				prompt_title = title .. " · Enter: open · Ctrl-l: insert link",
				finder = require("telescope.finders").new_table({
					results = items,
					entry_maker = function(item)
						return {
							value = item,
							display = item.text,
							ordinal = item.text,
							filename = item.file,
							lnum = item.line,
						}
					end,
				}),
				previewer = require("telescope.config").values.grep_previewer({}),
				sorter = require("telescope.config").values.generic_sorter({}),
				attach_mappings = function(buf, map)
					local function choose(insert)
						local entry = state.get_selected_entry()
						actions.close(buf)
						if entry then
							if insert then
								insert_link(ctx, entry.value)
							else
								open_item(ctx, entry.value)
							end
						end
					end
					actions.select_default:replace(function()
						choose(false)
					end)
					map("i", "<C-l>", function()
						choose(true)
					end)
					map("n", "<C-l>", function()
						choose(true)
					end)
					return true
				end,
			})
			:find()
		return
	end
	vim.ui.select(items, {
		prompt = title,
		format_item = function(item)
			return item.text
		end,
	}, function(item)
		if item then
			vim.ui.select({ "Open passage", "Insert wiki-link" }, { prompt = "Passage action" }, function(action)
				if action == "Open passage" then
					open_item(ctx, item)
				elseif action == "Insert wiki-link" then
					insert_link(ctx, item)
				end
			end)
		end
	end)
end

local function request(channel, args, stdin, done, quiet)
	if vim.fn.executable(config.executable) ~= 1 then
		if not quiet then
			notify("Indexer is unavailable: " .. config.executable, vim.log.levels.ERROR)
		end
		return
	end
	serial[channel] = (serial[channel] or 0) + 1
	local generation = serial[channel]
	if jobs[channel] then
		jobs[channel]:kill(15)
	end
	local argv = { config.executable, "--notes-dir", config.notes_dir }
	vim.list_extend(argv, args)
	local ok, job = pcall(vim.system, argv, { text = true, stdin = stdin }, function(result)
		vim.schedule(function()
			if generation ~= serial[channel] then
				return
			end
			jobs[channel] = nil
			if result.code ~= 0 then
				notify(
					(result.stderr or ""):gsub("%s+$", "") ~= "" and result.stderr:gsub("%s+$", "")
						or "Index command failed (exit " .. result.code .. ")",
					vim.log.levels.ERROR
				)
				done(nil)
				return
			end
			local decoded, data = pcall(vim.json.decode, result.stdout)
			if not decoded or type(data) ~= "table" then
				notify("Indexer returned invalid JSON", vim.log.levels.ERROR)
				done(nil)
				return
			end
			done(data)
		end)
	end)
	if ok then
		jobs[channel] = job
		if not quiet then
			notify(args[1] == "index" and "Refreshing the local note index…" or "Searching the local note index…")
		end
	else
		notify("Unable to start indexer: " .. tostring(job), vim.log.levels.ERROR)
		done(nil)
	end
end

function M.semantic_search(query)
	local ctx = context()
	local function search(query)
		if not query or query:match("^%s*$") then
			return
		end
		request("search", { "search", "--query", query, "--limit", "20" }, nil, function(data)
			if data then
				results(data, "Notes by meaning", ctx)
			end
		end)
	end
	if query then
		search(query)
	else
		vim.ui.input({ prompt = "Find notes by meaning: " }, search)
	end
end

local function note_context()
	local file = vim.api.nvim_buf_get_name(0)
	if not inside(file) then
		notify("Open a Markdown note in the notebook first", vim.log.levels.WARN)
		return
	end
	return file, context()
end

function M.related_notes()
	local file, ctx = note_context()
	if not file then
		return
	end
	local text = table.concat(vim.api.nvim_buf_get_lines(ctx.buf, 0, -1, false), "\n")
	request(
		"search",
		{ "related", "--file", file, "--line", tostring(ctx.row + 1), "--text-stdin", "--limit", "20" },
		text,
		function(data)
			if data then
				results(data, "Related to this passage", ctx)
			end
		end
	)
end

function M.linked_notes()
	local file, ctx = note_context()
	if not file then
		return
	end
	request("search", { "links", "--file", file, "--limit", "100" }, nil, function(data)
		if data then
			results(data, "Linked notes (saved links)", ctx)
		end
	end)
end

function M.index_notes(quiet)
	if jobs.index then
		index_pending = true
		if not quiet then
			notify("Index refresh already running; changes will be picked up next")
		end
		return
	end
	request("index", { "index" }, nil, function(data)
		if data and not quiet then
			notify("Local note index refreshed")
		end
		if index_pending then
			index_pending = false
			M.index_notes(true)
		end
	end, quiet)
end

function M.index_status()
	request("status", { "status" }, nil, function(data)
		if data then
			notify(
				string.format(
					"%d notes · %d headings · %d passages · %d links\n%d unresolved links · %d ambiguous links\nLast refreshed: %s\nIndex: %s",
					data.files or 0,
					data.contexts or 0,
					data.passages or 0,
					data.links or 0,
					data.unresolved_links or 0,
					data.ambiguous_links or 0,
					data.updated_at and data.updated_at > 0 and os.date("%Y-%m-%d %H:%M:%S %Z", data.updated_at)
						or "never",
					data.database or "not yet created"
				)
			)
		end
	end, true)
end

function M.setup(opts)
	config = vim.tbl_extend("force", {
		notes_dir = vim.fn.expand(vim.env.MEMEX_NOTES_DIR or "~/notes"),
		executable = vim.fn.expand("~/.local/bin/memex-index"),
		debounce_ms = 1500,
	}, opts or {})
	config.notes_dir = vim.fs.normalize(config.notes_dir):gsub("/+$", "")
	local group = vim.api.nvim_create_augroup("MemexIndex", { clear = true })
	vim.api.nvim_create_autocmd("BufWritePost", {
		group = group,
		pattern = "*.md",
		callback = function(event)
			if not inside(vim.api.nvim_buf_get_name(event.buf)) then
				return
			end
			debounce = debounce + 1
			local ticket = debounce
			vim.defer_fn(function()
				if ticket == debounce then
					M.index_notes(true)
				end
			end, config.debounce_ms)
		end,
	})
	vim.api.nvim_create_autocmd("VimLeavePre", {
		group = group,
		callback = function()
			for _, job in pairs(jobs) do
				job:kill(15)
			end
		end,
	})
end

return M
