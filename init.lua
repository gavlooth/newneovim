-- =========================================================================
-- init.lua — Full rewrite of your config with modern LSP & your additions
-- Neovim 0.11+  (no deprecated lspconfig "framework")
-- =========================================================================

-- -------------------------------------------------------------------------
-- Bootstrap lazy.nvim (single, clean)
-- -------------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local out = vim.fn.system({
		"git",
		"clone",
		"--filter=blob:none",
		"--branch=stable",
		"https://github.com/folke/lazy.nvim.git",
		lazypath,
	})
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo(
			{ { "Failed to clone lazy.nvim:\n", "ErrorMsg" }, { out, "WarningMsg" }, { "\nPress any key to exit..." } },
			true,
			{}
		)
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- -------------------------------------------------------------------------
-- Global settings (ported from your config)
-- -------------------------------------------------------------------------
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.python3_host_prog = "/usr/bin/python3"
vim.g.colorizer_maxlines = 1000
vim.g.conjure_log_disable_io = true
vim.g.conjure_log_blacklist = { "up", "ret", "ret-multiline", "load-file", "eval", "doc" }
vim.g.clojure_fuzzy_indent = 0
vim.g.clojure_align_multiline_strings = 1
vim.g.mkdp_page_title = "${name}"
vim.g.mkdp_auto_start = 0
vim.g.mkdp_open_to_the_world = 1
vim.g.markdown_composer_external_renderer =
	"pandoc -f markdown+fenced_divs --embed-resources --lua-filter /home/heefoo/.local/share/pandoc/filters/diagram/diagram.lua -t html"
vim.g.conjure_log_direction = "horizontal"
vim.g.conjure_log_trim_to = 500
vim.g.conjure_log_trim_at = 100
vim.g.vlime_window_settings = {
	["sldb"] = { pos = "botright", size = 15, vertical = true },
	["server"] = { size = 10 },
	["repl"] = {
		["_"] = function()
			return { pos = "belowright", size = vim.fn.winheight(".") / 5 }
		end,
	},
}
vim.g.zprint_options_map = "{:style :indent-only}"
vim.g.zprint_make_autocmd = true
vim.g.LanguageClient_serverCommands = { ["rust"] = { "rust-analyzer" } } -- harmless legacy var
vim.g.dbs = {
	{ name = "fleetdb", url = "postgresql://fleet:secretpass@0.0.0.0:45432/fleetdb" },
	{ name = "fleetdb2", url = "postgresql://fleet:secretpass@0.0.0.0:54321/fleetdb2" },
	{ name = "biotz_webapp_dev", url = "postgresql://app:sa@127.0.0.1:5432/biotz-platform" },
	{ name = "smart_genie_local", url = "postgresql://genie:genie1234@127.0.0.1:5432/genie" },
	{ name = "smart_genie_local2", url = "postgresql://genie:genie1234@127.0.0.1:5433/genie" },
	{
		name = "smart_genie_remote",
		url = "postgresql://postgres:2bf5ecc0-d6ae-422c-a1ed-8ce6fea32cf9@127.0.0.1:15432/smart-genie",
	},
	{ name = "biotz_webapp_dev_admin", url = "postgresql://postgres:sa@127.0.0.1:5432/biotz-platform" },
}
vim.g["conjure#filetypes"] = { "clojure", "fennel", "janet", "hy", "racket", "scheme", "lua", "julia" }
vim.g.clj_fmt_autosave = 0
vim.g.ghci_command = "cabal new-repl"
vim.g.ghci_command_line_options = "-fobject-code"
vim.g.multiple_cursors_auto_add_next_match = 1
vim.g.conjure_client_cl_port = 7002
vim.g.zk_picker_telescope_show_notes_options = {
	sort = { "modified" },
	show_title = true,
	match = { ".*" },
}

-- Emmet defaults
vim.g.user_emmet_mode = "a"
vim.g.user_emmet_leader_key = "<C-Z>"

-- -------------------------------------------------------------------------
-- Core options (ported)
-- -------------------------------------------------------------------------
vim.o.undofile = true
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
vim.o.completeopt = "menuone,noselect"
vim.o.clipboard = "unnamedplus"
vim.o.wildignorecase = true
vim.o.textwidth = 0
vim.o.signcolumn = "yes"
vim.o.scrolloff = 8
vim.o.sidescrolloff = 15
vim.o.sidescroll = 5
vim.o.compatible = false
vim.o.mouse = "a"
vim.o.mousefocus = true
vim.o.mousemodel = "extend"
vim.wo.number = true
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
vim.wo.relativenumber = false
vim.o.virtualedit = "all"
vim.o.undodir = "/home/heefoo/.vim-undo"
vim.o.conceallevel = 0
vim.o.wrap = false

