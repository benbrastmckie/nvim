# Phase 3 Handoff — task 804

**Immediate Next Action**: Begin Phase 4 (resolve the three overlaps: insert-mode `<CR>`,
`<C-n>`/`<A-n>` cycling, render-markdown checkbox module). The guard condition needs the
resolved popup path, now settled and exported nowhere yet -- Phase 4's own task is to
source it from one place rather than duplicating the literal that currently lives only in
`which-key.lua`.

**Current State**: Phase 3 completed. `<leader>tt` opens a persistent checkmate-attached
markdown popup at `vim.fn.stdpath("data") .. "/neotex-todo/todo.md"`. Resolved path for
Phase 4's guard: that literal string (currently only in `which-key.lua`'s rhs closure).

**Key Decisions Made**:
- Fixed path settled as `stdpath("data") .. "/neotex-todo/todo.md"` -- matches checkmate's
  stock `files` defaults without any `files` widening; the Phase 3 contingency (adding an
  explicit `files` entry to `checkmate.lua`) was NOT needed, confirmed by observing
  checkmate actually attach and convert markers in the popup buffer.
- **Real bug found and fixed**: Snacks' own `autowrite` (BufHidden-triggered, synchronous
  `:write`) silently defeats checkmate's `BufWriteCmd` save hook, because that hook is not
  registered `nested = true` and Neovim's default autocmd execution skips a nested
  `BufWriteCmd` trigger. Without the fix, closing the popup (e.g. re-pressing `<leader>tt`,
  which toggles it closed) would persist the live Unicode display glyphs to disk instead of
  serialized ASCII markdown -- corrupting the todo file in a way that would not even
  round-trip back to live todo items on reopen (checkmate's own marker regex does not
  recognize a raw glyph as a marker). Fixed by setting `autowrite = false` on the
  `Snacks.scratch` call and registering our own `BufHidden` autocmd that performs the
  identical write deferred via `vim.schedule`, which escapes the nesting and lets
  checkmate's handler fire normally. Verified empirically both ways (bug reproduced with a
  synchronous nested write via three independent repro shapes; fix verified with the
  scheduled form) before adopting the fix.

**Deviations from Plan**: The which-key `<leader>tt` task carries the autowrite-bypass
deviation above (see the plan's own Phase 3 task annotation for the full text). No other
deviation.

**What NOT to Try**: Do not rely on Snacks.scratch's own `autowrite = true` default for a
checkmate-attached popup -- it is unrelated-looking but structurally broken by the
autocmd-nesting interaction above, independent of which checkmate version is installed
(the bug is in how `:write` is invoked, not in checkmate itself). If a future edit removes
the `autowrite = false` + custom `BufHidden` pair "to simplify", re-verify the hide/write
round-trip empirically before doing so.

**References**: Plan at
`specs/804_add_popup_todo_checklist_checkmate/plans/01_popup-todo-checklist-checkmate.md`,
Phase 3.
