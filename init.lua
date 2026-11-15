-- =========================================================================
-- init.lua — Neovim 0.12+ with vim.pack, blink.cmp, snacks.nvim
-- =========================================================================

-- -------------------------------------------------------------------------
-- Leader keys (must be set before plugins)
-- -------------------------------------------------------------------------
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })
vim.g.mapleader = " "
vim.g.maplocalleader = " "

-- -------------------------------------------------------------------------
-- Global settings
-- -------------------------------------------------------------------------
vim.g.python3_host_prog = "/usr/bin/python3"
vim.g.colorizer_maxlines = 1000

-- Conjure
vim.g.conjure_log_disable_io = true
vim.g.conjure_log_blacklist = { "up", "ret", "ret-multiline", "load-file", "eval", "doc" }
vim.g.clojure_fuzzy_indent = 0
vim.g.clojure_align_multiline_strings = 1
vim.g.conjure_log_direction = "horizontal"
vim.g.conjure_log_trim_to = 500
vim.g.conjure_log_trim_at = 100
vim.g["conjure#filetypes"] = { "clojure", "fennel", "janet", "hy", "racket", "scheme", "lua" }
vim.g.conjure_client_cl_port = 7002

local egitate_root = vim.fn.expand("~/Documents/code/egitate")
vim.api.nvim_create_autocmd("FileType", {
	pattern = "clojure",
	desc = "Start Egitate's JVM REPL through mise",
	callback = function(args)
		if vim.fs.root(args.buf, "deps.edn") == egitate_root then
			vim.b[args.buf]["conjure#client#clojure#nrepl#connection#port_files"] = { egitate_root .. "/.nrepl-port" }
			vim.b[args.buf]["conjure#client#clojure#nrepl#connection#auto_repl#cmd"] = "mise -C "
				.. vim.fn.shellescape(egitate_root)
				.. " exec -- clojure -M:dev:inference:nrepl --bind 127.0.0.1 --port $port"
			vim.b[args.buf]["conjure#client#clojure#nrepl#connection#auto_repl#port_file"] = egitate_root
				.. "/.nrepl-port"
		end
	end,
})

-- Vlime
vim.g.vlime_window_settings = {
	["sldb"] = { pos = "botright", size = 15, vertical = true },
	["server"] = { size = 10 },
	["repl"] = {
		["_"] = function()
			return { pos = "belowright", size = vim.fn.winheight(".") / 5 }
		end,
	},
}

-- Clojure
vim.g.zprint_options_map = "{:style :indent-only}"
vim.g.zprint_make_autocmd = true
vim.g.clj_fmt_autosave = 0

-- DB connections — loaded from env or gitignored file
-- Set vim.g.dbs in ~/.config/nvim/local.lua (gitignored)
pcall(dofile, vim.fn.stdpath("config") .. "/local.lua")

-- Haskell
vim.g.ghci_command = "cabal new-repl"
vim.g.ghci_command_line_options = "-fobject-code"

-- Markdown preview
vim.g.mkdp_auto_start = 0
vim.g.mkdp_auto_close = 1
vim.g.mkdp_echo_preview_url = 1
vim.g.mkdp_filetypes = { "markdown" }

-- -------------------------------------------------------------------------
-- Core options
-- -------------------------------------------------------------------------
vim.o.undofile = true
vim.o.undodir = vim.fn.stdpath("state") .. "/undo"
vim.opt.shortmess:append("c")
vim.o.mat = 2
vim.o.tabstop = 2
vim.o.shiftwidth = 2
vim.o.expandtab = true
vim.o.breakindent = true
vim.o.confirm = true
vim.o.startofline = true
vim.o.smartcase = true
vim.o.ignorecase = true
vim.o.timeout = true
vim.o.timeoutlen = 300
vim.o.updatetime = 250
vim.o.completeopt = "menuone"
vim.o.clipboard = "unnamedplus"
vim.o.wildignorecase = true
vim.o.textwidth = 0
vim.o.signcolumn = "yes"
vim.o.scrolloff = 8
vim.o.sidescrolloff = 15
vim.o.sidescroll = 5
vim.o.mouse = "a"
vim.o.mousefocus = true
vim.o.mousemodel = "extend"
vim.o.number = true
vim.o.termguicolors = true
vim.o.list = true
vim.opt.listchars = { tab = "├─", trail = "·", nbsp = "⎵" }
vim.o.showmode = false
vim.o.laststatus = 3
vim.o.showmatch = true
vim.o.errorbells = false
vim.o.visualbell = false
vim.o.hlsearch = true
vim.o.splitbelow = true
vim.o.splitright = true
vim.o.relativenumber = false
vim.o.virtualedit = "all"
vim.o.conceallevel = 0
vim.o.wrap = false

-- Ensure undo directory exists
vim.fn.mkdir(vim.o.undodir, "p")

-- -------------------------------------------------------------------------
-- Plugins via vim.pack (native, Neovim 0.12+)
-- -------------------------------------------------------------------------
local gh = function(x)
	return "https://github.com/" .. x
end

-- Build hooks
vim.api.nvim_create_autocmd("PackChanged", {
	callback = function(ev)
		local name = ev.data.spec.name
		local kind = ev.data.kind
		vim.schedule(function()
			vim.notify(
				("Plugin %s: %s completed. Restart Neovim to use the new code."):format(name, kind),
				vim.log.levels.INFO
			)
		end)
		if name == "blink.cmp" and (kind == "install" or kind == "update") then
			vim.system({ "cargo", "build", "--release" }, { cwd = ev.data.path }):wait()
		end
		if name == "nvim-treesitter" and (kind == "install" or kind == "update") then
			if not ev.data.active then
				vim.cmd.packadd("nvim-treesitter")
			end
			vim.cmd("TSUpdate")
		end
		if name == "markdown-preview.nvim" and (kind == "install" or kind == "update") then
			vim.system({ "npm", "install" }, { cwd = ev.data.path .. "/app" }):wait()
		end
	end,
})

-- Native vim.pack has a Lua API rather than Ex commands. These commands open
-- its built-in review buffer: :write confirms updates; :quit discards them.
vim.api.nvim_create_user_command("PackUpdate", function()
	vim.pack.update()
end, { desc = "Update plugins and open the review buffer" })
vim.api.nvim_create_user_command("PackStatus", function()
	vim.pack.update(nil, { offline = true })
end, { desc = "Show installed plugin status without fetching" })

vim.pack.add({
	-- Completion: blink.cmp
	{ src = gh("Saghen/blink.cmp"), version = vim.version.range("^1") },
	gh("rafamadriz/friendly-snippets"),

	-- Snacks (picker, lazygit, notifier, etc)
	gh("folke/snacks.nvim"),

	-- Offline language and library documentation
	gh("paradoxical-dev/zeal.nvim"),

	-- UI
	{ src = gh("nvim-lualine/lualine.nvim") },
	gh("nvim-tree/nvim-web-devicons"),
	gh("nanotech/jellybeans.vim"),

	-- Noice (cmdline, messages, notifications)
	gh("folke/noice.nvim"),
	gh("MunifTanjim/nui.nvim"),

	-- Treesitter
	{ src = gh("nvim-treesitter/nvim-treesitter"), version = "main" },
	gh("nvim-treesitter/nvim-treesitter-textobjects"),
	gh("hiphish/rainbow-delimiters.nvim"),

	-- Git
	gh("lewis6991/gitsigns.nvim"),
	gh("sindrets/diffview.nvim"),

	-- Formatting & Linting
	gh("stevearc/conform.nvim"),
	gh("mfussenegger/nvim-lint"),

	-- Suda
	gh("lambdalisue/vim-suda"),

	-- Lisp
	gh("Olical/conjure"),
	{ src = gh("vlime/vlime"), name = "vlime" },
	gh("gpanders/nvim-parinfer"),

	-- Julia
	gh("JuliaEditorSupport/julia-vim"),
	-- julia-repl-vim is vendored (patched) in pack/vendor/start/julia-repl-vim.

	-- Undo tree
	gh("simnalamburt/vim-mundo"),

	-- Markdown preview
	gh("MeanderingProgrammer/render-markdown.nvim"),
	{ src = gh("iamcco/markdown-preview.nvim"), name = "markdown-preview.nvim" },

	-- DB
	gh("tpope/vim-dadbod"),
	gh("kristijanhusak/vim-dadbod-ui"),

	-- CodeCompanion (AI)
	gh("olimorris/codecompanion.nvim"),
	gh("nvim-lua/plenary.nvim"),

	-- Mercury diffusion/FIM ghost-text completion
	gh("milanglacier/minuet-ai.nvim"),

	-- DAP (debugger)
	gh("mfussenegger/nvim-dap"),
	gh("rcarriga/nvim-dap-ui"),
	gh("theHamsta/nvim-dap-virtual-text"),
	gh("nvim-neotest/nvim-nio"),
	gh("kdheepak/nvim-dap-julia"),

	-- Teamtype collaborative editing (successor to Ethersync)
	gh("teamtype/teamtype-nvim"),

	-- Encrypted collaborative editing (SSH tunnel, no additional dependencies)
	gh("azratul/live-share.nvim"),
})

