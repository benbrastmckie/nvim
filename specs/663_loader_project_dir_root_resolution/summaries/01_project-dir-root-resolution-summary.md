# Implementation Summary: Loader project_dir Root Resolution

- **Task**: 663 - Resolve the extension loader's project_dir to the git toplevel instead of vim.fn.getcwd(), and refuse a load whose cwd resolves under an agent-system source store.
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T03:21:30Z
- **Completed**: 2026-12-06T04:30:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_project-dir-root-resolution.md, reports/01_project-dir-root-resolution.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The extension loader's six public entry points (`manager.load`, `unload`, `reload`,
`resync_all`, `regenerate`, `wipe`) each defaulted an omitted `project_dir` to
`vim.fn.getcwd()` with no git-root resolution and no check that the resolved directory was a
project root rather than a directory inside the `agent-system/extensions/` source store. This
implementation adds one shared resolver (`state.lua`'s `M.resolve_project_dir`, backed by a
single-home `M.is_source_store_nested` predicate), wires it into all six `init.lua` entry points
before any filesystem mutation, and binds/propagates both previously-discarded
`state_mod.write` return values so a refused ledger write can no longer be misreported as
success.

## What Changed

- `lua/neotex/plugins/ai/shared/extensions/state.lua` - extracted the
  `"agent-system/extensions/"` match into exported `M.is_source_store_nested`; added
  `M.resolve_project_dir(explicit)` (refusal on every value; git-toplevel redirection only for an
  omitted value, falling back to `vim.fn.getcwd()` unchanged on any git failure); `M.write`'s
  existing guard now delegates to the shared predicate with its error string and `vim.notify`
  call unchanged.
- `lua/neotex/plugins/ai/shared/extensions/state_spec.lua` - added unit tests for the predicate
  (both directions) and the resolver (explicit refusal, explicit value unchanged, omitted-value
  git-toplevel redirection from a non-root cwd, omitted-value cwd fallback from a non-git
  directory).
- `lua/neotex/plugins/ai/shared/extensions/init.lua` - all six entry points now resolve
  `project_dir` through `state_mod.resolve_project_dir` ahead of any filesystem mutation
  (`helpers.ensure_directory`, `loader_mod.copy_category`, `loader_mod.remove_installed_files`,
  `loader_mod.load_syncprotect`, `settings_backup.backup`, `state_mod.read`, or
  `vim.fn.delete(target_dir, "rf")`). `manager.load`/`unload`/`reload`/`wipe` return
  `false, err` on refusal; `manager.resync_all`/`regenerate` insert a single failed entry into
  their existing result-table shape and return early. Both `state_mod.write` call sites (in
  `manager.load` and `manager.unload`) now bind and propagate their return value instead of
  discarding it. LuaDoc `@return` blocks updated for every affected function.
- `lua/neotex/plugins/ai/shared/extensions/init_spec.lua` - new spec (none existed previously);
  filesystem-asserted coverage of refusal, git-toplevel redirection, the required negative
  control, and all five non-`load` entry points refusing with no filesystem mutation (including
  `manager.wipe` leaving a pre-populated `target_dir` untouched).

## Decisions

- Refusal runs on every `project_dir` value (explicit or defaulted); git-toplevel redirection
  runs only when the value was omitted. An explicit value is validated but never redirected,
  preserving the picker's multi-project `resync_all` registry-row use case.
- The `"agent-system/extensions/"` literal gets exactly one home (`M.is_source_store_nested`),
  shared by `M.write`'s existing backstop guard and the new entry-point-level resolver, rather
  than a second copy of a security-shaped match string.
- The guard runs at the six `init.lua` entry points, not solely at `state.lua`'s write
  chokepoint: the chokepoint is downstream of every file copy and of `manager.wipe`'s recursive
  delete, so a chokepoint-only guard could not prevent filesystem mutation. The chokepoint guard
  is kept as a defense-in-depth backstop, never removed.
- `manager.resync_all`/`manager.regenerate` report a refusal via their existing result-table
  `failed` list (matching their own `<project_dir>`/`<manifest>` idioms) rather than changing
  their established two-value-return-table caller contract.

## Plan Deviations

- Phase 2's verification criterion "the four pre-existing specs... still report zero failures"
  is satisfied for `state_spec.lua`, `manifest_spec.lua`, `repo_registry_spec.lua`, and
  `loader_spec.lua`, but `merge_spec.lua` reports 2 pre-existing failures unrelated to this
  task's edits: commit `5a04fbf42` ("task 706 phase 3: retire memory-nudge.sh and deregister it
  everywhere") is already an ancestor of HEAD and predates this task's own creation commit in
  git log order, but `merge_spec.lua`'s fixture (last touched by an earlier, unrelated task) was
  never updated for that retirement. `init.lua`/`state.lua`/`state_spec.lua`/`init_spec.lua` are
  the only files this task edited; `merge.lua`/`merge_spec.lua` are untouched and out of this
  task's EDIT TARGET scope. Recorded via `issue-record.sh`; not fixed here.
- One `verify-touched.sh` invocation during Phase 1, run without `--task-dir`, surfaced a
  transient `test-lint-agent-contracts.sh` "NEW" failure inside `run-all.sh`'s shared-fixture
  batch run that did not reproduce on a standalone rerun (73/73 passed) or on a clean rerun with
  `--task-dir` (102/102 passed). Treated as a transient/concurrent-batch artifact, not a real
  regression; recorded via `issue-record.sh`.
- Otherwise, implementation followed the plan as written across all three phases.

## Impacts

- A load, unload, reload, resync, or wipe invoked with a cwd inside
  `agent-system/extensions/**` now refuses loudly (or, for an omitted `project_dir`, redirects
  to the git toplevel) instead of silently writing a stray ledger or, in `manager.wipe`'s case,
  recursively deleting into the source store.
- The picker's 8 call sites into these six entry points (`lua/neotex/plugins/ai/claude/commands/picker/init.lua:127,243,271,328,496,566,568,586`)
  are unaffected in the normal case and now surface a refusal (rather than silently proceeding)
  for the two call sites that pass an explicit `project_dir` equal to the cwd from inside the
  source store — a strictly safer outcome than before.
- The complete gate set (`verify-deploy.sh`) is deferred to this `/orchestrate` invocation's
  once-per-batch close per this dispatch's Batch Gate Deferral directive, rather than run
  independently by this task.

## Follow-ups

- `merge_spec.lua`'s stale `memory-nudge.sh`-referencing fixtures (2 failures, pre-existing and
  unrelated to this task) should be repaired by a task scoped to `merge.lua`/`merge_spec.lua`,
  not this one.

## References

- `specs/663_loader_project_dir_root_resolution/reports/01_project-dir-root-resolution.md`
- `specs/663_loader_project_dir_root_resolution/plans/01_project-dir-root-resolution.md`
- `specs/663_loader_project_dir_root_resolution/handoffs/phase-1-handoff-20261206T032800Z.md`
- `specs/663_loader_project_dir_root_resolution/handoffs/phase-2-handoff-20261206T035500Z.md`
- `lua/neotex/plugins/ai/shared/extensions/state.lua`
- `lua/neotex/plugins/ai/shared/extensions/init.lua`
- `lua/neotex/plugins/ai/shared/extensions/init_spec.lua`