-- -------------------------------------------------------------------------
-- Plugins (deduped and cleaned)
-- -------------------------------------------------------------------------
require("lazy").setup({
	-- UI / Appearance
	{
		"nvim-lualine/lualine.nvim",
		dependencies = { "nvim-tree/nvim-web-devicons" },
		config = function()
			require("lualine").setup()
		end,
	},
	{ "joshdick/onedark.vim" },
	{ "jnurmine/Zenburn" },
	{ "nanotech/jellybeans.vim" },
	{ "tpope/vim-dispatch" },
	{ "sindrets/diffview.nvim", dependencies = { "nvim-lua/plenary.nvim" } },
	{
		"rcarriga/nvim-notify",
		config = function()
			vim.notify = require("notify")
		end,
	},
	{
		"folke/noice.nvim",
		event = "VeryLazy",
		dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
		opts = {
			lsp = {
				override = {
					["vim.lsp.util.convert_input_to_markdown_lines"] = true,
					["vim.lsp.util.stylize_markdown"] = true,
					["cmp.entry.get_documentation"] = true,
				},
			},
			presets = {
				bottom_search = true,
				command_palette = true,
				long_message_to_split = true,
				inc_rename = false,
				lsp_doc_border = false,
			},
		},
	},

	-- Telescope + FZF + Projects
	{
		"nvim-telescope/telescope.nvim",
		branch = "0.1.x",
		dependencies = {
			"nvim-lua/plenary.nvim",
			{
				"nvim-telescope/telescope-fzf-native.nvim",
				build = "cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release",
			},
			{ "ahmedkhalf/project.nvim" },
		},
		config = function()
			require("telescope").setup({
				extensions = {
					fzf = { override_generic_sorter = true, override_file_sorter = true, case_mode = "smart_case" },
				},
			})
			require("telescope").load_extension("fzf")
			require("project_nvim").setup({ manual_mode = true, silent_chdir = false })
		end,
	},
	{ "/lambdalisue/vim-suda" },

	-- Treesitter (+ markview, rainbow-delimiters)
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		dependencies = { "nvim-treesitter/nvim-treesitter-textobjects", "OXY2DEV/markview.nvim" },
		opts = {
			ensure_installed = {
				"clojure",
				"lua",
				"rust",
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
			},
			sync_install = false,
			ignore_install = {},
			highlight = { enable = true, disable = {}, additional_vim_regex_highlighting = false },
			indent = { enable = true },
			textobjects = {
				select = {
					enable = true,
					lookahead = true,
					keymaps = {
						["af"] = "@function.outer",
						["if"] = "@function.inner",
						["ac"] = "@class.outer",
						["ic"] = "@class.inner",
					},
				},
			},
		},
		config = function(_, opts)
			require("nvim-treesitter.configs").setup(opts)
		end,
	},
	{ "nvim-treesitter/nvim-treesitter-textobjects" },
	{
		"hiphish/rainbow-delimiters.nvim",
		config = function()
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
		end,
	},

	-- Git signs
	{
		"lewis6991/gitsigns.nvim",
		config = function()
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
				numhl = false,
				linehl = false,
				word_diff = false,
				watch_gitdir = { follow_files = true },
				auto_attach = true,
				attach_to_untracked = false,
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
					local gs = package.loaded.gitsigns
					local function map(mode, l, r, opts)
						opts = opts or {}
						opts.buffer = bufnr
						vim.keymap.set(mode, l, r, opts)
					end
					map("n", "<leader>hs", gs.stage_hunk)
					map("n", "<leader>hr", gs.reset_hunk)
					map("v", "<leader>hs", function()
						gs.stage_hunk({ vim.fn.line("."), vim.fn.line("v") })
					end)
					map("v", "<leader>hr", function()
						gs.reset_hunk({ vim.fn.line("."), vim.fn.line("v") })
					end)
					map("n", "<leader>hS", gs.stage_buffer)
					map("n", "<leader>hu", gs.undo_stage_hunk)
					map("n", "<leader>hR", gs.reset_buffer)
					map("n", "<leader>hp", gs.preview_hunk)
					map("n", "<leader>hb", function()
						gs.blame_line({ full = true })
					end)
					map("n", "<leader>tb", gs.toggle_current_line_blame)
					map("n", "<leader>hd", gs.diffthis)
					map("n", "<leader>hD", function()
						gs.diffthis("~")
					end)
					map("n", "]c", function()
						gs.nav_hunk("next")
					end)
					map("n", "[c", function()
						gs.nav_hunk("prev")
					end)
					map({ "o", "x" }, "ih", ":<C-U>Gitsigns select_hunk<CR>")
				end,
			})
		end,
	},

	-- Completion (nvim-cmp)
	{
		"hrsh7th/nvim-cmp",
		enabled = false,
		dependencies = {
			"hrsh7th/cmp-nvim-lsp",
			"L3MON4D3/LuaSnip",
			"saadparwaiz1/cmp_luasnip",
			"rafamadriz/friendly-snippets",
			"kristijanhusak/vim-dadbod-completion",
		},
		config = function()
			local cmp = require("cmp")
			local ls = require("luasnip")
			require("luasnip.loaders.from_vscode").lazy_load()
			cmp.setup({
				snippet = {
					expand = function(args)
						ls.lsp_expand(args.body)
					end,
				},
				mapping = cmp.mapping.preset.insert({
					["<C-Space>"] = cmp.mapping.complete(),
					["<CR>"] = cmp.mapping.confirm({ select = true }),
					["<Tab>"] = cmp.mapping(function(fb)
						if cmp.visible() then
							cmp.select_next_item()
						elseif ls.expand_or_jumpable() then
							ls.expand_or_jump()
						else
							fb()
						end
					end, { "i", "s" }),
					["<S-Tab>"] = cmp.mapping(function(fb)
						if cmp.visible() then
							cmp.select_prev_item()
						elseif ls.jumpable(-1) then
							ls.jump(-1)
						else
							fb()
						end
					end, { "i", "s" }),
				}),
				sources = { { name = "nvim_lsp" }, { name = "luasnip" }, { name = "buffer" }, { name = "path" } },
			})
			vim.api.nvim_create_autocmd("FileType", {
				pattern = { "sql", "mysql", "plsql" },
				callback = function()
					cmp.setup.buffer({ sources = { { name = "vim-dadbod-completion" }, { name = "buffer" } } })
				end,
			})
		end,
	},

	-- ✅ COQ core + sources
	{
		"ms-jpq/coq_nvim",
		branch = "coq",
		build = "python3 -m coq deps",
		init = function()
			vim.g.coq_settings = {
				auto_start = "shut-up", -- start automatically (quiet)
				keymap = { recommended = true }, -- <CR>/<Tab> etc. sane defaults
				clients = {
					tree_sitter = { enabled = false }, -- avoid double highlights
				},
				display = {
					icons = { mode = "short" },
					pum = { fast_close = true },
				},
			}
		end,
	},

	{ "ms-jpq/coq.artifacts", branch = "artifacts" }, -- snippets & extras
	{ "ms-jpq/coq.thirdparty", branch = "3p" }, -- external sources

	-- Formatting

	{
		"stevearc/conform.nvim",
		opts = {
			-- Longer timeout just for Julia; keep others snappy
			format_on_save = function(bufnr)
				if vim.bo[bufnr].filetype == "julia" then
					return { timeout_ms = 8000, lsp_fallback = true }
				end
				return { timeout_ms = 1500, lsp_fallback = true }
			end,

			formatters_by_ft = {
				julia = { "julia_fmt_fast" },
				lua = { "stylua" },
			},

			formatters = {
				-- Fast Julia formatter: uses your global env and low-compile flags
				julia_fmt_fast = {
					command = "julia",
					args = {
						"--startup-file=no",
						"--history-file=no",
						"--project=@v1.12", -- where JuliaFormatter is installed
						"-O0",
						"--compile=min",
						"-e",
						[[import JuliaFormatter as JF; print(JF.format_text(read(stdin, String)))]],
					},
					stdin = true,
				},
			},
		},
		config = function(_, opts)
			require("conform").setup(opts)
		end,
	},

	{ "andreypopp/julia-repl-vim" },
	{ "JuliaEditorSupport/julia-vim" },
	{ "Olical/conjure" },
	{ "vlime/vlime", rtp = "vim/" },
	{ "mattn/emmet-vim" },

	-- Markdown & docs
	{ "euclio/vim-markdown-composer", build = "BuildComposer" },
	{ "vim-pandoc/vim-pandoc" },
	{ "vim-pandoc/vim-pandoc-syntax" },
	{
		"toppair/peek.nvim",
		build = "deno task --quiet build:fast",
		config = function()
			require("peek").setup({
				auto_load = true,
				close_on_bdelete = true,
				syntax = true,
				theme = "dark",
				update_on_change = true,
				app = "browser",
				filetype = { "markdown" },
				throttle_at = 200000,
				throttle_time = "auto",
			})
			vim.keymap.set("n", "<leader>mp", "<Cmd>PeekOpen<CR>", { desc = "Markdown Preview" })
			vim.keymap.set("n", "<leader>mP", "<Cmd>PeekClose<CR>", { desc = "Markdown Preview Close" })
		end,
	},
	{ "chomosuke/typst-preview.nvim", version = "1.*", opts = {} },

	-- DB
	{ "tpope/vim-dadbod" },
	{ "kristijanhusak/vim-dadbod-ui" },

	-- Dev tools
	{ "mfussenegger/nvim-dap" },
	{
		"mfussenegger/nvim-lint",
		config = function()
			require("lint").linters_by_ft = { clojure = { "clj-kondo" } }
		end,
	},
	{ "brenton-leighton/multiple-cursors.nvim", version = "*", opts = {} },
	{ "tomtom/tcomment_vim" },
	{ "simnalamburt/vim-mundo" },
	{ "radenling/vim-dispatch-neovim" },
	{ "roxma/vim-tmux-clipboard" },
	{ "euclio/vim-markdown-composer", build = "BuildComposer" }, -- (kept once above; harmless if duplicated by lazy)
	{ "OXY2DEV/markview.nvim", lazy = false },

	-- Notes / ZK
	{
		"zk-org/zk-nvim",
		config = function()
			require("zk").setup({ picker = "telescope" })
		end,
	},

	-- Lazygit
	{ "kdheepak/lazygit.nvim" },

	-- CodeCompanion (new adapters.http.*)

	{
		"olimorris/codecompanion.nvim",
		dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
		opts = {
			-- define adapters
			adapters = {
				http = {
					openai = function()
						-- OPENAI_API_KEY is auto-read from env; overriding is optional
						return require("codecompanion.adapters").extend("openai", {
							env = { api_key = os.getenv("OPENAI_API_KEY") }, -- or "cmd:op read ..." etc.
							-- optional: default model
							schema = { model = { default = "gpt-5" } },
						})
					end,
				},
			},

			-- pick adapters per strategy (NOTE: no 'http.' here)
			strategies = {
				chat = { adapter = "openai", model = "gpt-5" },
				inline = { adapter = "openai", model = "gpt-5" },
				agent = { adapter = "openai", model = "gpt-5" },
			},

			-- optional general opts
			opts = {
				log_level = "ERROR", -- "TRACE" for debugging
			},
		},
	},

	-- Chat plugins you had
	{
		"robitx/gp.nvim",
		config = function()
			require("gp").setup({})
		end,
	},
	{
		"jackMort/ChatGPT.nvim",
		event = "VeryLazy",
		config = function()
			require("chatgpt").setup({
				openai_params = {
					model = "gpt-5",
					frequency_penalty = 0,
					presence_penalty = 0,
					max_completion_tokens = 4095,
					temperature = 1,
				},
			})
		end,
		dependencies = {
			"MunifTanjim/nui.nvim",
			"nvim-lua/plenary.nvim",
			"folke/trouble.nvim",
			"nvim-telescope/telescope.nvim",
		},
	},

	-- Ethersync
	{
		"ethersync/ethersync",
		config = function(plugin)
			vim.opt.rtp:append(plugin.dir .. "/vim-plugin")
			require("lazy.core.loader").packadd(plugin.dir .. "/vim-plugin")
		end,
	},
	{ "gpanders/nvim-parinfer" },
	{
		"mfussenegger/nvim-dap",
		dependencies = {
			"rcarriga/nvim-dap-ui",
			"theHamsta/nvim-dap-virtual-text",
			"nvim-neotest/nvim-nio",
			"kdheepak/nvim-dap-julia",
		},
		config = function()
			local dap = require("dap")
			local ui = require("dapui")

			require("dapui").setup()
			require("nvim-dap-julia").setup() -- wires up the Julia adapter + defaults

			-- handy keymaps
			vim.keymap.set("n", "<space>b", dap.toggle_breakpoint)
			vim.keymap.set("n", "<space>B", dap.run_to_cursor)
			vim.keymap.set("n", "<F1>", dap.continue)
			vim.keymap.set("n", "<F2>", dap.step_into)
			vim.keymap.set("n", "<F3>", dap.step_over)
			vim.keymap.set("n", "<F4>", dap.step_out)
			vim.keymap.set("n", "<F12>", dap.restart)

			-- auto open/close UI
			dap.listeners.before.attach.dapui_config = function()
				ui.open()
			end
			dap.listeners.before.launch.dapui_config = function()
				ui.open()
			end
			dap.listeners.before.event_terminated.dapui_config = function()
				ui.close()
			end
			dap.listeners.before.event_exited.dapui_config = function()
				ui.close()
			end
		end,
	},
})