-- Omni Lisp (local plugin from the active Omni repo, loaded via rtp)
local omni_path = vim.fn.expand("~/Documents/code/Omni/tooling/omni-nvim")
local omni_setup = nil
if vim.uv.fs_stat(omni_path) then
	vim.filetype.add({ extension = { omni = "omni", ol = "omni" } })
	local omni_lua_patterns = {
		omni_path .. "/lua/?.lua",
		omni_path .. "/lua/?/init.lua",
	}
	local function omni_ensure_path(path)
		if not string.find(package.path, path, 1, true) then
			package.path = path .. ";" .. package.path
		end
	end
	local function omni_enable_runtime()
		local rtp = vim.opt.rtp:get()
		if not vim.tbl_contains(rtp, omni_path) then
			vim.opt.rtp:append(omni_path)
		end
		for _, path in ipairs(omni_lua_patterns) do
			omni_ensure_path(path)
		end
	end
	omni_enable_runtime()
	omni_setup = function()
		local ok, omni = pcall(require, "omni")
		if not ok then
			vim.notify("Failed to load Omni plugin: " .. tostring(omni), vim.log.levels.ERROR)
			return
		end
		local ok_setup, err = pcall(omni.setup, {
			cmd = { "omni", "--repl", "--json" },
			repl = { mode = "json" },
			eval = { cmd = { "omni", "--eval", "--json" } },
			auto_start = true,
		})
		if not ok_setup then
			vim.notify("Failed to initialize Omni plugin: " .. tostring(err), vim.log.levels.ERROR)
		end
	end
end

-- -------------------------------------------------------------------------
-- Plugin configs
-- -------------------------------------------------------------------------

-- blink.cmp
require("blink.cmp").setup({
	keymap = {
		preset = "enter",
		["<Tab>"] = { "select_next", "snippet_forward", "fallback" },
		["<S-Tab>"] = { "select_prev", "snippet_backward", "fallback" },
	},
	cmdline = {
		keymap = { preset = "cmdline" },
	},
	appearance = { nerd_font_variant = "mono" },
	completion = {
		documentation = { auto_show = true },
		list = { selection = { preselect = true, auto_insert = false } },
	},
	signature = { enabled = true },
	sources = {
		default = { "lsp", "path", "snippets", "buffer" },
		-- Show local candidates while JETLS (or another slow LSP) is computing.
		providers = { lsp = { async = true } },
	},
	fuzzy = { implementation = "prefer_rust_with_warning" },
})

-- Mercury Edit 2 inline completion. Keep this on Minuet's virtual-text
-- frontend so suggestions appear as ghost text without entering blink.cmp's
-- completion menu. The API key remains in the shell environment.
require("minuet").setup({
	provider = "openai_fim_compatible",
	-- Leave enough time for the network request and the first streamed token.
	request_timeout = 10,
	throttle = 1500,
	debounce = 500,
	n_completions = 1,
	context_window = 2048,
	provider_options = {
		openai_fim_compatible = {
			name = "Mercury",
			api_key = "MERCURY_API_KEY",
			end_point = "https://api.inceptionlabs.ai/v1/fim/completions",
			model = "mercury-edit-2",
			stream = true,
			optional = {
				max_tokens = 128,
				top_p = 0.9,
			},
		},
	},
	virtualtext = {
		auto_trigger_ft = {
			"lua",
			"python",
			"javascript",
			"javascriptreact",
			"typescript",
			"typescriptreact",
			"rust",
			"go",
			"c",
			"cpp",
			"c3",
			"clojure",
			"julia",
		},
		keymap = {
			accept = "<C-y>",
			accept_line = "<C-l>",
			next = "<C-n>",
			prev = "<C-p>",
			dismiss = "<C-e>",
		},
	},
})

-- After leaving a terminal, force blink.cmp to reapply keymaps on the next InsertEnter
-- by clearing its buffer-local keymaps (which triggers a fresh apply)
vim.api.nvim_create_autocmd("TermLeave", {
	callback = function()
		vim.schedule(function()
			local buf = vim.api.nvim_get_current_buf()
			if vim.bo[buf].buftype == "terminal" then return end
			for _, m in ipairs(vim.api.nvim_buf_get_keymap(buf, "i")) do
				if m.desc and vim.startswith(m.desc, "blink.cmp: ") then
					pcall(vim.api.nvim_buf_del_keymap, buf, "i", m.lhs)
				end
			end
			for _, m in ipairs(vim.api.nvim_buf_get_keymap(buf, "s")) do
				if m.desc and vim.startswith(m.desc, "blink.cmp: ") then
					pcall(vim.api.nvim_buf_del_keymap, buf, "s", m.lhs)
				end
			end
		end)
	end,
})


-- Snacks
require("snacks").setup({
	picker = { enabled = true },
	notifier = { enabled = true, timeout = 3000 },
	lazygit = { enabled = true },
})

-- Zeal documentation browser. Uses Snacks for its picker and w3m for the
-- documentation buffer, so lookups stay inside Neovim.
require("zeal").setup({
	browser = { "w3m", "-o", "display_image=FALSE" },
	picker = {
		type = "snacks",
		snacks = { layout = "select" },
	},
	ft_map = {
		js = { "javascript", "node" },
		javascript = { "javascript", "node" },
		typescript = { "typescript", "node" },
		python = { "python" },
		lua = { "lua_5.1" },
		rust = { "rust" },
		go = { "go" },
		c = { "c" },
		cpp = { "cpp" },
		java = { "java" },
		kotlin = { "kotlin" },
	css = { "css" },
	html = { "html" },
	bash = { "bash" },
	c3 = { "C3" },
	clojure = { "Clojure" },
	julia = { "Julia" },
},
})

-- Live Share: end-to-end encrypted real-time collaboration. The default
-- WebSocket transport uses SSH and nokey@localhost.run to expose a session.
require("live-share").setup({
	username = vim.env.USER or "nvim-user",
})

-- Lualine
require("lualine").setup()

-- Noice
require("noice").setup({
	-- Keep Neovim's native bottom command line and completion UI. Noice's
	-- messages UI implicitly enables its cmdline UI, so disable both.
	cmdline = { enabled = false },
	messages = { enabled = false },
	popupmenu = { enabled = false },
	lsp = {
		override = {
			["vim.lsp.util.convert_input_to_markdown_lines"] = true,
			["vim.lsp.util.stylize_markdown"] = true,
		},
	},
	presets = {
		long_message_to_split = true,
	},
})

-- Render Markdown
require("render-markdown").setup({
	file_types = { "markdown", "quarto" },
	latex = {
		enabled = true,
		converter = "latex2text",
		highlight = "RenderMarkdownMath",
		top_pad = 0,
		bottom_pad = 0,
	},
	heading = {
		sign = false,
		position = "inline",
		width = "full",
		border = false,
	},
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = { "markdown", "quarto" },
	callback = function()
		vim.opt_local.conceallevel = 2
		vim.opt_local.wrap = true
		vim.opt_local.linebreak = true
	end,
})

