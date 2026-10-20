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

## 2026-10-10 (Per-project hosted Julia REPLs and stale ports)

Objective: finish and verify per-project hosted REPLs and dead-pid port-file detection without redesigning the Julia workflow.

Workspace/target: `~/.config/nvim/init.lua`, `lua/heefoo/julia_repl.lua`, `doc/heefoo-julia.txt`, `docs/SESSION_REPORT.md`, the vendored `pack/vendor/start/julia-repl-vim/` runtime, and `~/.julia/repl_vim.jl` (outside the nvim jj repository).

Changes:
- Retained the implemented root-keyed hosted REPL state and root-aware provider calls. Each project keeps its own terminal/job; only one float is visible, titled `Julia REPL: <project name>`.
- Retained the implemented `127.0.0.1:<port> <pid>` port-file writer; `resolve_port` now rejects legacy pid-less files and malformed pids as stale, as well as dead pids, with `g:heefoo_julia_repl_port` as the only fallback. The Julia writer was already updated before this verification pass.
- Real-UI testing found another per-project defect: after A/B/C connected, sending B's line reshown B's float but evaluated in C. The vendored plugin's socket channel was global. Localized the socket, response callbacks (request IDs are per connection), request data, and helper closures in `lua/julia-repl.lua:15-92`; this also makes close/help operate on their own connection.
- Updated the vendoring README and provider signature comments. Documented per-project terminals, single visible float, project-name titles, pid-bearing port files, stale-file ignoring, normal-exit removal, and source-buffer focus on autoshow.
- Regenerated help tags with `nvim --headless -c 'helptags ~/.config/nvim/doc' -c 'qa!'` (exit 0; no output).

Verification (repeated after the socket fix):
- Fixtures A/B/C were valid no-dependency packages under `/tmp/julia-repl-ui-SyADmJtz`, each instantiated with `Pkg.instantiate()` and a Manifest.toml. Used one real nvim in detached tmux session `julia-repl-ui-SyADmJtz`, started with `nvim -n --listen ... A/send.jl`; drove actual Space-leader keys and queried state through `--remote-expr`.
- Headless Julia-file startup exited 0 without displayed errors. `:map <leader>e` listed buffer-local normal `ee/el/eb/er/ef/ei/ec/eo/ea/ek` and visual `ee`.
- First sends in A then B produced two terminals. A's port file was `127.0.0.1:2345 1569612`; B's was `127.0.0.1:2346 1574552`. Their terminal output contained `UI_PROJECT_A_SYADMJTZ` and `UI_PROJECT_B_SYADMJTZ`, respectively, with neither marker in the other REPL.
- Startup focus: 65 observations over approximately 26 seconds for each of A/B/C all reported mode `n` and that project's `send.jl` in source window 1000. The ModeChanged/BufEnter/WinEnter trace was empty during each startup.
- C began with `127.0.0.1:2345 999999`, pointing at A's live port. `uv.kill(999999, 0) ~= 0` was true, `resolve_port(C) == nil` was true, and the global fallback was unset. C started its own terminal and rewrote its file to `127.0.0.1:2347 1578671`; only C printed `UI_PROJECT_C_SYADMJTZ`.
- In B, `:JuliaReplTerm hide` left no REPL floats, mode `n`, buffer `B/send.jl`. Sending line 2 reshown exactly B's float (`Julia REPL: B`, window 1029), kept source window 1000 in mode `n`, and printed `UI_PROJECT_B_RESHOW_SYADMJTZ` only in B. No focus/mode trace events occurred. A's subsequent reshow/send likewise printed its marker only in A.
- With A's float visible and B's source current in mode `n`, `<leader>jt` replaced A's float with B's single float, title `Julia REPL: B`, window 1035. Current buffer was B's terminal, current window 1035, mode `t`; all three REPL processes were still alive.
- Typed `exit()` normally in B, C, then A. Each project's `.replvim-port` disappeared after its exit, its hosted terminal was removed, and focus returned to that project's source in mode `n`.
- Quit nvim normally. `tmux has-session -t julia-repl-ui-SyADmJtz` reported no such session; removed the complete fixture directory (including the socket/probe). Confirmed the directory absent and all three test REPL pids dead. Both test runs used `-n`, so no swap files were created; no user tmux sessions/processes were killed.

Negative memory:
- INSERT `[No Name]` can be JETLS's Snacks selection prompt for an uninstantiated environment, not a REPL focus bug. Give fixtures name/uuid/version and instantiate them before opening nvim.
- Count REPL floats, not all floating windows: the temporary Snacks notification for `Julia REPL hidden` is also an editor-relative float.
- First sends alone do not prove multi-project socket isolation: revisit an earlier connected buffer after another project's connection is established.
- Keep vendored connection channels and callback registries local; per-buffer connection objects are insufficient when closures reference a shared global channel.

