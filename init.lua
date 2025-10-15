-- ===================================
--  Bootstrap lazy.nvim
-- ===================================

local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
	local lazyrepo = "https://github.com/folke/lazy.nvim.git"
	local out = vim.fn.system({ "git", "clone", "--filter=blob:none", "--branch=stable", lazyrepo, lazypath })
	if vim.v.shell_error ~= 0 then
		vim.api.nvim_echo({
			{ "Failed to clone lazy.nvim:\n", "Errorsg" },
			{ out, "Warningsg" },
			{ "\nPress any key to exit..." },
		}, true, {})
		vim.fn.getchar()
		os.exit(1)
	end
end
vim.opt.rtp:prepend(lazypath)

-- ===================================
--  Global Settings
-- ===================================
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.g.python3_host_prog = '/usr/bin/python3'
vim.g.colorizer_maxlines = 1000
vim.g.conjure_log_disable_io = true
vim.g.conjure_log_blacklist = {"up", "ret", "load-file", "eval", "doc"}
vim.g.clojure_fuzzy_indent = 1
vim.g.clojure_align_multiline_strings = 1
vim.g.mkdp_page_title = '${name}'
vim.g.mkdp_auto_start = 0
vim.g.mkdp_open_to_the_world = 1
vim.g.markdown_composer_external_renderer='pandoc -f markdown+fenced_divs --embed-resources --lua-filter /home/heefoo/.local/share/pandoc/filters/diagram/diagram.lua -t html'
vim.g.conjure_log_direction = "horizontal"
vim.g.conjure_log_blacklist = {"up", "ret", "ret-multiline", "load-file"}
vim.g.conjure_log_trim_to = 500
vim.g.conjure_log_trim_at = 100
vim.g.vlime_window_settings = {
	["sldb"] = { pos = "botright", size = 15, vertical = true },
	["server"] = { size = 10 },
	["repl"] = { ["_"] = function() return { pos = "belowright", size = vim.fn.winheight(".") / 5 } end },
}
vim.g.zprint_options_map = '{:style :indent-only}'
vim.g.zprint_make_autocmd = true
vim.g.LanguageClient_serverCommands = { ['rust'] = {'rust-analyzer'} }
vim.g.dbs = {
  { name = 'fleetdb', url = 'postgresql://fleet:secretpass@0.0.0.0:45432/fleetdb' },
  { name = 'fleetdb2', url = 'postgresql://fleet:secretpass@0.0.0.0:54321/fleetdb2' },
  { name = 'biotz_webapp_dev', url = 'postgresql://app:sa@127.0.0.1:5432/biotz-platform' },
	{ name = 'smart_genie_local', url = 'postgresql://genie:genie1234@127.0.0.1:5432/genie' },
	{ name = 'smart_genie_local2', url = 'postgresql://genie:genie1234@127.0.0.1:5433/genie' },
	{ name = 'smart_genie_remote', url = 'postgresql://postgres:2bf5ecc0-d6ae-422c-a1ed-8ce6fea32cf9@127.0.0.1:15432/smart-genie' },
	{ name = 'biotz_webapp_dev_admin', url = 'postgresql://postgres:sa@127.0.0.1:5432/biotz-platform' }
}

vim.cmd([[
let g:conjure#filetypes = ['clojure', 'fennel', 'janet', 'hy', 'racket', 'scheme', 'lua']
]])
vim.g.clj_fmt_autosave = 0
vim.g.ghci_command = 'cabal new-repl'
vim.g.ghci_command_line_options = '-fobject-code'
vim.g.multiple_cursors_auto_add_next_match = 1
vim.g.conjure_client_cl_port = 7002
vim.g.zk_picker_telescope_show_notes_options = {
  sort = {'modified'},
  show_title = true,
  match = { ".*" },
}

-- ===================================
--  Neovim Core Settings
-- ===================================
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

