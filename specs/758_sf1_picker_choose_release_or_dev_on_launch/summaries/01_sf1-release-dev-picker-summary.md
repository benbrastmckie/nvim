# Implementation Summary: Task #758

- **Task**: 758 — SF-1 picker: choose release or dev when launching SF-1
- **Status**: COMPLETED
- **Started**: 2026-12-05
- **Completed**: 2026-12-05
- **Duration**: five phases across three dispatches (seq 1, 4, 7); this summary written in seq 7
- **Artifacts**:
  - `specs/758_sf1_picker_choose_release_or_dev_on_launch/reports/01_sf1-release-dev-picker.md`
  - `specs/758_sf1_picker_choose_release_or_dev_on_launch/plans/01_sf1-release-dev-picker.md`
  - `specs/758_sf1_picker_choose_release_or_dev_on_launch/summaries/01_sf1-release-dev-picker-summary.md`
- **Standards**: `.claude/rules/neovim-lua.md`, `CLAUDE.md` (Lua code style),
  `.claude/context/project/neovim/standards/lua-style-guide.md`,
  `.claude/rules/no-task-references-in-deliverables.md`,
  `.claude/rules/no-record-versioning-in-deliverables.md`

## Overview

SF-1 now launches through a `vim.ui.select` picker offering "SF-1 release" and "SF-1 dev", in the
style of stage one of `shared/picker/ai-tool-picker.lua`. The two variants are genuinely different
programs — the release readline chat client, proxied and `--project`-scoped, and the dev OpenCode
TUI, bare and working-directory-scoped — and they are now mutually exclusive in the 40 percent
right sidebar, sharing an `on_open` hook and a job-preserving hide path. Terminal keymaps were
re-classified so the dev TUI receives OpenCode-style handling instead of the readline rules, which
also fixed a measured misclassification of the styled release terminal.

## What Changed

- `lua/neotex/plugins/ai/sapience/init.lua` — per-variant command construction (`_command(variant)`),
  `_variants()`, `show_picker()`, smart `toggle()` resolution, mutual exclusion via `_open_variant`,
  `dev.cmd` config key with `vim.validate` coverage; every lifecycle function took an optional
  variant argument defaulting to `"release"`, so existing zero-argument call sites are unchanged
- `lua/neotex/plugins/ai/sapience/terminal.lua` — added `M.hide(cmd)`, the job-preserving
  `close({ buf = false })` path
- `lua/neotex/plugins/ai/sapience/init_spec.lua` — grew from 5 to 14 specs
- `lua/neotex/config/keymaps.lua` — extracted `classify_terminal(cmd_str, bufname)` as a pure
  module-level function returning one of six labels, checking the command string before the buffer
  name; added the `sf1_dev` branch; corrected the `<leader>as` row of the header keybinding table
- `lua/neotex/config/keymaps_spec.lua` — new spec file, 10 specs pinning all six labels
- `lua/neotex/plugins/ai/sapience-plugin.lua` — `:Sf1` description updated, `:Sf1Pick` registered
- `lua/neotex/plugins/editor/which-key.lua` — `<leader>as` description updated, `<leader>aS` added
- `lua/neotex/plugins/ai/sapience/README.md` — `dev.cmd` row, a new "The Two Variants" section,
  the picker and toggle-versus-picker rule, the dev keymap note, the `:lcd` nuance, and the
  "`sf1-dev` on PATH is not a launch guarantee" note
- `lua/neotex/plugins/ai/README.md`, `docs/MAPPINGS.md`, `docs/AI_TOOLING.md` — `<leader>as`
  descriptions corrected and `<leader>aS` added

## Decisions

- **The classifier checks the command string before the buffer name.** A snacks terminal's buffer
  name has the shape `term://<cwd>//<pid>:<cmd>`, embedding both the working directory and the whole
  command, so the unanchored `bufname:match("claude")` fired on any terminal opened under a
  `claude`-named directory. Command-derived labels (`opencode`, `sf1_dev`, `sf1`) are now checked
  first. Claude Code manages its own terminal and has no `snacks_terminal` buffer variable, so its
  path is untouched.
- **`^sf1` never matched the styled release command at all.** The styled command begins
  `python3 '<path>/sf1_proxy.py' ... -- sf1 ...`, so the pre-existing `cmd_str:match("^sf1")`
  classified a styled release terminal as `generic` (or as `claude`, under a `claude`-named cwd) and
  gave it all four window-navigation maps, including the three that carry live readline bindings.
  The styled form is now recognised by its proxy-path substring; the bare forms stay anchored.
- **The sibling variant is hidden through `backend.hide`, not `backend.close`.** A bare
  `snacks.win:close()` happens not to wipe a terminal buffer only because `self.buf ~= self.scratch_buf`
  incidentally holds; `hide()` is `close({ buf = false })`, which states the intent directly.
- **No explicit `cwd` for the dev variant.** `snacks.terminal` passes `cwd` straight to `jobstart`,
  so with no option the dev process inherits Neovim's working directory, which is what
  `sf1-v2/bin/sf1.ts` reads via `process.cwd()`. Threading an explicit `cwd` would change the
  terminal identity key and would have to be passed identically by all backend functions.
- **The unavailable dev entry is kept, not hidden.** The task admitted either; keeping the entry
  with the reason appended to its label is more discoverable than an entry that silently vanishes.

## Plan Deviations