Unresolved / next:
- No unresolved acceptance failures. Restart existing nvim instances to load the hosted-state and vendored socket fixes.
- jj: split this task's six-file delta into new child change `mzuxzosv`, restoring parent `ozvsqsql` from baseline commit `e8a127865f24` (the working-copy commit at describe operation `18f109d0c47d`) while preserving descendant content. The parent retains its existing description; the child description is `Julia REPL: per-project hosted REPLs, ignore stale port files`.

Signature: omp (JuliaReplMultiProject / GPT-6.1)

## 2026-10-10 (Julia result HUD, inline results, and hidden startup)

Objective: add Conjure-style results while keeping sends at the real REPL prompt, and allow a HUD-only workflow with the hosted REPL terminal hidden.

Workspace/target: `~/.config/nvim/lua/heefoo/julia_repl.lua`, `init.lua`, `doc/heefoo-julia.txt`, `docs/SESSION_REPORT.md`. Created child change `tomyllvr` with `jj new` before editing, parent `mzuxzosv`. No vendored client, Julia server, Revise, plugin, or code-scoping changes.

Spike (throwaway tmux REPL, Julia 1.13.1, Python newline-delimited JSON client):
- `input("sleep(2); 41+1")` returned `{ok=""}` after 3.039 s including first-call compilation; the following `eval("ans")` returned `42`, matching the terminal. Input therefore completes after evaluation, not just insertion.
- `err` is a `Base.ExceptionStack`; a success leaves it unchanged, and repeated `error("boom")` calls create different stack objects. Holding the prior object and comparing reference identity avoids objectid collisions/reuse and handles repeated errors without stale-error display.
- Crucially, Julia skips rebinding `err` for trivial errors: parse errors and undefined names were visible in the terminal while `err` remained stale. `Base.active_repl.waserror` detected them. Approved behavior: show an honest `!! error (details in the REPL terminal)`; add `<leader>jt to view` when auto-show is off. No frontend hook or rerun of code.
- `include_string(SpikeMod, "f() = 42")` updated `ans` to `f (generic function with 1 method)`, matching the REPL display.
- `nothing` gave empty eval output; `99;` suppressed terminal output but still set `ans` to `99`. A 10×10 matrix returned the same 11-line text as the terminal; a 260-character string returned its full quoted representation.
- A fixed query returning `Text(REPLVim.JSON3.write(...))` produced raw JSON text in the eval response, without Julia string-representation quoting.

Changes:
- Each captured send keeps its source region/window and log anchor through startup queues. Per-project delivery queues serialize the connection's fixed pre-query, unchanged `input(code, callback)`, and fixed post-query of `ans`/`err`. The pre-query holds `err` in the REPLVim executor task's task-local storage, without creating Main bindings or changing `ans`.
- Results are appended directly below their own logged code block as fenced text; extmark anchors preserve pairing when several sends are queued. Full output is retained. Clearing the log invalidates pending log entries.
- A non-focusable top-right HUD shows `=>` values / `!!` errors, with ErrorMsg highlighting, at most 80 columns × 12 lines and ellipsis truncation. Source CursorMoved/InsertEnter/BufLeave hides it and prevents a pending evaluation from restoring it after movement.
- Namespace `heefoo_julia_result` holds end-of-line annotations on the last sent line. Overlapping sends or edits anywhere in the sent region invalidate them, including results still pending. Edits before a region shift its tracked coordinates.
- `vim.g.heefoo_julia_hud` and `vim.g.heefoo_julia_inline` default true; `:JuliaReplHud [on|off]` controls the HUD. `nothing` is omitted from HUD/inline and recorded as `=> nothing` in the log; semicolon-suppressed values are captured.
- Extended the hosted-terminal provider with `hidden`: auto-show off starts the job and retained terminal buffer without opening a window, even on the first send. `<leader>jt` / `:JuliaReplTerm` still shows the history on demand. Buffer-local `<leader>ja` calls `:JuliaReplAutoShow` to toggle and notify; existing `j{c,t,s,r,f,h}` controls remain distinct.
- Help documents the capture semantics, limits, lifecycle, toggles, hidden-start workflow, `nothing`/semicolon behavior, and Julia's discarded-error-text limitation.

