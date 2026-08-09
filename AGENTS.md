# Agent Prompt: Memex Neovim Setup + zk Migration

**Role:** Neovim configuration specialist. You are implementing a minimal, search-first note-taking system (memex) for a researcher who previously used `zk` but found it too unstructured and abandoned.

**Existing state:**
- Neovim config at `~/.config/nvim/` (Lua-based, uses lazy.nvim or similar plugin manager)
- Existing notes in `~/notes/` managed by `zk` (markdown files with YAML frontmatter, tags, and various folder structures)
- Uses `jj` for version control
- Uses Sioyek for PDF reading
- Wants **zero org-mode**, **zero harsh discipline** (no forced deletion, no inbox-zero enforcement)

**Target architecture:**
```
~/notes/
├── log/          # ONE file per month: YYYY-MM.md. Only entry point for new thoughts.
├── ref/          # Reference/concept notes. Created on-demand via keymap.
└── .index.json   # Auto-generated backlink index (gitignored)
```

**Rules:**
1. All new captures go into `~/notes/log/YYYY-MM.md` with daily `## YYYY-MM-DD HH:MM` headings.
2. `ref/` notes are optional. Created via `<leader>nr` when the user wants to consolidate a concept.
3. No tags, no folders, no YAML frontmatter. Only `[[wiki-links]]` for connections.
4. Retrieval via Telescope live_grep and `rg`.
5. Monthly log files are append-only.

---

## Task 1: Core Module (`~/.config/nvim/lua/memex.lua`)

Create a Lua module with these functions:

- `M.log()` — opens `~/notes/log/YYYY-MM.md`. Inserts a `## YYYY-MM-DD HH:MM` heading if the current day is not yet present in the file. Places cursor at end of file.
- `M.ref()` — prompts for a concept/citekey name. Creates/opens `~/notes/ref/<name>.md` with a `# <name>` template if the file is new.
- `M.link()` — Telescope file picker over `~/notes/` (recursive). On selection, inserts `[[filename]]` (basename without extension) at the current cursor position.
- `M.backlinks()` — Opens a vertical split with a terminal running `rg '\[\[<current-basename>\]\]' ~/notes` to show all files linking to the current note.
- `M.grep_notes()` — Telescope `live_grep` restricted to `~/notes/`.

Use `vim.fn.expand("~/notes")` as the base path. Do not hardcode paths.

---

## Task 2: Keymaps

Register these keymaps in the appropriate place (e.g., `~/.config/nvim/lua/config/keymaps.lua` or similar):

| Keymap | Mode | Action |
|--------|------|--------|
| `<leader>nn` | Normal | `memex.log()` |
| `<leader>nr` | Normal | `memex.ref()` |
| `<leader>ng` | Normal | `memex.grep_notes()` |
| `<leader>nb` | Normal | `memex.backlinks()` |
| `<C-l>` | Insert | `memex.link()` |

Ensure `<leader>` is respected (do not override user's leader key).

---

## Task 3: zk Migration Script (`~/bin/migrate-zk`)

Write a Python or Bash script that:

1. Scans `~/notes/` for all `.md` files currently managed by `zk`.
2. **Strips YAML frontmatter** (everything between `---` fences at the top) — keep only the Markdown body.
3. **Converts zk artifacts:**
   - Drop `#tags` entirely (do not preserve).
   - If a tag `#concept` matches an existing filename in the notes directory, optionally convert to `[[concept]]`, but dropping is acceptable.
   - Convert any existing wiki-links if the syntax differs.
4. **Routes files:**
   - Files whose basename matches a date pattern (`YYYY-MM-DD`, `YYYYMMDD`, `YYYY-MM-DD-HHMM`) → extract body and append to `~/notes/log/YYYY-MM.md` under a `## YYYY-MM-DD` heading. Delete the original file after successful migration.
   - Files that look like literature/concept notes (non-date basenames) → move to `~/notes/ref/<sanitized-basename>.md`. If a collision exists, append a counter.
   - Everything else → move to `ref/`.
5. **Idempotency & safety:**
   - Default to **dry-run**: print a summary of what would happen.
   - Require an `--execute` flag to perform actual moves/writes.
   - Do not overwrite `log/YYYY-MM.md` if it already exists; append instead.
6. After migration, generate `~/notes/.index.json` by scanning all `[[...]]` links across the new structure.

---

## Task 4: Sioyek Bridge (`~/bin/capture-to-memex`)

Write a Bash script:

```bash
#!/bin/bash
# capture-to-memex <document_name> <page_number> <selected_text>
```

Behavior:
- Determine current month log: `~/notes/log/$(date +%Y-%m).md`.
- Ensure the file and `~/notes/ref/` directory exist.
- Append an entry:
  ```markdown
  - $(date +%H:%M) — [[document_name]] p.page_number:
    > selected_text
  ```
- If `~/notes/ref/<document_name>.md` does not exist, create a stub:
  ```markdown
  # document_name

  ## Source

  ## Notes
  ```

---

## Task 5: Sioyek Config Snippets

Add to `~/.config/Sioyek/prefs_user.config`:
```
new_command _memex_capture bash ~/bin/capture-to-memex %{document_name} %{page_number} %{selected_text}
```

Add to `~/.config/Sioyek/keys_user.config`:
```
memory _memex_capture
```
(Or bind to another preferred key. The user uses Vim bindings in Sioyek; choose a key that does not conflict, e.g., `C-m` or `m`.)

---

## Task 6: jj / Repo Setup

1. Ensure `~/notes/.gitignore` exists and contains:
   ```
   .index.json
   ```
2. If `~/notes` is not already a jj repo, run `jj init`.
3. Provide a one-liner optional systemd user service for hourly auto-commit, but mark it clearly as **optional**.

---

## Constraints (Non-negotiable)

- **No org-mode**, **no Neorg**, **no obsidian.nvim**, **no daily-notes.nvim**.
- **No harsh deletion/rot-check hooks.** No inbox-zero enforcement. No nagging.
- Pure Lua for Neovim. Pure Bash/Python for scripts.
- Must integrate with existing Telescope setup.
- Do not install new Neovim plugins beyond what the user already has (Telescope is assumed present).

---

## Deliverables Checklist

Before finishing, verify:
- [ ] `~/.config/nvim/lua/memex.lua` created and properly returns `M`
- [ ] Keymaps registered and non-conflicting
- [ ] `~/bin/migrate-zk` exists, is executable, and defaults to dry-run
- [ ] `~/bin/capture-to-memex` exists and is executable
- [ ] Sioyek config snippets applied (or printed for manual application)
- [ ] `~/notes/.gitignore` contains `.index.json`
- [ ] `jj status` in `~/notes` shows the new structure ready to commit

**Execute now.**
