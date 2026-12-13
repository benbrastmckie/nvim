# Implementation Summary: Popup Todo Checklist (checkmate.nvim)

**Completed**: 2026-12-10

## Overview

Added a floating popup todo checklist via checkmate.nvim, bound to `<leader>tt` through a
`snacks.scratch` host, with a config-level "on hold" state that the existing hand-rolled
autolist checkbox convention could not express. checkmate's scope was kept narrow (the one
popup file, not all markdown) because its list-continuation, renumbering, and empty-bullet
behavior do not match autolist's across the rest of the markdown corpus. The autolist layer's
globals and dead command were retired in the same pass, and all five affected documentation
surfaces were synchronized to the shipped behavior.

## What Changed

- `lua/neotex/plugins/tools/checkmate.lua` — new lazy.nvim spec: `todo_states` mapping `[.]` to
  `in_progress` (incomplete) and `[:]` to `on_hold` (excluded from completion counts), `keys =
  false` (default `<leader>T*` disabled), narrow `files` scope.
- `lua/neotex/plugins/tools/init.lua` — registered `checkmate_module` in the returned module list.
- `lua/neotex/plugins/tools/snacks/init.lua` — enabled `scratch` to host the popup at a fixed
  file path, with a deferred `BufHidden` write replacing snacks' synchronous `autowrite`.
- `lua/neotex/plugins/editor/which-key.lua` — `<leader>tt` wired to open the popup.
- `lua/neotex/config/keymaps.lua`, `lua/neotex/plugins/text/render-markdown.lua`,
  `lua/neotex/plugins/tools/autolist/init.lua` and the `autolist/util/*.lua` files — resolved the
  three overlaps (insert-mode `<CR>` load order, `<C-n>`/`<A-n>` rebinding inside checkmate
  buffers, render-markdown checkbox-module disabling in todo buffers) and retired the
  `_G._last_tab_was_indent`, `_G._prevent_cmp_menu`, `_G.IncrementCheckbox`,
  `_G.DecrementCheckbox` globals and the `DebugMappings` user command.
- `docs/MAPPINGS.md` — added the `<leader>tt` row, a new "Todo Checklist Popup (checkmate.nvim)"
  buffer-local subsection, scoped the Markdown Buffers table to exclude the popup, and fixed its
  mojibake `<C-n>` row.
- `lua/neotex/plugins/tools/README.md` — added `checkmate.lua` to the directory tree, plugin
  table, category block (with a division-of-labor note), and module list.
- `lua/neotex/plugins/tools/autolist/README.md` — replaced the Global State Variables block with
  file-local Tab-usage-state prose, removed the two global-function lines and both
  `:DebugMappings` references, and added a "Division of Labor with checkmate.nvim" section citing
  the research report's F2-F4 findings.
- `lua/neotex/plugins/tools/autolist/util/README.md` — updated the `commands.lua` and `utils.lua`
  descriptions to the post-cleanup command/function set.
- `lua/neotex/plugins/tools/snacks/README.md` — removed the "scratch ... not used" line and added
  a "Todo Checklist Popup" subsection describing the host wiring.

## Decisions

- checkmate's `files` pattern stays scoped to the one popup file rather than widening to `*.md`:
  its `<CR>` continuation only engages on lines already carrying a checkbox marker, and it
  neither renumbers ordered lists nor collapses empty bullets, so widening would silently
  regress autolist's existing behavior across the rest of the markdown corpus (research report
  F2-F4).
- The `tools/README.md` one-line `autolist/`/`snacks/` registration rows were reviewed against
  the rewritten READMEs and left unchanged — both one-sentence summaries remain accurate after
  the cleanup and the scratch-enablement, so no edit was warranted; this conclusion is recorded
  explicitly on the Phase 5 checklist rather than left implicit.

## Plan Deviations

- None (implementation followed plan).

## Verification

- `nvim --headless -c "echo 'Startup OK'" -c "q"` — exit 0, clean startup.
- `bash .claude/scripts/check-task-references.sh` — exit 0, `PASS: 0 unexempted task-reference
  occurrences`.
- `grep -rn "DebugMappings\|_G\._prevent_cmp_menu\|_G\._last_tab_was_indent\|_G\.IncrementCheckbox\|_G\.DecrementCheckbox" lua docs` —
  zero hits repository-wide.
- `grep -n "leader>tt" docs/MAPPINGS.md` — found; `grep -n "not used" .../snacks/README.md` — no
  longer matches.
- `git diff` over the five Phase 5 doc files, grepped for task-number and record-versioning
  patterns — zero hits.
- Phase 5's scoped `verify-touched.sh --task-dir ... <5 doc paths>` run (21 mapped suites plus
  `docs/MAPPINGS.md` on the OWED free-cost-class fallback) did **not** complete within two
  consecutive foreground bounds (580s, 598s) under heavy multi-task batch contention (many
  concurrent sibling dispatches active in this session); no suite result was logged for either
  attempt. Recorded as an issue (`verification-timeout`, minor) rather than waited out further,
  per Wait Discipline — this is a *different*, narrower gap than the plan's own deferred
  full-tier gate set, which is deferred to the once-per-batch `verify-deploy.sh` close as
  designed.

## Notes

All five phases of the plan are now `[COMPLETED]`. Phases 1-4 were committed in prior dispatches
(a603a2165, efc16c447, eeeaba690, 85ce97bfc); Phase 5 is committed as 4992915d9.

## Impacts

- `<leader>tt` now opens a floating checkmate.nvim todo checklist; the TODO-comments pickers
  (`<leader>ts`/`tn`/`tp`/`tl`/`tq`) are unaffected.
- Markdown buffers outside the popup keep autolist's full behavior (continuation, renumbering,
  indent, bullet cycling) unchanged; only the one popup file uses checkmate's state machine.
- The four retired globals and the `DebugMappings` command no longer exist anywhere in the
  config or its documentation.

## Follow-ups

- Re-run (or let the batch close pick up) the Phase 5 scoped `verify-touched.sh` suite set once
  sibling-dispatch contention subsides, since its pass/fail result is currently unresolved rather
  than confirmed green.
- The plan's declared `full` verification tier's complete gate set remains deferred to the
  once-per-invocation `verify-deploy.sh` batch close, per the dispatch's Batch Gate Deferral
  directive — not a Phase 5-specific gap.

## References

- Plan: `specs/804_add_popup_todo_checklist_checkmate/plans/01_popup-todo-checklist-checkmate.md`
- Research report F2-F4 findings (cited by the autolist README's Division of Labor section)
- Dispatch contract: `specs/804_add_popup_todo_checklist_checkmate/.dispatch/33.md`