Verification (real nvim UI in uniquely named detached tmux, actual Space-leader keys, RPC inspection):
- Fixture `/tmp/julia-hud-ui-1010-9ae7` was a valid named/uuid/version Demo package, instantiated before nvim. Launched `nvim -n --listen ... --cmd 'let g:heefoo_julia_repl_autoshow = v:false' .../send.jl`; checked `tmux has-session` before every key send.
- First queued `<leader>el` on `x = 40 + 2`, with no REPL running and auto-show off: 8 RPC observations over 2.52 s all had source window 1000, mode `n`, and zero REPL windows. One hidden terminal retained `julia> x = 40 + 2` and `42`. HUD window 1005 was non-focusable and contained `=> 42`; namespace annotation was on row 0 with `=> 42`; the code's log block was immediately followed by fenced `=> 42`.
- `<leader>jt` then showed terminal window 1008 in mode `t`, retaining the first send/history. Hiding it and `<leader>ja` enabled auto-show; resending `x = 40 + 2` reshown the REPL float while the HUD/inline still showed `=> 42`, with source window 1000/mode `n` unchanged.
- `<leader>el` on `error("boom")`: HUD first line `!! boom`, six lines including stacktrace, ErrorMsg Normal/border highlight; row 1 inline was `!! boom`/ErrorMsg; its log included the error/stacktrace. Following `x + 1` showed `=> 43` in HUD and row 2 inline, not the stale error. Both stayed in source window 1000/mode `n`.
- After actual `using Demo`, `<leader>ee` inside `module Demo` on `hello() = 42` produced `=> hello (generic function with 1 method)` in the HUD/inline. The terminal showed the unchanged `include_string(...)` wrapper and matching method result.
- `sleep(2); 1+1`: at 0.710 s there was no HUD/result for that line; `=> 2` appeared after 2.186 s in HUD and row 7 inline. Before/after state was source window 1000/mode `n`.
- Cursor movement removed the result HUD. Entering Insert mode hid it; editing the evaluated line removed its inline mark. Leaving Insert mode via C-c restored mode `n`. Moving during a slow evaluation prevented a late HUD, while its inline result still appeared; editing during a slow evaluation prevented both stale displays.
- `:JuliaReplHud off`, then a fresh send, left no result HUD while row 2 still acquired `=> 43`. The inline global disabled new inline results independently while HUD/log still received `=> 222`.
- With auto-show off, parse/undefined-name errors showed `!! error (details in the REPL terminal); <leader>jt to view` with no REPL windows; a following success recovered `=> 43`. `<leader>ja` was observed flipping false→true→false in mode `n`. RPC map inspection showed all seven `j{a,c,t,s,r,f,h}` mappings buffer-local and distinct.
- Extra cases: `99;` showed `=> 99`; `nothing` had no HUD/inline and log `=> nothing`. A 260-character result truncated HUD/inline to 80 display cells with ellipsis while log retained 265 characters including prefix/quotes. A 40×25 matrix capped the HUD at 80×12 with final `…`, while its log kept 41 result lines.
- Rapid `sleep(2);111` then `222` sends retained distinct inline `=> 111` / `=> 222` and paired log blocks; latest HUD was `=> 222`. Clearing the log during a pending send left only the log header while HUD/inline still received its result.
- `nvim --headless -n <fixture>/send.jl -c 'qa!'` exited 0 with no output/errors.
- Cleanup: typed `exit()` in the test terminal, observed its buffer removed and source mode `n` restored; port file disappeared and pid 1881325 was dead. Quit test nvim, confirmed both UI/spike tmux sessions absent, and removed the complete `/tmp` fixture directory. No swap files (`-n`) or user sessions were touched.

Negative memory:
- Do not use err/objectid alone on Julia 1.13: trivial exceptions are deliberately not saved in err. The `waserror` flag plus retained-reference check is necessary.
- First error rendering can include Julia compilation latency; await the target annotation rather than sampling after a fixed short sleep. Distinguish the result HUD (editor-relative, NE anchor, non-focusable) from JETLS/Noice notification floats.
- A rapid tmux Escape followed by more keys can still leave the editor in Insert mode while escape decoding/completion settles; C-c plus an RPC mode check made edit tests deterministic.
- During repeated editing, julia-vim's unrelated `LaTeXtoUnicode#Init` InsertEnter handler emitted E716/E121 about missing `rhs`. Result invalidation still worked; this handler was not modified.

Unresolved / next:
- No failed result-display or hidden-start acceptance items. Julia-discarded trivial-error details must be viewed in the terminal, as documented and approved.
- The LaTeXtoUnicode InsertEnter errors are outside this change's scope. Restart existing nvim instances to load the new Lua module/provider/keymap; run the documented helptags command to index the new help tag.

Signature: omp (JuliaReplHud / GPT-6.1)

## 2026-10-10 (Julia HUD visibility after pending cursor movement)

Objective: reproduce the missing HUD with terminal auto-show off, fix only its lifecycle, and verify actual UI result visibility and dismissal.

Workspace/target: `~/.config/nvim/lua/heefoo/julia_repl.lua`, `doc/heefoo-julia.txt`, `docs/SESSION_REPORT.md`. Created child change `kruntoyp` with `jj new` before editing; parent `nyqzxpzs` remains the default-auto-show-off change. Sending, module scoping, result capture, logging, and inline edit-invalidation logic are unchanged.