-- -------------------------------------------------------------------------
-- Keymaps (ported & tidied)
-- -------------------------------------------------------------------------
local map = vim.keymap.set
map("n", "<C-L>", ":nohlsearch<CR><C-L>", { silent = true })
map("n", "<C-s>", ":w<CR>", { desc = "Save File" })
map("n", ",n", ":bnext<CR>", { noremap = true, silent = true })
map("n", ",p", ":bprevious<CR>", { noremap = true, silent = true })
map("t", "<esc>", "<C-\\><C-N>", {})
map("n", "+", ":res +5<CR>")
map("n", "-", ":res -5<CR>")
map("n", "<leader>+", "<C-W>+")
map("n", "<leader>-", "<C-W>-")
map("n", ",cc", "<cmd>CodeCompanionChat<CR>")
map("n", ",l", "i<C-K>l*", { noremap = true, silent = true })
map("n", ",L", "i<C-K>L*", { noremap = true, silent = true })

-- Telescope
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>")
map("n", "<leader>fg", "<cmd>Telescope live_grep<cr>")
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>")
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>")
map("n", "<leader>fo", "<cmd>Telescope oldfiles<cr>")
map("n", "<leader>fp", "<cmd>Telescope project<CR>", { desc = "Find project" })

-- Parinfer toggle (robust)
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

