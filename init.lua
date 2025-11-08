-- =========================================================================
-- init.lua — Deduped, with SudaWrite fixed; modern LSP (no lspconfig)
-- Neovim 0.11+
-- =========================================================================

-- -------------------------------------------------------------------------
-- Bootstrap lazy.nvim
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
-- Global settings (ported)
-- -------------------------------------------------------------------------
vim.keymap.set({ "n", "v" }, "<Space>", "<Nop>", { silent = true })
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.python3_host_prog = "/usr/bin/python3"
vim.g.colorizer_maxlines = 1000
vim.g.conjure_log_disable_io = true
vim.g.conjure_log_blacklist = { "up", "ret", "ret-multiline", "load-file", "eval", "doc" }
vim.g.clojure_fuzzy_indent = 0
vim.g.clojure_align_multiline_strings = 1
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
vim.g.LanguageClient_serverCommands = { ["rust"] = { "rust-analyzer" } }
vim.g.dbs = {
	{ name = "fleetdb", url = "postgresql://fleet:secretpass@0.0.0.0:15432/fleet" },
	{ name = "fleetdb2", url = "postgresql://fleet:secretpass@0.0.0.0:5432/fleet" },
	{ name = "biotz_webapp_dev", url = "postgresql://app:sa@127.0.0.1:5432/biotz-platform" },
	{ name = "smart_genie_local", url = "postgresql://genie:genie1234@127.0.0.1:5432/genie" },
	{ name = "smart_genie_local2", url = "postgresql://genie:genie1234@127.0.0.1:5433/genie" },
	{
		name = "smart_genie_remote",
		url = "postgresql://postgres:2bf5ecc0-d6ae-422c-a1ed-8ce6fea32cf9@127.0.0.1:15432/smart-genie",
	},
	{ name = "biotz_webapp_dev_admin", url = "postgresql://postgres:sa@127.0.0.1:5432/biotz-platform" },
}
vim.g["conjure#filetypes"] = { "clojure", "fennel", "janet", "hy", "racket", "scheme", "lua" }
vim.g.clj_fmt_autosave = 0
vim.g.ghci_command = "cabal new-repl"
vim.g.ghci_command_line_options = "-fobject-code"
vim.g.multiple_cursors_auto_add_next_match = 1
vim.g.conjure_client_cl_port = 7002
vim.g.zk_picker_telescope_show_notes_options = { sort = { "modified" }, show_title = true, match = { ".*" } }

-- Emmet defaults
vim.g.user_emmet_mode = "a"
vim.g.user_emmet_leader_key = "<C-Z>"