Reproduction and root cause:
- Used the default config, with no auto-show override: RPC reported `heefoo_julia_repl_autoshow=false`, `heefoo_julia_hud=true`, source window 1000, Normal mode. Both before/after runs used real `nvim -n --listen ...` in detached tmux session `julia-hud-lifecycle-8718e9e4`, with actual Space-leader keys and `tmux has-session` before every key send.
- Fixtures `steady` and `startup_move` under `/tmp/julia-hud-lifecycle-8718e9e4` were named/uuid/version packages with source modules and were instantiated before opening nvim. Each cold-start case had no hosted REPL for its project.
- The results were captured correctly, including inline annotations. The HUD autocmd incorrectly marked every pending region in the source window `hud_allowed=false` on CursorMoved/InsertEnter/BufLeave. `show_hud` then rejected the completed result.
- For `ef`, Tree-sitter selection moved the cursor from `[2,0]` to `[4,2]`; the subsequent CursorMoved marked the newly captured function region disallowed. Pressing `j` during evaluation/startup did the same. Cases a/d succeeded without cursor movement; no spontaneous CursorMoved from startup notifications or HUD opening was observed in those cases.

Before/after RPC evidence (H = result HUD window, N = notification window; HUD buffer 7 was reused):

| Case | Before floating windows | Before HUD buffer / visibility | After floating windows | After visible HUD buffer content |
| --- | --- | --- | --- | --- |
| a: warm `el`, `x = 40 + 2`, untouched | H1008 | `=> 42`, visible | H1009 | `=> 42` |
| b: `ef` on `function hud_fixture_fn() ... end` | none | retained `=> 42`, hidden; inline had the function result | H1011 | `=> hud_fixture_fn (generic function with 1 method)` |
| c: `el`, `sleep(3); 7`, then `j` while waiting | none | retained `=> 42`, hidden; inline had `=> 7` | H1013 | `=> 7` |
| d: first `el`, no REPL, untouched | H1005 + N1002/N1003/N1004 | `=> 42`, visible | H1005 + N1002/N1003/N1004 | `=> 42` |
| e: first `el`, no REPL, `j` during startup | N1009/N1010/N1011, no HUD | retained `=> 42`, hidden; inline had `=> 42` | H1018 + N1015/N1016/N1017 | `=> 42` |

The notification buffers contained `Julia REPL started in <fixture/project>`, `Julia REPL starting; the code will be sent when it is ready.`, and `julia-repl: connected to Julia REPL at localhost:2347` (steady) / `2348` (startup_move). They were not result HUDs. HUD RPC configs were editor-relative, NE anchored, non-focusable, zindex 60; no hosted REPL terminal window was open at result inspection.

Changes:
- Removed pending-item HUD permission/source-window state. Valid nonempty results now show the enabled HUD in whichever window is current when the result arrives, including after switching buffers/windows.
- The HUD records that window's cursor position when opened. Only actual subsequent cursor-position changes dismiss it on CursorMoved; unchanged-position/delayed events cannot immediately hide a new HUD. InsertEnter/BufLeave in that window still dismiss it.
- Retained `item.valid` and all existing region/edit tracking. Edited pending regions still suppress both stale inline and stale HUD results.
- Help now says terminal auto-show is off by default, `<leader>ja` toggles it, and `<leader>jt` shows the terminal. Documented the current-window HUD policy, movement-after-arrival dismissal, and stale-edit suppression.

Verification:
- Re-ran a-e after the fix with the exact values shown above. Each HUD stayed visible for an additional one-second idle observation in source window 1000 / Normal mode. Explicit unchanged-position CursorMoved kept each visible; the next actual `j` hid each. Fresh equivalent sends for all five cases were also dismissed by actual InsertEnter, then C-c returned to Normal mode.
- Pending edit: sent `sleep(3); 9`, then inserted `#` on that line during evaluation. The log received `=> 9`, but RPC showed no HUD floats and no inline mark on the edited row 6. Editing the already-annotated `x = 40 + 2` also removed its inline mark.
- Current-window policy: sent `sleep(3); 7` from buffer 10/window 1000, then opened another buffer in window 1023 during evaluation. HUD window 1024 displayed `=> 7` while buffer 1/window 1023 was current. BufLeave from that current window hid it.
- `nvim --headless -n /tmp/julia-hud-lifecycle-8718e9e4/steady/send.jl -c 'qa!'` exited 0 with no output/errors.
- Regenerated tags with `nvim --headless -c 'helptags ~/.config/nvim/doc' -c 'qa!'`: exit 0, no output; help tag names did not change.
- Cleanup: sent `exit()` only to the four test-hosted REPLs across the two runs. All terminal buffers and both port files disappeared; pids 150700, 154624, 161779, and 166417 were confirmed dead. Quit both test nvim runs; the named tmux session was absent. Removed the complete fixture directory/socket. No user sessions were killed and `-n` avoided swap files.

Negative memory:
- Tree-sitter textobject selection can emit CursorMoved after a send is captured even without an explicit user movement key. Do not use cursor events to revoke pending HUD delivery.
- A hidden HUD buffer retaining an old result is not evidence that the new result appeared: inspect its actual floating window and buffer content together.

Unresolved / next:
- No failed acceptance items. Restart existing nvim instances to load the lifecycle fix.

Signature: omp (JuliaHudVisibility / GPT-6.1)

## 2026-10-10 (Julia buffers: command-line Tab completion)

Objective: the user reported that command-line autocomplete and `<Tab>` don't work.

