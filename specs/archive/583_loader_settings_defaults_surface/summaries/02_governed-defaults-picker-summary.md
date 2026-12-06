# Implementation Summary: Governed Session-Defaults Picker Surface

**Completed**: 2026-12-06
**Duration**: ~4 hours

## Overview

The `<leader>al` agent-system loader picker gains a `[Defaults]` section listing each
agent-system-governed session default (`outputStyle`, `model`, `enableAllProjectMcpServers`)
with its current source-store value, selectable from a fixed allowed-value list. Selecting a
value writes it into the source-store `settings.local.json` template and resyncs the current
repo, so a governed change is now a picker action rather than a hand edit to a Lua table. No
source-store edit was required: every value this plan brings under governance was already
correct in the template.

## What Changed

- `lua/neotex/plugins/ai/shared/extensions/loader.lua` — `AUTHORITATIVE_ROOT_FILE_KEYS` entries
  changed from bare key-name strings to descriptor tables (`key`, `label`, `allowed_values`,
  `help`); added `model` and `enableAllProjectMcpServers` descriptors alongside the existing
  `outputStyle` one; `reconcile_authoritative_keys` now normalizes through a new
  `authoritative_key_name` accessor; added the public `M.governed_keys(filename)` read path.
- `lua/neotex/plugins/ai/shared/extensions/loader_spec.lua` — new spec file (7 assertions)
  covering governed-key reassertion, non-governed-key survival, template-absent-key
  non-deletion, and every fail-soft degenerate case, all through the module's public
  `M.copy_category` entry point.
- `lua/neotex/plugins/ai/claude/commands/picker/init.lua` — new `is_default_key` selection
  branch (submenu over the row's `allowed_values`, source-store write via `merge.write_json`,
  current-repo resync, fail-soft error reporting) and the flag added to all four secondary
  keymap guards (`<C-l>`, `<C-u>`, `<C-s>`, `<C-e>`); plus a config-resolution fix found during
  Phase 4 verification.
- `lua/neotex/plugins/ai/claude/commands/picker/display/entries.lua` — new
  `M.create_defaults_entries(config)` (heading row plus one child row per governed key, built
  key-agnostically from each descriptor), wired into `M.create_picker_entries` adjacent to the
  three bulk-operation special entries; SYNC OBLIGATION comment extended; plus the same
  config-resolution fix and an OpenCode no-op guard found during Phase 4 verification.

## Decisions

- **`model`'s `"default"` value is empirically confirmed invalid and omitted.** Writing
  `model: "default"` into a scratch `settings.local.json` and starting a real `claude` session
  against it produced an immediate `[claude-code:unrecognized_model]` error before any API call
  — exactly the silent-session-start failure this feature exists to prevent. `model`'s
  `allowed_values` is `{"opus", "sonnet", "haiku", "fable"}`, no `"default"` entry.
- **Governed-key descriptors stay a Lua table (D2), enriched rather than promoted to manifest
  data.** A code comment records the reconsideration trigger (roughly 5-6 keys) and D4's
  admission bar (a measured cross-repo drift is required before a new key is governed).
- **Phase order was handler-before-display**, so every intermediate commit left the tree in a
  working state: Phase 2's `is_default_key` branch and guards were unreachable until Phase 3
  created the rows that trigger them.
- **The picker's own config (`shared.picker.config`) is not the extension-system config
  (`shared.extensions.config`).** `manifest.get_extension` needs the latter
  (`global_extensions_dir`); passing the picker config directly always resolved to `nil`. Found
  during Phase 4's own adversarial verification (not assumed from reading the code), fixed by
  resolving the extension-system config via `<extensions_module>.config.get()` in both
  `picker/init.lua` and `entries.lua`.