-- Treesitter (0.12+: highlight/indent are built-in; plugin just installs parsers)
vim.filetype.add({ extension = { c3 = "c3", jank = "clojure" } })

-- Enable treesitter highlighting for filetypes that need an explicit start.
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "c3", "omni" },
	callback = function()
		pcall(vim.treesitter.start)
	end,
})

local nvim_treesitter = require("nvim-treesitter")

if omni_setup then
	omni_setup()
end

nvim_treesitter.install({
	"clojure",
	"lua",
	"rust",
	"c",
	"cpp",
	"java",
	"kotlin",
	"zig",
	"fennel",
	"markdown",
	"markdown_inline",
	"julia",
	"bash",
	"python",
	"latex",
	"typst",
	"c3",
})

-- Textobjects (new API: explicit keymaps)
local ts_select = require("nvim-treesitter-textobjects.select")
local ts_move = require("nvim-treesitter-textobjects.move")
local ts_swap = require("nvim-treesitter-textobjects.swap")

require("nvim-treesitter-textobjects").setup({
	select = { lookahead = true, include_surrounding_whitespace = true },
	move = { set_jumps = true },
})

-- Select textobjects
local select_maps = {
	["af"] = "@function.outer",
	["if"] = "@function.inner",
	["ac"] = "@class.outer",
	["ic"] = "@class.inner",
	["al"] = "@loop.outer",
	["il"] = "@loop.inner",
	["aa"] = "@parameter.outer",
	["ia"] = "@parameter.inner",
	["ab"] = "@block.outer",
	["ib"] = "@block.inner",
	["am"] = "@call.outer",
	["im"] = "@call.inner",
}
for lhs, query in pairs(select_maps) do
	vim.keymap.set({ "x", "o" }, lhs, function()
		ts_select.select_textobject(query, "textobjects")
	end)
end

-- Move to next/prev textobjects
local move_next = {
	["]f"] = "@function.outer",
	["]l"] = "@loop.outer",
	["]c"] = "@conditional.outer",
	["]b"] = "@block.outer",
}
local move_next_end = {
	["]F"] = "@function.outer",
	["]L"] = "@loop.outer",
	["]E"] = "@conditional.outer",
	["]B"] = "@block.outer",
}
for lhs, query in pairs(move_next) do
	vim.keymap.set({ "n", "x", "o" }, lhs, function()
		ts_move.goto_next_start(query, "textobjects")
	end)
end
for lhs, query in pairs(move_next_end) do
	vim.keymap.set({ "n", "x", "o" }, lhs, function()
		ts_move.goto_next_end(query, "textobjects")
	end)
end

-- Swap parameters
vim.keymap.set("n", "<leader>s", function()
	ts_swap.swap_next("@parameter.inner")
end)
vim.keymap.set("n", "<leader>S", function()
	ts_swap.swap_previous("@parameter.inner")
end)

-- Rainbow delimiters
local rd = require("rainbow-delimiters")
vim.g.rainbow_delimiters = {
	strategy = { [""] = rd.strategy["global"], vim = rd.strategy["local"] },
	query = { [""] = "rainbow-delimiters", lua = "rainbow-blocks" },
	priority = { [""] = 110, lua = 210 },
	highlight = {
		"RainbowDelimiterRed",
		"RainbowDelimiterYellow",
		"RainbowDelimiterBlue",
		"RainbowDelimiterOrange",
		"RainbowDelimiterGreen",
		"RainbowDelimiterViolet",
		"RainbowDelimiterCyan",
	},
}

-- Gitsigns
require("gitsigns").setup({
	signs = {
		add = { text = "┃" },
		change = { text = "┃" },
		delete = { text = "_" },
		topdelete = { text = "‾" },
		changedelete = { text = "~" },
		untracked = { text = "┆" },
	},
	signs_staged_enable = true,
	signcolumn = true,
	current_line_blame = true,
	current_line_blame_opts = {
		virt_text = true,
		virt_text_pos = "eol",
		delay = 1000,
		ignore_whitespace = false,
		virt_text_priority = 100,
		use_focus = true,
	},
	on_attach = function(bufnr)
		local gs = require("gitsigns")
		local function map(mode, l, r, opts)
			opts = opts or {}
			opts.buffer = bufnr
			vim.keymap.set(mode, l, r, opts)
		end
		map("n", "<leader>hs", gs.stage_hunk, { desc = "Git: stage hunk" })
		map("n", "<leader>hr", gs.reset_hunk, { desc = "Git: reset hunk" })
		map("v", "<leader>hs", function()
			gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, { desc = "Git: stage selected hunk" })
		map("v", "<leader>hr", function()
			gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
		end, { desc = "Git: reset selected hunk" })
		map("n", "<leader>hS", gs.stage_buffer, { desc = "Git: stage buffer" })
		map("n", "<leader>hu", gs.undo_stage_hunk, { desc = "Git: undo stage hunk" })
		map("n", "<leader>hR", gs.reset_buffer, { desc = "Git: reset buffer" })
		map("n", "<leader>hp", gs.preview_hunk, { desc = "Git: preview hunk" })
		map("n", "<leader>hb", function()
			gs.blame_line({ full = true })
		end, { desc = "Git: blame line" })
		map("n", "<leader>tb", gs.toggle_current_line_blame, { desc = "Git: toggle line blame" })
		map("n", "<leader>ht", gs.toggle_signs, { desc = "Git: toggle signs" })
		map("n", "<leader>hd", gs.diffthis, { desc = "Git: diff file" })
		map("n", "<leader>hD", function()
			gs.diffthis("~")
		end, { desc = "Git: diff against parent" })
		map("n", "]c", function()
			gs.nav_hunk("next")
		end, { desc = "Git: next hunk" })
		map("n", "[c", function()
			gs.nav_hunk("prev")
		end, { desc = "Git: previous hunk" })
		map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>", { desc = "Git: select hunk" })
	end,
})

-- Keep deleted lines in Gitsigns previews readable.  The colorscheme's
-- default DiffDelete uses a dark red foreground on a dark red background.
local function set_diff_preview_contrast()
	vim.api.nvim_set_hl(0, "DiffDelete", { fg = "#ffd7d7", bg = "#5c1117" })
	vim.api.nvim_set_hl(0, "DiffText", { fg = "#fff1f1", bg = "#7a2a32", bold = true })
end

set_diff_preview_contrast()
vim.api.nvim_create_autocmd("ColorScheme", {
	callback = set_diff_preview_contrast,
})

-- Conform (formatting)
-- c3-lsp advertises documentFormattingProvider but its formatter mangles C3
-- source (bad indentation / structural rewrites). Never fall back to it.
require("conform").setup({
	formatters_by_ft = {
		julia = { "jlfmt" },
		lua = { "stylua" },
		-- Explicit empty list: no external formatter, and no LSP fallback below.
		c3 = {},
	},
	format_on_save = function(bufnr)
		if vim.bo[bufnr].buftype ~= "" or vim.bo[bufnr].filetype == "c3" then
			return nil
		end
		return {
			lsp_format = "fallback",
			timeout_ms = vim.bo[bufnr].filetype == "julia" and 8000 or 1500,
		}
	end,
	formatters = {
		-- JuliaFormatter Pkg app: julia -e 'import Pkg; Pkg.Apps.add("JuliaFormatter")'
		-- --config-dir makes stdin formatting honour the project's .JuliaFormatter.toml.
		jlfmt = {
			command = vim.fn.expand("~/.julia/bin/jlfmt"),
			-- conform only substitutes $DIRNAME/$FILENAME as whole args, not inside "--opt=$X".
			args = { "--config-dir", "$DIRNAME", "--stdin-filename", "$FILENAME" },
			stdin = true,
		},
		-- Optional manual formatter: :lua require("conform").format()
		-- Prefer project .c3fmt (spaces) over c3fmt's tab default.
		c3fmt = {
			command = "c3fmt",
			args = { "--stdin", "--stdout", "--stdin-filepath", "$FILENAME" },
			stdin = true,
		},
	},
})