Cause: in Julia buffers, julia-vim's LaTeX-to-Unicode installs a buffer-local `cnoremap <Tab> LaTeXtoUnicode#CmdTab` (`autoload/LaTeXtoUnicode.vim:558`). It shadows blink.cmp's global cmdline `<Tab>` (show/select), so no blink menu opened. `:set wild<Tab>` only got the builtin insert, and the noice cmdline gave no list. In non-Julia buffers it already worked.

Change: `init.lua` sets `vim.g.latex_to_unicode_tab = "insert"`, which keeps LaTeX `<Tab>` (and `latex_to_unicode_auto`) in Insert mode and drops the command-line map.

Verification (real nvim UI in tmux, Julia buffer): `verbose cmap <Tab>` shows only blink.cmp; `:set wild<Tab>` opened `blink-cmp-menu` and a second Tab moved `wildchar` → `wildcharm`; insert `\alpha<Tab>` → `α`; no errors in `:messages`.

Unresolved: none for this. Trade-off: no LaTeX substitution on the `:`/`/` command line (`\alpha` stays literal there).

Signature: omp (claude-opus-5-5)

## 2026-10-11 (Julia HUD styles, full-result focus, and stacktrace navigation)

Objective: bring the Julia result HUD/log closer to Conjure while preserving the minimal HUD default, existing evaluation/capture/scoping, and normal HUD hide/stale rules.

Workspace/target: `~/.config/nvim/lua/heefoo/julia_repl.lua`, `init.lua` (buffer-local keymaps only), `doc/heefoo-julia.txt`, `docs/SESSION_REPORT.md`. Ran `jj new` before editing, creating child change `rvqmlxtq` of the described LaTeX-Tab change `vkpvsqxv`. No plugins, stdout capture, REPL server/client, send, or module-scoping changes.

Changes:
- Added `vim.g.heefoo_julia_hud_style`, default `"minimal"`, and `:JuliaReplHud style minimal|log`; `on|off` and no-argument toggling remain available. Log style includes the sent code (three-line preview plus `# …` when needed) and result, with the same NE anchor, non-focusable normal display, 80x12 caps, and dismissal lifecycle.
- Both HUD styles use the Julia Tree-sitter parser. Separate included regions omit the non-Julia `=> `/`!! ` prefix without changing the visible minimal result. Error first lines use ErrorMsg; remaining result/stacktrace lines use Comment at priority 300.
- Log output now has a visible `**=> Result**` / `**!! Error**` heading and a fenced Julia block containing the unmodified full result text. Existing extmark anchors still pair each result with its sent code. Error highlighting has a separate namespace, also cleared by log clear.
- Added distinct buffer-local Julia keys `jl` (horizontal log split), `jv` (vertical), `jL` (new tab), `ep` (re-show the globally last-arriving result), and `jH` (focus a visible HUD). Existing-key searches found no clashes for these keys; RPC confirmed their buffer-local mapping descriptions.
- Every log-opening key focuses the last line and reuses a log window already visible in the current tab, regardless of the requested layout. Source windows are remembered per log window, including across tabs.
- Focusing the HUD installs the full, untruncated code/result content while retaining its window-size caps. Scrolling/yanking work normally; `q` / `<Esc>` close it and restore the previous window. Normal result delivery remains non-focusable.
- Added log/focused-HUD `gf` / `<CR>` jumps for compact locations, full stacktraces (including frame-description lines), and `[inlined]` locations. Expands `~`; queries Julia on PATH once for its Sys.BINDIR-relative base directory and caches it. REPL frames and missing files report why they cannot be opened.
- Help covers styles/options, highlighting, layouts/reuse, re-show/focus, source jumps, and a complete keymap table. Regenerated help tags with `nvim --headless -c 'helptags ~/.config/nvim/doc' -c 'qa!'`: exit 0, no output.

