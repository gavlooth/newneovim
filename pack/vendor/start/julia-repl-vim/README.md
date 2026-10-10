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

The Julia server side (`REPLVim`) is installed separately in the Julia depot.