-- ===================================
--  Lazy.nvim Plugin Manager Setup
-- ===================================
require("lazy").setup({
	-- UI & Appearance
	-- lazy.nvim
{
  "folke/noice.nvim",
  event = "VeryLazy",
  opts = {
    -- add any options here
  },
  dependencies = {
    -- if you lazy-load any plugin below, make sure to add proper `module="..."` entries
    "MunifTanjim/nui.nvim",
    -- OPTIONAL:
    --   `nvim-notify` is only needed, if you want to use the notification view.
    --   If not available, we use `mini` as the fallback
    "rcarriga/nvim-notify",
    }
}, {
    "robitx/gp.nvim",
    config = function()
        local conf = {
            -- For customization, refer to Install > Configuration in the Documentation/Readme
        }
        require("gp").setup(conf)

        -- Setup shortcuts here (see Usage > Shortcuts in the Documentation/Readme)
    end, }, {'nvim-lualine/lualine.nvim', dependencies = {'nvim-tree/nvim-web-devicons'}},
	{'kyazdani42/nvim-web-devicons'},
	{'nvim-treesitter/nvim-treesitter', run = ":TSUpdate", dependencies={ "OXY2DEV/markview.nvim"  }, lazy = false},
	{'nvim-treesitter/nvim-treesitter-textobjects'},
	{'joshdick/onedark.vim'},
	{'jnurmine/Zenburn'},
	{'nanotech/jellybeans.vim'},
	{'tender.vim'},
	{'hiphish/rainbow-delimiters.nvim'},
	{'lewis6991/gitsigns.nvim'},
	{'sindrets/diffview.nvim'},
	{'folke/flash.nvim', event = "VeryLazy", opts = {}},
	{'brenton-leighton/multiple-cursors.nvim', version = "*", opts = {}},
	{'OXY2DEV/markview.nvim', lazy=false},
	{'rcarriga/nvim-notify'},

	-- Core Functionality
	{'nvim-lua/plenary.nvim'},
	{'MunifTanjim/nui.nvim'},
	{'nvim-telescope/telescope.nvim',
		dependencies = {
			{'nvim-telescope/telescope-fzf-native.nvim', build = 'cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release'},
		}
	},
{
  "jackMort/ChatGPT.nvim",
  event = "VeryLazy",
  config = function()
    require("chatgpt").setup({
      -- this config assumes you have OPENAI_API_KEY environment variable set
      openai_params = {
        model = "gpt-5",
        frequency_penalty = 0,
        presence_penalty = 0,
        max_completion_tokens = 4095, 
        temperature = 1,
      }
    })
  end,
  dependencies = {
    "MunifTanjim/nui.nvim",
    "nvim-lua/plenary.nvim",
    "folke/trouble.nvim", -- optional
    "nvim-telescope/telescope.nvim"
  } 
},
  {'andreypopp/julia-repl-vim'},
  {'ahmedkhalf/project.nvim'},
	{'tpope/vim-dispatch'},
	{'radenling/vim-dispatch-neovim'},
	{'simnalamburt/vim-mundo'},
	{'tpope/vim-dadbod'},
	{'kristijanhusak/vim-dadbod-ui'},
	{'mfussenegger/nvim-dap'},
	{'mfussenegger/nvim-lint'},
	{'jbyuki/venn.nvim'},
	{'roxma/vim-tmux-clipboard'},
	{'tpope/vim-dadbod'},
	{'kristijanhusak/vim-dadbod-completion'},
  {'lambdalisue/vim-suda'},
	{'thindil/vim-ada'},
	{'owickstrom/neovim-ghci'},
	{'eraserhd/parinfer-rust', build = "cargo build --release"},
	{'tomtom/tcomment_vim'},
	{'mattn/emmet-vim'},
	{'vimlab/split-term.vim'},
	{'Olical/aniseed'},
	{'Olical/nvim-local-fennel'},
	{'Olical/conjure'},
	{'guns/vim-clojure-static'},
	{'guns/vim-clojure-highlight'},
	{'clojure-vim/vim-jack-in'},
	{'venantius/vim-cljfmt'},
	{'vlime/vlime', rtp = "vim/"},
	{'RRethy/vim-hexokinase'},
	{"euclio/vim-markdown-composer", build = 'BuildComposer'},
	{"vim-pandoc/vim-pandoc"},
	{"vim-pandoc/vim-pandoc-syntax"},
	{"toppair/peek.nvim", event = "VeryLazy", build = "deno task --quiet build:fast"},
	{'chomosuke/typst-preview.nvim', lazy=false, version='1.*', opts={}},
	{'kdheepak/lazygit.nvim'},

	-- AI & Other Integrations
	{"olimorris/codecompanion.nvim",
		dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
		opts = {},
	},
	-- LSP & Completion
	-- LSP & Completion
	{"neovim/nvim-lspconfig",
		lazy = false,
		dependencies = {
			{"ms-jpq/coq_nvim", branch = "coq"},
			{"ms-jpq/coq.artifacts", branch = "artifacts"},
			{"ms-jpq/coq.thirdparty", branch = "3p"},
		},
		init = function()
			-- This is the section you need to change
			vim.g.coq_settings = {
				auto_start = true,
				keymap = {
					recommended = true,
					-- imap = {
					-- 	["<CR>"] = require("coq.artifacts.keys").confirm(),
					-- 	["<Tab>"] = require("coq.artifacts.keys").next(),
					-- 	["<S-Tab>"] = require("coq.artifacts.keys").prev(),
					-- },
				},
			}
		end,
		config = function()
			local coq = require("coq")
			local capabilities = coq.lsp_ensure_capabilities(vim.lsp.protocol.make_client_capabilities())

			-- Setup LSP servers with capabilities
			local lspconfig = require("lspconfig")
			lspconfig.texlab.setup({ capabilities = capabilities })
			lspconfig.pyright.setup({ capabilities = capabilities })
			lspconfig.ccls.setup({ capabilities = capabilities })
			lspconfig.rust_analyzer.setup({ capabilities = capabilities })
			lspconfig.sqlls.setup({ capabilities = capabilities })
			lspconfig.typos_lsp.setup({ capabilities = capabilities })
			lspconfig.tinymist.setup({ capabilities = capabilities, single_file_support = true, settings = { exportPdf = "onSave" } })
			lspconfig.clojure_lsp.setup({
				capabilities = capabilities,
				on_attach = function(client, bufnr)
					-- Keymaps for LSP functionality
					local opts = { noremap = true, silent = true }
					vim.api.nvim_buf_set_keymap(bufnr, "n", "gD", "<cmd>lua vim.lsp.buf.declaration()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "gd", "<cmd>lua vim.lsp.buf.definition()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "K", "<cmd>lua vim.lsp.buf.hover()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "gi", "<cmd>lua vim.lsp.buf.implementation()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "<C-k>", "<cmd>lua vim.lsp.buf.signature_help()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "<space>rn", "<cmd>lua vim.lsp.buf.rename()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "<space>ca", "<cmd>lua vim.lsp.buf.code_action()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "gr", "<cmd>lua vim.lsp.buf.references()<CR>", opts)
					vim.api.nvim_buf_set_keymap(bufnr, "n", "<space>f", "<cmd>lua vim.lsp.buf.formatting()<CR>", opts)
				end
			})
		end,
	},

	-- Markdown & LaTeX
	{'euclio/vim-markdown-composer', build = 'BuildComposer'},
	{"vim-pandoc/vim-pandoc"},
	{"vim-pandoc/vim-pandoc-syntax"},
	{"toppair/peek.nvim", event = {"VeryLazy"}},

	-- Note-taking (Zettelkasten)
	{"zk-org/zk-nvim", config = function() require("zk").setup({ picker="telescope" }) end, desc = "Zettelkasten note-taking"},

	-- Uncategorized (Consider reviewing)
	{'monkoose/parsley'},
	{'roxma/nvim-yarp'},
	{'haya14busa/incsearch.vim'},
	{'vim-plugin-AnsiEsc'},
	{"ethersync/ethersync",
		config = function(plugin)
			vim.opt.rtp:append(plugin.dir .. "/vim-plugin")
			require("lazy.core.loader").packadd(plugin.dir .. "/vim-plugin")
		end
	},
})


-- ===================================
--  Keymaps
-- ===================================
vim.keymap.set("n", "<C-L>", ":nohlsearch<CR><C-L>", { silent = true })
vim.keymap.set("n", "<C-s>", ":w<CR>", { desc = "Save File" })
vim.keymap.set("n", ",n", ":bnext<CR>", { noremap = true, silent = true })
vim.keymap.set("n", ",p", ":bprevious<CR>", { noremap = true, silent = true })
vim.keymap.set("t", "<esc>", "<C-\\><C-N>", {})
vim.keymap.set("n", "+", ":res +5<CR>")
vim.keymap.set("n", "-", ":res -5<CR>")
vim.keymap.set("n", "<leader>+", "<C-W>+")
vim.keymap.set("n", "<leader>-", "<C-W>-")
vim.keymap.set("n", ",cc", "<cmd>CodeCompanionChat<CR>")
vim.keymap.set("n", ",l", "i<C-K>l*", { noremap = true, silent = true })
vim.keymap.set("n", ",L", "i<C-K>L*", { noremap = true, silent = true })

-- Telescope
vim.keymap.set("n", "<leader>ff", "<cmd>Telescope find_files<cr>")
vim.keymap.set("n", "<leader>fg", "<cmd>Telescope live_grep<cr>")
vim.keymap.set("n", "<leader>fb", "<cmd>Telescope buffers<cr>")
vim.keymap.set("n", "<leader>fh", "<cmd>Telescope help_tags<cr>")
vim.keymap.set("n", "<leader>fo", "<cmd>Telescope oldfiles<cr>")

-- Project.nvim
vim.keymap.set("n", "<leader>fp", "<cmd>Telescope project<CR>", { desc = "Find project" })

-- Parinfer Toggle
vim.keymap.set("n", ",P", "<cmd>call ParinferToggleode()<CR>")

-- Markdown Preview
vim.keymap.set("n", "<leader>mp", "<Cmd>MarkdownPreview<CR>", { noremap = true, silent = false })

-- Multiple Cursors
vim.keymap.set({"n", "x"}, "<C-j>", "<Cmd>MultipleCursorsAddDown<CR>")
vim.keymap.set({"n", "x"}, "<C-k>", "<Cmd>MultipleCursorsAddUp<CR>")
vim.keymap.set({"n", "x"}, "<C-l>", "<Cmd>MultipleCursorsLock<CR>")
vim.keymap.set({"n", "i", "x"}, "<C-Up>", "<Cmd>MultipleCursorsAddUp<CR>")
vim.keymap.set({"n", "i", "x"}, "<C-Down>", "<Cmd>MultipleCursorsAddDown<CR>")
vim.keymap.set({"n", "i"}, "<C-Leftouse>", "<Cmd>MultipleCursorsouseAddDelete<CR>")
vim.keymap.set({"n", "x"}, "<Leader>a", "<Cmd>MultipleCursorsAddmatches<CR>")
vim.keymap.set({"n", "x"}, "<Leader>A", "<Cmd>MultipleCursorsAddmatchesV<CR>")
vim.keymap.set({"n", "x"}, "<Leader>d", "<Cmd>MultipleCursorsAddJumpNextmatch<CR>")
vim.keymap.set({"n", "x"}, "<Leader>D", "<Cmd>MultipleCursorsJumpNextmatch<CR>")

-- GitSigns
vim.keymap.set("n", "]c", function() require('gitsigns').nav_hunk('next') end)
vim.keymap.set("n", "[c", function() require('gitsigns').nav_hunk('prev') end)
vim.keymap.set("n", "<leader>hs", "<cmd>Gitsigns stage_hunk<CR>")
vim.keymap.set("n", "<leader>hr", "<cmd>Gitsigns reset_hunk<CR>")
vim.keymap.set("v", "<leader>hs", function() require('gitsigns').stage_hunk({ vim.fn.line('.'), vim.fn.line('v') }) end)
vim.keymap.set("v", "<leader>hr", function() require('gitsigns').reset_hunk({ vim.fn.line('.'), vim.fn.line('v') }) end)
vim.keymap.set("n", "<leader>hS", "<cmd>Gitsigns stage_buffer<CR>")
vim.keymap.set("n", "<leader>hR", "<cmd>Gitsigns reset_buffer<CR>")
vim.keymap.set("n", "<leader>hp", "<cmd>Gitsigns preview_hunk<CR>")
vim.keymap.set("n", "<leader>hb", "<cmd>Gitsigns blame_line<CR>")
vim.keymap.set("n", "<leader>hd", "<cmd>Gitsigns diffthis<CR>")
vim.keymap.set("n", "<leader>hD", "<cmd>Gitsigns diffthis ~<CR>")

-- Zettelkasten
vim.keymap.set("n", "<leader>zn", "<Cmd>ZkNew { title = vim.fn.input('Title: ') }<CR>")
vim.keymap.set("n", "<leader>zo", "<Cmd>ZkNotes { sort = { 'modified' } }<CR>")
vim.keymap.set("n", "<leader>zt", "<Cmd>ZkTags<CR>")
vim.keymap.set("n", "<leader>zf", "<Cmd>ZkNotes { sort = { 'modified' }, match = { vim.fn.input('Search: ') } }<CR>")
vim.keymap.set("v", "<leader>zf", ":'<,'>Zkatch<CR>")

-- ===================================
--  Plugin Configuration
-- ===================================
-- Treesitter
require("nvim-treesitter.configs").setup({
	ensure_installed = { "clojure", "lua", "rust", "java", "kotlin", "zig", "fennel", "markdown", "markdown_inline" },
	sync_install = false,
	ignore_install = {},
	highlight = { enable = true, disable = {}, additional_vim_regex_highlighting = false },
	textobjects = {
		select = {
			enable = true,
			lookahead = true,
			keymaps = {
				['af'] = '@function.outer',
				['if'] = '@function.inner',
				['ac'] = '@class.outer',
				['ic'] = '@class.inner',
			},
		},
	},
})

-- Lualine
require('lualine').setup()

-- Rainbow Delimiters
local rainbow_delimiters = require("rainbow-delimiters")
vim.g.rainbow_delimiters = {
	strategy = { [""] = rainbow_delimiters.strategy["global"], vim = rainbow_delimiters.strategy["local"] },
	query = { [""] = "rainbow-delimiters", lua = "rainbow-blocks" },
	priority = { [""] = 110, lua = 210 },
	highlight = {
		"RainbowDelimiterRed", "RainbowDelimiterYellow", "RainbowDelimiterBlue",
		"RainbowDelimiterOrange", "RainbowDelimiterGreen", "RainbowDelimiterViolet", "RainbowDelimiterCyan",
	},
}

-- Telescope
require("telescope").setup({ extensions = { fzf = { fuzzy = true, override_generic_sorter = true, override_file_sorter = true, case_mode = "smart_case" } } })
require("telescope").load_extension("fzf")


require('gitsigns').setup({
	signs = {
		add = { text = '┃' },
    change = { text = '┃' },
    delete = { text = '_' },
		topdelete = { text = '‾' }, changedelete = { text = '~' }, untracked = { text = '┆' },
	},
	signs_staged_enable = true, signcolumn = true, numhl = false, linehl = false, word_diff = false,
	watch_gitdir = { follow_files = true }, auto_attach = true, attach_to_untracked = false,
	current_line_blame = true,
	current_line_blame_opts = {
		virt_text = true, virt_text_pos = 'eol', delay = 1000, ignore_whitespace = false,
		virt_text_priority = 100, use_focus = true,
	},
})
require('gitsigns').setup({
  signs = {
    add = { text = '+' },
    change = { text = '~' },
    delete = { text = '_' },
    topdelete = { text = '‾' },
    changedelete = { text = '~' },
  },
  on_attach = function(bufnr)
    local gs = package.loaded.gitsigns

    local function map(mode, l, r, opts)
      opts = opts or {}
      opts.buffer = bufnr
      vim.keymap.set(mode, l, r, opts)
    end

    -- Actions
    map('n', '<leader>hs', gs.stage_hunk)
    map('n', '<leader>hr', gs.reset_hunk)
    map('v', '<leader>hs', function() gs.stage_hunk { vim.fn.line('.'), vim.fn.line('v') } end)
    map('v', '<leader>hr', function() gs.reset_hunk { vim.fn.line('.'), vim.fn.line('v') } end)
    map('n', '<leader>hS', gs.stage_buffer)
    map('n', '<leader>hu', gs.undo_stage_hunk)
    map('n', '<leader>hR', gs.reset_buffer)
    map('n', '<leader>hp', gs.preview_hunk)
    map('n', '<leader>hb', function() gs.blame_line { full = true } end)
    map('n', '<leader>tb', gs.toggle_current_line_blame)
    map('n', '<leader>hd', gs.diffthis)
    map('n', '<leader>hD', function() gs.diffthis('~') end)
    map('n', '<leader>td', gs.toggle_deleted)

    -- Text object
    map({ 'o', 'x' }, 'ih', ':<C-U>Gitsigns select_hunk<CR>')
  end,
})

vim.diagnostic.config({
  virtual_text = true,
  signs = true,
  underline = true,
  update_in_insert = false,
  severity_sort = true,
})

require("codecompanion").setup({
  adapters = {
    openai = function()
      return require("codecompanion.adapters").extend("openai", {
        env = { api_key = "OPENAI_API_KEY" }, -- make sure this is set in your env
        schema = { model = { default = "gpt-5" } }, -- set default model to GPT-5
      })
    end,
  },
  strategies = {
    chat = { adapter = "openai" },
    inline = { adapter = "openai" },
    agent = { adapter = "openai" },
  },
})

-- Coq
require("coq_3p")({
  { src = "vim_dadbod_completion", sort_name = "DB" },
})
-- Coq
require("coq_3p")({
	{ src = "vim_dadbod_completion", sort_name = "DB" },
})

-- Peek
require('peek').setup({
	auto_load = true, close_on_bdelete = true, syntax = true, theme = 'dark',
	update_on_change = true, app = 'browser', filetype = { 'markdown' },
	throttle_at = 200000, throttle_time = 'auto',
})

-- Lint
require("lint").linters_by_ft = { clojure = { "clj-kondo" } }

-- ===================================
--  Autocmds
-- ===================================
vim.api.nvim_create_autocmd("FocusGained", { pattern = "*", command = "checktime" })
vim.api.nvim_create_autocmd("FileType", { pattern = "clojure", command = "setlocal conceallevel=0" })
vim.api.nvim_create_autocmd({"BufNewFile", "BufRead"}, { pattern = "*.fs,*.fsx,*.fsi", command = "setlocal filetype=fsharp" })
vim.api.nvim_create_autocmd({"BufNewFile", "BufRead"}, { pattern = "*.joke", command = "setlocal filetype=clojure" })
vim.api.nvim_create_autocmd({"BufNewFile", "BufRead"}, { pattern = "*.aui,*.aum", command = "source /home/heefoo/.local/share/nvim/lazy/austral.vim/syntax/austral.vim" })
vim.api.nvim_create_autocmd({"BufNewFile", "BufRead"}, { pattern = "*.jank", command = "setlocal ft=clojure" })

vim.api.nvim_create_autocmd("InsertEnter", {
	callback = function() require("gitsigns").toggle_current_line_blame(false) end,
})
vim.api.nvim_create_autocmd("InsertLeave", {
	callback = function() require("gitsigns").toggle_current_line_blame(true) end,
})

-- ===================================
--  Highlight Groups
-- ===================================
vim.api.nvim_set_hl(0, "Visual", { bg = "#52476b" })
vim.api.nvim_set_hl(0, "GitSignsCurrentLineBlame", { fg = "#695517", bg = "#2F4F4F" })
vim.api.nvim_set_hl(0, "DiffAdd", { fg = "NONE", bg = "#3b3c36" })
vim.api.nvim_set_hl(0, "DiffChange", { fg = "#B5A586", bg = "#2F4F4F" })
-- vim.api.nvim_set_hl(0, "DiffDelete", { gui = "bold", fg = "#490808", bg = "#a52a2a" })
vim.api.nvim_set_hl(0, "DiffText", { fg = "NONE", bg = "#264348" })
vim.api.nvim_set_hl(0, "Cursor", { fg = "white", bg = "steelblue" })
vim.api.nvim_set_hl(0, "iCursor", { fg = "white", bg = "#DECAB0" })
vim.api.nvim_set_hl(0, "CursorLine", { bg = "#2B1B17" })
vim.api.nvim_set_hl(0, "Comment", { fg = "#905724" })
vim.api.nvim_set_hl(0, "g1", { bg = "#3EA055" })
vim.api.nvim_set_hl(0, "g2", { bg = "#FFF380" })
vim.api.nvim_set_hl(0, "g3", { bg = "#737CA1" })

-- ===================================
--  Functions & Commands
-- ===================================
-- Custom Markdown Preview command
vim.api.nvim_create_user_command("OpenMarkdownPreview", "silent !wslview " .. vim.fn.expand("<q-args>"), {})

-- Zprint
vim.api.nvim_create_user_command("Zprint", "silent !zprint '{:style :indent-only}'", {})

require("noice").setup({
  lsp = {
    -- override markdown rendering so that **cmp** and other plugins use **Treesitter**
    override = {
      ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
      ["vim.lsp.util.stylize_markdown"] = true,
      ["cmp.entry.get_documentation"] = true, -- requires hrsh7th/nvim-cmp
    },
  },
  -- you can enable a preset for easier configuration
  presets = {
    bottom_search = true, -- use a classic bottom cmdline for search
    command_palette = true, -- position the cmdline and popupmenu together
    long_message_to_split = true, -- long messages will be sent to a split
    inc_rename = false, -- enables an input dialog for inc-rename.nvim
    lsp_doc_border = false, -- add a border to hover docs and signature help
  },
})

require("project_nvim").setup({
  manual_mode = true,       -- never auto-chdir
  silent_chdir = false,
})


-- =========================
-- Bootstrap lazy.nvim
-- =========================
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not vim.loop.fs_stat(lazypath) then
  vim.fn.system({
    "git", "clone", "--filter=blob:none",
    "https://github.com/folke/lazy.nvim", "--branch=stable", lazypath,
  })
end
vim.opt.rtp:prepend(lazypath)

-- =========================
-- Basic options
-- =========================
vim.g.mapleader = " "
vim.opt.number = true
vim.opt.termguicolors = true

-- =========================
-- Plugins
-- =========================
require("lazy").setup({
  -- Treesitter
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    opts = {
      ensure_installed = { "julia", "lua", "vim", "bash", "markdown" },
      highlight = { enable = true },
      indent = { enable = true },
    },
    config = function(_, opts) require("nvim-treesitter.configs").setup(opts) end,
  },

  -- LSP
  {
    "neovim/nvim-lspconfig",
    config = function()
      local lsp = require("lspconfig")
      -- Julia LanguageServer (requires Julia packages installed once):
      -- In Julia: import Pkg; Pkg.add.(["LanguageServer","SymbolServer","Pkg","Revise","JuliaFormatter"])
      lsp.julials.setup({
        on_attach = function(_, bufnr)
          local map = function(mode, lhs, rhs, desc)
            vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
          end
          map("n", "gd", vim.lsp.buf.definition, "Go to definition")
          map("n", "gr", vim.lsp.buf.references, "References")
          map("n", "K",  vim.lsp.buf.hover, "Hover")
          map("n", "<leader>rn", vim.lsp.buf.rename, "Rename")
          map("n", "<leader>ca", vim.lsp.buf.code_action, "Code Action")
          map("n", "]d", vim.diagnostic.goto_next, "Next Diagnostic")
          map("n", "[d", vim.diagnostic.goto_prev, "Prev Diagnostic")
        end,
        settings = { julia = { format = { indent = 4 } } },
      })
    end,
  },

  -- Completion
  {
    "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
      "rafamadriz/friendly-snippets",
    },
    config = function()
      local cmp = require("cmp")
      local luasnip = require("luasnip")
      require("luasnip.loaders.from_vscode").lazy_load()
      local lsp_cap = require("cmp_nvim_lsp").default_capabilities()
      require("lspconfig").julials.setup({ capabilities = lsp_cap })

      cmp.setup({
        snippet = { expand = function(args) luasnip.lsp_expand(args.body) end },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fb)
            if cmp.visible() then cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then luasnip.expand_or_jump()
            else fb() end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fb)
            if cmp.visible() then cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then luasnip.jump(-1)
            else fb() end
          end, { "i", "s" }),
        }),
        sources = { { name = "nvim_lsp" }, { name = "luasnip" } },
      })
    end,
  },

  -- Formatter: JuliaFormatter via conform.nvim
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = { julia = { "julia_formatter" } },
      format_on_save = { timeout_ms = 1500, lsp_fallback = true },
      formatters = {
        julia_formatter = {
          command = "julia",
          args = {
            "--startup-file=no", "--history-file=no", "-e",
            [[using JuliaFormatter; JuliaFormatter.format(STDIN)]],
          },
          stdin = true,
        },
      },
    },
    config = function(_, opts) require("conform").setup(opts) end,
  },

  -- Julia REPL (send code)
  {
    "Vigemus/iron.nvim",
    config = function()
      local iron = require("iron.core")
      iron.setup({
        config = {
          repl_definition = { julia = { command = { "julia" } } },
          preferred = { "julia" },
        },
      })
    end,
  },

  -- Optional: classic Julia motions/highlights
  { "JuliaEditorSupport/julia-vim" },
})

