# Research Report: Add Popup To-Do Checklist (checkmate.nvim)

- **Task**: 804 - Add a popup to-do checklist with hold states via checkmate.nvim
- **Started**: 2026-12-10T18:20:00Z
- **Completed**: 2026-12-10T19:05:00Z
- **Effort**: ~2h (empirical plugin testing dominated)
- **Dependencies**: None
- **Sources/Inputs**:
  - Local codebase: `lua/neotex/plugins/tools/autolist/**`, `lua/neotex/config/keymaps.lua`,
    `lua/neotex/plugins/tools/snacks/init.lua`, `lua/neotex/plugins/text/render-markdown.lua`,
    `lua/neotex/plugins/editor/which-key.lua`, `after/ftplugin/tex.lua`,
    `~/.local/share/nvim/lazy/snacks.nvim/docs/scratch.md`
  - `bngarren/checkmate.nvim` README and source, cloned fresh to a scratchpad directory and read
    directly (`lua/checkmate/{init,api,buffer/init,config/{init,defaults,validate}}.lua`)
  - Empirical `nvim --headless` scratch-config scripts exercising the real plugin (not docs
    inference) for every claim marked "tested" below
- **Artifacts**: this report
- **Standards**: report-format.md, artifact-formats.md
- **Landing Target**: a plan for task 804 (scope is multi-file: new plugin spec, keymap/conflict
  resolution, cleanup items) — standard plan-then-implement path, not a direct-to-implementation
  shortcut.

## Executive Summary

- **Scope the fork narrowly: do NOT widen checkmate's `files` pattern to `*.md`.** Empirical
  testing proves checkmate's insert-mode `<CR>` handler only engages on lines that already carry
  a checkbox marker; a plain `- item` or `1. item` line falls through to bare `<CR>` with zero
  list-aware behavior. Widening checkmate repo-wide would silently kill autolist's bullet
  continuation and renumbering across every plain markdown list in `specs/`, `docs/`, and
  `context/` — regressions, not simplification.
- **Autolist's regex checkbox cycle is NOT a removal candidate.** It remains the only mechanism
  providing plain-bullet continuation, ordered-list renumbering, and empty-bullet deletion
  anywhere outside the one dedicated popup todo buffer.
- **The hand-rolled `[.]`/`[:]` markers map cleanly** onto checkmate's `todo_states` schema
  (`markdown` + `type` fields) and round-trip losslessly to/from disk — confirmed by writing a
  file with all four markers and re-reading the raw bytes.