-- Lint
require("lint").linters_by_ft = { clojure = { "clj-kondo" } }

-- Suda
vim.g.suda_smart_edit = 1
vim.cmd([[cabbrev w!! SudaWrite]])

-- Julia REPL (julia-repl-vim + custom terminal wrapper)
local julia_float_defaults = {
	width_ratio = 0.42,
	height_ratio = 0.55,
	col_ratio = 0.58,
	row_ratio = 0.08,
	border = "rounded",
	title = "Julia REPL",
	title_pos = "center",
}

local function resolve_julia_float_opts()
	local overrides = vim.g.heefoo_julia_float or {}
	return vim.tbl_deep_extend("force", {}, julia_float_defaults, overrides)
end

local function julia_float_window_config(name)
	local cfg = resolve_julia_float_opts()
	local columns = math.max(1, vim.o.columns)
	local lines = math.max(1, vim.o.lines)
	local width = math.max(1, math.floor(columns * cfg.width_ratio))
	local height = math.max(1, math.floor(lines * cfg.height_ratio))
	local row = math.floor(lines * cfg.row_ratio)
	local col = math.floor(columns * cfg.col_ratio)
	if col + width > columns then
		col = math.max(0, columns - width - 1)
	end
	if row + height > lines then
		row = math.max(0, lines - height - 1)
	end
	return {
		relative = "editor",
		row = row,
		col = col,
		width = width,
		height = height,
		style = "minimal",
		border = cfg.border,
		title = name or cfg.title,
		title_pos = cfg.title_pos or "center",
		zindex = 40,
	}
end

-- Keep the REPL terminal float hidden on sends; results show in the HUD.
-- <leader>jt opens it, <leader>ja toggles auto-show for the session.
vim.g.heefoo_julia_repl_autoshow = false
local julia_repl = require("heefoo.julia_repl")
julia_repl.setup()

-- Hosted REPL terminals, one per root: { root, buf, win, job, layout, dead, exit_code }.
local julia_repls = {}

vim.api.nvim_create_user_command("JuliaREPLConnectHere", function()
	julia_repl.connect(vim.api.nvim_get_current_buf())
end, {
	desc = "Connect julia-repl-vim to the current project's REPL",
})

local function julia_resolve_repl_cmd(root)
	local custom = vim.g.heefoo_julia_repl_cmd
	if custom ~= nil then
		if type(custom) == "function" then
			local ok, value = pcall(custom, root)
			if ok then
				custom = value
			else
				custom = nil
			end
		end
		if type(custom) == "string" then
			if vim.trim(custom) ~= "" then
				return custom
			end
		elseif type(custom) == "table" and #custom > 0 then
			return custom
		end
	end
	local julia_bin = vim.fn.exepath("julia")
	if julia_bin == "" then
		return nil, "Julia binary not found on PATH. Set vim.g.heefoo_julia_repl_cmd to override."
	end
	return { julia_bin, "-i", "--project=" .. root, "-L", vim.fn.expand("~/.julia/repl_vim.jl") }
end

local function julia_alive(st)
	return st ~= nil
		and not st.dead
		and st.buf ~= nil
		and vim.api.nvim_buf_is_valid(st.buf)
		and st.job ~= nil
		and vim.fn.jobwait({ st.job }, 0)[1] == -1
end

-- Close the float of st, or of every project when st is nil.
local function julia_hide_float(st)
	local hid = false
	for _, s in pairs(st and { st } or julia_repls) do
		if s.layout == "float" and s.win and vim.api.nvim_win_is_valid(s.win) then
			vim.api.nvim_win_close(s.win, true)
			hid = true
		end
		s.win = nil
	end
	return hid
end

local function julia_forget(root)
	local st = julia_repls[root]
	julia_repls[root] = nil
	if st then
		julia_hide_float(st)
		if st.buf and vim.api.nvim_buf_is_valid(st.buf) then
			pcall(vim.api.nvim_buf_delete, st.buf, { force = true })
		end
	end
end

-- Show st's float (only one project float is visible at a time).
local function julia_show_float(st, enter)
	local config = julia_float_window_config("Julia REPL: " .. vim.fs.basename(st.root))
	if not (st.win and vim.api.nvim_win_is_valid(st.win)) then
		for _, other in pairs(julia_repls) do
			if other ~= st then
				julia_hide_float(other)
			end
		end
		st.win = vim.api.nvim_open_win(st.buf, false, config)
		vim.api.nvim_set_option_value("winblend", 8, { win = st.win })
	else
		vim.api.nvim_win_set_config(st.win, config)
	end
	julia_repl.mark_window(st.win)
	pcall(vim.api.nvim_win_set_cursor, st.win, { math.max(1, vim.api.nvim_buf_line_count(st.buf)), 0 })
	if enter then
		vim.api.nvim_set_current_win(st.win)
	end
	return st.win
end