- **Task 4 verification** altered: the phase's literal headless command reports `0` for both
  commands in this harness, because lazy.nvim gates `VeryLazy` on `UIEnter`, which a headless
  session never fires. Re-run with `-c "doautocmd UIEnter"` prepended it reports `Sf1=2 Sf1Pick=2`.
  Pre-existing lazy.nvim wiring, not introduced here.
- **Phase 5 scope** altered: the Scope Hypothesis named four documentation files; its own grep
  returned a fifth live surface — the `<leader>as` row of the `AI/ASSISTANT GLOBAL KEYBINDINGS`
  table in `lua/neotex/config/keymaps.lua`, carrying the same "AI tool session picker" staleness as
  `docs/AI_TOOLING.md`. Folded in, exactly as that hypothesis directs.
- **Phase 4 marker/commit desync** (process, not design): a prior dispatch marked Phase 4
  `[COMPLETED]` and then ended on an API rate-limit error before committing. This dispatch
  re-verified the phase green and committed it, restoring synchrony.

## Verification

All measured in this dispatch, not inherited:

- `lua/neotex/plugins/ai/sapience/init_spec.lua`: Success 14 / Failed 0 / Errors 0
- `lua/neotex/config/keymaps_spec.lua`: Success 10 / Failed 0 / Errors 0
- `nvim --headless -c "qa!"`: exit 0, no startup errors
- Command registration after `UIEnter`: `Sf1=2 Sf1Pick=2`
- `<leader>aS`: exactly one live binding in `which-key.lua`, no other live binding under `lua/`
- `check-task-references.sh`: `PASS: 0 unexempted task-reference occurrences`
- Scoped discharge: `verify-touched.sh --task-dir ...` over Phase 5's five touched paths resolved
  19 SELECT suites (17 passed) and fell three paths to the OWED fallback set (102 free suites, 101
  passed), recorded in `records/full-sweep-owed.jsonl`. The complete gate set is DEFERRED to this
  /orchestrate invocation's once-per-batch close, per the dispatch's Batch Gate Deferral directive.

Two failing suites, established foreign rather than waived: `test-gate-cache-equivalence.sh`
(classified EXPECTED by the harness) and `test-lint-agent-contracts.sh`. Neither greps any path
this task touched (measured: zero hits for `lua/`, `sapience`, `which-key` in either suite).
`test-lint-agent-contracts.sh`'s failing-assertion count moved from 1 to 23 between two runs inside
this one dispatch, during which this task edited only four documentation files and one Lua header
comment — a count that moves without its inputs being touched belongs to a concurrent writer.
Independently, `test-stall-reprompt-wiring.sh` failed in the earlier run and passed in the later one
with no action taken here.

## By-Hand Acceptance Checklist

These five items cannot be discharged headless and are handed to the user:

- [ ] With neither variant running, `<leader>as` shows the picker with both entries
- [ ] Each variant opens in the 40 percent right sidebar
- [ ] Toggling hides and re-shows a live session without restarting it (the readline REPL keeps its
      scrollback; the dev TUI keeps its session)
- [ ] `<C-h>` leaves either terminal to the left
- [ ] `<Esc>` behaves acceptably in the dev TUI — the one behavior the classification work flagged
      as unverifiable headless. The dev branch follows the `opencode` precedent and is included in
      the `<Esc>` remap; if the TUI needs `<Esc>` for its own menu dismissal, move `sf1_dev` into
      the `label ~= "claude" and label ~= "aerc"` exclusion alongside them.

## Notes

- `lua/neotex/plugins/ai/claude/README.md:178` describes `<leader>as` as "Browse Claude sessions".
  That is a different, pre-existing staleness belonging to the Claude integration and was left
  alone, as planned.
- `lua/neotex/plugins/ai/sapience/` remains free of any `neotex.*` require beyond the single
  backend line, so the directory stays liftable; all host wiring stayed in `sapience-plugin.lua`.
- Three sibling dispatches ran on this shared working tree during implementation. Every commit used
  explicit-path staging; `lua/neotex/plugins/ai/shared/README.md` was modified by a sibling
  throughout and was never staged here.

## Impacts

- `<leader>aS` and `:Sf1Pick` are new public entry points; any future binding on `<leader>aS` now
  collides.
- `classify_terminal` is newly public on `neotex.config.keymaps`, and `keymaps_spec.lua` pins the
  behavior of all six labels — including that a `claude` label still receives all four
  window-navigation maps. A future change to any terminal label must keep that spec green.
- `terminal.lua` gained `M.hide`; the backend surface other callers may rely on is now seven
  functions.
- A styled release terminal's keymaps changed as a side effect of fixing the classification: it
  previously received all four `<C-hjkl>` maps and now receives only `<C-h>`, which is the intended
  readline-safe set.

## Follow-ups

- The five by-hand acceptance items above, in particular the `<Esc>` behavior in the dev TUI.
- The residual classification hazard for an unrelated generic snacks terminal opened in a
  `claude`-named directory is unfixed and was an explicit non-goal.
- Under `:lcd`, a second dev terminal can be created because the identity key reads
  `getcwd(0)` while the job inherits the global working directory. Accepted and documented.

## References

- `specs/758_sf1_picker_choose_release_or_dev_on_launch/plans/01_sf1-release-dev-picker.md`
- `specs/758_sf1_picker_choose_release_or_dev_on_launch/reports/01_sf1-release-dev-picker.md`
- `specs/758_sf1_picker_choose_release_or_dev_on_launch/handoffs/` (phases 1-3)
- `specs/758_sf1_picker_choose_release_or_dev_on_launch/records/full-sweep-owed.jsonl`
