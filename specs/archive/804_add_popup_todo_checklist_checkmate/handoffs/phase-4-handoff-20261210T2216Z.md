# Phase 4 Handoff — task 804

**Immediate Next Action**: Begin Phase 5 (synchronize the five documentation surfaces:
`docs/MAPPINGS.md` and four README files).

**Current State**: Phase 4 completed. All three overlaps (insert-mode `<CR>`,
`<C-n>`/`<A-n>` cycling, render-markdown's rendering) resolve deterministically inside the
popup buffer and are unchanged outside it, verified empirically via headless probes.

**Key Decisions Made**:
- `checkmate.lua` switched from `opts` alone to a `config` function (needed to run code
  after setup); exports `M.popup_path` as the single source of truth.
- The `config` function both registers a FileType autocmd for future markdown buffers AND
  applies the same setup directly to any buffer that is already markdown when it runs --
  required because lazy's `ft` trigger invokes `config` in reaction to the very FileType
  event that caused the load, so a freshly-registered autocmd never re-fires for that
  triggering buffer.
- Found and fixed a real Lua scoping bug: a closure inside a single `local M = { config =
  function() ... M.popup_path ... end }` statement captures the enclosing (nil) global `M`,
  not the table under construction, since the local isn't in scope until the statement
  completes. Fixed via forward declaration (`local M` on its own line, then `M = {...}`).
- render-markdown's only buffer-level knob is whole-buffer enable/disable, not
  checkbox-only, so the popup buffer has render-markdown off entirely. Acceptable: it is a
  single-file todo list with no headings/code blocks that would otherwise benefit.
- Verified (controlled revert-and-compare on the working tree, not a git checkout) that a
  pre-existing `dd`-triggered ordered-list renumbering quirk is NOT a regression from the
  `filetype=`-to-`ft=` key correction -- it reproduces identically either way.

**Deviations from Plan**: See the three inline annotations on this phase's own checklist
items (config-function switch + forward-declaration fix; whole-buffer render-markdown
disable; which-key.lua contingency taken).

**What NOT to Try**: Do not register a FileType autocmd inside a lazy `config` function and
assume it covers the triggering buffer -- it does not, because that function only runs in
reaction to that buffer's FileType event having already fired. Always pair the autocmd with
an immediate scan of already-loaded buffers matching the target filetype. Do not write
`local M = { ..., config = function() ... M.foo ... end, ... }` as one statement when the
closure needs to read a field of `M` set up after the table literal -- forward-declare
`local M` first.

**References**: Plan at
`specs/804_add_popup_todo_checklist_checkmate/plans/01_popup-todo-checklist-checkmate.md`,
Phase 4.