-- -------------------------------------------------------------------------
-- Core options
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
-- Plugins (deduped)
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
	{ "radenling/vim-dispatch-neovim" },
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

	-- Suda (fixed repo + :w!!)
	{
		"lambdalisue/vim-suda",
		init = function()
			vim.g.suda_smart_edit = 1
			vim.cmd([[cabbrev w!! SudaWrite]])
		end,
	},
	-- 1. Disable LaTeX-to-Unicode on <Tab>

	-- Treesitter (+ textobjects, rainbow-delimiters)
	{
		"nvim-treesitter/nvim-treesitter",
		build = ":TSUpdate",
		dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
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
				"typst",
			},
			highlight = { enable = true, additional_vim_regex_highlighting = false },
			indent = { enable = true },
			textobjects = {
				select = {
					enable = true,
					lookahead = true,
					include_surrounding_whitespace = true,
					keymaps = {
						["af"] = "@function.outer",
						["if"] = "@function.inner",
						["ac"] = "@class.outer",
						["ic"] = "@class.inner",
						-- Julia extras
						["al"] = "@loop.outer",
						["il"] = "@loop.inner",
						["aa"] = "@parameter.outer",
						["ia"] = "@parameter.inner",
						["ab"] = "@block.outer",
						["ib"] = "@block.inner",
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
					swap = {
						enable = true,
						swap_next = { ["<leader>a"] = "@parameter.inner" },
						swap_previous = { ["<leader>A"] = "@parameter.inner" },
					},
				},
			},
		},
		config = function(_, opts)
			require("nvim-treesitter.configs").setup(opts)
		end,
	},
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

	-- Completion (coq)
	{
		"ms-jpq/coq_nvim",
		branch = "coq",
		build = "python3 -m coq deps",
		init = function()
			vim.g.coq_settings = {
				auto_start = "shut-up",
				keymap = { recommended = true },
				clients = { tree_sitter = { enabled = false } },
				display = { icons = { mode = "short" }, pum = { fast_close = true } },
			}
		end,
	},
	{ "ms-jpq/coq.artifacts", branch = "artifacts" },
	{ "ms-jpq/coq.thirdparty", branch = "3p" },

	-- Formatting
	{
		"stevearc/conform.nvim",
		opts = {
			format_on_save = function(bufnr)
				if vim.bo[bufnr].filetype == "julia" then
					return { timeout_ms = 8000, lsp_fallback = true }
				end
				return { timeout_ms = 1500, lsp_fallback = true }
			end,
			formatters_by_ft = { julia = { "julia_fmt_fast" }, lua = { "stylua" } },
			formatters = {
				julia_fmt_fast = {
					command = "julia",
					args = {
						"--startup-file=no",
						"--history-file=no",
						"--project=@v1.12",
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

	-- Lang/tools
	--
	--
	{ "andreypopp/julia-repl-vim" },
	{ "JuliaEditorSupport/julia-vim" },
	{ "Olical/conjure" },
	{ "vlime/vlime", rtp = "vim/" },
	{ "mattn/emmet-vim" },

	-- Markdown & docs
	{ "brianhuster/live-preview.nvim" },
	-- DB
	{ "tpope/vim-dadbod" },
	{ "kristijanhusak/vim-dadbod-ui" },

	-- Dev tools
	{
		"mfussenegger/nvim-lint",
		config = function()
			require("lint").linters_by_ft = { clojure = { "clj-kondo" } }
		end,
	},
	{ "brenton-leighton/multiple-cursors.nvim", version = "*", opts = {} },
	{ "tomtom/tcomment_vim" },
	{ "simnalamburt/vim-mundo" },
	{ "roxma/vim-tmux-clipboard" },

	-- Notes / ZK
	{
		"zk-org/zk-nvim",
		config = function()
			require("zk").setup({ picker = "telescope" })
		end,
	},

	-- Lazygit
	{ "kdheepak/lazygit.nvim" },

	-- CodeCompanion
	{
		"olimorris/codecompanion.nvim",
		dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
		opts = {
			adapters = {
				http = {
					openai = function()
						return require("codecompanion.adapters").extend("openai", {
							env = { api_key = os.getenv("OPENAI_API_KEY") },
							schema = { model = { default = "gpt-5" } },
						})
					end,
				},
			},
			strategies = {
				chat = { adapter = "openai", model = "gpt-5" },
				inline = { adapter = "openai", model = "gpt-5" },
				agent = { adapter = "openai", model = "gpt-5" },
			},
			opts = { log_level = "ERROR" },
		},
	},

	-- Chat plugins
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

	-- DAP (+ UI + Julia)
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
			ui.setup()
			require("nvim-dap-julia").setup()
			vim.keymap.set("n", "<space>b", dap.toggle_breakpoint)
			vim.keymap.set("n", "<space>B", dap.run_to_cursor)
			vim.keymap.set("n", "<F1>", dap.continue)
			vim.keymap.set("n", "<F2>", dap.step_into)
			vim.keymap.set("n", "<F3>", dap.step_over)
			vim.keymap.set("n", "<F4>", dap.step_out)
			vim.keymap.set("n", "<F12>", dap.restart)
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

	-- Ethersync
	{
		"ethersync/ethersync",
		config = function(plugin)
			vim.opt.rtp:append(plugin.dir .. "/vim-plugin")
			require("lazy.core.loader").packadd(plugin.dir .. "/vim-plugin")
		end,
	},

	-- Parinfer
	{ "gpanders/nvim-parinfer" },
})
-- -------------------------------------------------------------------------
-- Keymaps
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

-- Parinfer toggle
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

-- Markdown Preview (live-preview.nvim provides browser rendering)
-- map("n", "<leader>mp", "<Cmd>PeekOpen<CR>", { noremap = true, silent = false })

-- Multiple Cursors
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

-- Quick sudo write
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
-- Native LSP — direct vim.lsp.start (no lspconfig)
-- =========================================================================

-- Simple root finder
local function root_with(markers, fname)
	local f = vim.fs.find(markers, { upward = true, path = fname })[1]
	return f and vim.fs.dirname(f) or vim.fs.dirname(fname)
end

-- Capabilities (COQ-aware if present)
local function make_caps()
	local caps = vim.lsp.protocol.make_client_capabilities()
	return caps
end

-- Start a client once per buffer (COQ enhances caps if available)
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
	local ok_coq, coq = pcall(require, "coq")
	if ok_coq and coq and type(coq.lsp_ensure_capabilities) == "function" then
		cfg = coq.lsp_ensure_capabilities(cfg)
	end
	vim.lsp.start(cfg, { bufnr = bufnr })
end

-- Julia (LanguageServer.jl)
vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function(args)
		local bufnr = args.buf
		local julia_bin = vim.fn.exepath("julia")
		if julia_bin == "" then
			vim.notify("[julials] julia not found on PATH — skipping", vim.log.levels.WARN)
			return
		end

		for _, c in ipairs(vim.lsp.get_clients({ buffer = bufnr })) do
			if c.name == "julials" then
				return
			end
		end

		local fname = vim.api.nvim_buf_get_name(bufnr)
		local proj =
			vim.fs.find("Project.toml", { upward = true, path = vim.fs.dirname(fname), type = "file", limit = 1 })[1]
		if proj then
			vim.env.JULIA_PROJECT = vim.fs.dirname(proj)
		end

		local cmd = {
			julia_bin,
			"--startup-file=no",
			"--history-file=no",
			"--project=@v1.12",
			"-e",
			[[
        using LanguageServer, Pkg
        depot_path = get(ENV, "JULIA_DEPOT_PATH", "")
        env_path = let p = Base.current_project(pwd()); p === nothing ? pwd() : dirname(p) end
        @info "Starting LanguageServer (modern 4-arg launcher)" env_path depot_path VERSION=VERSION
        server = LanguageServer.LanguageServerInstance(stdin, stdout, env_path, depot_path)
        server.runlinter = true
        run(server)
      ]],
		}

		vim.lsp.start({
			name = "julials",
			cmd = cmd,
			filetypes = { "julia" },
			root_dir = (function()
				local root = vim.fs.find({ "Project.toml", ".git" }, { upward = true, path = fname })[1]
				return root and vim.fs.dirname(root) or vim.fs.dirname(fname)
			end)(),
			capabilities = make_caps(),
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

-- Pyright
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
				capabilities = make_caps(),
			}
		end, bufnr)
	end,
})

-- Rust (rust-analyzer)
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
				capabilities = make_caps(),
			}
		end, bufnr)
	end,
})

