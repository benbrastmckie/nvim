# Implementation Summary: Task #773

- **Task**: 773 - Port `.opencode/plugins/wezterm-hooks.js` to the OpenCode v2 plugin format so sf1-dev stops reporting a failed plugin
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T05:00:46Z
- **Completed**: 2026-12-06T05:52:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_port-wezterm-hooks-opencode-v2.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`.opencode/plugins/wezterm-hooks.js` now carries two export shapes in one file: the
unchanged v1 factory-function export (`WeztermHooksPlugin`), and a new
`export default { id: "wezterm-hooks", setup, server: WeztermHooksPlugin }` satisfying
the OpenCode v2.2.0 loader's `Module` schema. The v2 `setup` path reproduces only the
TTS / amber-tab half of the plugin's behavior (idle-trailing-edge TTS, busy-cancels,
immediate TTS on a permission/form prompt), per the owner's recorded decision to not
attempt a task-number-display substitute inside sf1-dev. A pre-existing stale hook
filename reference was also fixed in passing.

## What Changed

- `.opencode/plugins/wezterm-hooks.js` — Phase 1: replaced the stale
  `wezterm-clear-status.sh` filename reference with `wezterm-clear-task-number.sh`
  (confirmed by `ls` that the former doesn't exist and the latter does); rewrote the
  header block comment to document the dual-loader contract, which loader consumes
  which shape, and why the task-number/clear-status half is deliberately not ported to
  v2. Phase 2: added a `node:child_process` import, a `setup(ctx)` function
  implementing the v2 `Module` shape (an `AbortController`-scoped `for await` consumer
  of `ctx.event.subscribe({ types: ["session.idle", "session.status",
  "permission.asked", "form.created"] })`, reading every payload field through
  `ev.data` except the envelope-root `ev.type`), a `runHook()` helper using
  `spawn("bash", [...], { stdio: "ignore" })` with an `"error"` listener and an
  enclosing `try`/`catch` (matching v1's `.nothrow()` isolation), and the dual-shaped
  `export default`. The v1 factory body is byte-identical except for Phase 1's one
  filename fix.

## Decisions

- `runHook()` was implemented as a free function taking `(hookDir, cwd, script)`
  rather than a closure, matching the plan's description of "one `runHook(script)`
  helper" while keeping it reusable without capturing per-call state.
- The `server: WeztermHooksPlugin` key on the default export is retained even though
  it is not independently runtime-verifiable here (no plain OpenCode v1 runtime is
  installed on this machine) — it costs nothing under v2's excess-property-tolerant
  schema decode and satisfies v1.4.0's `PluginModule.server` field for any v1 loader
  reading the default export instead of the named export.

## Plan Deviations

- Phase 2's verification criterion `grep -c 'TTS_TRAILING_DELAY' .opencode/plugins/wezterm-hooks.js` returns 2
  does not hold literally: the actual count is 4, because `grep -c` counts matching
  lines and the local variable name `TTS_TRAILING_DELAY_MS` also substring-matches the
  pattern, so each export path contributes 2 matching lines (declaration + use)
  instead of 1. The substantive invariant — both export paths read
  `process.env.TTS_TRAILING_DELAY` with the identical `|| "1500"` default — is
  confirmed true by direct read of both occurrences. Recorded via `issue-record.sh`.
- Phase 3's bounded headless v2 server start could not be reached: the `sf1-opencode`
  worktree's bun CLI entrypoint fails immediately and reproducibly with
  `error: preload not found "@opentui/solid/preload"`, before reaching plugin loading
  at all (confirmed by zero growth in `~/.local/share/opencode/log/opencode-local.log`,
  still 20408 lines before and after). This is an unrelated pre-existing
  build/environment defect in that worktree's `@opentui/solid` module resolution, not
  caused by this task's edits. Per the plan's own fallback, this was recorded
  explicitly and Phase 2's static module-shape assertion stands as the only automated
  loader evidence. Recorded via `issue-record.sh`.
- During Phase 2 and Phase 3's scoped `verify-touched.sh` OWED-fallback free-cost-class
  runs (102 suites each), three separate single-suite failures occurred across
  repeated runs, each in a different suite unrelated to this plugin file
  (`test-lint-state-writer-boundary.sh`, `test-lint-agent-contracts.sh`,
  `test-manifest-scripts-sync.sh`). The first two were confirmed transient
  (100% standalone, clean on re-run) — consistent with known concurrent-multi-task-batch
  flakiness, since sibling task 770 is live on this same tree this cycle. The third
  reproduced deterministically and was traced via `git log` to commit `da4779714`
  ("task 770 phase 1: dual-copy identity fixture, observed red") — sibling task 770's
  own in-flight manifest-sync gap, named explicitly in this dispatch's Territory
  `concurrent_siblings` entry, and outside this task's declared file scope. Not fixed
  here per the Territory contract's guidance to treat an out-of-scope failure as a
  sibling's in-flight edit rather than this task's own regression. All three recorded
  via `issue-record.sh`.

## Verification

- Build: N/A (no build step for this file)
- Tests: N/A in the traditional sense; `node --input-type=module` module-shape
  assertion exits 0 and prints `shape OK wezterm-hooks` (confirms `default.id` is a
  string, `default.setup` is a function, no `effect` key, `default.server` is a
  function, and the named `WeztermHooksPlugin` export survives). `grep` checks confirm
  the stale filename is gone, every v2 payload field reads through `ev.data` except
  `ev.type`, and the v2 `setup` body contains no `command.execute.before`/
  `ctx.command`/`session.hook` usage.
- Files verified: Yes
- Scoped gates (per this dispatch's Batch Gate Deferral directive): each phase's
  `verify-touched.sh --task-dir ... .opencode/plugins/wezterm-hooks.js` OWED-fallback
  free-cost-class run and `verify-deploy.sh --skip-slow --only-gate 4 .` both passed
  cleanly on the final re-run of each phase (excluding the sibling-caused and
  transient failures noted above). The complete gate set is deferred to the
  once-per-batch orchestration close, per the dispatch directive, and not
  independently run in this dispatch.

## Impacts

- sf1-dev's OpenCode v2.2.0 loader should now load `.opencode/plugins/wezterm-hooks.js`
  cleanly (module-shape assertion confirms it satisfies the loader's schema), stopping
  the recurring "plugin failed" badge/toast this task was opened to fix.
- Plain OpenCode v1.x (no runtime installed on this machine to verify against) keeps
  the full feature set — TTS/amber-tab plus task-number-display/clear-status — via the
  unchanged named export and the `server` key on the default export.
- sf1-dev's TTS/amber-tab experience will differ slightly from plain v1: no
  task-number-display or clear-status on command submission, per the owner's explicit
  decision.

## Follow-ups

- Owner-run confirmation, recorded as outstanding rather than observed (requires an
  interactive WezTerm terminal with audio, which an agent cannot provide): a fresh
  `sf1-dev` launch shows no "plugin failed" badge, `/plugins` lists no failed server
  plugin, and an idle turn audibly triggers TTS with an amber tab.
- The plain-OpenCode v1 path is structurally preserved (unchanged named export, plus
  the `server` key) but was not runtime-exercised, because no plain OpenCode runtime
  is installed on this machine.
- The `sf1-opencode` worktree's bun CLI entrypoint currently fails immediately on
  `serve` with `error: preload not found "@opentui/solid/preload"`, independent of
  this task's change. This blocks any future automated headless-loader check against
  that worktree until resolved; out of scope for this task (a different repository).
- Sibling task 770's manifest-sync gap for
  `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` was
  observed during this task's scoped verification runs but is task 770's own
  responsibility, not addressed here.

## References

- Plan: `specs/773_port_wezterm_hooks_plugin_to_opencode_v2/plans/01_port-wezterm-hooks-opencode-v2.md`
- Research report: `specs/773_port_wezterm_hooks_plugin_to_opencode_v2/reports/01_port-wezterm-hooks-opencode-v2.md`
- Modified file: `.opencode/plugins/wezterm-hooks.js`
