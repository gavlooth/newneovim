## 2026-03-28

Objectives attempted:
- Audit the active Neovim config for startup failures, runtime workflow bugs, and stale or risky configuration.
- Land fixes for the startup break, Julia project-root detection, and secret handling issues found in the audit.

Code/config changes made:
- Updated `init.lua` so the local Omni plugin is no longer injected into `runtimepath` during general startup.
- Changed Omni loading to be filetype-scoped and guarded with `pcall`, preventing a broken local Omni checkout from crashing unrelated Neovim sessions.
- Fixed Julia project-root detection to accept `.git` directories as root markers instead of restricting the search to files.
- Removed stale config for disabled markdown live-preview and an orphaned `telescope-fzf-native.nvim` build hook.
- Rewrote `local.lua` DB setup to read URLs only from environment variables, removing plaintext fallback credentials.

Experiment commands and key metrics:
- `nvim --version | head -n 5`
  Result: `NVIM v0.12.0-dev-2435+g18c5f06c9f`
- `nvim --headless '+qa'`
  Result before fix: startup emitted a hard Lua error from the locally injected Omni plugin:
  `.../omni/treesitter.lua:129: attempt to call field 'get_parser_configs' (a nil value)`
- `nvim --headless '+qa'`
  Result after fix: clean exit with status 0.
- `nvim --headless '+lua print(vim.inspect(vim.fs.find({"Project.toml", ".git"}, {upward=true, path=vim.fn.getcwd(), limit=1})))' '+qa'`
  Result after fix: root search resolves the repo marker at `/home/heefoo/.config/nvim/.git`.
- `git ls-files --error-unmatch local.lua`
  Result: `local.lua` is currently untracked.
- `git status --short`
  Result: worktree was already dirty before the fix; changes were applied without reverting unrelated files.

Best current checkpoint/config recommendation:
- Keep Omni lazy and filetype-scoped unless the upstream local Omni plugin is updated to a version that is known-good with the current Neovim treesitter API.
- Keep DB connection URLs in environment variables only; if a local secret file is ever reintroduced, keep it outside the repo and avoid embedded fallback credentials.
- Treat repo-level `.git` directories as valid Julia root markers for REPL/project workflows.

Unresolved issues and next actions:
- Omni may still fail when editing Omni buffers until the plugin itself is updated for the current treesitter API; the difference now is that it no longer breaks all startup paths.
- Any DB entries not exported in the shell environment will now be absent from `vim.g.dbs` by design and should be restored through environment configuration, not local plaintext defaults.

Signature: Codex (GPT-5)