-- C/C++ (ccls)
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
				capabilities = make_caps(),
			}
		end, bufnr)
	end,
})

-- LaTeX (texlab)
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
				capabilities = make_caps(),
			}
		end, bufnr)
	end,
})

-- Typst (tinymist)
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
				capabilities = make_caps(),
				settings = { exportPdf = "onSave" },
			}
		end, bufnr)
	end,
})

-- Clojure (clojure-lsp)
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
				capabilities = make_caps(),
			}
		end, bufnr)
	end,
})

-- SQL (sqls)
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
				capabilities = make_caps(),
			}
		end, bufnr)
	end,
})

-- Typos (optional)
local typos_bin = vim.fn.exepath("typos-lsp")
if typos_bin ~= "" then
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
					cmd = { typos_bin },
					filetypes = { "*" },
					single_file_support = true,
					root_dir = vim.loop.cwd(),
					capabilities = make_caps(),
				}
			end, bufnr)
		end,
	})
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
-- Autocmds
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

-- -------------------------------------------------------------------------
-- Highlight groups / theme overrides (Heefoo warm dark)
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
	HL("DiffText", { fg = "NONE", bg = "#264348" })
	HL("GitSignsCurrentLineBlame", { fg = "#695517", bg = "#2F4F4F" })
	HL("Comment", { fg = "#905724", italic = true })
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
-- Minimal :LspInfoNative
-- -------------------------------------------------------------------------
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
	local bufnr, _ = vim.lsp.util.open_floating_preview(lines, ft, { border = "rounded", max_width = 120 })
	vim.api.nvim_buf_set_option(bufnr, "modifiable", false)
end, { desc = "Show basic info about attached LSP clients" })

-- -------------------------------------------------------------------------
-- Julia REPLVim auto-connect helpers
-- -------------------------------------------------------------------------
local M = {}
local uv = vim.loop
if vim.g.heefoo_julia_repl_cmd == nil then
	local default_julia_bin = vim.fn.exepath("julia")
	if default_julia_bin ~= "" then
		vim.g.heefoo_julia_repl_cmd = "julia -i --project=. -L ~/.julia/repl_vim.jl"
	end
end
local julia_autoconnect_timer
local julia__stop_autoconnect_timer
local julia__start_autoconnect
local function exists(p)
	return uv.fs_stat(p) ~= nil
end
local function find_project_root(start_dir)
	local ok, project = pcall(require, "project_nvim.project")
	if ok and project and project.get_project_root then
		local detected = project.get_project_root()
		if type(detected) == "string" and detected ~= "" then
			return detected
		end
	end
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
function M.connect_here(target_root)
	julia__stop_autoconnect_timer()
	local root = target_root or find_project_root(uv.cwd()) or uv.cwd()
	local host, port = read_portfile(root)
	if not port then
		vim.notify("No .replvim-port found in " .. root .. ". Run your `jv` first.", vim.log.levels.ERROR)
		return
	end
	vim.cmd("JuliaREPLConnect " .. port)
	vim.notify("Julia REPLVim connected on port " .. port)
end

vim.api.nvim_create_user_command("JuliaREPLConnectHere", function(opts)
	local arg_root = opts and opts.args ~= "" and opts.args or nil
	M.connect_here(arg_root)
end, { nargs = "?" })

vim.keymap.set("n", "<leader>jc", M.connect_here, { desc = "Julia: connect to project REPL" })

local function julia__resolve_repl_cmd()
	local custom = vim.g.heefoo_julia_repl_cmd
	if custom ~= nil then
		if type(custom) == "function" then
			local ok, value = pcall(custom)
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
		elseif type(custom) == "table" then
			if #custom > 0 then
				return custom
			end
		end
	end
	local julia_bin = vim.fn.exepath("julia")
	if julia_bin == "" then
		return nil, "Julia binary not found on PATH. Set vim.g.heefoo_julia_repl_cmd to override."
	end
	return "julia -i --project=. -L ~/.julia/repl_vim.jl"
end

local julia_repl_helpers = require("heefoo.julia_repl")
julia_repl_helpers.setup()

local julia_float_repl = {
	buf = nil,
	win = nil,
	job = nil,
	cwd = nil,
}

vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function(args)
		local buf = args.buf
		local J = require("heefoo.julia_repl")
		local opts = { buffer = buf, silent = true }

		-- Send current line
		vim.keymap.set("n", "<leader>jl", J.send_current_line, opts)

		-- Send visual selection
		vim.keymap.set("x", "<leader>js", J.send_selection, opts)

		-- Send whole buffer
		vim.keymap.set("n", "<leader>jB", J.send_buffer, opts)
	end,
})

vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function(args)
		local buf = args.buf
		local J = require("heefoo.julia_repl")
		local opts = { buffer = buf, silent = true }

		vim.keymap.set("n", "<leader>e", J.send_current_line, opts)
		vim.keymap.set("x", "<leader>s", J.send_selection, opts)
		vim.keymap.set("n", "<leader>b", J.send_buffer, opts)
	end,
})

julia__stop_autoconnect_timer = function()
	if julia_autoconnect_timer then
		julia_autoconnect_timer:stop()
		julia_autoconnect_timer:close()
		julia_autoconnect_timer = nil
	end
end