-- Start or reshow the REPL for root (default: current buffer's project).
-- enter=false never moves focus or enters terminal mode; hidden starts only
-- the job/buffer, for sends with auto-show disabled.
local function julia_open_repl_terminal(layout, enter, root, hidden)
	enter = not hidden and enter ~= false
	local mode = (layout or "float"):lower()
	if mode == "hide" then
		if julia_hide_float() then
			vim.cmd("stopinsert")
			vim.notify("Julia REPL hidden.", vim.log.levels.INFO)
		else
			vim.notify("No Julia REPL float to hide.", vim.log.levels.WARN)
		end
		return
	end
	if mode ~= "float" and mode ~= "split" then
		vim.notify("Unknown JuliaReplTerm layout '" .. mode .. "', defaulting to float.", vim.log.levels.WARN)
		mode = "float"
	end
	if hidden then
		mode = "float"
	end

	root = root or julia_repl.project_root(vim.api.nvim_get_current_buf())
	local existing = julia_repls[root]
	if julia_alive(existing) then
		if hidden then
			return
		end
		if existing.layout == "float" then
			julia_show_float(existing, enter)
		elseif enter and existing.win and vim.api.nvim_win_is_valid(existing.win) then
			vim.api.nvim_set_current_win(existing.win)
		end
		if enter then
			vim.cmd("startinsert")
		end
		return
	end
	julia_forget(root)

	local repl_cmd, cmd_err = julia_resolve_repl_cmd(root)
	if not repl_cmd then
		vim.notify(cmd_err or "Julia REPL command is unavailable.", vim.log.levels.ERROR)
		return
	end

	local st = { root = root, layout = mode, dead = false }
	if mode == "split" then
		julia_repl.set_in_buffer(true)
		local origin = vim.api.nvim_get_current_win()
		vim.cmd("botright 15new")
		st.win = vim.api.nvim_get_current_win()
		st.buf = vim.api.nvim_get_current_buf()
		julia_repl.mark_window(st.win)
		if not enter then
			vim.api.nvim_set_current_win(origin)
		end
	else
		julia_repl.set_in_buffer(false)
		st.buf = vim.api.nvim_create_buf(false, true)
		vim.api.nvim_set_option_value("bufhidden", "hide", { buf = st.buf })
		local function hide()
			julia_hide_float(st)
			vim.cmd("stopinsert")
		end
		vim.keymap.set("n", "q", hide, { buffer = st.buf, nowait = true, silent = true })
		vim.keymap.set("n", "<Esc>", hide, { buffer = st.buf, nowait = true, silent = true })
		vim.keymap.set("t", "<M-q>", function()
			vim.schedule(hide)
		end, { buffer = st.buf, silent = true, desc = "Hide Julia REPL float" })
	end
	julia_repls[root] = st

	st.job = vim.api.nvim_buf_call(st.buf, function()
		return vim.fn.jobstart(repl_cmd, {
			term = true,
			cwd = root,
			on_exit = function(_, exit_code)
				vim.schedule(function()
					if julia_repls[root] ~= st then
						return
					end
					if exit_code ~= 0 then
						st.dead = true
						st.exit_code = exit_code
						if st.layout == "float" and vim.api.nvim_buf_is_valid(st.buf) then
							julia_show_float(st, false)
						end
						vim.notify(
							("Julia REPL crashed (exit %d); output kept. <leader>jt or the next send restarts it."):format(exit_code),
							vim.log.levels.ERROR
						)
						julia_repl.on_crash(root, exit_code)
					else
						vim.defer_fn(function()
							if julia_repls[root] == st then
								julia_forget(root)
							end
						end, 0)
					end
				end)
			end,
		})
	end)
	if st.job <= 0 then
		vim.notify("Failed to start Julia REPL (jobstart returned " .. tostring(st.job) .. ").", vim.log.levels.ERROR)
		julia_forget(root)
		return
	end
	if mode == "float" and not hidden then
		julia_show_float(st, enter)
	end
	if enter then
		vim.cmd("startinsert")
	end
	vim.notify("Julia REPL started in " .. root, vim.log.levels.INFO)
end

julia_repl.register_provider({
	open = julia_open_repl_terminal,
	show = function(root, enter)
		local st = julia_repls[root]
		if julia_alive(st) and st.layout == "float" then
			julia_show_float(st, enter)
		end
	end,
	is_running = function(root)
		return julia_alive(julia_repls[root])
	end,
})

vim.api.nvim_create_user_command("JuliaReplTerm", function(cmd)
	julia_open_repl_terminal(cmd.args ~= "" and cmd.args or "float")
end, {
	nargs = "?",
	complete = function()
		return { "float", "split", "hide" }
	end,
	desc = "Open or hide a Julia REPL terminal",
})

-- CodeCompanion
require("codecompanion").setup({
	adapters = {
		acp = {
			opts = { show_presets = false },
			omp = function()
				return require("codecompanion.adapters.acp").extend("cagent", {
					name = "omp",
					formatted_name = "OMP",
					commands = {
						default = { "omp", "acp" },
					},
					defaults = {
						auth_method = "agent",
						timeout = 30000,
					},
				})
			end,
		},
	},
	interactions = {
		chat = {
			adapter = "omp",
			opts = {
				completion_provider = "blink",
			},
			-- CodeCompanion's default <C-c> callback permanently deletes the
			-- chat. Treat closing the UI as hiding it instead, so the same
			-- conversation comes back through ,cc or <leader>aa.
			keymaps = {
				close = {
					modes = { n = "<C-c>", i = "<C-c>" },
					callback = function(chat)
						chat.ui:hide()
					end,
					description = "Hide the chat (preserve conversation)",
				},
			},
		},
	},
	opts = { log_level = "ERROR" },
})

-- C3 compiler integration. c3-lsp supplies completion/navigation, while the
-- compiler remains the source of truth for project diagnostics.
local c3 = {}
local c3_errorformat = "%E(%f:%l:%c) Error: %m,%-G%.%#"

function c3.root()
	return vim.fs.root(0, { "project.json" })
end

function c3.publish_build_result(result)
	local output = (result.stdout or "") .. (result.stderr or "")
	vim.fn.setqflist({}, "r", {
		title = "c3c build",
		lines = vim.split(output, "\n", { plain = true, trimempty = true }),
		efm = c3_errorformat,
		context = { command = "c3c build" },
	})
	return output
end

function c3.build(on_complete)
	local root = c3.root()
	if not root then
		vim.notify("C3Build: unable to find a project.json ancestor", vim.log.levels.ERROR)
		return
	end

	vim.notify("Building C3 project…", vim.log.levels.INFO)
	vim.system({ "c3c", "build" }, { cwd = root, text = true }, function(result)
		vim.schedule(function()
			local output = c3.publish_build_result(result)
			if result.code == 0 then
				vim.notify("C3 build succeeded", vim.log.levels.INFO)
			else
				vim.notify("C3 build failed; compiler errors are in quickfix", vim.log.levels.ERROR)
				vim.cmd("copen")
			end
			if on_complete then on_complete(result, output, root) end
		end)
	end)
end

function c3.ask_ai_to_fix_build()
	c3.build(function(result, output, root)
		if result.code == 0 then return end
		require("codecompanion").chat({
			params = { adapter = "omp" },
			user_prompt = ([[
Work in the C3 project rooted at %s. Diagnose and fix the following `c3c build` failure. Inspect the relevant files, make the smallest correct change, and rerun `c3c build` to verify it.

Compiler output:
%s
]]):format(root, output),
		})
	end)
end

vim.api.nvim_create_user_command("C3Build", function()
	c3.build()
end, {
	desc = "Build the current C3 project and populate quickfix",
})

-- DAP
local dap = require("dap")
local dapui = require("dapui")
dapui.setup()
-- The plugin's bundled Manifest is resolved for Julia 1.10 and fails on newer
-- Julia, so run its server script in a shared env instead:
--   julia -e 'using Pkg; Pkg.activate("nvim-dap-julia"; shared=true); Pkg.add(["DebugAdapter","JSON","CodeTracking"])'
local dap_julia = require("nvim-dap-julia")
dap_julia.setup({
	adapters = {
		julia = {
			executable = {
				args = { "--project=@nvim-dap-julia", dap_julia.get_debugger_script(), "${port}" },
			},
		},
	},
})

vim.keymap.set("n", "<space>b", dap.toggle_breakpoint)
vim.keymap.set("n", "<space>B", dap.run_to_cursor)
vim.keymap.set("n", "<F1>", dap.continue)
vim.keymap.set("n", "<F2>", dap.step_into)
vim.keymap.set("n", "<F3>", dap.step_over)
vim.keymap.set("n", "<F4>", dap.step_out)
vim.keymap.set("n", "<F12>", dap.restart)

dap.listeners.before.attach.dapui_config = function()
	dapui.open()
end
dap.listeners.before.launch.dapui_config = function()
	dapui.open()
end
dap.listeners.before.event_terminated.dapui_config = function()
	dapui.close()
end
dap.listeners.before.event_exited.dapui_config = function()
	dapui.close()
end

-- Parinfer (auto-loaded, no config needed)

-- Diffview (use defaults, only override what matters)
require("diffview").setup({
	use_icons = true,
	view = {
		default = { layout = "diff2_horizontal" },
		merge_tool = { layout = "diff3_horizontal", disable_diagnostics = true },
	},
})

-- -------------------------------------------------------------------------
-- Keymaps
-- -------------------------------------------------------------------------
local map = vim.keymap.set

-- General
-- Keep native <C-L> available for multicursor cleanup.
map("n", "<leader>ur", "<Cmd>nohlsearch<CR><C-L>", { silent = true, desc = "Clear search highlight and redraw" })
map("n", "<C-s>", ":w<CR>", { desc = "Save File" })
map("n", ",n", ":bnext<CR>", { noremap = true, silent = true })
map("n", ",p", ":bprevious<CR>", { noremap = true, silent = true })
map("t", "<esc>", "<C-\\><C-N>")
map("n", "+", ":res +5<CR>")
map("n", "-", ":res -5<CR>")
map("n", "<leader>+", "<C-W>+")
map("n", "<leader>-", "<C-W>-")
local function ai_chat(prompt)
	local mode = vim.fn.mode()
	local is_visual = mode == "v" or mode == "V" or mode == "\22"
	return require("codecompanion").chat({
		params = { adapter = "omp" },
		user_prompt = prompt,
		range = is_visual and 1 or 0,
	})
end

map("n", ",cc", function()
	require("codecompanion").toggle_chat({ params = { adapter = "omp" } })
end, { desc = "Open OMP chat" })
map("n", ",l", "i<C-K>l*", { noremap = true, silent = true })
map("n", ",L", "i<C-K>L*", { noremap = true, silent = true })

-- Plugin: CodeCompanion / OMP ACP.
-- These bindings open deliberate, context-aware actions and chat prompts.
map("n", "<leader>aa", function()
	require("codecompanion").toggle_chat({ params = { adapter = "omp" } })
end, { desc = "Open OMP chat" })
map({ "n", "x" }, "<leader>ac", function()
	vim.cmd("CodeCompanionActions")
end, { desc = "Open AI actions" })
map({ "n", "x" }, "<leader>ae", function()
	require("heefoo.documentation").explain()
end, { desc = "Explain using versioned documentation" })
map({ "n", "x" }, "<leader>ar", function()
	ai_chat("Refactor the selected code or current buffer context. Explain the proposed change and verify it when practical.")
end, { desc = "Refactor with OMP" })
map("n", "<leader>af", c3.ask_ai_to_fix_build, { desc = "Fix C3 build with OMP" })

-- C3 build diagnostics.
map("n", "<leader>cb", "<cmd>C3Build<CR>", { desc = "Build C3 project" })
map("n", "<leader>co", "<cmd>copen<CR>", { desc = "Open compiler errors" })
map("n", "]q", "<cmd>cnext<CR>", { desc = "Next compiler error" })
map("n", "[q", "<cmd>cprevious<CR>", { desc = "Previous compiler error" })

-- Plugin: Snacks picker (the configured picker backend for this setup).
map("n", "<leader>ff", function()
	Snacks.picker.files()
for levels = 1, 9 do
	map("n", "<leader>f+" .. levels, function()
		local directory = vim.fn.getcwd()
		for _ = 1, levels do
			directory = vim.fs.dirname(directory)
		end
		Snacks.picker.files({ cwd = directory })
	end, { desc = "Find files: " .. levels .. " directories above cwd" })
end
map("n", "<leader>f+0", function()
	local directory = vim.fn.getcwd()
	local root = vim.fs.root(directory, { ".git", "deps.edn", "project.clj", "Project.toml", "project.json", "package.json", "go.mod" })
	if not root then
		vim.notify("No project root found above " .. directory, vim.log.levels.INFO)
		return
	end
	Snacks.picker.files({ cwd = root })
end, { desc = "Find files: project root" })
end, { desc = "Find files" })
map("n", "<leader>fg", function()
	Snacks.picker.grep()
end, { desc = "Live grep" })
map("n", "<leader>fb", function()
	Snacks.picker.buffers()
end, { desc = "Buffers" })
map("n", "<leader>fh", function()
	Snacks.picker.help()
end, { desc = "Help tags" })
map("n", "<leader>fk", function()
	Snacks.picker.keymaps()
end, { desc = "Keymaps" })
map("n", "<leader>fo", function()
	Snacks.picker.recent()
end, { desc = "Old files" })
map("n", "<leader>fp", function()
	Snacks.picker.projects()
end, { desc = "Projects" })
map("n", "<leader><space>", function()
	Snacks.picker.smart()
end, { desc = "Smart find" })

-- Plugin: Zeal docs. Search all installed docsets, or the docsets associated with
-- the current buffer's filetype.
map("n", "<leader>dd", function()
	require("zeal").search()
end, { desc = "Search Zeal documentation" })
map("n", "<leader>dk", function()
	require("zeal").search_ft(vim.fn.expand("<cword>"))
end, { desc = "Search Zeal docs for word" })

-- Memex notes (local workflow; <leader> is defined at the top of this file).
require("memex").setup()
vim.api.nvim_create_user_command("Notes", function()
	require("memex").menu()
end, { desc = "Open the notes menu" })
vim.api.nvim_create_user_command("NotesSearch", function(opts)
	require("memex").semantic_search(opts.args ~= "" and opts.args or nil)
end, { nargs = "*", desc = "Find notes by meaning" })
vim.api.nvim_create_user_command("NotesRelated", function()
	require("memex").related_notes()
end, { desc = "Find passages related to the current thought" })
vim.api.nvim_create_user_command("NotesLinks", function()
	require("memex").linked_notes()
end, { desc = "Browse incoming and outgoing wiki-links" })
vim.api.nvim_create_user_command("NotesIndex", function()
	require("memex").index_notes()
end, { desc = "Refresh the local note index" })
vim.api.nvim_create_user_command("NotesStatus", function()
	require("memex").index_status()
end, { desc = "Show the local note index status" })
map("n", "<leader>nm", function()
	require("memex").menu()
end, { desc = "Memex notes menu" })
map("n", "<leader>nn", function()
	require("memex").log()
end, { desc = "Memex log" })
map("n", "<leader>nr", function()
	require("memex").ref()
end, { desc = "Memex ref" })
map("n", "<leader>ng", function()
	require("memex").grep_notes()
end, { desc = "Memex grep notes" })
map("n", "<leader>nb", function()
	require("memex").backlinks()
end, { desc = "Memex backlinks" })
map("n", "<leader>nf", function()
	require("memex").find_notes()
end, { desc = "Memex find note" })
map("n", "<leader>no", function()
	require("memex").follow_link()
end, { desc = "Memex open wiki-link" })
map("i", "<A-l>", function()
	require("memex").link()
end, { desc = "Memex insert link" })

-- Plugin: Live Share.
map("n", "<leader>lh", "<Cmd>LiveShareHostStart<CR>", { desc = "Live Share: host" })
map("n", "<leader>lj", ":LiveShareJoin ", { desc = "Live Share: join URL" })
map("n", "<leader>ls", "<Cmd>LiveShareStop<CR>", { desc = "Live Share: stop" })
map("n", "<leader>lp", "<Cmd>LiveSharePeers<CR>", { desc = "Live Share: peers" })

-- Plugin: Teamtype collaborative editing.
map("n", "<leader>ej", "<Cmd>TeamtypeJumpToCursor<CR>", { desc = "Teamtype: jump to cursor" })
map("n", "<leader>ef", "<Cmd>TeamtypeFollow<CR>", { desc = "Teamtype: follow peer" })

-- Plugin: Parinfer toggle.
map("n", ",P", function()
	if vim.fn.exists(":ParinferOn") == 2 then
		if vim.b._parinfer_on then
			vim.cmd("ParinferOff")
			vim.b._parinfer_on = false
		else
			vim.cmd("ParinferOn")
			vim.b._parinfer_on = true
		end
	else
		vim.notify("Parinfer command not found", vim.log.levels.WARN)
	end
end, { desc = "Parinfer Toggle" })

-- Plugin: Diffview.
map("n", "<leader>dv", "<cmd>DiffviewOpen<CR>", { desc = "Diffview Open" })
map("n", "<leader>dx", "<cmd>DiffviewClose<CR>", { desc = "Diffview Close" })

-- Plugin: Dadbod UI.
map("n", "<leader>db", "<Cmd>DBUIToggle<CR>", { desc = "DB UI Toggle" })

-- Plugin: Lazygit (provided through Snacks).
map("n", "<leader>gg", function()
	Snacks.lazygit()
end, { desc = "LazyGit" })

-- Sudo write
vim.api.nvim_create_user_command("Wsudo", function()
	vim.cmd("SudaWrite")
end, {})

-- -------------------------------------------------------------------------
-- Diagnostics
-- -------------------------------------------------------------------------
vim.diagnostic.config({
	virtual_text = true,
	signs = true,
	underline = true,
	update_in_insert = false,
	severity_sort = true,
})

-- =========================================================================
-- LSP via vim.lsp.config + vim.lsp.enable (Neovim 0.12+)
-- =========================================================================

-- Julia (JETLS.jl, installed as a Pkg app into ~/.julia/bin). Re-run the
-- install after each Julia upgrade, the app is pinned to the installing Julia:
--   julia -e 'using Pkg; Pkg.Apps.add(; url="https://github.com/aviatesk/JETLS.jl", rev="release")'
vim.lsp.config["jetls"] = {
	cmd = { vim.fn.expand("~/.julia/bin/jetls"), "serve" },
	filetypes = { "julia" },
	root_markers = { "Project.toml", ".git" },
}

-- Pyright
vim.lsp.config["pyright"] = {
	cmd = { "pyright-langserver", "--stdio" },
	filetypes = { "python" },
	root_markers = { "pyproject.toml", "setup.cfg", "setup.py", "requirements.txt", ".git" },
}

-- Rust-analyzer
vim.lsp.config["rust_analyzer"] = {
	cmd = { "rust-analyzer" },
	filetypes = { "rust" },
	root_markers = { "Cargo.toml", ".git" },
}

-- Clangd (single C/C++ server — removed duplicate ccls)
vim.lsp.config["clangd"] = {
	cmd = { "clangd" },
	filetypes = { "c", "cpp", "objc", "objcpp" },
	root_markers = { "compile_commands.json", "compile_flags.txt", ".git" },
}

-- Texlab (LaTeX)
vim.lsp.config["texlab"] = {
	cmd = { "texlab" },
	filetypes = { "tex", "plaintex", "latex" },
	root_markers = { ".git", ".latexmkrc" },
}

-- Tinymist (Typst)
vim.lsp.config["tinymist"] = {
	cmd = { "tinymist" },
	filetypes = { "typst" },
	root_markers = { "typst.toml", ".git" },
	settings = { exportPdf = "onSave" },
}

-- Clojure-lsp
vim.lsp.config["clojure_lsp"] = {
	cmd = { "clojure-lsp" },
	filetypes = { "clojure", "cljd", "edn", "clojurescript", "clojurec" },
	root_markers = { "project.clj", "deps.edn", ".git" },
}

-- Sqls
vim.lsp.config["sqls"] = {
	cmd = { "sqls" },
	filetypes = { "sql" },
	root_markers = { ".git" },
}

-- C3-lsp
-- Completion/navigation only. Disable its broken document formatter so
-- manual gq / lsp format cannot mangle buffers either.
vim.lsp.config["c3_lsp"] = {
	cmd = { "c3-lsp" },
	filetypes = { "c3" },
	root_markers = { "project.json", ".git" },
	on_attach = function(client, _)
		client.server_capabilities.documentFormattingProvider = false
		client.server_capabilities.documentRangeFormattingProvider = false
	end,
}

-- Enable all configured LSP servers
vim.lsp.enable({
	"jetls",
	"pyright",
	"rust_analyzer",
	"clangd",
	"texlab",
	"tinymist",
	"clojure_lsp",
	"sqls",
	"c3_lsp",
})
require("heefoo.language_servers").setup()
require("heefoo.documentation").setup()

-- Typos-lsp (optional, attaches to all filetypes)
if vim.fn.exepath("typos-lsp") ~= "" then
	vim.lsp.config["typos_lsp"] = {
		cmd = { "typos-lsp" },
		filetypes = { "*" },
	}
	vim.lsp.enable("typos_lsp")
end

-- -------------------------------------------------------------------------
-- LspInfoNative command
-- -------------------------------------------------------------------------
vim.api.nvim_create_user_command("LspInfoNative", function()
	local buf = vim.api.nvim_get_current_buf()
	local clients = vim.lsp.get_clients({ buffer = buf })
	if #clients == 0 then
		vim.notify("No LSP clients attached to this buffer", vim.log.levels.INFO)
		return
	end
	local lines = {}
	table.insert(lines, ("Buffer %d: %s"):format(buf, vim.api.nvim_buf_get_name(buf)))
	table.insert(lines, ("Attached clients: %d"):format(#clients))
	for _, c in ipairs(clients) do
		table.insert(lines, ("─ %s (id=%d)"):format(c.name or "?", c.id or -1))
		if c.config and c.config.cmd then
			table.insert(lines, ("    cmd: %s"):format(table.concat(c.config.cmd, " ")))
		end
		local sc = c.server_capabilities or {}
		table.insert(
			lines,
			("    capabilities: hover=%s, completion=%s, definition=%s, formatting=%s"):format(
				sc.hoverProvider and "yes" or "no",
				sc.completionProvider and "yes" or "no",
				sc.definitionProvider and "yes" or "no",
				(sc.documentFormattingProvider or sc.documentRangeFormattingProvider) and "yes" or "no"
			)
		)
	end
	local bufnr = vim.lsp.util.open_floating_preview(lines, "markdown", { border = "rounded", max_width = 120 })
	vim.bo[bufnr].modifiable = false
end, { desc = "Show basic info about attached LSP clients" })

-- -------------------------------------------------------------------------
-- Autocmds
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FocusGained", { pattern = "*", command = "checktime" })
vim.api.nvim_create_autocmd("FileType", { pattern = "clojure", command = "setlocal conceallevel=0" })
vim.api.nvim_create_autocmd(
	{ "BufNewFile", "BufRead" },
	{ pattern = "*.fs,*.fsx,*.fsi", command = "setlocal filetype=fsharp" }
)
vim.api.nvim_create_autocmd({ "BufNewFile", "BufRead" }, { pattern = "*.joke", command = "setlocal filetype=clojure" })
vim.api.nvim_create_autocmd({ "BufNewFile", "BufRead" }, { pattern = "*.jank", command = "setlocal ft=clojure" })

vim.api.nvim_create_autocmd("FileType", {
	pattern = "markdown",
	desc = "Markdown browser preview keymaps",
	callback = function(args)
		vim.keymap.set("n", "<leader>mp", "<Cmd>MarkdownPreviewToggle<CR>", {
			buffer = args.buf,
			silent = true,
			desc = "Markdown preview toggle",
		})
		vim.keymap.set("n", "<leader>mo", "<Cmd>MarkdownPreview<CR>", {
			buffer = args.buf,
			silent = true,
			desc = "Markdown preview open",
		})
		vim.keymap.set("n", "<leader>mq", "<Cmd>MarkdownPreviewStop<CR>", {
			buffer = args.buf,
			silent = true,
			desc = "Markdown preview stop",
		})
	end,
})

-- Toggle git blame off during insert
vim.api.nvim_create_autocmd("InsertEnter", {
	callback = function()
		pcall(function()
			require("gitsigns").toggle_current_line_blame(false)
		end)
	end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
	callback = function()
		pcall(function()
			require("gitsigns").toggle_current_line_blame(true)
		end)
	end,
})

-- Conjure: disable defaults in Julia buffers
do
	local conjure_ft_list = vim.g["conjure#filetypes"] or {}

	vim.api.nvim_create_autocmd("FileType", {
		pattern = "julia",
		desc = "Disable Conjure defaults in Julia buffers",
		callback = function(args)
			pcall(vim.api.nvim_buf_set_var, args.buf, "conjure#mapping#enable_defaults", false)
		end,
	})

	vim.api.nvim_create_autocmd("FileType", {
		pattern = conjure_ft_list,
		desc = "Ensure Conjure defaults are active in non-Julia buffers",
		callback = function(args)
			if vim.bo[args.buf].filetype ~= "julia" then
				pcall(vim.api.nvim_buf_del_var, args.buf, "conjure#mapping#enable_defaults")
			end
		end,
	})
end

-- -------------------------------------------------------------------------
-- Theme: Heefoo warm dark (on jellybeans base)
-- -------------------------------------------------------------------------
local function apply_heefoo_palette()
	pcall(vim.cmd.colorscheme, "jellybeans")
	local function HL(g, o)
		vim.api.nvim_set_hl(0, g, o)
	end
	HL("Normal", { fg = "#E5D8C5", bg = "#1E1A17" })
	HL("NormalFloat", { fg = "#E5D8C5", bg = "#231D19" })
	HL("FloatBorder", { fg = "#5A4C40", bg = "#231D19" })
	HL("SignColumn", { bg = "#1E1A17" })
	HL("LineNr", { fg = "#6E5B4D", bg = "#1E1A17" })
	HL("CursorLineNr", { fg = "#F0D2A0", bold = true })
	HL("CursorLine", { bg = "#2B1B17" })
	HL("Cursor", { fg = "#FFFFFF", bg = "SteelBlue" })
	HL("iCursor", { fg = "#FFFFFF", bg = "#DECAB0" })
	HL("Visual", { bg = "#52476b" })
	HL("Search", { fg = "#1E1A17", bg = "#EBCB8B", bold = true })
	HL("IncSearch", { fg = "#1E1A17", bg = "#EAC07C", bold = true })
	HL("MatchParen", { fg = "#F0D2A0", bg = "#3A2C24", bold = true })
	HL("WinSeparator", { fg = "#3A2C24" })
	HL("VertSplit", { fg = "#3A2C24" })
	HL("StatusLine", { fg = "#E5D8C5", bg = "#2A241F" })
	HL("StatusLineNC", { fg = "#8D7A6A", bg = "#231D19" })
	HL("Pmenu", { fg = "#E5D8C5", bg = "#2A241F" })
	HL("PmenuSel", { fg = "#1E1A17", bg = "#F0D2A0", bold = true })
	HL("PmenuSbar", { bg = "#2A241F" })
	HL("PmenuThumb", { bg = "#5A4C40" })
	HL("DiffAdd", { fg = "NONE", bg = "#3b3c36" })
	HL("DiffChange", { fg = "#B5A586", bg = "#2F4F4F" })
	HL("DiffDelete", { fg = "#FFD7D7", bg = "#5C1117" })
	HL("DiffText", { fg = "#FFF1F1", bg = "#7A2A32", bold = true })
	HL("GitSignsCurrentLineBlame", { fg = "#C9B8A8", bg = "#302821", italic = true })
	HL("Comment", { fg = "#905724", italic = true })
	-- Keep Minuet's inline preview visibly secondary to real code.
	HL("MinuetVirtualText", { fg = "#6E5B4D", italic = true })
	HL("Identifier", { fg = "#EAD7B5" })
	HL("Function", { fg = "#F0D2A0", bold = true })
	HL("Statement", { fg = "#D9A066" })
	HL("Keyword", { fg = "#C98950", italic = true })
	HL("Operator", { fg = "#E8C99A" })
	HL("Type", { fg = "#C3B38C" })
	HL("Constant", { fg = "#E6A46D" })
	HL("String", { fg = "#C1D38A" })
	HL("Number", { fg = "#D7AE7E" })
	HL("Boolean", { fg = "#E6A46D", bold = true })
	HL("Field", { fg = "#EAD7B5" })
	HL("PreProc", { fg = "#BFA07A" })
	HL("Special", { fg = "#B3C7DF" })
	HL("DiagnosticError", { fg = "#E27D7D" })
	HL("DiagnosticWarn", { fg = "#EBCB8B" })
	HL("DiagnosticInfo", { fg = "#95B5E6" })
	HL("DiagnosticHint", { fg = "#9AD1B9" })
	HL("DiagnosticUnderlineError", { undercurl = true, sp = "#E27D7D" })
	HL("DiagnosticUnderlineWarn", { undercurl = true, sp = "#EBCB8B" })
	HL("DiagnosticUnderlineInfo", { undercurl = true, sp = "#95B5E6" })
	HL("DiagnosticUnderlineHint", { undercurl = true, sp = "#9AD1B9" })
	HL("@constructor", { link = "Type" })
	HL("@variable", { link = "Identifier" })
	HL("@field", { link = "Field" })
	HL("@property", { link = "Field" })
	HL("@function", { link = "Function" })
	HL("@method", { link = "Function" })
	HL("@keyword", { link = "Keyword" })
	HL("@string", { link = "String" })
	HL("@number", { link = "Number" })
	HL("@boolean", { link = "Boolean" })
end
apply_heefoo_palette()
vim.api.nvim_create_user_command("HeefooTheme", apply_heefoo_palette, { desc = "Reapply Heefoo palette overrides" })

-- -------------------------------------------------------------------------
-- Julia: Keybindings
-- -------------------------------------------------------------------------
-- julia-vim's Tab/auto modes replace blink's Lua maps, and restoring those
-- callbacks fails because maparg() has no "rhs". Its supported language keymap
-- converts \alpha to α as you type without taking over Tab or Enter.
vim.g.latex_to_unicode_auto = 0
vim.g.latex_to_unicode_tab = "off"
vim.g.latex_to_unicode_keymap = 1
vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function()
		-- Keep manual LaTeX completion available with julia-vim's Tab map off.
		vim.bo.completefunc = "LaTeXtoUnicode#completefunc"
		vim.keymap.set("i", "<C-Tab>", "<C-x><C-u>", { buffer = true })
	end,
})

-- Remove julia-repl-vim's global <leader>e mappings. Julia keeps its own
-- buffer-local eval keys below; other filetypes should not inherit the prefix.
local function clear_julia_global_eval_maps()
	pcall(vim.keymap.del, "n", "<leader>e")
	pcall(vim.keymap.del, "x", "<leader>e")
end

clear_julia_global_eval_maps()
vim.schedule(clear_julia_global_eval_maps)
vim.api.nvim_create_autocmd("VimEnter", {
	callback = clear_julia_global_eval_maps,
})
vim.api.nvim_create_autocmd("BufEnter", {
	callback = clear_julia_global_eval_maps,
})

-- REPL keymaps via julia-repl-vim
vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function(args)
		local buf = args.buf
		local repl = require("heefoo.julia_repl")

		vim.keymap.set("n", "<leader>jc", "<Cmd>JuliaREPLConnectHere<CR>", { buffer = buf, silent = true, desc = "Julia REPL: connect" })
		vim.keymap.set("n", "<leader>jt", "<Cmd>JuliaReplTerm float<CR>", { buffer = buf, silent = true, desc = "Julia REPL: open float" })
		vim.keymap.set("n", "<leader>js", "<Cmd>JuliaReplTerm split<CR>", { buffer = buf, silent = true, desc = "Julia REPL: open split" })
		vim.keymap.set("n", "<leader>jr", "<Cmd>JuliaReplTerm float<CR>", { buffer = buf, silent = true, desc = "Julia REPL: open" })
		vim.keymap.set("n", "<leader>jf", function()
			repl.ensure_visible({ enter = true, layout = "float" })
		end, { buffer = buf, silent = true, noremap = true, desc = "Julia REPL: focus" })
		vim.keymap.set("n", "<leader>jh", "<Cmd>JuliaReplTerm hide<CR>", { buffer = buf, silent = true, desc = "Julia REPL: hide" })
		vim.keymap.set("n", "<leader>ja", "<Cmd>JuliaReplAutoShow<CR>", { buffer = buf, silent = true, desc = "Julia REPL: toggle auto-show" })
		vim.keymap.set("n", "<leader>jl", function()
			repl.show_log({ layout = "horizontal" })
		end, { buffer = buf, silent = true, desc = "Julia log: horizontal split" })
		vim.keymap.set("n", "<leader>jv", function()
			repl.show_log({ layout = "vertical" })
		end, { buffer = buf, silent = true, desc = "Julia log: vertical split" })
		vim.keymap.set("n", "<leader>jL", function()
			repl.show_log({ layout = "tab" })
		end, { buffer = buf, silent = true, desc = "Julia log: new tab" })
		vim.keymap.set("n", "<leader>jH", repl.focus_hud, { buffer = buf, silent = true, desc = "Julia HUD: focus full result" })

		-- Eval: send code via VimREPL socket (all under <leader>e)
		local function emap(mode, lhs, fn, desc)
			vim.keymap.set(mode, "<leader>e" .. lhs, fn, { buffer = buf, silent = true, noremap = true, desc = desc })
		end
		emap("n", "e", repl.send_current_form, "Julia eval: expression under cursor")
		emap("x", "e", repl.send_selection, "Julia eval: selection")
		emap("n", "s", repl.send_current_statement, "Julia eval: whole statement")
		emap("n", "l", repl.send_current_line, "Julia eval: line")
		emap("n", "b", repl.send_buffer, "Julia eval: buffer")
		emap("n", "r", repl.send_root_form, "Julia eval: root form")
		emap("n", "p", repl.reshow_result, "Julia eval: re-show last result HUD")

		-- Eval treesitter textobjects
		local function eobj(lhs, query, desc)
			emap("n", lhs, function()
				repl.send_textobject(query)
			end, desc)
		end
		eobj("f", "@function.outer", "Julia eval: function")
		eobj("i", "@function.inner", "Julia eval: function inner")
		eobj("c", "@class.outer", "Julia eval: class/struct")
		eobj("o", "@loop.outer", "Julia eval: loop")
		eobj("a", "@parameter.inner", "Julia eval: argument")
		eobj("k", "@block.outer", "Julia eval: block")
	end,
})
