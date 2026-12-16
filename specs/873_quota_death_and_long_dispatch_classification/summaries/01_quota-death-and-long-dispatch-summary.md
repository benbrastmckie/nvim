# Implementation Summary: Task #873

- **Task**: 873 - Classify a dispatch that died on a usage limit, or is waiting on a long rented build, for what it is
- **Status**: [COMPLETED]
- **Started**: 2026-12-16T18:12:00Z
- **Completed**: 2026-12-16T22:35:00Z
- **Effort**: ~4.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_quota-death-and-long-dispatch.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Four fixes to `/orchestrate`'s handling of a dispatch that died or is still working, landing
entirely in the source store (`agent-system/extensions/**`) and redeployed to this repository and
to the consumer repository, `/home/benjamin/Projects/Sapience/sapience-hackathon`: a usage-limit
death is now classified as infrastructure even when an older dispatch's handoff is present but
stale; a progressing rented build can extend the watchdog's outer bound instead of being read as
a stall; the conclusion now names a still-running rented machine, its hourly cost, and a takeover
command; and the shared Stage-0 metadata contract now states `dispatch_seq` explicitly, with the
two inlined agent files that were missing it fixed.

## What Changed

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — widened the quota/
  context-exhaustion gate to `[ ! -f "$handoff_file" ] || [ "$handoff_stale" = "true" ]`; added a
  suppression guard so a pending `HANDOFF_STALE_OR_ABSENT` capture is not double-recorded when
  the quota/context arm is about to absorb it; restricted the general RECOVERY_DECLINED elif/else
  arms to genuine absence (a correction discovered via the suite's own pre-existing regression
  fixtures); added `_record_open_offload_runs`, called at the quota-dead, stall-suspected, and
  strand-suspected classification sites, appending to `.open_offload_runs` via the guarded
  `lib/offload-run-probe-lib.sh` probe.
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` — restructured the
  `rc=124` handler into a two-pass loop (unresolved-task scan first, then a probe/re-arm
  decision), adding a bounded re-arm (new `--max-extensions` flag, default 3) when this session
  owns a progressing offload run, with a loud ceiling notice when exhausted.
- `agent-system/extensions/core/scripts/lib/offload-run-probe-lib.sh` — new sourced-only library:
  `offload_probe_available` / `offload_probe_open_runs_owned`, guarded against the solver
  extension's runstate/cost libraries being absent.
- `agent-system/extensions/core/scripts/skill-base.sh` — new
  `skill_orchestrate_append_open_offload_run` helper, mirroring
  `skill_orchestrate_append_detected_defect`'s shape.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `open_offload_runs //= []`
  initializer.
- `agent-system/extensions/core/context/patterns/early-metadata-pattern.md`,
  `agent-system/extensions/core/context/formats/return-metadata-file.md` — `dispatch_seq` added
  to the Stage-0 worked examples and scoped explicitly to the Stage-0 and terminal writes (never
  a mid-phase `partial_progress` overwrite).
- `agent-system/extensions/cslib/agents/cslib-vet-agent.md`,
  `agent-system/extensions/present/agents/slide-planner-agent.md` — `dispatch_seq` added to
  their inlined Stage-0 JSON blocks.
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md`,
  `agent-system/extensions/core/context/contracts/conclusion-stage.md` — new "Open offload runs"
  bullet class and its place in `### Needs Attention`'s stated order and `(ii)` enumeration.
- `agent-system/extensions/core/manifest.json`,
  `agent-system/extensions/core/index-entries.json` — registered the two new files; reconciled
  `line_count` for every edited context note.
- Three new/extended test suites: `tests/test-offload-run-probe-lib.sh` (new, 7 cases),
  `tests/test-orchestrate-cycle-postflight.sh` (+3 fixtures for the stale-handoff fix, +3 for the
  open-offload-run append), `tests/test-orchestrate-dispatch-watchdog.sh` (+6 cases for the
  re-arm).
- `.claude/**` — redeployed in this repository and in
  `/home/benjamin/Projects/Sapience/sapience-hackathon`.

## Decisions

- Widening the stale-handoff gate reused the already-computed `handoff_stale` flag rather than
  adding a second staleness check (D1).
- The watchdog's bound is re-armed from inside the `rc=124` handler by relaunching the same
  bounded `timeout` window, rather than moving bound enforcement into the internal sweep loop
  (D2) — the internal loop's own stranded-detection path and fixtures stay untouched.
- The offload-run probe lives in one new core library, sourced by both the watchdog and
  postflight, rather than two independent guarded reads (D3).
