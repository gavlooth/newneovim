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

## 2026-10-10

Objectives attempted:
- Make the Julia send-to-REPL keys work, under the `<leader>e` prefix the user chose after trying `<leader>j` and `<leader>r`.

Workspace/target: `~/.config/nvim/init.lua`, `lua/heefoo/julia_repl.lua`, `doc/heefoo-julia.txt`, `pack/vendor/start/julia-repl-vim/`.

Code/config changes made:
- `send_selection`/`send_current_form`/`send_textobject` fed `<Plug>(REPLSendVisual-julia)`, which nothing defines, so they did nothing. Visual sends now use `<Esc>` + `:JuliaREPLSendRegion`.
- `<leader>ee` used `vab` (inside parentheses), which is empty outside `(...)`. It now sends the innermost Tree-sitter statement (child of source_file or `block`) as a line range. `get_root_form_range` shares the same `get_form_range` walker.
- Connecting needed `.replvim-port`, but `~/.julia/repl_vim.jl` never writes it, so connect and the 16 s autoconnect timer always failed. Port is now `.replvim-port` > `g:heefoo_julia_repl_port` > 2345. The timer is removed; `send_with` connects lazily per buffer (`b:julia_repl`) through `:JuliaREPLConnectHere`.
- Eval maps: `<leader>e{e,l,b,r,f,i,c,o,a,k}` plus visual `ee`; `<leader>j*` is REPL control only.
- Patched julia-repl-vim `on_data` line framing. Every list item after the first is a new line; the old code joined back-to-back JSON replies, which produced `E474: Trailing characters` on each send.

Implementation coverage: 100% of the eval keys; basis: all exercised against a live REPLVim server.

Commands and key results:
- Detached tmux `julia -i -e 'using REPLVim; @async REPLVim.serve(2399)'` and headless nvim feeding `<Space>el/ee/ef/eo/er/eb` and `V<Space>ee` on a scratch file. All 9 sends evaluated in the REPL (indented statement → `202`, on `end` → whole function, multi-line paren expr → `404`). After the plugin patch, `:messages` has no errors.

Negative memory:
- julia-vim does not expose an `aj` map that `maparg` can see, so the `vaj` fallback never ran either.

Unresolved / next actions:
- julia-repl-vim is now vendored at `pack/vendor/start/julia-repl-vim/` (upstream 49dc503 + `on_data` fix, documented in its README). It was removed from `vim.pack.add` and uninstalled with `vim.pack.del`, so `:PackUpdate` no longer touches it. Live test after the move (port 2398): runtime files resolve only to the vendored copy, `el`, visual `ee`, and `ee` inside `module` evaluated, and no errors. Upstream changes must now be merged by hand.
- The connection is still per buffer, so each Julia buffer connects on its first send.
- Running nvim instances must be restarted to pick up the new maps (`:source` does not re-fire FileType).

Signature: omp (claude-opus-5-5)

## 2026-10-10 (Julia REPL setup review)

Objective: evaluate the Julia REPL/eval setup for pain points (investigation only; no code changed).

Method: a real nvim UI in tmux driven by `tmux send-keys`, plus headless nvim and a raw TCP client against throwaway REPLVim servers (ports 2395-2398); the user's 2345 REPL was not touched.

Confirmed pain points (ranked):
1. A fixed port collides. `~/.julia/repl_vim.jl` always serves 2345; a second REPL's `@async serve()` fails silently (no log line), and lazy connect then sends that project's code to the other REPL.
2. Sending while the float is hidden leaves INSERT mode in the source buffer: `JuliaReplTerm float` reshow runs `startinsert`, then `send_with` returns to the origin window.
3. The first send with no REPL running is lost (`unable to connect`, the server is not up yet), and focus jumps into the new terminal in INSERT mode.
4. Sends evaluate in `Main`. `ee` on `hello` inside `module Demo` gives `isdefined(Main,:hello)=true`, `Demo` undefined. Revise 3.17.2 is in `@v1.13`, but no `startup.jl` loads it.
5. `ee` on a docstring sends only the string literal, not the documented definition.
6. Dead or no-op code: `provider`/`register_provider` (never called with opts), `reopen_existing_repl`, `maybe_show_float`, unused `origin_pos`/`repl_win`. `:JuliaReplAutoShow` has no effect because `send_with` always calls `ensure_visible`.
7. With the plugin vendored, the `<leader>e` global-map cleanup (BufEnter/VimEnter autocmds) could be replaced by deleting the two `nmap/xmap <leader>e` lines in the vendored `plugin/julia-repl.vim`.