Verification (real UI, actual Space-leader keys and `gf`/Enter, RPC state inspection):
- Used uniquely named detached tmux session `julia-hud-conjure-lD6NFmJ2` at 140x45, running `nvim -n --listen /tmp/julia-hud-conjure-lD6NFmJ2/nvim.sock .../send.jl`. Checked `tmux has-session` before every key send. The Demo fixture had a valid name/uuid/version Project.toml, was instantiated before nvim, and defined `boom()` with `error("HUD fixture boom")` at `src/Demo.jl:3`.
- **Default minimal:** unconfigured style reported `"minimal"`; first `<leader>el` on `40 + 2` produced exactly `["=> 42"]` in HUD window 1005, width 5 / height 1, NE/editor-relative, focusable=false, zindex=60. Source window remained 1000 in Normal mode.
- **Log style/highlighting:** the style command changed that HUD to `["40 + 2", "", "=> 42"]` (window 1008, 6x3). Tree-sitter captures at the code and result numbers both reported language `julia`, capture `number`; the log result's `42` likewise had a Julia number capture inside its Julia fence. Sending the five-line `begin ... end` form produced three code lines, `# …`, a blank, and `=> 42`.
- **Error appearance:** actual `using Demo; Demo.boom()` produced code plus `!! HUD fixture boom`, Stacktrace, Base/Demo frames, and a REPL frame. HUD/log extmarks showed ErrorMsg on the first error line and Comment on every following stacktrace line, priority 300; ErrorMsg's active theme had red background 9445408, Comment dim foreground 9459492. The log displayed a separate `!! Error` heading and full Julia-fenced stacktrace.
- **Log keys/layouts/reuse:** `jl` focused window 1011 at `[15,0]` (last line 15), with `winlayout()` showing a `col` containing source 1000 and log 1011. Returning to source and repeating `jl` reused 1011 with the same two windows. `jv` focused 1016 with a `row` layout; repeat reused 1016. `jL` created a second tab with log 1019 at its last line. Opening a source split in that tab and repeating `jL` reused 1019 and kept the tab count at two.
- **Re-show/lifecycle:** an actual `j` hid the HUD; `ep` restored the same result non-focusably. After the matrix result, switching to `other.jl` and pressing `ep` showed that globally latest matrix in the other buffer. Next movement hid it. Explicit unchanged-position CursorMoved kept the re-shown HUD; actual InsertEnter and BufLeave from its recorded source window hid it. `Hud off` closed it and prevented `ep` from showing it; `Hud on` plus `ep` restored it.
- **Full focused result/yank/return:** `rand(30,5)` produced a normal 12-line HUD ending in `…`. `jH` entered the same window 1026 in Normal mode with focusable=true, width 54 / height 12, and all 33 buffer lines (code + blank + the complete 31-line matrix result). `Gyy` yanked the actual final matrix row at row 33; `ggVGy` yielded a 33-line register, equal to the buffer's line count. `q` closed the HUD and returned to source window 1000 / `send.jl`. Focused error-HUD Escape also closed it and returned to window 1000.
- **Stacktrace jumps:** after the final navigation refinement, log `gf` on `@ Demo /tmp/.../src/Demo.jl:3` opened that file at `[3,0]` in source window 1000. Log Enter on `@ Base ./error.jl:44` opened `/home/heefoo/.julia/juliaup/julia-1.13.1+0.x64.linux.gnu/share/julia/base/error.jl` at `[44,0]`, readonly, in the same source window. Focused-HUD Enter on Demo and `gf` on Base produced those same file/line results and closed the HUD. Log `gf` and focused-HUD Enter on REPL frames stayed in their respective views and visibly reported `Julia REPL stack frames have no file to open.`
- **Additional formats:** an explicitly added compact test line `@ Demo ~/../../tmp/.../src/Demo.jl:3 [inlined]` jumped to the fixture file at line 3. `gf` on the actual full trace's `[2] boom()` description followed its next `@ Demo` line to line 3.
- **Headless load:** `nvim --headless -n /tmp/julia-hud-conjure-lD6NFmJ2/send.jl -c 'qa!'` exited 0 with no output/errors. Final real-UI `:messages` contained only the expected REPL connection message.
- **Cleanup:** sent `exit()` only to the three test-hosted REPL instances across the successive UI runs; pids 587688, 593417, and 602681 were all confirmed dead. The terminal buffers and fixture port file disappeared. Quit nvim; `tmux has-session` confirmed the named session absent. Removed the full `/tmp/julia-hud-conjure-lD6NFmJ2` directory/socket; no user sessions/processes were killed and `-n` avoided swap files.

Negative memory:
- Parsing visible `=> 42` verbatim can prevent the result number's Julia capture. Use separate Julia included regions that exclude only the presentation prefix; keep fenced log result text prefix-free with its marker outside the fence.
- The first Base-file jump exposed the configured Suda smart-edit interception of readable, non-writable Julia installation files: it rewrote the buffer to `suda://`, deleted the original during BufEnter, and triggered Neovim's directory callback before the cursor could reach line 44. Source navigation now loads a readable file buffer and marks Suda's smart-edit check complete for non-writable files, leaving the ordinary readonly buffer and filetype hooks intact; the final log/HUD Base jumps both reached line 44 without errors.
- Opening a split that initially shares the source buffer need not emit BufLeave from the original source window. Lifecycle evidence must distinguish this from changing that source window's buffer, which does emit BufLeave and hides the HUD.

Unresolved / next:
- No failed acceptance items. Restart existing nvim instances to load the module/keymaps; the current minimal HUD remains the default.

Signature: omp (JuliaHudConjure / GPT-6.1)

## 2026-10-11 (Keep hosted Julia crash output)

Objective: retain a hosted Julia REPL's terminal after a non-zero exit, reveal hidden crash output without taking focus, and allow the next explicit open/send to restart it. Normal `exit()` cleanup and evaluation/capture remain unchanged.

Workspace/target: `~/.config/nvim/init.lua`, `lua/heefoo/julia_repl.lua`, `doc/heefoo-julia.txt`, `docs/SESSION_REPORT.md`. Ran `jj new` before editing, creating child change `pnxpxtxz` of the described HUD change `rvqmlxtq`.