- **`loader.governed_keys()` is now called with `config.settings_file`, not a hardcoded
  `"settings.local.json"` literal**, so the `[Defaults]` section correctly renders nothing for
  the OpenCode preset (whose settings file is `settings.json`, with no declared governed keys —
  D7's non-goal), rather than incorrectly offering Claude's governed keys there.

## Plan Deviations

- **Phase 4 ("Files to modify: none planned") modified two files.** Criterion 1's adversarial
  test (run via the real production code path, not reasoned about) found the config-resolution
  defect above. Fixed in the same phase rather than deferred, since the feature did not actually
  work without it. See the plan's Phase 4 Scope Hypothesis annotation and Files-to-modify entries
  for the full account.
- **`verify-touched.sh`'s aggregate suite run was unreliable across every phase of this
  dispatch**, flagging a different unrelated suite as NEW-failing on most invocations, always
  green on direct isolated re-run moments later. Attributed to a concurrent sibling task (730)
  editing this same shared working tree. Discharged via direct module-load and
  `loader_spec.lua` checks instead; recorded in this task's issue log (class
  `concurrent-writer-noise`) and in each affected phase's plan annotations.
- No other deviations. Phases 1-3 followed the plan exactly.

## Verification

- `loader_spec.lua`: 7/7 assertions green via `PlenaryBustedFile`.
- All four touched modules (`loader.lua`, `loader_spec.lua`, `picker/init.lua`, `entries.lua`)
  load headless with 0 errors.
- All five dispatch-owed criteria demonstrated against the real, live code path (not a mock):
  1. A governed change (`outputStyle`) applied via the real write+resync path, diff showed
     exactly one changed key, restored afterwards.
  2. A hand-edited non-governed key (`enabledMcpjsonServers`) survived a real resync unchanged;
     `permissions.allow`'s count held at 54 throughout every operation in this phase.
  3. `vim.ui.select`'s choice list is built solely from each key's declared `allowed_values` plus
     `"Cancel"` — no free-text path exists, confirmed structurally.
  4. A governed change survived the real `exts.wipe()` (`[Regenerate]`'s own call) — the
     regenerated deployed file held the governed value, not the pre-change one, confirming D6's
     traced restore-before-reconcile ordering empirically.
  5. A real extension unload/load cycle (`approvals`) succeeded; `[Reload All]`/`[Regenerate]`
     paths were each exercised multiple times successfully; `[Global Update]`'s code is
     untouched.
- Record 582 (`concise_output_style_default`) confirmed already archived, absent from
  `state.json`'s `active_projects` and `TODO.md` — no action owed.
- `git diff --exit-code -- agent-system/extensions/core/root-files/settings.local.json` is clean
  at task close.

## Notes

Three operations in Phase 4 (the governed-key write, the hand-edit survival test, and the
destructive `[Regenerate]` wipe) ran against this host repo's own live, deployed
`.claude/settings.local.json` and the real source-store template — the plan's own stated test
subject. Each was captured before and restored immediately after; the live session's own output
style was observed to flip to the harness's built-in `default` style mid-test (confirming
propagation actually works) and was restored to `Concise` before the dispatch closed.

## Impacts

- A future governed key is added to `AUTHORITATIVE_ROOT_FILE_KEYS` purely as a descriptor-table
  entry; the picker surface, the reconcile path, and the keymap guards all pick it up with no
  further code change, by construction.
- `permissions` remains entirely outside the governed-key mechanism, by design — no code path
  introduced by this plan can write it.

## Follow-ups

- The settings-layering context-file recommendation (moving the global/per-repo layering table
  into a durable `context/project/neovim/domain/` file) remains open, as the plan's Non-Goals
  section recorded — deliberately out of scope here.
- `[Global Update]`'s cross-repo reach stays flagged, in the new child rows' `detail` text, as
  currently unreliable pending the separately-tracked repo-registry repair.

## References

- Plan: `specs/583_loader_settings_defaults_surface/plans/02_governed-defaults-picker.md`
- Research: `specs/583_loader_settings_defaults_surface/reports/02_governed-defaults-picker-decisions.md`,
  `specs/583_loader_settings_defaults_surface/reports/01_loader-settings-defaults-seed.md`
- Issue log: `specs/583_loader_settings_defaults_surface/issues.jsonl`