- The conclusion's open-offload-runs bullet is advisory only, modeled on "System Defects
  Detected" — it never changes verdict, `infra_exempt_cycle`, or any task status (D5).
- `takeover_command` is computed at call/render time (grepping the two solver scripts for
  `--attach`/`--fetch`), never hardcoded, so it will automatically flip once task #870 lands a
  non-destructive form.

## Plan Deviations

- **Phase 1, Task 3**: the plan asked to confirm the pending-defect suppression already held; it
  did not. Fixed with a new suppression guard, plus a second, related fix (restricting the
  general RECOVERY_DECLINED elif/else arms to genuine absence) discovered via the suite's own
  pre-existing regression fixtures catching a double-recording/misattribution regression the
  first fix alone introduced.
- **Phase 2, Task on `cslib-implementation-agent.md`**: confirmed (not assumed) the inlined block
  there is a mid-phase `partial_progress` overwrite, not a Stage-0 write; no edit made, matching
  the plan's own authoring-time reading.
- **Phase 3/4**: two Scope Hypothesis corrections recorded in the plan's own checklist annotations
  — `cost_lookup_shape` takes `<provider> <server_type> <location>`, not a single arg; the
  watchdog has no literal multi-candidate repo-root array to mirror, so a single `[ -f ]` guard
  was used instead (matching the existing `task-lookup-lib.sh` sourcing precedent).
- **Phase 6**: the first local redeploy attempt surfaced two lint findings
  (`lint-subject-resolution-declaration.sh`, `lint-test-root-resolution.sh`) against this task's
  own Phase 3-5 test fixtures' solver-library resolution code; fixed (added missing
  `common_test_declare_subject` calls; replaced a literal 3-level relative walk with the
  sanctioned `common_test_ext_root` helper) and committed before the successful redeploy.

## Verification

- Build: N/A (shell scripts and markdown only)
- Tests: `test-orchestrate-cycle-postflight.sh` (510/510), `test-orchestrate-dispatch-watchdog.sh`
  (32/32), `test-offload-run-probe-lib.sh` (7/7), `test-manifest-scripts-sync.sh`,
  `test-common-lib.sh`, `test-index-entries-schema.sh`, `test-generate-context-line-counts.sh`,
  `test-validate-return-meta.sh`, `test-orchestrate-cycle-plan.sh`,
  `test-skill-base-lifecycle.sh`, `test-orchestrate-conclusion-finalize.sh` — all passed.
  `shellcheck -S warning` clean on every touched script. This invocation's own scoped
  `verify-touched.sh` pass: 99/100 suites passed, the one failure (`test-gate-cache-equivalence.sh`)
  pre-existing per `known-failures.txt`, 0 NEW.
- Files verified: Yes
- Gate 5 (manifest-driven category parity + content-hash equality): PASS, both deployed trees.
- `deploy-headless.sh`: `landed_verify_clean` in this repository and in the consumer repository.

## Impacts

- A dispatch that dies on a model usage limit is no longer misclassified as a stranded/failed
  dispatch merely because an older dispatch left a handoff file behind — no re-prompt onto the
  same exhausted model.
- A dispatch driving a rented offload build can run for hours past the watchdog's 3000s default
  without a false `outer_bound_reached` alert, bounded by `--max-extensions` (default 3) so a
  forever-touched record cannot hold the watchdog open indefinitely.
- An operator reading a batch's conclusion now sees any rented machine still billing, its hourly
  cost, and a takeover command, without having to dig through a dead dispatch's own logs.
- `dispatch-return-meta-probe.sh` can now decide freshness from a Stage-0 write that carries
  `dispatch_seq`, for every agent following the shared contract (plus the two that previously
  inlined their own non-conforming JSON block).

## Follow-ups

- Task #870 (currently `[BLOCKED]` on #860): once it lands a non-destructive `--attach`/`--fetch`
  command for `solver-offload-run.sh`/`solver-offload-reap.sh`, confirm the conclusion's
  `takeover_command` render-time probe flips to naming it automatically (recorded as a cross-task
  `issue-record.sh` entry on this task; this plan created no dependency edge).
- The two OWED paths and one NO-SUITE-BY-CLASS path from this invocation's own `verify-touched.sh`
  run (recorded to `records/full-sweep-owed.jsonl`) are deferred to the once-per-batch close, not
  forgiven.

## References

- Plan: `specs/873_quota_death_and_long_dispatch_classification/plans/01_quota-death-and-long-dispatch.md`
- Research report: `specs/873_quota_death_and_long_dispatch_classification/reports/01_quota-death-and-long-dispatch-classification.md`
