# Implementation Summary: Task #731

**Completed**: 2026-12-06
**Duration**: ~1 hour

## Overview

Added a `<leader>aP` which-key entry under the Sapience `<leader>a` group that reports the
current repository's Sapience capture state (absent / disabled / enabled) and toggles it via the
vendor `sapience projects on|off` CLI, through a Telescope confirmation dropdown. All four
`vim.*`-only primitives live in the portable `lua/neotex/plugins/ai/sapience/init.lua` module;
the confirmation UI lives in the shared picker layer; Lua never writes
`~/.sapience/config.json` directly anywhere in this change.

## What Changed

- `lua/neotex/plugins/ai/sapience/init.lua` — added `capture_repo_root(bufnr)`,
  `capture_status(root, opts)`, `capture_extraction_active(opts)` (returns `active, pid`), and
  `capture_set(root, enabled, cb)`.
- `lua/neotex/plugins/ai/sapience/init_spec.lua` — added 10 new plenary cases covering exact-path
  classification (including the parent-entry-only discriminator), lock-pid liveness, and
  `capture_set`'s jobstart argv/executable-guard behavior. No test reads the real
  `~/.sapience/config.json` or `.run.lock`.
- `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua` — added
  `M.show_sapience_capture_picker()`, a Telescope dropdown modeled on
  `show_opencode_session_picker`'s options-array-with-inline-state idiom.
- `lua/neotex/plugins/editor/which-key.lua` — registered `<leader>aP` in the `<leader>a` group,
  adjacent to the existing `<leader>ad` / `<leader>as` / `<leader>aS` Sapience cluster.
- `docs/MAPPINGS.md`, `docs/AI_TOOLING.md` — added the `<leader>aP` row and extended the
  `**Keybindings**:` summary line.

## Decisions

- Widened `capture_extraction_active()`'s return shape to `(active, pid)` so the pre-flight
  advisory can name the live extraction pid, as the plan's own wording required; this is
  backward-compatible with the boolean-only call sites written against it in the same task.
- `capture_status`'s second return value (`problem`) is reserved for a genuine read/decode
  failure; a successfully-read "no matching entry" case returns `"absent", nil`, not a problem.
- Liveness in `capture_extraction_active` uses `vim.uv.kill(pid, 0) == 0`, confirmed by direct
  headless probe against the real (dead) lock file on this machine.

## Plan Deviations