julia__start_autoconnect = function(root)
	if not root or root == "" then
		return
	end
	julia__stop_autoconnect_timer()
	local attempts = 0
	local max_attempts = 40
	julia_autoconnect_timer = uv.new_timer()
	julia_autoconnect_timer:start(400, 400, function()
		attempts = attempts + 1
		vim.schedule(function()
			local _, port = read_portfile(root)
			if port then
				julia__stop_autoconnect_timer()
				local ok, err = pcall(M.connect_here, root)
				if not ok then
					vim.notify("Julia auto-connect failed: " .. tostring(err), vim.log.levels.ERROR)
				end
				return
			end
			if attempts >= max_attempts then
				julia__stop_autoconnect_timer()
				vim.notify("Julia auto-connect timed out waiting for .replvim-port in " .. root, vim.log.levels.WARN)
			end
		end)
	end)
end

local function julia__float_window_config()
	local available_width = math.max(1, vim.o.columns - 4)
	local available_height = math.max(1, vim.o.lines - 4)
	local width = math.min(math.max(60, math.floor(vim.o.columns * 0.5)), available_width)
	local height = math.min(math.max(18, math.floor(vim.o.lines * 0.4)), available_height)
	local margin_row, margin_col = 1, 2
	local row = margin_row
	local col = math.max(margin_col, vim.o.columns - width - margin_col)
	return {
		relative = "editor",
		row = row,
		col = col,
		width = width,
		height = height,
		style = "minimal",
		border = "rounded",
		title = " Julia REPL ",
		title_pos = "center",
		zindex = 40,
	}
end

local function julia__hide_float_window()
	if julia_float_repl.win and vim.api.nvim_win_is_valid(julia_float_repl.win) then
		vim.api.nvim_win_close(julia_float_repl.win, true)
		julia_float_repl.win = nil
		return true
	end
	julia_float_repl.win = nil
	return false
end

local function julia__reset_float_state()
	julia__hide_float_window()
	if julia_float_repl.buf and vim.api.nvim_buf_is_valid(julia_float_repl.buf) then
		pcall(vim.api.nvim_buf_delete, julia_float_repl.buf, { force = true })
	end
	julia_float_repl.buf = nil
	julia_float_repl.job = nil
	julia_float_repl.cwd = nil
end

local function julia__ensure_float_window(enter)
	if not (julia_float_repl.buf and vim.api.nvim_buf_is_valid(julia_float_repl.buf)) then
		return nil
	end
	local focus = true
	if enter ~= nil then
		focus = enter and true or false
	end
	local config = julia__float_window_config()
	if julia_float_repl.win and vim.api.nvim_win_is_valid(julia_float_repl.win) then
		vim.api.nvim_win_set_config(julia_float_repl.win, config)
		julia_repl_helpers.mark_window(julia_float_repl.win)
		local lines = vim.api.nvim_buf_line_count(julia_float_repl.buf or 0)
		if lines and lines > 0 then
			pcall(vim.api.nvim_win_set_cursor, julia_float_repl.win, { lines, 0 })
		end
		if focus then
			vim.api.nvim_set_current_win(julia_float_repl.win)
		end
		return julia_float_repl.win
	end
	local win = vim.api.nvim_open_win(julia_float_repl.buf, focus, config)
	if not win then
		return nil
	end
	vim.api.nvim_win_set_option(win, "winblend", 8)
	julia_float_repl.win = win
	julia_repl_helpers.mark_window(win)
	local lines = vim.api.nvim_buf_line_count(julia_float_repl.buf or 0)
	if lines and lines > 0 then
		pcall(vim.api.nvim_win_set_cursor, win, { lines, 0 })
	end
	julia_repl_helpers.set_in_buffer(false)
	return win
end

local function julia__float_state_alive()
	if julia_float_repl.buf and not vim.api.nvim_buf_is_valid(julia_float_repl.buf) then
		julia_float_repl.buf = nil
	end
	if julia_float_repl.win and not vim.api.nvim_win_is_valid(julia_float_repl.win) then
		julia_float_repl.win = nil
	end
	return julia_float_repl.buf ~= nil and julia_float_repl.job ~= nil
end