-- Markdown Preview (Peek)
map("n", "<leader>mp", "<Cmd>PeekOpen<CR>", { noremap = true, silent = false })

-- Multiple Cursors (fixed typos)
map({ "n", "x" }, "<C-j>", "<Cmd>MultipleCursorsAddDown<CR>")
map({ "n", "x" }, "<C-k>", "<Cmd>MultipleCursorsAddUp<CR>")
map({ "n", "x" }, "<C-l>", "<Cmd>MultipleCursorsLock<CR>")
map({ "n", "i", "x" }, "<C-Up>", "<Cmd>MultipleCursorsAddUp<CR>")
map({ "n", "i", "x" }, "<C-Down>", "<Cmd>MultipleCursorsAddDown<CR>")
map({ "n", "x" }, "<Leader>a", "<Cmd>MultipleCursorsAddMatches<CR>")
map({ "n", "x" }, "<Leader>A", "<Cmd>MultipleCursorsAddMatchesV<CR>")

-- Diffview
map("n", "<leader>dv", "<cmd>DiffviewOpen<CR>", { desc = "Diffview Open" })
map("n", "<leader>dx", "<cmd>DiffviewClose<CR>", { desc = "Diffview Close" })

-- Dadbod UI
map("n", "<leader>db", "<Cmd>DBUIToggle<CR>", { desc = "DB UI Toggle" })

-- Lazygit
map("n", "<leader>gg", "<cmd>LazyGit<CR>", { desc = "LazyGit" })

-- -------------------------------------------------------------------------
-- Diagnostics look & feel
-- -------------------------------------------------------------------------
vim.diagnostic.config({
	virtual_text = true,
	signs = true,
	underline = true,
	update_in_insert = false,
	severity_sort = true,
})

-- =========================================================================
-- Native LSP — direct vim.lsp.start (robust, no vim.lsp.config)
-- =========================================================================

-- Capabilities (cmp-aware)
local function with_cmp_caps()
	local caps = vim.lsp.protocol.make_client_capabilities()
	-- local ok, cmp = pcall(require, "cmp_nvim_lsp")
	if ok then
		caps = cmp.default_capabilities(caps)
	end
	return caps
end

-- Simple root finder
local function root_with(markers, fname)
	local f = vim.fs.find(markers, { upward = true, path = fname })[1]
	return f and vim.fs.dirname(f) or vim.fs.dirname(fname)
end

-- Start a client once per buffer
local function start_lsp_once(name, make_cfg, bufnr)
	for _, c in ipairs(vim.lsp.get_clients({ buffer = bufnr })) do
		if c.name == name then
			return
		end
	end
	local cfg = make_cfg(bufnr)
	if type(cfg) ~= "table" or not cfg.cmd or not cfg.name then
		return
	end
	vim.lsp.start(cfg, { bufnr = bufnr })
end

