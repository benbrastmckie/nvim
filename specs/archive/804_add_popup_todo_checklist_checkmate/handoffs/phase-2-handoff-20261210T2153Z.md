# Phase 2 Handoff — task 804

**Immediate Next Action**: Begin Phase 3 (enable snacks scratch, wire `<leader>tt` popup).

**Current State**: Phase 2 completed. Plan file is current (checklist items checked,
heading [COMPLETED]). All four `_G.*` globals and the two dead-code items
(`DebugMappings`, the unreachable `set_markdown_keymaps` else branch) are removed from
the autolist layer and `keymaps.lua`.

**Key Decisions Made**:
- `_prevent_cmp_menu` deleted outright everywhere (dead flag, read nowhere).
- `_last_tab_was_indent` became a `list_operations.lua` module-local.
- The independent `blink.hide()` re-invoke deferral in `utils.lua` was kept, not probed
  for no-op status — not deleted on suspicion alone, per the plan's explicit instruction.
- `utils.close_completion_menu`'s now-dead `delay` parameter (orphaned by the defer_fn
  deletion) and its two call-site arguments were also removed as a direct consequence.
- The `set_markdown_keymaps` else branch now notifies at ERROR level and returns early
  instead of installing maps that would silently do nothing.

**Deviations from Plan**: None beyond the two inline annotations already on the plan's
own checklist items (the close_completion_menu dead-parameter cleanup, and the
not-deleted-on-suspicion blink.hide() deferral).

**What NOT to Try**: Do not simulate real insert-mode Tab/Esc key sequences via
`nvim_feedkeys` in a headless verification for this autolist layer — `vim.schedule`'s
deferred `vim.cmd("startinsert")` call can leave the headless session waiting on
terminal input that never arrives, hanging past any reasonable timeout. Call the
`list_operations` handler functions directly instead (as this phase's own verification
did) to get the same behavioral assertion without the hang risk.

**References**: Plan at
`specs/804_add_popup_todo_checklist_checkmate/plans/01_popup-todo-checklist-checkmate.md`,
Phase 2.
