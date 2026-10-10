Vendored runtime files of https://github.com/andreypopp/julia-repl-vim
at 49dc50348df20cc54628b4599d0ce89bd07213e5 (MIT, see LICENSE).

Kept here instead of vim.pack so `:PackUpdate` cannot overwrite the local fixes:

- `lua/julia-repl.lua` `on_data`: split socket data into newline-delimited
  JSON responses (upstream joined back-to-back replies, causing
  `E474: Trailing characters` from `json_decode`).
- `lua/julia-repl.lua` `connect`: keep socket channel, response callbacks,
  and helper closures local to each connection. Upstream's global channel
  routed every buffer's send to the most recently connected REPL; its global
  callbacks also mixed per-connection request IDs.

The Julia server is `~/.julia/repl_vim.jl`, loaded with
`julia -i --project=<root> -L ~/.julia/repl_vim.jl`. Its `Main.HeefooReplServer`
module replaces the separately installed REPLVim package with a stdlib-only
(`Sockets`, `REPL`) implementation of the same newline-delimited JSON protocol.
It cannot conflict with the active project's packages. It switches to the
Julia prompt before remote input and replies after evaluation finishes, so
result capture also works when the terminal was left in `pkg>` mode.