-- -------------------------------------------------------------------------
-- Julia (LanguageServer.jl) — single source of truth
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function(args)
		local bufnr = args.buf
		local julia_bin = vim.fn.exepath("julia")
		if julia_bin == "" then
			vim.notify("[julials] julia not found on PATH — skipping", vim.log.levels.WARN)
			return
		end

		-- Avoid duplicate clients on this buffer
		for _, c in ipairs(vim.lsp.get_clients({ buffer = bufnr })) do
			if c.name == "julials" then
				return
			end
		end

		-- (Optional) set JULIA_PROJECT to nearest Project.toml for better deps
		local fname = vim.api.nvim_buf_get_name(bufnr)
		local proj =
			vim.fs.find("Project.toml", { upward = true, path = vim.fs.dirname(fname), type = "file", limit = 1 })[1]
		if proj then
			vim.env.JULIA_PROJECT = vim.fs.dirname(proj)
		end

		-- One clear, modern launcher. Adds a banner so you can confirm in :LspLog.
		local cmd = {
			julia_bin,
			"--startup-file=no",
			"--history-file=no",
			"--project=@v1.12", -- use your global env that you updated
			"-e",
			[[
        # >>> julials:modern-launch <<<
        using LanguageServer, Pkg
        depot_path = get(ENV, "JULIA_DEPOT_PATH", "")
        env_path = let p = Base.current_project(pwd())
          p === nothing ? pwd() : dirname(p)
        end
        @info "Starting LanguageServer (modern 4-arg launcher)" env_path depot_path VERSION=VERSION
        # Modern constructor: no SymbolServer booleans, LS handles it internally
        server = LanguageServer.LanguageServerInstance(stdin, stdout, env_path, depot_path)
        server.runlinter = true
        run(server)
      ]],
		}

		local caps = (function()
			local c = vim.lsp.protocol.make_client_capabilities()
			local ok, cmp = pcall(require, "cmp_nvim_lsp")
			if ok then
				c = cmp.default_capabilities(c)
			end
			return c
		end)()

		-- Start
		vim.lsp.start({
			name = "julials",
			cmd = cmd,
			filetypes = { "julia" },
			root_dir = (function()
				local root = vim.fs.find({ "Project.toml", ".git" }, { upward = true, path = fname })[1]
				return root and vim.fs.dirname(root) or vim.fs.dirname(fname)
			end)(),
			capabilities = caps,
			settings = { julia = { format = { indent = 4 } } },
			on_attach = function(_, b)
				local function m(mode, lhs, rhs, d)
					vim.keymap.set(mode, lhs, rhs, { buffer = b, silent = true, desc = d })
				end
				m("n", "gd", vim.lsp.buf.definition, "Goto def")
				m("n", "gr", vim.lsp.buf.references, "References")
				m("n", "K", vim.lsp.buf.hover, "Hover")
				m("n", "<leader>rn", vim.lsp.buf.rename, "Rename")
				m("n", "<leader>ca", vim.lsp.buf.code_action, "Code Action")
				m("n", "]d", vim.diagnostic.goto_next, "Next Diagnostic")
				m("n", "[d", vim.diagnostic.goto_prev, "Prev Diagnostic")
			end,
		}, { bufnr = bufnr })
	end,
})
-- -------------------------------------------------------------------------
-- Python (pyright)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = "python",
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("pyright-langserver")
		if bin == "" then
			vim.notify("[pyright] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("pyright", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "pyright",
				cmd = { bin, "--stdio" },
				filetypes = { "python" },
				root_dir = root_with({ "pyproject.toml", "setup.cfg", "setup.py", "requirements.txt", ".git" }, fname),
				capabilities = with_cmp_caps(),
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- Rust (rust-analyzer)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = "rust",
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("rust-analyzer")
		if bin == "" then
			vim.notify("[rust-analyzer] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("rust-analyzer", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "rust-analyzer",
				cmd = { bin },
				filetypes = { "rust" },
				root_dir = root_with({ "Cargo.toml", ".git" }, fname),
				capabilities = with_cmp_caps(),
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- C/C++ (ccls)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "c", "cpp", "objc", "objcpp" },
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("ccls")
		if bin == "" then
			vim.notify("[ccls] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("ccls", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "ccls",
				cmd = { bin },
				filetypes = { "c", "cpp", "objc", "objcpp" },
				root_dir = root_with({ ".ccls", "compile_commands.json", ".git" }, fname),
				capabilities = with_cmp_caps(),
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- LaTeX (texlab)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "tex", "plaintex", "latex" },
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("texlab")
		if bin == "" then
			vim.notify("[texlab] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("texlab", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "texlab",
				cmd = { bin },
				filetypes = { "tex", "plaintex", "latex" },
				root_dir = root_with({ ".git", ".latexmkrc" }, fname),
				capabilities = with_cmp_caps(),
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- Typst (tinymist)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = "typst",
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("tinymist")
		if bin == "" then
			vim.notify("[tinymist] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("tinymist", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "tinymist",
				cmd = { bin },
				filetypes = { "typst" },
				root_dir = root_with({ "typst.toml", ".git" }, fname),
				single_file_support = true,
				capabilities = with_cmp_caps(),
				settings = { exportPdf = "onSave" },
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- Clojure (clojure-lsp)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = { "clojure", "cljd", "edn", "clojurescript", "clojurec" },
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("clojure-lsp")
		if bin == "" then
			vim.notify("[clojure-lsp] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("clojure-lsp", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "clojure-lsp",
				cmd = { bin },
				filetypes = { "clojure", "cljd", "edn", "clojurescript", "clojurec" },
				root_dir = root_with({ "project.clj", "deps.edn", ".git" }, fname),
				capabilities = with_cmp_caps(),
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- SQL (sqls)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FileType", {
	pattern = "sql",
	callback = function(args)
		local bufnr = args.buf
		local bin = vim.fn.exepath("sqls")
		if bin == "" then
			vim.notify("[sqls] binary not found on PATH — skipping attach", vim.log.levels.WARN)
			return
		end
		start_lsp_once("sqls", function(_)
			local fname = vim.api.nvim_buf_get_name(bufnr)
			return {
				name = "sqls",
				cmd = { bin },
				filetypes = { "sql" },
				root_dir = root_with({ ".git" }, fname),
				capabilities = with_cmp_caps(),
			}
		end, bufnr)
	end,
})

-- -------------------------------------------------------------------------
-- Typos (optional) — starts for all filetypes if available
-- -------------------------------------------------------------------------
do
	local bin = vim.fn.exepath("typos-lsp")
	if bin ~= "" then
		vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile" }, {
			desc = "Start typos-lsp when available",
			callback = function(args)
				local bufnr = args.buf
				if vim.api.nvim_buf_get_name(bufnr) == "" then
					return
				end
				start_lsp_once("typos-lsp", function(_)
					return {
						name = "typos-lsp",
						cmd = { bin },
						filetypes = { "*" },
						single_file_support = true,
						root_dir = vim.loop.cwd(),
						capabilities = with_cmp_caps(),
					}
				end, bufnr)
			end,
		})
	end
