local M = {}

-- Local tools only: install lua-language-server, typescript-language-server
-- (with typescript@6, which includes tsserver), and gopls on PATH.
function M.setup()
	local lua_ls = vim.fn.exepath("lua-language-server")
	if lua_ls ~= "" then
		vim.lsp.config["lua_ls"] = {
			cmd = { lua_ls },
			filetypes = { "lua" },
			root_markers = { ".luarc.json", ".luarc.jsonc", ".git" },
			settings = {
				Lua = {
					runtime = { version = "LuaJIT" },
					diagnostics = { globals = { "vim" } },
					workspace = {
						library = vim.api.nvim_get_runtime_file("", true),
						checkThirdParty = false,
					},
				},
			},
		}
		vim.lsp.enable("lua_ls")
	end

	local ts_ls = vim.fn.exepath("typescript-language-server")
	if ts_ls ~= "" then
		vim.lsp.config["ts_ls"] = {
			cmd = { ts_ls, "--stdio" },
			filetypes = { "javascript", "javascriptreact", "typescript", "typescriptreact" },
			root_markers = { "tsconfig.json", "jsconfig.json", "package.json", ".git" },
			-- Let project TypeScript win; use the global JS server otherwise.
			init_options = {
				tsserver = { fallbackPath = vim.fn.exepath("tsserver") },
			},
		}
		vim.lsp.enable("ts_ls")
	end

	local gopls = vim.fn.exepath("gopls")
	if gopls ~= "" then
		vim.lsp.config["gopls"] = {
			cmd = { gopls },
			filetypes = { "go", "gomod", "gowork", "gotmpl" },
			root_markers = { "go.work", "go.mod", ".git" },
		}
		vim.lsp.enable("gopls")
	end
end

return M
