-- ======================================================================
-- init.lua — Neovim 0.11+ full config (native LSP; Julia + your extras)
-- ======================================================================

-- ----------------------------------------------------------------------
-- Bootstrap lazy.nvim
-- ----------------------------------------------------------------------
local lazypath = vim.fn.stdpath("data") .. "/lazy/lazy.nvim"
if not (vim.uv or vim.loop).fs_stat(lazypath) then
  local out = vim.fn.system({
    "git","clone","--filter=blob:none","--branch=stable",
    "https://github.com/folke/lazy.nvim.git", lazypath
  })
  if vim.v.shell_error ~= 0 then
    vim.api.nvim_echo({{"Failed to clone lazy.nvim:\n","ErrorMsg"},{out,"WarningMsg"}}, true, {})
    vim.fn.getchar(); os.exit(1)
  end
end
vim.opt.rtp:prepend(lazypath)

-- ----------------------------------------------------------------------
-- Basic options
-- ----------------------------------------------------------------------
vim.g.mapleader = " "
vim.g.maplocalleader = " "
vim.opt.termguicolors = true
vim.opt.number = true
vim.opt.signcolumn = "yes"
vim.opt.tabstop = 2
vim.opt.shiftwidth = 2
vim.opt.expandtab = true
vim.opt.smartcase = true
vim.opt.ignorecase = true
vim.opt.clipboard = "unnamedplus"
vim.opt.updatetime = 250
vim.opt.timeoutlen = 300
vim.opt.mouse = "a"
vim.opt.undofile = true
vim.opt.wrap = false