end

-- -------------------------------------------------------------------------
-- Format-on-save (Conform) — fallback to LSP if missing
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("BufWritePre", {
	callback = function()
		local ok, conform = pcall(require, "conform")
		if ok then
			conform.format({ lsp_fallback = true, timeout_ms = 1500 })
		else
			pcall(vim.lsp.buf.format, { async = false })
		end
	end,
})

-- -------------------------------------------------------------------------
-- Autocmds (ported)
-- -------------------------------------------------------------------------
vim.api.nvim_create_autocmd("FocusGained", { pattern = "*", command = "checktime" })
vim.api.nvim_create_autocmd("FileType", { pattern = "clojure", command = "setlocal conceallevel=0" })
vim.api.nvim_create_autocmd(
	{ "BufNewFile", "BufRead" },
	{ pattern = "*.fs,*.fsx,*.fsi", command = "setlocal filetype=fsharp" }
)
vim.api.nvim_create_autocmd({ "BufNewFile", "BufRead" }, { pattern = "*.joke", command = "setlocal filetype=clojure" })
vim.api.nvim_create_autocmd(
	{ "BufNewFile", "BufRead" },
	{ pattern = "*.aui,*.aum", command = "source /home/heefoo/.local/share/nvim/lazy/austral.vim/syntax/austral.vim" }
)
vim.api.nvim_create_autocmd({ "BufNewFile", "BufRead" }, { pattern = "*.jank", command = "setlocal ft=clojure" })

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

-- Typst preview is configured by the plugin; no extra here.

-- -------------------------------------------------------------------------
-- Highlight groups (ported)
-- -------------------------------------------------------------------------
vim.api.nvim_set_hl(0, "Visual", { bg = "#52476b" })
vim.api.nvim_set_hl(0, "GitSignsCurrentLineBlame", { fg = "#695517", bg = "#2F4F4F" })
vim.api.nvim_set_hl(0, "DiffAdd", { fg = "NONE", bg = "#3b3c36" })
vim.api.nvim_set_hl(0, "DiffChange", { fg = "#B5A586", bg = "#2F4F4F" })
vim.api.nvim_set_hl(0, "DiffText", { fg = "NONE", bg = "#264348" })
vim.api.nvim_set_hl(0, "Cursor", { fg = "white", bg = "steelblue" })
vim.api.nvim_set_hl(0, "iCursor", { fg = "white", bg = "#DECAB0" })
vim.api.nvim_set_hl(0, "CursorLine", { bg = "#2B1B17" })
vim.api.nvim_set_hl(0, "Comment", { fg = "#905724" })
vim.api.nvim_set_hl(0, "g1", { bg = "#3EA055" })
vim.api.nvim_set_hl(0, "g2", { bg = "#FFF380" })
vim.api.nvim_set_hl(0, "g3", { bg = "#737CA1" })

-- -------------------------------------------------------------------------
-- Commands (ported)
-- -------------------------------------------------------------------------
vim.api.nvim_create_user_command("OpenMarkdownPreview", "silent !wslview " .. vim.fn.expand("<q-args>"), {})
vim.api.nvim_create_user_command("Zprint", "silent !zprint '{:style :indent-only}'", {})

-- Done. Enjoy a quiet, modern LSP and all your goodies intact 🎉