local function julia__open_repl_terminal(layout)
	local mode = (layout or "float"):lower()
	if mode == "hide" then
		if julia__hide_float_window() then
			vim.notify("Julia REPL hidden (process still running).", vim.log.levels.INFO)
		elseif julia__float_state_alive() then
			vim.notify("Julia REPL float is already hidden.", vim.log.levels.INFO)
		else
			vim.notify("No Julia REPL float to hide.", vim.log.levels.WARN)
		end
		return
	end
	local repl_cmd, cmd_err = julia__resolve_repl_cmd()
	if not repl_cmd then
		vim.notify(cmd_err or "Julia binary not found on PATH.", vim.log.levels.ERROR)
		return
	end
	if mode ~= "split" and mode ~= "float" then
		vim.notify("Unknown JuliaReplTerm layout '" .. mode .. "', defaulting to float.", vim.log.levels.WARN)
		mode = "float"
	end
	local root = find_project_root(uv.cwd()) or uv.cwd()
	if mode == "float" and julia__float_state_alive() then
		if not (julia_float_repl.win and vim.api.nvim_win_is_valid(julia_float_repl.win)) then
			local win = julia__ensure_float_window()
			if not win then
				julia__reset_float_state()
			else
				vim.cmd("startinsert")
				return
			end
		else
			vim.api.nvim_set_current_win(julia_float_repl.win)
			vim.cmd("startinsert")
			return
		end
	end
	local buf, win
	local term_opts = { cwd = root }
	if mode == "split" then
		julia_repl_helpers.set_in_buffer(true)
		vim.cmd("botright 15split")
		win = vim.api.nvim_get_current_win()
		buf = vim.api.nvim_get_current_buf()
		julia_repl_helpers.mark_window(win)
		term_opts.on_exit = function()
			vim.schedule(function()
				julia__stop_autoconnect_timer()
			end)
		end
	else
		julia_repl_helpers.set_in_buffer(false)
		buf = vim.api.nvim_create_buf(false, true)
		julia_float_repl.buf = buf
		julia_float_repl.cwd = root
		vim.api.nvim_buf_set_option(buf, "bufhidden", "hide")
		vim.api.nvim_buf_set_option(buf, "filetype", "julia")
		win = julia__ensure_float_window()
		if not win then
			julia_float_repl.buf = nil
			vim.notify("Unable to create Julia REPL floating window.", vim.log.levels.ERROR)
			return
		end
		local function hide_float()
			julia__hide_float_window()
		end
		vim.keymap.set("n", "q", hide_float, { buffer = buf, nowait = true, silent = true })
		vim.keymap.set("n", "<Esc>", hide_float, { buffer = buf, nowait = true, silent = true })
		vim.keymap.set("t", "<M-q>", function()
			vim.schedule(hide_float)
		end, { buffer = buf, silent = true, desc = "Hide Julia REPL float" })
		term_opts.on_exit = function()
			vim.schedule(function()
				julia__stop_autoconnect_timer()
				julia__reset_float_state()
			end)
		end
	end
	local job = vim.fn.termopen(repl_cmd, term_opts)
	if job <= 0 then
		vim.notify("Failed to start Julia REPL (termopen returned " .. tostring(job) .. ").", vim.log.levels.ERROR)
		if mode == "float" then
			julia__reset_float_state()
		end
		return
	end
	if mode == "float" then
		julia_float_repl.job = job
	end
	julia__start_autoconnect(root)
	vim.cmd("startinsert")
	if mode == "float" and julia_float_repl.win and vim.api.nvim_win_is_valid(julia_float_repl.win) then
		julia_repl_helpers.mark_window(julia_float_repl.win)
	elseif mode == "split" and win and vim.api.nvim_win_is_valid(win) then
		julia_repl_helpers.mark_window(win)
	end
	julia_repl_helpers.set_in_buffer(mode == "split")
	vim.notify("Julia REPL started in " .. root)
end

vim.api.nvim_create_user_command("JuliaReplTerm", function(cmd)
	julia__open_repl_terminal(cmd.args ~= "" and cmd.args or "float")
end, {
	nargs = "?",
	complete = function()
		return { "float", "split", "hide" }
	end,
	desc = "Open (or hide) a Julia REPL terminal",
})

julia_repl_helpers.register_provider({
	ensure_float_window = julia__ensure_float_window,
	ensure_split_window = function(enter)
		if not (julia_float_repl.win and vim.api.nvim_win_is_valid(julia_float_repl.win)) then
			return nil
		end
		if enter then
			vim.api.nvim_set_current_win(julia_float_repl.win)
		end
		return julia_float_repl.win
	end,
	float_state_alive = julia__float_state_alive,
	split_state_alive = function()
		return julia_repl_helpers.is_in_buffer() and julia__float_state_alive()
	end,
})