- **checkmate mutates buffer text in place** (raw `[ ]`/`[x]`/`[.]`/`[:]` <-> Unicode glyph),
  it does not use a conceal/virtual-text overlay. This means render-markdown.nvim's checkbox
  module has nothing to match inside a checkmate-active buffer (no raw `[ ]` ever sits in that
  buffer's real text) — disabling it there is cosmetic/defensive, not required to avoid a
  double-render bug.
- **The `<leader>T*` default keymaps don't actually collide with tex's `<leader>T` templates
  group** (both are `buffer = true`-scoped, different filetypes) — but the same-prefix,
  different-meaning mnemonic is still worth avoiding; `keys = false` plus deliberate rebinds is
  the right call for a different reason than a technical clash.
- **Three genuinely resolvable conflicts remain**: the insert-mode `<CR>` double-map (ordering
  is nondeterministic across two independent `FileType=markdown` autocmds unless one side is
  scoped out explicitly), the `<C-n>`/`<A-n>` rebind (direct API: `require("checkmate").cycle()`
  / `cycle({backward = true})`), and the dead `_prevent_cmp_menu` global.

## Context & Scope

Evaluated whether checkmate.nvim can host the project's existing hand-rolled checkbox states
(`[ ]`, `[.]`, `[:]`, `[x]`) inside a `snacks.scratch` floating popup without disturbing
autolist's list-editing behavior elsewhere in the config, and whether checkmate's activation
scope should be widened to all markdown files (enabling deletion of autolist's ~140-line regex
checkbox cycle) or kept narrow to the one popup file. This also covers the cleanup items named
in the task description (stale globals, `DebugMappings`, the fallback branch in
`set_markdown_keymaps`).

Not covered: the actual plan/implementation (plugin spec file, which-key entry, docs updates) —
that is this report's recommended next phase.

## Findings

### F1 — checkmate's `files` activation gate (narrow by default)

Default `files` patterns: `"todo"`, `"TODO"`, `"todo.md"`, `"TODO.md"`, `"*.todo"`,
`"*.todo.md"` (`lua/checkmate/config/defaults.lua`). Both the filename pattern AND
`filetype == "markdown"` must hold for checkmate to attach
(`lua/checkmate/init.lua`'s `H.setup_autocommands`, via `checkmate.file_matcher.
should_activate_for_buffer`). Widening to `files = {"*.md"}` is one line, but see F2-F4 for why
that line is the wrong call here.

### F2 — list_continuation does NOT handle plain or ordered non-todo lines (tested)

Source (`lua/checkmate/buffer/init.lua:_setup_list_continuation_keymaps`): the insert-mode `<CR>`
expr-mapping calls `ph.match_todo(line)` first; if the current line has no checkbox marker, the
handler returns `orig_key` (literal `<CR>`) immediately — no bullet is created.

Confirmed by headless execution (`nvim_input`-driven buffer edits against a real clone of the
plugin, `files = {"*.md"}`, cursor at EOL, `<CR>`, type text):

| Input line | Keys | Output |
|---|---|---|
| `- plain item` | `A<CR>second` | `{"- plain item", "second"}` — no new `-` bullet |
| `1. ordered item` | `A<CR>second` | `{"1. ordered item", "second"}` — no new `2.` |
| `- [ ] first todo` (baseline, has checkbox) | `A<CR>second` | `{"- □ first todo", "- □ second"}` — continuation works |

This is the decisive fact for the KEY DESIGN FORK: widening checkmate to `*.md` would silently
disable Enter-to-continue-list for every plain `-`/`1.` list in the repo's markdown corpus
(`specs/**`, `docs/**`, `.claude/context/**` all use plain bullets extensively) the moment
checkmate's buffer-local `<CR>` keymap is installed, because that keymap — once set — is the
*only* handler for `<CR>` in that buffer for non-todo lines too (it still owns the keymap slot;
it just resolves to a no-op passthrough instead of continuation).

### F3 — no ordered-list renumbering on insert (tested)

Input `1. [ ] first`, `2. [ ] second`, `3. [ ] third`; cursor at EOL of line 2, `<CR>`, type
`middle`:

```
Output: {"1. □ first", "2. □ second", "3. □ middle", "3. □ third"}
```

The newly created line inherited marker `"3."` (one past its sibling's `"2."`), but the
*following* line (originally `"3. [ ] third"`) was never renumbered — the list now has two
`"3."` entries. checkmate has no `AutolistRecalculate`-equivalent renumbering pass; autolist's
`dd`/`v_d`/`>`/`<`-wired recalculation is not replaceable by anything checkmate offers.

### F4 — empty-bullet `<CR>` does not delete the bullet (tested)

Input `- [ ] ` (empty todo), cursor at EOL, `<CR>`:

```
Output: {"- □ ", "- □ "}
```

checkmate creates a second, equally-empty todo line rather than collapsing the empty one (the
behavior autolist's `enter_handler` provides via its `^%s*[-+*]%s+$` / `^%s*%d+%.%s+$` special
case, feeding `<C-u><CR>`). Plain empty bullets (`- `, no checkbox) are also untouched by
checkmate — same `A<CR>` produces `{"- ", ""}` (bare newline, no special-casing at all, since F2
already excludes non-todo lines from the handler).

**F2-F4 together are the empirical answer the task description asked for**: scope checkmate
narrowly (its own dedicated popup file only), keep autolist wired exactly as-is for every other
markdown buffer, and do not attempt the "single state machine" simplification — it would trade
one working two-plugin split for silent regressions in three distinct editing behaviors.

### F5 — hand-rolled markers map cleanly onto `todo_states` and round-trip losslessly (tested)

```lua
todo_states = {
  unchecked    = { marker = "□", order = 1 },
  checked      = { marker = "✔", order = 2 },
  in_progress  = { marker = "◐", markdown = ".", type = "incomplete", order = 3 },
  on_hold      = { marker = "⏸", markdown = ":", type = "inactive",  order = 4 },
}
```

Note the required schema: each state needs both `marker` (rendered glyph shown in-buffer) and,
for custom states, `markdown` (the raw ASCII character checkmate parses from/writes to disk —
`unchecked`/`checked` get this implicitly as `" "`/`"x"` and cannot override it). `type` governs
completion semantics (`lua/checkmate/config/init.lua`, doc comments on `checkmate.TodoState`):
`"incomplete"` counts as not-done (matches the task's "in_progress" requirement), `"inactive"`
is "ignored, as if it doesn't exist, for completion purposes" (exactly the task's "on_hold...
excluded from completion counts" requirement) — this is config-level, load-bearing in both
`smart_toggle`'s up/down propagation and the `todo_count` indicator, not a cosmetic label.

Round-trip test: wrote a buffer containing `- [ ] a todo`, `- [.] in progress one`,
`- [:] on hold one`, `- [x] done one` with the above config, confirmed in-buffer rendering
(`- □ a todo`, `- ◐ in progress one`, `- ⏸ on hold one`, `- ✔ done one`) and then read the saved
file back from disk — raw bytes were exactly the original `[ ]`/`[.]`/`[:]`/`[x]` markdown.
Existing files using the hand-rolled convention will parse unchanged.

### F6 — checkmate mutates buffer text; it does not use conceal/virtual text

The round-trip in F5 demonstrates the in-buffer representation literally contains the Unicode
glyph (`vim.api.nvim_buf_get_lines` returns `"- □ a todo"`, not `"- [ ] a todo"` with a
conceal overlay). Consequence for the task's render-markdown question: render-markdown.nvim's
`checkbox` module matches literal `[ ]`/`[x]` text; inside a checkmate-active buffer that literal
text does not exist in normal/command mode (checkmate converts on read and reverts on write), so
there is no real double-render collision possible, only a theoretical and brief window during
raw insert-mode typing — and render-markdown's own `render_modes = {'n', 'c'}` already excludes
insert mode. Disabling render-markdown's checkbox module for the popup buffer is reasonable for
tidiness/performance but is not fixing an actual bug.

### F7 — `<leader>T*` default keymaps: no technical collision, but a real mnemonic one

checkmate's default keymaps are all under `<leader>T*` (`toggle`, `check`, `uncheck`,
`cycle_next`/`cycle_previous` at `<leader>T=`/`<leader>T-`, `create`, `remove`, `archive`,
metadata keys) and are registered via `vim.keymap.set(mode, lhs, rhs, { buffer = bufnr, ... })`
(`lua/checkmate/buffer/init.lua:_setup_keymaps`) — genuinely buffer-local, same scoping style as
`after/ftplugin/tex.lua:128` (`buffer = 0`). Because tex and markdown are different filetypes in
different buffers, there is no actual runtime keybinding clash. The task description's concern
is better read as a mnemonic-consistency one: `<leader>T` already means "LaTeX templates" in
this config (`docs/MAPPINGS.md`'s TEMPLATES section, `lua/neotex/plugins/editor/README.md:141`),
and reusing the same prefix for a conceptually unrelated group in a different filetype is
confusing even though it's technically safe — `keys = false` plus hand-picked bindings (e.g.
under the already-open `<leader>t` todo-comments namespace, which currently uses
`l`/`n`/`p`/`q`/`s`) is still the right call, just for an ergonomics reason rather than a hard
conflict.

The direct (non-`:Checkmate`-command) API for cycling, needed to preserve the `<C-n>`/`<A-n>`
muscle memory per the task description, is `require("checkmate").cycle()` (next) and
`require("checkmate").cycle({ backward = true })` (previous) — confirmed from
`lua/checkmate/commands.lua:54-67`, which is exactly what the default `<leader>T=`/`<leader>T-`
keymaps call.

### F8 — the real, resolvable `<CR>` conflict is buffer-scoped to the popup file only

Both autolist (`lua/neotex/plugins/tools/autolist/init.lua`'s `FileType = {"markdown", "norg"}`
autocmd, calling `_G.set_markdown_keymaps()`) and checkmate (its own `FileType = "markdown"`
autocmd, gated by `files` pattern matching) register a buffer-local insert-mode `<CR>` mapping.
Because both are plain `vim.keymap.set` calls with no explicit priority, whichever `FileType`
autocmd happens to fire last for that buffer wins — order depends on lazy.nvim's plugin-load
sequencing for two independently `ft`-triggered specs, which is not a guarantee either plugin
author makes. With checkmate scoped narrowly (F2-F4's conclusion), this collision is confined to
the *one* dedicated popup/todo file, not the whole markdown corpus — but it still needs a
deterministic resolution rather than relying on load order. The cleanest fix found: make
autolist's own `set_markdown_keymaps()` skip installing its handlers when the buffer matches the
dedicated popup file's path/name (a one-line guard at the top of the function), rather than
trying to out-order checkmate's autocmd registration.

### F9 — snacks.scratch config fields relevant to hosting a persistent todo popup

`~/.local/share/nvim/lazy/snacks.nvim/docs/scratch.md`: `Snacks.scratch(opts)` accepts `file`
(explicit path — "You probably don't need to set this" for ephemeral scratch use, but needed
here for persistence), `ft` (force `"markdown"`), `name`, and `filekey` (`cwd`/`branch`/`count`
booleans controlling whether the same popup/file is reused across working directories,
branches, and `vim.v.count1`). Two usable designs:
1. Set `file` to an explicit path ending in a checkmate-default-matching name (e.g.
   `.../todo.md`) — checkmate activates via its stock `files` defaults, no widening needed at
   all, and `filekey` becomes irrelevant since `file` overrides the hashed-name mechanism.
2. Leave `file` unset (hashed scratch filename, keyed by `filekey`) and instead add that one
   hashed path (or a fixed `id` in `filekey`) to checkmate's `files` list explicitly — still
   narrow, still excludes the rest of the markdown corpus, but ties checkmate's config to
   snacks' internal naming scheme.

Option 1 is simpler and more robust (independent of snacks' internal hashing); it is the
recommended design for the plan phase. `autowrite = true` (default) is also relevant: the popup
autosaves on hide, so no explicit save keymap is required for the todo file.

### F10 — cleanup audit (task description's cruft list)

- **`_G._prevent_cmp_menu`**: set in four places (`autolist/init.lua:58`, `utils.lua:49`,
  `integration.lua:20/23`, `list_operations.lua:134/123/206`) and **read nowhere** — grepped the
  whole `lua/`/`after/` tree for any conditional read of this global; the only match is the
  assignments themselves. This is dead state entirely superseded by the direct
  `blink.cmp.hide()`/`is_visible()` pcall calls that sit next to each assignment. Safe to delete
  outright (convert to nothing, not even a module-local, since nothing consumes it).
- **`_G._last_tab_was_indent`**: set in the same four-ish places but **is read once**
  (`list_operations.lua:37`, inside `tab_handler`) — this one is live and must become a
  module-local upvalue in `list_operations.lua` (or a small shared state table), not deleted.
- **`_G.IncrementCheckbox` / `_G.DecrementCheckbox`**: assigned in `commands.lua:65-66` purely
  for the fallback branch of `set_markdown_keymaps` (`keymaps.lua:319-320`). Should become
  module-local functions exported from `list_operations.lua` (they already are:
  `operations.toggle_checkbox` / `operations.toggle_checkbox_reverse`) — the fallback branch can
  call those directly instead of going through globals once it's rewritten (see next point).
- **`DebugMappings`** (`commands.lua:51-62`): a `print`+`verbose Nmap` debugging user command
  with no references elsewhere in the repo. Safe to remove per the task description.
- **The `else` fallback branch in `_G.set_markdown_keymaps`** (`keymaps.lua:316-321`): reached
  only when `pcall(require, "neotex.plugins.tools.autolist.util")` fails. That require chain
  loads two purely-local files (`list_operations.lua`, `utils.lua`) that do **not** eagerly
  `require("autolist.auto")` at module-load time (`list_operations.lua`'s `init_auto()` is
  called lazily, only inside handler functions) — so this `pcall` succeeds unconditionally
  whenever the repo's own Lua files are syntactically valid, i.e., in every normal run. This
  branch is effectively dead code, reachable only by a corrupted/syntax-broken local file, not
  by the external `autolist.nvim` plugin being absent or failing to load. Worth either deleting
  (accepting that a broken local file would then surface as a louder error instead of a silent
  degraded fallback) or keeping as a last-resort safety net with a comment explaining it is
  deliberately near-unreachable — a judgment call for the plan, not settled by this research.

## Decisions

- **Scope checkmate to its own dedicated popup/todo file only** (via `Snacks.scratch`'s explicit
  `file` path matching checkmate's default `files` patterns), not `files = {"*.md"}` — grounded
  in F2-F4's empirical regressions that widening would cause.
- **Do not remove autolist's `list_operations.lua` regex checkbox cycle.** It remains required
  for every markdown buffer outside the one popup file.
- **Adopt the `todo_states` schema from F5** (`marker`/`markdown`/`type`/`order` fields) for
  `in_progress`→`[.]`/incomplete and `on_hold`→`[:]`/inactive, confirmed round-trip-safe against
  the existing hand-rolled convention.
- **Resolve the `<CR>` conflict (F8) by scoping autolist out of the one popup file**, not by
  relying on plugin-load ordering between the two independent `FileType=markdown` autocmds.
- **Disable checkmate's default `<leader>T*` keys (`keys = false`)** and rebind deliberately
  (including `<C-n>`/`<A-n>` to `require("checkmate").cycle()`/`cycle({backward=true})`) — a
  mnemonic-clarity choice (F7), not a forced technical one.
- **`_G._prevent_cmp_menu` is dead and should be deleted outright**; `_G._last_tab_was_indent`
  and `_G.IncrementCheckbox`/`_G.DecrementCheckbox` are live and should become module-local state
  per `.claude/rules/neovim-lua.md`'s no-global-variables rule, not deleted.

## Recommendations

1. Add `lua/neotex/plugins/tools/checkmate.lua` as a single-file lazy.nvim spec (matching the
   project's convention for comparably-scoped tool plugins like `todo-comments.lua`): `ft =
   "markdown"`, `todo_states` per F5, `files` left narrow and pointed at the explicit scratch
   file path from F9 option 1, `list_continuation`/`smart_toggle` left at plugin defaults unless
   the plan phase finds a reason to override, `keys = false` plus explicit rebinds per F7/F8.
2. Wire the popup via `Snacks.scratch({ file = <fixed path ending in a checkmate-default-
   matching name>, ft = "markdown", name = "Todo" })` bound to `<leader>tt` (confirmed vacant
   repo-wide) in `lua/neotex/plugins/editor/which-key.lua`.
3. Add the narrow-scope guard in `autolist`'s `set_markdown_keymaps` (F8) so the dedicated popup
   file never receives autolist's `<CR>`/`<Tab>`/`<S-Tab>`/`<C-D>`/`<C-n>`/`<A-n>` buffer-local
   maps in the first place, rather than depending on autocmd registration order.
4. Execute the F10 cleanup list as part of the same implementation pass: delete
   `_G._prevent_cmp_menu` entirely; convert `_G._last_tab_was_indent` to a `list_operations.lua`
   module-local; convert `_G.IncrementCheckbox`/`_G.DecrementCheckbox` to direct calls against
   `operations.toggle_checkbox`/`toggle_checkbox_reverse` in the `set_markdown_keymaps` fallback
   branch (removing the two globals); delete `DebugMappings`; make an explicit, documented call
   on the `set_markdown_keymaps` `else` branch (delete vs. keep-as-safety-net).
5. Update `docs/MAPPINGS.md` (add the popup's keymap and the checkmate buffer-local group;
   correct if it still implies `<leader>T` means "templates" everywhere) and the autolist
   READMEs (`lua/neotex/plugins/tools/autolist/README.md`,
   `lua/neotex/plugins/tools/autolist/util/README.md`) to reflect both the narrow-scope decision
   and the global-variable cleanup.
6. Decide render-markdown's checkbox module disable (F6) as a tidiness call in the plan phase —
   not required for correctness, low cost either way.

## Risks & Mitigations

- **Risk**: a future edit accidentally widens checkmate's `files` to `*.md` (e.g., "just make it
  work everywhere") without re-reading F2-F4. **Mitigation**: the plan/implementation should
  leave an inline comment at the `files` config key citing this report's F2-F4 findings by
  section name (not by task number, per the no-task-references rule).
- **Risk**: the F8 autolist-guard approach (skip keymap install in the popup file) is itself
  order-sensitive if the guard check runs before the popup file's name/path is finalized.
  **Mitigation**: the plan should settle the exact fixed path in F9 option 1 before writing the
  guard condition, and verify via a headless test identical in spirit to this report's F2-F4
  methodology.
- **Risk**: deleting the `set_markdown_keymaps` `else` branch (F10) removes a safety net that,
  while currently unreachable, was presumably added for a reason not visible in the current
  code. **Mitigation**: flagged as a judgment call for the plan phase rather than auto-resolved
  here.

## Appendix

- Empirical test harness: a fresh `git clone --depth 1 https://github.com/bngarren/checkmate.nvim`
  into the session scratchpad, a minimal `init.lua` prepending that clone to `&runtimepath` and
  calling `require("checkmate").setup({...})`, and `nvim --headless -u init.lua -l run_test.lua`
  driving real buffers via `vim.api.nvim_input` + `vim.wait()` between stages (feedkeys with the
  `'x'` flag was tried first and discarded — it behaves like `:normal!`, which auto-exits insert
  mode between separate calls, corrupting multi-stage key sequences into normal-mode commands).
  No files from this harness were added to the repository; the cloned plugin and test scripts
  remain in the session scratchpad only.
- checkmate.nvim version tested: README/source as of the current default branch tip at research
  time (no pinned release tag was checked out).