Negative memory: headless nvim + terminal job stalls the terminal's output after `sleep()` and hangs when `vim.wait` returns. That is a harness artifact; the real UI and raw TCP client queue sends while the REPL is busy correctly.

Next actions (pending user choice): per-project port (serve on port 0, write `.replvim-port`) to fix 1; drop `startinsert` on send-triggered reshow (2); retry connect until ready, keep focus (3); Revise + `using <Pkg>` workflow or eval in the file's module (4).

Signature: omp (claude-opus-5-5)

## 2026-10-10 (Julia REPL bug fixes)

Objective: fix review bugs 1-4 (port collision, hidden-float INSERT, lost first send, Main-scoped module sends). The user chose "both" (Revise + module-aware sends) for bug 4.

Workspace/target: `lua/heefoo/julia_repl.lua` (send/connect pipeline rewritten), `init.lua` (REPL launcher), `doc/heefoo-julia.txt`, `~/.julia/repl_vim.jl`, new `~/.julia/config/startup.jl`, `~/.gitignore`.

Changes:
- Port: `repl_vim.jl` uses `listenany(localhost, 2345)` and writes `<active project dir or pwd>/.replvim-port` (removed at exit, only if still ours). nvim reads `.replvim-port`, then `g:heefoo_julia_repl_port`; the implicit 2345 fallback is removed. `.replvim-port` is in the global `~/.gitignore`.
- Sends capture text at keypress (`send_region`, `getregion` for visual, Tree-sitter ranges) and deliver via `julia_repl_send` in `nvim_buf_call`. If not connected: queue, TCP-probe the resolved port every 250 ms (60 s), start the nvim-hosted REPL with `enter=false` if none is running, then connect and flush.
- `julia_open_repl_terminal(layout, enter)`: no focus/`startinsert` when `enter=false`; `jobstart(..., {term=true})` inside `nvim_buf_call`; split uses `botright 15new` (before, it could turn the source buffer into the terminal). Provider (`open`/`show`/`is_running`) registered from init.lua; dead provider code removed. `:JuliaReplAutoShow` now gates the reshow on send.
- Module scope: rows strictly inside `module X` are sent as `include_string(isdefined(Main,:X) ? X : (@warn ...; Main), "<escaped>")`; `\`, `"`, `$` are escaped. `startup.jl` loads Revise when interactive.

Verification (real nvim UI in tmux, default REPL command, user's REPL holding 2345):
- First `el` with no REPL: focus stayed NORMAL in `Demo.jl` for the whole startup (3 runs). Code arrived (`2`). Port file `127.0.0.1:2346`.
- Hidden float + `el`: NORMAL in `Demo.jl`, code delivered.
- After `using Demo`: `(isdefined(Main,:Revise), Demo.hello("x"))` = `(true, "Hello, x")`. Edit to `Hi` + `ee` gives `("Hi, x", false)`, so Demo updated and Main is untouched. `ef` and visual `ee` were sent wrapped. Without `using Demo`, the warning plus Main fallback works.

Negative memory:
- The readiness TCP probe registers as a REPLVim client (an extra "REPL client connected" log line); it is harmless (0% CPU).
- A test package with top-level code after `end` fails to precompile.
- Killing a test nvim with a modified buffer leaves a swap file whose prompt eats keystrokes; use `nvim -n` in tests.
- One early run showed INSERT `[No Name]` after startup; it did not reproduce in 3 runs plus a WinEnter/ModeChanged trace.

Unresolved / next:
- The user's pre-existing REPL on 2345 has no `.replvim-port`; restart it (or set `g:heefoo_julia_repl_port`).
- Review items 5 (docstring `ee`) and 7 (delete the vendored global `<leader>e` maps instead of the autocmd cleanup) are not done.

Signature: omp (claude-opus-5-5)
