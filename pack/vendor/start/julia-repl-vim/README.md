Vendored runtime files of https://github.com/andreypopp/julia-repl-vim
at 49dc50348df20cc54628b4599d0ce89bd07213e5 (MIT, see LICENSE).

Kept here instead of vim.pack so `:PackUpdate` cannot overwrite the local fix:

- `lua/julia-repl.lua` `on_data`: split socket data into newline-delimited
  JSON responses (upstream joined back-to-back replies, causing
  `E474: Trailing characters` from `json_decode`).

The Julia server side (`REPLVim`) is installed separately in the Julia depot.
