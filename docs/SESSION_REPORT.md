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

## 2026-10-09

Objectives attempted:
- Repair the Julia toolchain integration after upgrading Julia to 1.13.1 (juliaup `release`).

Workspace/target: `~/.config/nvim/init.lua`, `~/.zshrc`, `~/.bashrc`, `~/.julia` (depot).

Code/config changes made:
- LSP: replaced the `julials` (LanguageServer.jl via `--project=@v1.12`) config with `jetls` (`~/.julia/bin/jetls serve`); `vim.lsp.enable` now lists `jetls`.
- Formatter: replaced `julia_fmt_fast` (JuliaFormatter via `--project=@v1.12`) with the `jlfmt` Pkg app, reading stdin with `--config-dir $DIRNAME --stdin-filename $FILENAME` so project `.JuliaFormatter.toml` applies.
- DAP: `nvim-dap-julia` adapter now runs its `scripts/server.jl` under shared env `@nvim-dap-julia` (the plugin's bundled Manifest is resolved for Julia 1.10 and fails to precompile JuliaInterpreter on 1.13).
- Shell: `~/.julia/bin` prepended to PATH in `.zshrc` and `.bashrc`.
- Julia depot: installed apps `jetls` (rev `release`, version 2026-10-08) and `jlfmt` (JuliaFormatter 2.14.0); added REPLVim to `@v1.13`; created `@nvim-dap-julia` with DebugAdapter 3.2.1, JSON, CodeTracking.

Implementation coverage: 100% of the LSP/formatter/DAP/REPL repair; basis: each path smoke-tested below.

Commands and key results:
- `julia --project=@v1.12 -e 'Base.find_package(...)'`: LanguageServer and JuliaFormatter both `nothing` (old config could not have worked).
- Headless nvim on a scratch project: jetls attached, diagnostic `Smoke.undefined_thing is not defined` [JETLS/live], hover returned markdown for `Smoke.f`.
- Headless `:write`: format-on-save turned `f(x,y)=x+y` into `f(x, y) = x+y`.
- DAP: server.jl under `@nvim-dap-julia` accepted a TCP connection after 1 s and answered `initialize` with `success:true`.
- `julia --project=<scratch> -e 'using REPLVim'`: OK via `@v1.13` stacking.

Negative memory:
- conform does not substitute `$DIRNAME`/`$FILENAME` inside `--opt=$X`; jlfmt received the literal `$DIRNAME` and conform silently kept the buffer. Use separate args.
- Running `Pkg.instantiate` inside the nvim-dap-julia checkout fails on 1.13 (stale 1.10 Manifest); don't modify the vim.pack checkout.

Recommendation/checkpoint:
- JETLS is upstream-labelled experimental and executes project code during analysis; do not open untrusted projects. On un-instantiated projects it prompts (Instantiate/Skip) via a message request.
- Fallback if JETLS misbehaves: LanguageServer.jl in a dedicated shared env (e.g. `@nvim-lsp`), not the global env.

Next actions / restart requirements:
- After every Julia minor upgrade: re-run the JETLS and JuliaFormatter `Pkg.Apps.add` commands, re-add REPLVim to the new `@v1.x`, and re-run `Pkg.update` in `@nvim-dap-julia`.
- `@v1.12` still holds GeoInterface, H3, HTTP, JSON3, Lava, Shapefile etc.; not migrated to `@v1.13`.
- Open shells must be restarted (or `rehash`) to pick up `~/.julia/bin`.

Signature: omp (claude-opus-5-5)