Changes:
- Removed the failed-terminal five-second deletion timer. The per-root state now records `dead=true` and `exit_code` on a non-zero exit; the terminal buffer stays valid. A callback from a replaced state cannot affect its replacement.
- A crash reshows that project's float with `enter=false`, regardless of auto-show. A split is left unchanged. The error notification is `Julia REPL crashed (exit N); output kept. <leader>jt or the next send restarts it.`
- The enabled HUD shows `!! Julia REPL crashed (exit N)` through the existing HUD rendering, error highlighting, dismissal, focus, and re-show lifecycle. A notice has no sent-code preview in log style.
- Dead states are not running: the existing open path forgets/deletes their buffers before launching a replacement. The crash hook also retires the dead connection's delivery queue, because julia-repl-vim's socket EOF clears `b:julia_repl` but never completes outstanding input/capture callbacks; otherwise a later send would queue behind the aborted capture forever. Pending startup sends and ordinary send/capture/serialization code are unchanged.
- Kept the zero-exit branch's immediate deferred cleanup; did not add crash-time port-file removal or change the Julia server.
- Help documents crash visibility, retained output, hide/restart behavior, the HUD notice, the auto-show exception, and unchanged normal-exit cleanup.

Verification (real UI, actual Space-leader keys, `--remote-expr` state inspection):
- Used detached tmux session `julia-crash-kept-Crud521H`, 140x45, running `nvim -n --listen /tmp/julia-crash-kept-Crud521H/nvim.sock /tmp/julia-crash-kept-Crud521H/send.jl`. Checked `tmux has-session` before every key send. The fixture had a named/uuid/version Project.toml and `src/CrashKeptFixture.jl`; `Pkg.instantiate()` succeeded before nvim. Each REPL startup was allowed 24 seconds.
- **Open float abort:** `<leader>jt` opened terminal buffer 2/window 1002, pid 965725. Typed `ccall(:abort, Cvoid, ())` in the terminal. The notification buffer contained the exact required message with exit 134, and HUD window 1006 contained `!! Julia REPL crashed (exit 134)`. After an additional ten-second idle wait, buffer 2 and float 1002 still existed; terminal text included `[965725] signal 6 (-6): Aborted`, `gsignal`, and `abort`. Current window remained 1002: no focus move.
- **Hide/restart:** terminal-normal `q` hid that dead float, returned to source window 1000, and kept buffer 2. `<leader>jt` then started pid 970303 in buffer 8/window 1008; buffer 2 was gone and exactly one REPL terminal remained for the root.
- **Hidden-send abort:** returned to source and used its actual `<leader>jh`; no REPL window was present, auto-show was false, and source buffer 1/window 1000 was current in Normal mode. `<leader>el` on fixture line 2 (`ccall(:abort, Cvoid, ())`) crashed pid 970303. After ten seconds, float 1012 showed retained terminal buffer 8 with `[970303] signal 6 (-6): Aborted`, and HUD 1013 showed the crash notice. Current window remained source 1000 in Normal mode.
- **Next-send restart/result:** `<leader>el` on line 3 (`x = 1 + 1`) deleted dead buffer 8 and started pid 975961 in hidden terminal buffer 14. After startup, HUD 1018 displayed exactly `=> 2`, the source had inline `=> 2`, and only buffer 14 was a REPL terminal for the root. Focus remained source window 1000.
- **Normal exit:** showed buffer 14 with `<leader>jt`, confirmed the port file existed, and typed `exit()`. At the 0.5-second inspection there were no terminal buffers or REPL floats, buffer 14 was invalid, `.replvim-port` was absent, and pid 975961 returned ESRCH. Cleanup did not wait five seconds.
- **Split crash:** `<leader>js` started pid 982227 in terminal buffer 19/split window 1021. After direct `ccall(:abort, Cvoid, ())` and a ten-second idle wait, the same split and buffer remained, with no conversion to a float and unchanged current window 1021. State introspection reported `{dead=true, exit_code=134, layout="split", buf=19, win=1021}`. The notification and HUD contained the required crash texts.
- **Log-style notice / Escape:** selected `:JuliaReplHud style log`, restarted the dead split with `<leader>jt`, and crashed pid 989252 in new float buffer 24. The HUD contained only `!! Julia REPL crashed (exit 134)`, without a blank code preview. Terminal-normal Escape hid the dead float, returned to source 1000, and kept buffer 24 valid.
- **Headless load:** `nvim --headless -n /tmp/julia-crash-kept-Crud521H/send.jl -c 'qa!'` exited 0 with no output/errors.
- **Helptags:** `nvim --headless -c 'helptags ~/.config/nvim/doc' -c 'qa!'` exited 0 with no output/errors; no new help tags were needed.

Cleanup:
- Restarted the final dead float, then sent `exit()` only to the final test-hosted REPL (pid 992470). No terminal buffers or port file remained. All six owned Julia pids (965725, 970303, 975961, 982227, 989252, 992470) returned ESRCH.
- Quit test nvim with `qa!`; `tmux has-session` confirmed the named session absent. Removed the entire owned fixture directory/socket. No user sessions/processes were killed; `-n` avoided swap files.