- **Phase 4, "Verify non-interference with the SessionStart hook"** (altered): the end-to-end
  toggle round trip through the real `<leader>aP` keymap worked cleanly and restored the
  repository to `enabled: true` with no duplicate entry. While reproducing the hook's own exact
  invocation to confirm it, direct testing showed the user-level, globally-installed
  `$HOME/.claude/scripts/setup-sapience-mcp.sh` is STALE relative to this repository's own
  deployed copy: it still has the pre-task-730 symmetric on/off idempotence (exits only when the
  state already matches `VALUE`), not the seed-if-absent `on`-branch (exits whenever an
  exact-path entry exists at all). Reproduced directly: disabling this repo's capture via the
  vendor CLI, then running the SessionStart hook's own call
  (`setup-sapience-mcp.sh --capture-set on --project <path> --quiet`) against the GLOBAL copy
  DID re-enable the disabled entry -- the exact hazard task 730 exists to prevent, still live in
  the installed environment today because the global copy was never refreshed. This is an
  install/deploy-propagation gap in a file this plan's Non-Goals explicitly exclude editing
  (`setup-sapience-mcp.sh`'s own mechanics); logged via `issue-record.sh`
  (`infrastructure/transport unavailable`, severity costly), not fixed here.
- **Phase 4, "Record the `file_scope` discrepancy"** (altered, narrower than the plan's own
  description): a live re-check of `specs/state.json` at implementation time shows `file_scope`
  for this task names `lua/neotex/config/keymaps.lua` (correctly not touched by this plan) but
  ALREADY INCLUDES `which-key.lua` and `ai-tool-picker.lua` — contrary to the plan's own text,
  which claimed those two were omitted. The only real discrepancy is `keymaps.lua`. `keymaps.lua`
  was not edited to make the declaration true, per the plan's own instruction.

## Verification

- `init_spec.lua`: 24 Success / 0 Failed / 0 Errors (14 baseline + 10 new).
- All four touched Lua modules (`sapience/init.lua`, `sapience/init_spec.lua` load,
  `shared/picker/ai-tool-picker.lua`, `editor/which-key.lua`) load cleanly under
  `nvim --headless -c "lua require(...)" -c "qa!"`.
- `<leader>aP` resolves to a live normal-mode mapping carrying the registered `desc`, confirmed
  after manually firing `User VeryLazy` in a headless session (which-key.nvim's lazy trigger
  needs a UI client that a plain `--headless` session never attaches; every pre-existing
  `<leader>a*` mapping shows the same `maparg()` emptiness until `VeryLazy` fires — not specific
  to this change).
- Full real end-to-end round trip through `<leader>aP` itself (not a bypass): opened on a buffer
  inside this repository showing `enabled`, selected the toggle option, confirmed the
  notification sequence ("toggling off..." then "disabled for ... -- <CLI stdout>"), and
  `~/.sapience/config.json`'s exact-path entry flipped to `enabled: false`; repeated the keymap
  to toggle back, confirming `enabled: true` restored, 1 entry, no duplicates (16 total
  `capture.projects` entries unchanged, matching the pre-task count).
- Dismissing the picker via `<Esc>` leaves `~/.sapience/config.json` byte-for-byte unchanged
  (confirmed via `sha256sum` before/after).
- A scratch buffer outside any repository: `capture_repo_root(0)` returns `nil`; invoking the
  picker from such a buffer reports "not inside a repository -- no change made" and opens no
  picker.
- `git diff | grep -n '^+.*print('` returns nothing; `grep -rn 'sapience/config.json' lua/'`
  shows only read-path references (and doc comments), no write path.
- Scoped gate discharge (batch deferral in effect): `verify-touched.sh` over all six touched
  paths reports green (3 suites selected + 102 total passed via the OWED-fallback battery, 0
  failed); `lua/neotex/plugins/ai/sapience/init.lua` resolves to the 3 explicitly mapped suites
  (`test-deploy-orphans.sh`, `test-deploy-verify-overlap.sh`, `test-mcp-merge-target.sh`); the
  other five touched paths (`init_spec.lua`, `ai-tool-picker.lua`, `which-key.lua`,
  `docs/MAPPINGS.md`, `docs/AI_TOOLING.md`) recorded OWED in
  `specs/731_sapience_capture_toggle_keymap/records/full-sweep-owed.jsonl`, per this dispatch's
  own batch-gate deferral directive. The full gate set (`verify-deploy.sh`) was NOT run
  independently in this dispatch; it is deferred, in full and unforgiven, to the
  once-per-invocation orchestration close.

## Notes

- No `agent-system/extensions/**` source-store files were touched by this task, so no
  `deploy-headless.sh` run was owed before returning.
- The which-key icon `󰔡` matches this repository's own established toggle-icon convention
  (used by `<leader>gt`, `<leader>iB`, `<leader>ig`, and the LSP toggle entry).

## Impacts

- A future session's capture-state verification for THIS repository must account for the
  GLOBAL `$HOME/.claude/scripts/setup-sapience-mcp.sh` staleness noted above until that install
  path is refreshed independently; until then, a session-start re-run of the hook can silently
  re-enable a repository a user explicitly disabled via `<leader>aP` (or the vendor CLI/app
  panel directly).
- `README.md`'s own `<leader>a` table remains pre-existing drift (lists `<leader>am`/`<leader>ao`/
  `<leader>ab`/`<leader>ah`, none registered today) and was deliberately left untouched, per the
  plan's Non-Goals.

## Follow-ups

- Refresh the globally-installed `$HOME/.claude/scripts/setup-sapience-mcp.sh` so its
  `--capture-set on` seed-if-absent fix (task 730) actually reaches the SessionStart hook that
  invokes it, closing the gap this task's own verification surfaced.

## References

- Research: `specs/731_sapience_capture_toggle_keymap/reports/01_sapience-capture-toggle-keymap.md`
- Plan: `specs/731_sapience_capture_toggle_keymap/plans/01_sapience-capture-toggle-keymap.md`