-- Minimal :LspInfoNative (no plugin needed)
vim.api.nvim_create_user_command("LspInfoNative", function()
	local buf = vim.api.nvim_get_current_buf()
	local clients = vim.lsp.get_clients({ buffer = buf })
	if #clients == 0 then
		vim.notify("No LSP clients attached to this buffer", vim.log.levels.INFO)
		return
	end

	local lines = {}
	local function add(s)
		table.insert(lines, s)
	end
	add(("Buffer %d: %s"):format(buf, vim.api.nvim_buf_get_name(buf)))
	add(("Attached clients: %d"):format(#clients))
	for _, c in ipairs(clients) do
		add(("─ %s (id=%d)"):format(c.name or "?", c.id or -1))
		if c.config and c.config.cmd then
			add(("    cmd: %s"):format(table.concat(c.config.cmd, " ")))
		end
		if c.config and c.config.root_dir then
			local root = type(c.config.root_dir) == "function" and c.config.root_dir(vim.api.nvim_buf_get_name(buf))
				or c.config.root_dir
			if root then
				add(("    root_dir: %s"):format(root))
			end
		end
		if c.workspace_folders and #c.workspace_folders > 0 then
			add(("    workspace_folders: %s"):format(table.concat(
				vim.tbl_map(function(wf)
					return wf.name or wf.uri or "?"
				end, c.workspace_folders),
				", "
			)))
		end
		add(
			("    capabilities: hover=%s, completion=%s, definition=%s, formatting=%s"):format(
				c.server_capabilities and c.server_capabilities.hoverProvider and "yes" or "no",
				c.server_capabilities and c.server_capabilities.completionProvider and "yes" or "no",
				c.server_capabilities and c.server_capabilities.definitionProvider and "yes" or "no",
				c.server_capabilities
						and (c.server_capabilities.documentFormattingProvider or c.server_capabilities.documentRangeFormattingProvider)
						and "yes"
					or "no"
			)
		)
	end

	local ft = "markdown"
	local bufnr, winnr = vim.lsp.util.open_floating_preview(lines, ft, { border = "rounded", max_width = 120 })
	vim.api.nvim_buf_set_option(bufnr, "modifiable", false)
end, { desc = "Show basic info about attached LSP clients" })

-- === Heefoo warm dark palette (overrides) ===============================
-- loads a base scheme (jellybeans by default) and then applies your colors
local function apply_heefoo_palette()
	-- base scheme you like (change to "zenburn" if you prefer)
	pcall(vim.cmd.colorscheme, "jellybeans")

	local function HL(g, o)
		vim.api.nvim_set_hl(0, g, o)
	end

	-- Core canvas
	HL("Normal", { fg = "#E5D8C5", bg = "#1E1A17" }) -- soft warm fg on near-black
	HL("NormalFloat", { fg = "#E5D8C5", bg = "#231D19" })
	HL("FloatBorder", { fg = "#5A4C40", bg = "#231D19" })
	HL("SignColumn", { bg = "#1E1A17" })
	HL("LineNr", { fg = "#6E5B4D", bg = "#1E1A17" })
	HL("CursorLineNr", { fg = "#F0D2A0", bold = true })
	HL("CursorLine", { bg = "#2B1B17" }) -- you had this
	HL("Cursor", { fg = "#FFFFFF", bg = "SteelBlue" }) -- you had this
	HL("iCursor", { fg = "#FFFFFF", bg = "#DECAB0" }) -- you had this
	HL("Visual", { bg = "#52476b" }) -- you had this
	HL("Search", { fg = "#1E1A17", bg = "#EBCB8B", bold = true })
	HL("IncSearch", { fg = "#1E1A17", bg = "#EAC07C", bold = true })
	HL("MatchParen", { fg = "#F0D2A0", bg = "#3A2C24", bold = true })

	-- Editor chrome
	HL("WinSeparator", { fg = "#3A2C24" })
	HL("VertSplit", { fg = "#3A2C24" })
	HL("StatusLine", { fg = "#E5D8C5", bg = "#2A241F" })
	HL("StatusLineNC", { fg = "#8D7A6A", bg = "#231D19" })
	HL("Pmenu", { fg = "#E5D8C5", bg = "#2A241F" })
	HL("PmenuSel", { fg = "#1E1A17", bg = "#F0D2A0", bold = true })
	HL("PmenuSbar", { bg = "#2A241F" })
	HL("PmenuThumb", { bg = "#5A4C40" })

	-- Git/diff (you had these colors)
	HL("DiffAdd", { fg = "NONE", bg = "#3b3c36" })
	HL("DiffChange", { fg = "#B5A586", bg = "#2F4F4F" })
	HL("DiffText", { fg = "NONE", bg = "#264348" })
	HL("GitSignsCurrentLineBlame", { fg = "#695517", bg = "#2F4F4F" })

	-- Syntax (warm, subdued)
	HL("Comment", { fg = "#905724", italic = true }) -- you had this exact tone
	HL("Identifier", { fg = "#EAD7B5" })
	HL("Function", { fg = "#F0D2A0", bold = true })
	HL("Statement", { fg = "#D9A066" }) -- if/let/match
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

	-- LSP/Diagnostics (gentle)
	HL("DiagnosticError", { fg = "#E27D7D" })
	HL("DiagnosticWarn", { fg = "#EBCB8B" })
	HL("DiagnosticInfo", { fg = "#95B5E6" })
	HL("DiagnosticHint", { fg = "#9AD1B9" })
	HL("DiagnosticUnderlineError", { undercurl = true, sp = "#E27D7D" })
	HL("DiagnosticUnderlineWarn", { undercurl = true, sp = "#EBCB8B" })
	HL("DiagnosticUnderlineInfo", { undercurl = true, sp = "#95B5E6" })
	HL("DiagnosticUnderlineHint", { undercurl = true, sp = "#9AD1B9" })

	-- Treesitter links (kept minimal; TS groups usually link to Vim groups)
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

-- one-shot apply on startup
apply_heefoo_palette()

-- optional: quick command to reapply after :colorscheme
vim.api.nvim_create_user_command("HeefooTheme", apply_heefoo_palette, { desc = "Reapply Heefoo palette overrides" })
-- nvim-treesitter + textobjects (Julia)
require("nvim-treesitter.configs").setup({
	ensure_installed = { "julia" },

	textobjects = {
		select = {
			enable = true,
			lookahead = true,
			include_surrounding_whitespace = true,
			keymaps = {
				-- functions
				["af"] = "@function.outer",
				["if"] = "@function.inner",

				-- loops
				["al"] = "@loop.outer",
				["il"] = "@loop.inner",

				-- conditionals
				["ac"] = "@conditional.outer",
				["ic"] = "@conditional.inner",

				-- parameters
				["aa"] = "@parameter.outer",
				["ia"] = "@parameter.inner",

				-- generic blocks (begin/let/do/quote…end)
				["ab"] = "@block.outer",
				["ib"] = "@block.inner",

				-- calls/macros
				["am"] = "@call.outer",
				["im"] = "@call.inner",
			},
		},

		move = {
			enable = true,
			set_jumps = true,
			goto_next_start = {
				["]f"] = "@function.outer",
				["]l"] = "@loop.outer",
				["]c"] = "@conditional.outer",
				["]b"] = "@block.outer",
			},
			goto_next_end = {
				["]F"] = "@function.outer",
				["]L"] = "@loop.outer",
				["]C"] = "@conditional.outer",
				["]B"] = "@block.outer",
			},
			goto_previous_start = {
				["[f"] = "@function.outer",
				["[l"] = "@loop.outer",
				["[c"] = "@conditional.outer",
				["[b"] = "@block.outer",
			},
			goto_previous_end = {
				["[F"] = "@function.outer",
				["[L"] = "@loop.outer",
				["[C"] = "@conditional.outer",
				["[B"] = "@block.outer",
			},
		},

		swap = {
			enable = true,
			swap_next = {
				["<leader>a"] = "@parameter.inner",
			},
			swap_previous = {
				["<leader>A"] = "@parameter.inner",
			},
		},

		lsp_interop = {
			enable = true,
			border = "rounded",
			peek_definition_code = {
				["<leader>df"] = "@function.outer",
			},
		},
	},
})

-- require'nvim-treesitter.configs'.setup {
--   textobjects = {
--     select = {
--       enable = true,
--
--       -- Automatically jump forward to textobj, similar to targets.vim
--       lookahead = true,
--
--       keymaps = {
--         -- You can use the capture groups defined in textobjects.scm
--         ["af"] = "@function.outer",
--         ["if"] = "@function.inner",
--         ["ac"] = "@class.outer",
--         -- You can optionally set descriptions to the mappings (used in the desc parameter of
--         -- nvim_buf_set_keymap) which plugins like which-key display
--         ["ic"] = { query = "@class.inner", desc = "Select inner part of a class region" },
--         -- You can also use captures from other query groups like `locals.scm`
--         ["as"] = { query = "@local.scope", query_group = "locals", desc = "Select language scope" },
--       },
--       -- You can choose the select mode (default is charwise 'v')
--       --
--       -- Can also be a function which gets passed a table with the keys
--       -- * query_string: eg '@function.inner'
--       -- * method: eg 'v' or 'o'
--       -- and should return the mode ('v', 'V', or '<c-v>') or a table
--       -- mapping query_strings to modes.
--       selection_modes = {
--         ['@parameter.outer'] = 'v', -- charwise
--         ['@function.outer'] = 'V', -- linewise
--         ['@class.outer'] = '<c-v>', -- blockwise
--       },
--       -- If you set this to `true` (default is `false`) then any textobject is
--       -- extended to include preceding or succeeding whitespace. Succeeding
--       -- whitespace has priority in order to act similarly to eg the built-in
--       -- `ap`.
--       --
--       -- Can also be a function which gets passed a table with the keys
--       -- * query_string: eg '@function.inner'
--       -- * selection_mode: eg 'v'
--       -- and should return true or false
--       include_surrounding_whitespace = true,
--     },
--   },
-- }
--

pcall(function()
	require("coq_3p")({
		{ src = "vim_dadbod_completion", short_name = "DB" },
		-- you can add more here later (e.g., "copilot" source, etc.)
	})
end)

-- Capabilities: prefer COQ if present; else plain LSP
local function make_caps()
	local caps = vim.lsp.protocol.make_client_capabilities()
	-- (we no longer depend on cmp_nvim_lsp)
	return caps
end

-- Start a client once per buffer; COQ augments caps if available
local function start_lsp_once(name, make_cfg, bufnr)
	for _, c in ipairs(vim.lsp.get_clients({ buffer = bufnr })) do
		if c.name == name then
			return
		end
	end
	local cfg = make_cfg(bufnr)
	if type(cfg) ~= "table" or not cfg.cmd or not cfg.name then
		return
	end

	if not cfg.capabilities then
		cfg.capabilities = make_caps()
	end

	-- ✅ If COQ is installed, let it enhance the LSP capabilities
	local ok_coq, coq = pcall(require, "coq")
	if ok_coq and coq and type(coq.lsp_ensure_capabilities) == "function" then
		cfg = coq.lsp_ensure_capabilities(cfg)
	end

	vim.lsp.start(cfg, { bufnr = bufnr })
end

-- Auto-connect Julia REPLVim by reading .replvim-port in the project root
local M = {}

local uv = vim.loop

local function exists(p)
	return uv.fs_stat(p) ~= nil
end

local function find_project_root(start_dir)
	local dir = start_dir or uv.cwd()
	while true do
		if exists(dir .. "/Project.toml") or exists(dir .. "/.git") then
			return dir
		end
		local parent = vim.fn.fnamemodify(dir, ":h")
		if parent == dir then
			return start_dir
		end
		dir = parent
	end
end

local function read_portfile(root)
	local f = io.open(root .. "/.replvim-port", "r")
	if not f then
		return nil
	end
	local line = f:read("*l")
	f:close()
	if not line then
		return nil
	end
	local host, port = line:match("([^:]+):(%d+)")
	if not port then
		return nil
	end
	return host, tonumber(port)
end

function M.connect_here()
	local root = find_project_root(uv.cwd())
	local host, port = read_portfile(root or uv.cwd())
	if not port then
		vim.notify("No .replvim-port found in project root. Run your `jv` first.", vim.log.levels.ERROR)
		return
	end
	-- REPLVim connects by port only (binds to 127.0.0.1)
	vim.cmd("JuliaREPLConnect " .. port)
	vim.notify("Julia REPLVim connected on port " .. port)
end

-- Commands & a handy keymap
vim.api.nvim_create_user_command("JuliaREPLConnectHere", M.connect_here, {})
vim.keymap.set("n", "<leader>jc", M.connect_here, { desc = "Julia: connect to project REPL" })

-- Optional: re-connect automatically when you change directory (if already connected, it's idempotent)
vim.api.nvim_create_autocmd("DirChanged", {
	callback = function()
		M.connect_here()
	end,
	desc = "Auto-connect Julia REPLVim when changing directories",
})

-- Conjure: Julia stdio client
vim.g["conjure#client#julia#stdio#command"] = vim.fn.exepath("julia") ~= "" and vim.fn.exepath("julia") or "julia"
-- If you want Conjure to auto-start a REPL for Julia files:
vim.g["conjure#client#julia#stdio#auto_start"] = true
-- Keep the log slim (you already set trims); optionally open it in a vsplit for Julia:
-- vim.g.conjure_log_direction = "vsplit"

-- Conjure eval shortcuts (Julia + others)
local ll = vim.g.maplocalleader or " "
vim.keymap.set("n", ll .. "ee", "<Plug>(ConjureEvalCurrentForm)", { desc = "Conjure: eval form" })
vim.keymap.set("n", ll .. "er", "<Plug>(ConjureEvalRootForm)", { desc = "Conjure: eval root form" })
vim.keymap.set("n", ll .. "ef", "<Plug>(ConjureEvalFile)", { desc = "Conjure: eval file" })
vim.keymap.set("x", ll .. "e", "<Plug>(ConjureEvalVisual)", { desc = "Conjure: eval selection" })
vim.keymap.set("n", ll .. "el", "<Plug>(ConjureLogToggle)", { desc = "Conjure: toggle log" })

return M