-- Conjure eval shortcuts (non-Julia filetypes)
do
	local conjure_ft_list = vim.g["conjure#filetypes"] or {}
	local conjure_patterns = (#conjure_ft_list > 0) and conjure_ft_list or { "*" }

	local function set_conjure_maps(bufnr)
		local ok, mapped = pcall(vim.api.nvim_buf_get_var, bufnr, "heefoo_conjure_maps")
		if ok and mapped then
			return
		end
		local function map(mode, lhs, rhs, desc, extra)
			local opts = { buffer = bufnr, silent = true, desc = desc }
			if extra then
				for k, v in pairs(extra) do
					opts[k] = v
				end
			end
			vim.keymap.set(mode, lhs, rhs, opts)
		end
		map("n", "<localleader>ee", "<Plug>(ConjureEvalCurrentForm)", "Conjure: eval current form", { remap = true })
		map("n", "<localleader>er", "<Plug>(ConjureEvalRootForm)", "Conjure: eval root form", { remap = true })
		map("n", "<localleader>ef", "<Plug>(ConjureEvalFile)", "Conjure: eval file", { remap = true })
		map("n", "<localleader>el", "<Plug>(ConjureLogToggle)", "Conjure: toggle log", { remap = true })
		map({ "x", "s" }, "<localleader>ee", ":ConjureEval<CR>", "Conjure: eval selection")
		vim.api.nvim_buf_set_var(bufnr, "heefoo_conjure_maps", true)
	end

	vim.api.nvim_create_autocmd("FileType", {
		pattern = conjure_patterns,
		desc = "Enable Conjure keymaps (non-Julia)",
		callback = function(args)
			local ft = vim.bo[args.buf].filetype
			if ft ~= "julia" then
				set_conjure_maps(args.buf)
			end
		end,
	})
end

-- Lua
local actions = require("diffview.actions")

require("diffview").setup({
	diff_binaries = false, -- Show diffs for binaries
	enhanced_diff_hl = false, -- See |diffview-config-enhanced_diff_hl|
	git_cmd = { "git" }, -- The git executable followed by default args.
	hg_cmd = { "hg" }, -- The hg executable followed by default args.
	use_icons = true, -- Requires nvim-web-devicons
	show_help_hints = true, -- Show hints for how to open the help panel
	watch_index = true, -- Update views and index buffers when the git index changes.
	icons = { -- Only applies when use_icons is true.
		folder_closed = "",
		folder_open = "",
	},
	signs = {
		fold_closed = "",
		fold_open = "",
		done = "✓",
	},
	view = {
		-- Configure the layout and behavior of different types of views.
		-- Available layouts:
		--  'diff1_plain'
		--    |'diff2_horizontal'
		--    |'diff2_vertical'
		--    |'diff3_horizontal'
		--    |'diff3_vertical'
		--    |'diff3_mixed'
		--    |'diff4_mixed'
		-- For more info, see |diffview-config-view.x.layout|.
		default = {
			-- Config for changed files, and staged files in diff views.
			layout = "diff2_horizontal",
			disable_diagnostics = false, -- Temporarily disable diagnostics for diff buffers while in the view.
			winbar_info = false, -- See |diffview-config-view.x.winbar_info|
		},
		merge_tool = {
			-- Config for conflicted files in diff views during a merge or rebase.
			layout = "diff3_horizontal",
			disable_diagnostics = true, -- Temporarily disable diagnostics for diff buffers while in the view.
			winbar_info = true, -- See |diffview-config-view.x.winbar_info|
		},
		file_history = {
			-- Config for changed files in file history views.
			layout = "diff2_horizontal",
			disable_diagnostics = false, -- Temporarily disable diagnostics for diff buffers while in the view.
			winbar_info = false, -- See |diffview-config-view.x.winbar_info|
		},
	},
	file_panel = {
		listing_style = "tree", -- One of 'list' or 'tree'
		tree_options = { -- Only applies when listing_style is 'tree'
			flatten_dirs = true, -- Flatten dirs that only contain one single dir
			folder_statuses = "only_folded", -- One of 'never', 'only_folded' or 'always'.
		},
		win_config = { -- See |diffview-config-win_config|
			position = "left",
			width = 35,
			win_opts = {},
		},
	},
	file_history_panel = {
		log_options = { -- See |diffview-config-log_options|
			git = {
				single_file = {
					diff_merges = "combined",
				},
				multi_file = {
					diff_merges = "first-parent",
				},
			},
			hg = {
				single_file = {},
				multi_file = {},
			},
		},
		win_config = { -- See |diffview-config-win_config|
			position = "bottom",
			height = 16,
			win_opts = {},
		},
	},
	commit_log_panel = {
		win_config = {}, -- See |diffview-config-win_config|
	},
	default_args = { -- Default args prepended to the arg-list for the listed commands
		DiffviewOpen = {},
		DiffviewFileHistory = {},
	},
	hooks = {}, -- See |diffview-config-hooks|
	keymaps = {
		disable_defaults = false, -- Disable the default keymaps
		view = {
			-- The `view` bindings are active in the diff buffers, only when the current
			-- tabpage is a Diffview.
			{
				"n",
				"<tab>",
				actions.select_next_entry,
				{ desc = "Open the diff for the next file" },
			},
			{
				"n",
				"<s-tab>",
				actions.select_prev_entry,
				{ desc = "Open the diff for the previous file" },
			},
			{
				"n",
				"[F",
				actions.select_first_entry,
				{ desc = "Open the diff for the first file" },
			},
			{
				"n",
				"]F",
				actions.select_last_entry,
				{ desc = "Open the diff for the last file" },
			},
			{
				"n",
				"gf",
				actions.goto_file_edit,
				{ desc = "Open the file in the previous tabpage" },
			},
			{ "n", "<C-w><C-f>", actions.goto_file_split, { desc = "Open the file in a new split" } },
			{ "n", "<C-w>gf", actions.goto_file_tab, { desc = "Open the file in a new tabpage" } },
			{ "n", "<leader>e", actions.focus_files, { desc = "Bring focus to the file panel" } },
			{ "n", "<leader>b", actions.toggle_files, { desc = "Toggle the file panel." } },
			{
				"n",
				"g<C-x>",
				actions.cycle_layout,
				{ desc = "Cycle through available layouts." },
			},
			{
				"n",
				"[x",
				actions.prev_conflict,
				{ desc = "In the merge-tool: jump to the previous conflict" },
			},
			{
				"n",
				"]x",
				actions.next_conflict,
				{ desc = "In the merge-tool: jump to the next conflict" },
			},
			{
				"n",
				"<leader>co",
				actions.conflict_choose("ours"),
				{ desc = "Choose the OURS version of a conflict" },
			},
			{
				"n",
				"<leader>ct",
				actions.conflict_choose("theirs"),
				{ desc = "Choose the THEIRS version of a conflict" },
			},
			{
				"n",
				"<leader>cb",
				actions.conflict_choose("base"),
				{ desc = "Choose the BASE version of a conflict" },
			},
			{
				"n",
				"<leader>ca",
				actions.conflict_choose("all"),
				{ desc = "Choose all the versions of a conflict" },
			},
			{ "n", "dx", actions.conflict_choose("none"), { desc = "Delete the conflict region" } },
			{
				"n",
				"<leader>cO",
				actions.conflict_choose_all("ours"),
				{ desc = "Choose the OURS version of a conflict for the whole file" },
			},
			{
				"n",
				"<leader>cT",
				actions.conflict_choose_all("theirs"),
				{ desc = "Choose the THEIRS version of a conflict for the whole file" },
			},
			{
				"n",
				"<leader>cB",
				actions.conflict_choose_all("base"),
				{ desc = "Choose the BASE version of a conflict for the whole file" },
			},
			{
				"n",
				"<leader>cA",
				actions.conflict_choose_all("all"),
				{ desc = "Choose all the versions of a conflict for the whole file" },
			},
			{
				"n",
				"dX",
				actions.conflict_choose_all("none"),
				{ desc = "Delete the conflict region for the whole file" },
			},
		},
		diff1 = {
			-- Mappings in single window diff layouts
			{ "n", "g?", actions.help({ "view", "diff1" }), { desc = "Open the help panel" } },
		},
		diff2 = {
			-- Mappings in 2-way diff layouts
			{ "n", "g?", actions.help({ "view", "diff2" }), { desc = "Open the help panel" } },
		},
		diff3 = {
			-- Mappings in 3-way diff layouts
			{
				{ "n", "x" },
				"2do",
				actions.diffget("ours"),
				{ desc = "Obtain the diff hunk from the OURS version of the file" },
			},
			{
				{ "n", "x" },
				"3do",
				actions.diffget("theirs"),
				{ desc = "Obtain the diff hunk from the THEIRS version of the file" },
			},
			{ "n", "g?", actions.help({ "view", "diff3" }), { desc = "Open the help panel" } },
		},
		diff4 = {
			-- Mappings in 4-way diff layouts
			{
				{ "n", "x" },
				"1do",
				actions.diffget("base"),
				{ desc = "Obtain the diff hunk from the BASE version of the file" },
			},
			{
				{ "n", "x" },
				"2do",
				actions.diffget("ours"),
				{ desc = "Obtain the diff hunk from the OURS version of the file" },
			},
			{
				{ "n", "x" },
				"3do",
				actions.diffget("theirs"),
				{ desc = "Obtain the diff hunk from the THEIRS version of the file" },
			},
			{ "n", "g?", actions.help({ "view", "diff4" }), { desc = "Open the help panel" } },
		},
		file_panel = {
			{
				"n",
				"j",
				actions.next_entry,
				{ desc = "Bring the cursor to the next file entry" },
			},
			{
				"n",
				"<down>",
				actions.next_entry,
				{ desc = "Bring the cursor to the next file entry" },
			},
			{
				"n",
				"k",
				actions.prev_entry,
				{ desc = "Bring the cursor to the previous file entry" },
			},
			{
				"n",
				"<up>",
				actions.prev_entry,
				{ desc = "Bring the cursor to the previous file entry" },
			},
			{
				"n",
				"<cr>",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"o",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"l",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"<2-LeftMouse>",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"-",
				actions.toggle_stage_entry,
				{ desc = "Stage / unstage the selected entry" },
			},
			{
				"n",
				"s",
				actions.toggle_stage_entry,
				{ desc = "Stage / unstage the selected entry" },
			},
			{ "n", "S", actions.stage_all, { desc = "Stage all entries" } },
			{ "n", "U", actions.unstage_all, { desc = "Unstage all entries" } },
			{
				"n",
				"X",
				actions.restore_entry,
				{ desc = "Restore entry to the state on the left side" },
			},
			{ "n", "L", actions.open_commit_log, { desc = "Open the commit log panel" } },
			{ "n", "zo", actions.open_fold, { desc = "Expand fold" } },
			{ "n", "h", actions.close_fold, { desc = "Collapse fold" } },
			{ "n", "zc", actions.close_fold, { desc = "Collapse fold" } },
			{ "n", "za", actions.toggle_fold, { desc = "Toggle fold" } },
			{ "n", "zR", actions.open_all_folds, { desc = "Expand all folds" } },
			{ "n", "zM", actions.close_all_folds, { desc = "Collapse all folds" } },
			{ "n", "<c-b>", actions.scroll_view(-0.25), { desc = "Scroll the view up" } },
			{ "n", "<c-f>", actions.scroll_view(0.25), { desc = "Scroll the view down" } },
			{
				"n",
				"<tab>",
				actions.select_next_entry,
				{ desc = "Open the diff for the next file" },
			},
			{
				"n",
				"<s-tab>",
				actions.select_prev_entry,
				{ desc = "Open the diff for the previous file" },
			},
			{
				"n",
				"[F",
				actions.select_first_entry,
				{ desc = "Open the diff for the first file" },
			},
			{
				"n",
				"]F",
				actions.select_last_entry,
				{ desc = "Open the diff for the last file" },
			},
			{
				"n",
				"gf",
				actions.goto_file_edit,
				{ desc = "Open the file in the previous tabpage" },
			},
			{
				"n",
				"<C-w><C-f>",
				actions.goto_file_split,
				{ desc = "Open the file in a new split" },
			},
			{
				"n",
				"<C-w>gf",
				actions.goto_file_tab,
				{ desc = "Open the file in a new tabpage" },
			},
			{
				"n",
				"i",
				actions.listing_style,
				{ desc = "Toggle between 'list' and 'tree' views" },
			},
			{
				"n",
				"f",
				actions.toggle_flatten_dirs,
				{ desc = "Flatten empty subdirectories in tree listing style" },
			},
			{
				"n",
				"R",
				actions.refresh_files,
				{ desc = "Update stats and entries in the file list" },
			},
			{
				"n",
				"<leader>e",
				actions.focus_files,
				{ desc = "Bring focus to the file panel" },
			},
			{ "n", "<leader>b", actions.toggle_files, { desc = "Toggle the file panel" } },
			{ "n", "g<C-x>", actions.cycle_layout, { desc = "Cycle available layouts" } },
			{ "n", "[x", actions.prev_conflict, { desc = "Go to the previous conflict" } },
			{ "n", "]x", actions.next_conflict, { desc = "Go to the next conflict" } },
			{ "n", "g?", actions.help("file_panel"), { desc = "Open the help panel" } },
			{
				"n",
				"<leader>cO",
				actions.conflict_choose_all("ours"),
				{ desc = "Choose the OURS version of a conflict for the whole file" },
			},
			{
				"n",
				"<leader>cT",
				actions.conflict_choose_all("theirs"),
				{ desc = "Choose the THEIRS version of a conflict for the whole file" },
			},
			{
				"n",
				"<leader>cB",
				actions.conflict_choose_all("base"),
				{ desc = "Choose the BASE version of a conflict for the whole file" },
			},
			{
				"n",
				"<leader>cA",
				actions.conflict_choose_all("all"),
				{ desc = "Choose all the versions of a conflict for the whole file" },
			},
			{
				"n",
				"dX",
				actions.conflict_choose_all("none"),
				{ desc = "Delete the conflict region for the whole file" },
			},
		},
		file_history_panel = {
			{ "n", "g!", actions.options, { desc = "Open the option panel" } },
			{
				"n",
				"<C-A-d>",
				actions.open_in_diffview,
				{ desc = "Open the entry under the cursor in a diffview" },
			},
			{
				"n",
				"y",
				actions.copy_hash,
				{ desc = "Copy the commit hash of the entry under the cursor" },
			},
			{ "n", "L", actions.open_commit_log, { desc = "Show commit details" } },
			{
				"n",
				"X",
				actions.restore_entry,
				{ desc = "Restore file to the state from the selected entry" },
			},
			{ "n", "zo", actions.open_fold, { desc = "Expand fold" } },
			{ "n", "zc", actions.close_fold, { desc = "Collapse fold" } },
			{ "n", "h", actions.close_fold, { desc = "Collapse fold" } },
			{ "n", "za", actions.toggle_fold, { desc = "Toggle fold" } },
			{ "n", "zR", actions.open_all_folds, { desc = "Expand all folds" } },
			{ "n", "zM", actions.close_all_folds, { desc = "Collapse all folds" } },
			{
				"n",
				"j",
				actions.next_entry,
				{ desc = "Bring the cursor to the next file entry" },
			},
			{
				"n",
				"<down>",
				actions.next_entry,
				{ desc = "Bring the cursor to the next file entry" },
			},
			{
				"n",
				"k",
				actions.prev_entry,
				{ desc = "Bring the cursor to the previous file entry" },
			},
			{
				"n",
				"<up>",
				actions.prev_entry,
				{ desc = "Bring the cursor to the previous file entry" },
			},
			{
				"n",
				"<cr>",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"o",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"l",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{
				"n",
				"<2-LeftMouse>",
				actions.select_entry,
				{ desc = "Open the diff for the selected entry" },
			},
			{ "n", "<c-b>", actions.scroll_view(-0.25), { desc = "Scroll the view up" } },
			{ "n", "<c-f>", actions.scroll_view(0.25), { desc = "Scroll the view down" } },
			{ "n", "<tab>", actions.select_next_entry, { desc = "Open the diff for the next file" } },
			{
				"n",
				"<s-tab>",
				actions.select_prev_entry,
				{ desc = "Open the diff for the previous file" },
			},
			{
				"n",
				"[F",
				actions.select_first_entry,
				{ desc = "Open the diff for the first file" },
			},
			{ "n", "]F", actions.select_last_entry, { desc = "Open the diff for the last file" } },
			{
				"n",
				"gf",
				actions.goto_file_edit,
				{ desc = "Open the file in the previous tabpage" },
			},
			{ "n", "<C-w><C-f>", actions.goto_file_split, { desc = "Open the file in a new split" } },
			{ "n", "<C-w>gf", actions.goto_file_tab, { desc = "Open the file in a new tabpage" } },
			{ "n", "<leader>e", actions.focus_files, { desc = "Bring focus to the file panel" } },
			{ "n", "<leader>b", actions.toggle_files, { desc = "Toggle the file panel" } },
			{ "n", "g<C-x>", actions.cycle_layout, { desc = "Cycle available layouts" } },
			{ "n", "g?", actions.help("file_history_panel"), { desc = "Open the help panel" } },
		},
		option_panel = {
			{ "n", "<tab>", actions.select_entry, { desc = "Change the current option" } },
			{ "n", "q", actions.close, { desc = "Close the panel" } },
			{ "n", "g?", actions.help("option_panel"), { desc = "Open the help panel" } },
		},
		help_panel = {
			{ "n", "q", actions.close, { desc = "Close help menu" } },
			{ "n", "<esc>", actions.close, { desc = "Close help menu" } },
		},
	},
})

-- Julia: LaTeX -> Unicode via <C-Tab>
vim.api.nvim_create_autocmd("FileType", {
	pattern = "julia",
	callback = function()
		-- make sure the julia-vim LaTeX engine is actually on
		vim.cmd("call LaTeXtoUnicode#Enable()")

		-- optional: you already set this globally, but it doesn't hurt
		-- vim.g.latex_to_unicode_tab = "off"

		-- in *this* Julia buffer, use <C-Tab> to trigger LaTeX completion
		vim.keymap.set("i", "<C-Tab>", "<C-x><C-u>", { buffer = true })
	end,
})
vim.cmd([[
 let g:latex_to_unicode_auto = 1
" inoremap <C-Tab> <C-x><C-u>
]])

return M