Negative memory:
- The Julia Space-leader bindings are source-buffer-local, not terminal-buffer mappings. Return to the source before exercising `<leader>jh` / `<leader>el`; use terminal-normal `q` / Escape to hide from inside the float.
- A process crash abandons the client's active delivery callback as well as its socket; retaining the terminal alone is insufficient for a later send to produce a result.

Unresolved / next:
- No failed acceptance items. Restart existing nvim instances to load the launcher/module changes.

Signature: omp (JuliaCrashKeep / GPT-6.1)

## 2026-10-11 (Julia: dead HUD/log results, broken completion dropdown)

Objective: the user reported that the HUD shows nothing, the log only shows `=> Result` / `nothing`, the terminal REPL "dies quickly", and blink's dropdown Tab doesn't navigate / Enter doesn't select.

Root causes (all reproduced):
- `~/.julia/repl_vim.jl` did `using REPLVim`; REPLVim's JSON3 needs Parsers 2, while batteryDemo resolves Parsers 3.0.0 (environment stacking prefers the project), so precompile failed (`typeparser not defined in Parsers`) and the hosted REPL exited. Loading Parsers 2 first was tested and breaks the project's CSV (`compilepattern not defined`): one Parsers per session.
- The user then used an external REPL stuck in `pkg>` mode. REPLVim's `input` inserted into the julia-mode state without switching modes, so nothing evaluated, `ans` stayed `nothing`, and `nothing` results are intentionally hidden from the HUD.
- julia-vim L2U (`tab="insert"` + `auto=1`) replaced blink's buffer-local insert `<Tab>`/`<CR>` with `<Plug>L2UTab`/`<Plug>L2UAutoSub` on buffer refresh, and its reinstate code crashes on Lua-callback maps (E716 `rhs`, E121). JETLS completion requests pending ~9 s delayed the menu to blink's 2 s timeout.

Changes:
- `nyklskmk`: `repl_vim.jl` is now `Main.HeefooReplServer` (Sockets + REPL only; same newline-JSON protocol: eval/input/complete/interrupt/exit), switches to julia mode before input, replies after evaluation, and restores raw mode. The julia_repl.lua capture uses `HeefooReplServer.json_encode`. Doc and vendored README updated.
- `yyozwrpz`: `latex_to_unicode_tab="off"`, `auto=0`, `keymap=1` (`\alpha` converts as you type); Julia `completefunc` kept for `<C-Tab>`; blink `sources.providers.lsp.async=true`; cmdline `<CR>={'accept','fallback'}`.

Verification (Sol subagents, real UI): batteryDemo env copy with Parsers 3 starts, and `using CSV, DataFrames` works alongside the server; HUD `=> 42`, `!! boom`, `=> 2` after 2.2 s, module send `=> 42`; from `pkg>` mode `y = 5` gives `=> 5`; client completion works; `exit()` removes the port file. Completion: in Julia and Lua buffers across 3 insert sessions each (with buffer switches), the menu shows in 8-102 ms, Tab/S-Tab cycle 1→2→1, Enter inserts the item without a newline, and `:messages` is empty.

Trade-offs / next: `\alpha<Tab>` now yields `α` plus Tab's normal behaviour (L2U no longer owns Tab). The user's live REPL in pane 22:2 (pid 111470, `pkg>` mode) runs the old server code; restart it or let the first send start a hosted one.

Signature: omp (claude-opus-5-5)

## 2026-10-11 (Command-line Enter executes; Tab completes)

Change: ran `jj new` before editing; removed blink.cmp's cmdline `<CR> = { "accept", "fallback" }` override and its comment, leaving `preset = "cmdline"`. Installed blink source confirms this preset has no Enter mapping; initial preselection uses `auto_insert = false`, and ghost text is only virtual text. Insert-mode mappings are unchanged.

Verification: real UI in owned tmux session `cmdline-enter-exec-ReQ4f54h`, running `nvim -n --listen /tmp/cmdline-enter-exec-ReQ4f54h/nvim.sock` with a Lua fixture. With `wildchar` preselected and ghost text visible, `:set wild<Enter>` executed exactly `set wild` and reported `E518: Unknown option: wild`. Tab inserted `set wildchar`; another Tab inserted `set wildcharm`; Shift-Tab returned to `wildchar`, then Tab returned to `wildcharm`. Enter executed `set wildcharm` (CmdlineLeave/history matched; UI showed `wildcharm=0`). In the Lua buffer, Tab cycled candidate indices `1 → 2 → 1`; Enter inserted `completion_fixture_beta` without a newline and stayed in Insert mode.

Cleanup / next: quit the owned nvim; confirmed its tmux session was gone and removed its fixture/socket directory. No user sessions or processes were touched. Restart existing nvim instances to load the fix.

Signature: omp (CmdlineEnterExec / GPT-6.1)
