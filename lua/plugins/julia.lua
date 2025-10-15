-- lua/plugins/julia.lua
return {
  -- Treesitter for syntax & structure
  {
    "nvim-treesitter/nvim-treesitter",
    build = ":TSUpdate",
    opts = {
      ensure_installed = { "julia", "lua", "vim", "bash", "markdown" },
      highlight = { enable = true },
      indent = { enable = true },
    },
  },

  -- LSP: Julia LanguageServer.jl
  { "neovim/nvim-lspconfig",
    config = function()
      local lspconfig = require("lspconfig")
      lspconfig.julials.setup({
        -- This is enough for most setups
        on_attach = function(_, bufnr)
          local map = function(mode, lhs, rhs)
            vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, silent = true })
          end
          map("n", "gd", vim.lsp.buf.definition)
          map("n", "gr", vim.lsp.buf.references)
          map("n", "K",  vim.lsp.buf.hover)
          map("n", "<leader>rn", vim.lsp.buf.rename)
          map("n", "<leader>ca", vim.lsp.buf.code_action)
          map("n", "]d", vim.diagnostic.goto_next)
          map("n", "[d", vim.diagnostic.goto_prev)
        end,
        settings = {
          julia = {
            format = { indent = 4 }, -- LSP’s basic formatter (we’ll also add JuliaFormatter)
          },
        },
      })
    end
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

      cmp.setup({
        snippet = { expand = function(args) luasnip.lsp_expand(args.body) end },
        mapping = cmp.mapping.preset.insert({
          ["<C-Space>"] = cmp.mapping.complete(),
          ["<CR>"] = cmp.mapping.confirm({ select = true }),
          ["<Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then cmp.select_next_item()
            elseif luasnip.expand_or_jumpable() then luasnip.expand_or_jump()
            else fallback() end
          end, { "i", "s" }),
          ["<S-Tab>"] = cmp.mapping(function(fallback)
            if cmp.visible() then cmp.select_prev_item()
            elseif luasnip.jumpable(-1) then luasnip.jump(-1)
            else fallback() end
          end, { "i", "s" }),
        }),
        sources = { { name = "nvim_lsp" }, { name = "luasnip" } },
      })
    end
  },

  -- Formatter: JuliaFormatter.jl via conform.nvim (simple, reliable)
  {
    "stevearc/conform.nvim",
    opts = {
      formatters_by_ft = {
        julia = { "julia_formatter" },
      },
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
  },

  -- Julia REPL: send lines/blocks/cells to a running julia
  {
    "Vigemus/iron.nvim",
    config = function()
      local iron = require("iron.core")
      iron.setup({
        config = {
          repl_definition = { julia = { command = { "julia" } } },
          preferred = { "julia" },
        },
        keymaps = {
          send_motion = "<leader>rs",
          visual_send = "<leader>rs",
          send_file = "<leader>rf",
          send_line = "<leader>rl",
          cr = "<leader>r<cr>",
          interrupt = "<leader>r<space>",
          exit = "<leader>rq",
          clear = "<leader>rc",
        },
      })
      -- Quality-of-life: open REPL in a split
      vim.keymap.set("n", "<leader>ro", function() require("iron.core").open_repl() end)
    end
  },

  -- Optional: classic julia-vim niceties (text objects, motions)
  { "JuliaEditorSupport/julia-vim" },

  -- Optional: run tests from Neovim
  {
    "nvim-neotest/neotest",
    dependencies = { "nvim-lua/plenary.nvim", "antoinemadec/FixCursorHold.nvim" },
  },
  -- Community adapter for Julia tests (Pkg.test, Test.@testset)
  { "rouge8/neotest-rust", enabled = false }, -- placeholder to show where adapters go
  -- (search “neotest-julia” and add it here if you want integrated test running)
}