-- =========================
-- Julia autoload on buffer
-- =========================
local julia_grp = vim.api.nvim_create_augroup("JuliaAuto", { clear = true })

local function set_julia_project_for_buf(bufnr)
  local fname = vim.api.nvim_buf_get_name(bufnr)
  if fname == "" then return end
  local match = vim.fs.find("Project.toml", {
    upward = true,
    path = vim.fs.dirname(fname),
    type = "file",
    limit = 1,
  })[1]
  if match then
    local root = vim.fs.dirname(match)
    vim.env.JULIA_PROJECT = root
  end
end

vim.api.nvim_create_autocmd("FileType", {
  group = julia_grp,
  pattern = "julia",
  callback = function(args)
    local bufnr = args.buf
    set_julia_project_for_buf(bufnr)

    -- Format on save (uses conform if installed; else LSP)
    vim.api.nvim_create_autocmd("BufWritePre", {
      group = julia_grp,
      buffer = bufnr,
      callback = function()
        local ok, conform = pcall(require, "conform")
        if ok then
          conform.format({ lsp_fallback = true, timeout_ms = 1500 })
        else
          vim.lsp.buf.format({ async = false })
        end
      end,
    })

    -- Optional REPL helpers (if iron.nvim is present)
    vim.schedule(function()
      local ok, iron = pcall(require, "iron.core")
      if ok then
        if not vim.g._julia_repl_open then
          iron.open_repl()
          vim.g._julia_repl_open = true
        end
        local map = function(mode, lhs, rhs, desc)
          vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true, desc = desc })
        end
        map("n", "<leader>ro", iron.open_repl, "Open REPL")
        map("n", "<leader>rl", function() iron.send_line() end, "Send line")
        map("v", "<leader>rs", function() iron.visual_send() end, "Send selection")
        map("n", "<leader>rf", function() iron.send_file() end, "Send file")
        map("n", "<leader>rc", function() iron.clear() end, "Clear REPL")
      end
    end)

    -- Buffer options
    vim.bo[bufnr].expandtab = true
    vim.bo[bufnr].shiftwidth = 4
    vim.bo[bufnr].tabstop = 4
  end,
})