-- ----------------------------------------------------------------------
-- Plugins
-- ----------------------------------------------------------------------
require("lazy").setup({
  -- UI / QoL
  { "nvim-lualine/lualine.nvim", dependencies = { "nvim-tree/nvim-web-devicons" },
    config = function() require("lualine").setup() end },
  { "lewis6991/gitsigns.nvim",
    config = function()
      require("gitsigns").setup({
        signs = {
          add={text="+"}, change={text="~"}, delete={text="_"},
          topdelete={text="‾"}, changedelete={text="~"},
        },
        current_line_blame = true,
      })
    end
  },
  { "nvim-telescope/telescope.nvim", branch = "0.1.x",
    dependencies = {
      "nvim-lua/plenary.nvim",
      { "nvim-telescope/telescope-fzf-native.nvim",
        build = "cmake -S. -Bbuild -DCMAKE_BUILD_TYPE=Release && cmake --build build --config Release" },
      { "ahmedkhalf/project.nvim" },
    },
    config = function()
      require("telescope").setup({
        defaults = { },
        extensions = { fzf = { case_mode = "smart_case" } }
      })
      require("telescope").load_extension("fzf")
      require("project_nvim").setup({ manual_mode = true, silent_chdir = false })
    end
  },

  -- Treesitter
  { "nvim-treesitter/nvim-treesitter", build = ":TSUpdate",
    dependencies = { "nvim-treesitter/nvim-treesitter-textobjects" },
    opts = {
      ensure_installed = {
        "julia","lua","vim","bash","markdown","markdown_inline",
        "rust","python","latex","clojure","fennel"
      },
      highlight = { enable = true },
      indent = { enable = true },
      textobjects = {
        select = {
          enable = true, lookahead = true,
          keymaps = {
            ["af"] = "@function.outer", ["if"] = "@function.inner",
            ["ac"] = "@class.outer",    ["ic"] = "@class.inner",
          },
        },
      },
    },
    config = function(_, opts) require("nvim-treesitter.configs").setup(opts) end
  },

  -- Completion
  { "hrsh7th/nvim-cmp",
    dependencies = {
      "hrsh7th/cmp-nvim-lsp",
      "L3MON4D3/LuaSnip",
      "saadparwaiz1/cmp_luasnip",
      "rafamadriz/friendly-snippets",
      -- dadbod completion source
      "kristijanhusak/vim-dadbod-completion",
    },
    config = function()
      local cmp = require("cmp")
      local ls = require("luasnip")
      require("luasnip.loaders.from_vscode").lazy_load()
      local default = {
        snippet = { expand = function(args) ls.lsp_expand(args.body) end },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fb)
            if cmp.visible() then cmp.select_next_item()
            elseif ls.expand_or_jumpable() then ls.expand_or_jump()
            else fb() end
          end, { "i","s" }),
          ["<S-Tab>"] = cmp.mapping(function(fb)
            if cmp.visible() then cmp.select_prev_item()
            elseif ls.jumpable(-1) then ls.jump(-1)
            else fb() end
          end, { "i","s" }),
        }),
        sources = { { name="nvim_lsp" }, { name="luasnip" }, { name="buffer" }, { name="path" } },
      }
      cmp.setup(default)

      -- Enable dadbod completion only in SQL buffers
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "sql", "mysql", "plsql" },
        callback = function()
          cmp.setup.buffer({ sources = { { name = "vim-dadbod-completion" }, { name = "buffer" } } })
        end,
      })
    end
  },

  -- Formatting (Julia via JuliaFormatter)
  { "stevearc/conform.nvim",
    opts = {
      format_on_save = { timeout_ms = 1500, lsp_fallback = true },
      formatters_by_ft = {
        julia = { "julia_formatter" },
        lua = { "stylua" },
      },
      formatters = {
        julia_formatter = {
          command = "julia",
          args = {
            "--startup-file=no","--history-file=no","-e",
            [[using JuliaFormatter; JuliaFormatter.format(STDIN, write_to_stdout=true)]],
          },
          stdin = true,
        },
      },
    },
    config = function(_, opts) require("conform").setup(opts) end,
  },

  -- Julia REPL helpers
  { "Vigemus/iron.nvim",
    config = function()
      local iron = require("iron.core")
      iron.setup({
        config = { repl_definition = { julia = { command = { "julia" } } }, preferred = { "julia" } },
      })
    end
  },
  -- classic Julia syntax/motions (optional)
  { "JuliaEditorSupport/julia-vim" },

  -- Markdown & Pandoc & Preview
  { "euclio/vim-markdown-composer", build = "BuildComposer" },
  { "vim-pandoc/vim-pandoc" },
  { "vim-pandoc/vim-pandoc-syntax" },
  { "toppair/peek.nvim", build = "deno task --quiet build:fast",
    config = function()
      require("peek").setup({
        auto_load = true, theme = "dark", update_on_change = true,
        app = "browser", filetype = { "markdown" },
      })
      vim.keymap.set("n", "<leader>mp", "<Cmd>PeekOpen<CR>", { desc = "Markdown Preview" })
    end
  },

  -- Typst preview + LSP (tinymist)
  { "chomosuke/typst-preview.nvim", version = "1.*", opts = {} },

  -- DB tooling
  { "tpope/vim-dadbod" },
  { "kristijanhusak/vim-dadbod-ui" },

  -- Notes (Zettelkasten)
  { "zk-org/zk-nvim", config = function() require("zk").setup({ picker = "telescope" }) end },

  -- Notifications / pretty LSP UI
  { "rcarriga/nvim-notify", config = function() vim.notify = require("notify") end },
  { "folke/noice.nvim", event = "VeryLazy", dependencies = { "MunifTanjim/nui.nvim", "rcarriga/nvim-notify" },
    opts = { lsp = { override = {
      ["vim.lsp.util.convert_input_to_markdown_lines"] = true,
      ["vim.lsp.util.stylize_markdown"] = true,
    }}}},

  -- Lazygit helper
  { "kdheepak/lazygit.nvim" },

  -- CodeCompanion (fixed adapters.http.*)
  { "olimorris/codecompanion.nvim",
    dependencies = { "nvim-lua/plenary.nvim", "nvim-treesitter/nvim-treesitter" },
    config = function()
      require("codecompanion").setup({
        adapters = {
          http = {
            opts = {}, -- shared http opts if needed
            openai = function()
              return require("codecompanion.adapters").extend("openai", {
                env = { api_key = "OPENAI_API_KEY" }, -- set in your shell env
                schema = { model = { default = "gpt-5" } },
              })
            end,
          },
        },
        strategies = {
          chat   = { adapter = "http.openai" },
          inline = { adapter = "http.openai" },
          agent  = { adapter = "http.openai" },
        },
      })
    end
  },
})

-- ----------------------------------------------------------------------
-- Keymaps
-- ----------------------------------------------------------------------
local map = vim.keymap.set
map("n", "<C-s>", "<cmd>w<CR>", { desc = "Save" })
map("n", "<C-L>", "<cmd>nohlsearch<CR><C-L>", { desc = "Clear hlsearch" })
-- Telescope
map("n", "<leader>ff", "<cmd>Telescope find_files<cr>", { desc = "Find files" })
map("n", "<leader>fg", "<cmd>Telescope live_grep<cr>", { desc = "Live grep" })
map("n", "<leader>fb", "<cmd>Telescope buffers<cr>", { desc = "Buffers" })
map("n", "<leader>fh", "<cmd>Telescope help_tags<cr>", { desc = "Help tags" })
map("n", "<leader>fo", "<cmd>Telescope oldfiles<cr>", { desc = "Old files" })
map("n", "<leader>fp", "<cmd>Tel

