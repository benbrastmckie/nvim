# Implementation Summary: Task #800

- **Task**: 800 - solver_offload_disposal_guard
- **Status**: [COMPLETED]
- **Started**: 2026-12-10T00:00:00Z
- **Completed**: 2026-12-10T03:50:00Z
- **Effort**: ~4 hours
- **Dependencies**: None
- **Artifacts**: plans/01_disposal-authority-guard.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Made the label-scoped owned-resource listing (`provider_list_owned`) the unconditional teardown
AUTHORITY for the solver extension's cloud offload transport, on every disposal exit path,
rather than a fallback consulted only when a cached resource identifier happened to be empty.
One shared library function, `dispose_owned_by_label`
(`agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh`), now implements the
"query by label, destroy the union, classify what was not anticipated" logic exactly once,
replacing three independently-maintained copies across `solver-offload-run.sh`'s `do_destroy`,
`solver-offload-snapshot.sh`'s `cleanup_on_exit`, and `solver-offload-reap.sh`'s `reap_one_run`.
A new structural lint plus two behavioral regression cases pin the property that no future edit
can reintroduce the identifier-only decision. No cloud infrastructure was provisioned; every new
and extended test runs against stub provider adapters.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` — new. The single
  disposal-authority implementation (`dispose_owned_by_label`): queries the label unconditionally,
  destroys the de-duplicated union of the caller's known identifier and every label-query find,
  classifies each target against the run's own `resources[]` entries (anticipated / anticipated
  via recovery / genuine leak), reports a genuine leak loudly (`[LEAK DETECTED]`, stderr) and
  records it durably before destroying it, and honors a dry-run mode.
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` — added
  `runstate_get_resources`, a read-only accessor returning a run record's `resources[]` entries
  as `type value id_known` triples, so the dispose library never reaches into `run.json`'s own
  layout.
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — `do_destroy` now delegates
  unconditionally to `dispose_owned_by_label`, replacing its two-branch (identifier-empty vs.
  known) body. `STILL_RUNNING_MSG` is echoed once on the disposal-failure path.
- `agent-system/extensions/solver/scripts/solver-offload-snapshot.sh` — `cleanup_on_exit`
  delegates the same way.
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` — `reap_one_run` delegates the
  same way, keeping its own banner, "nothing found" message, `--dry-run` reporting, post-destroy
  re-query, `PROVIDER_ERROR`/`UNDESTROYED` accounting, and the unfiltered `provider_list_all`
  visibility report intact.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` — new. Unit suite
  for the shared function (6 behavioral cases) plus a structural anti-regression lint (S1/S2/S3,
  7 checks) asserting every call site delegates to the shared function, that
  `provider_list_owned` is never called directly outside the library (the reaper's one
  legitimate post-destroy re-query excepted), and that no identifier-emptiness gate exists
  inside either `EXIT`-trap disposal function's own body.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — stub
  provider fidelity raised (a normal successful create is now also recorded into the owned-listing
  fixture, as a real provider's listing would eventually reflect); two new regression cases
  (known-identifier-plus-extra-resource; resume-plus-extra-resource).
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` — four new cases
  covering the `runstate_get_resources` accessor.
- `agent-system/extensions/solver/manifest.json` — declared the two new files in
  `provides.scripts`, in sorted order.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — rewrote the
  "Disposal" paragraph to state the unconditional-authority behavior, the union rule, the single
  shared implementation, the loud leak report, and the reaper's remaining out-of-process role.
- `agent-system/extensions/solver/index-entries.json` — `line_count` reconciled for the edited
  note (187 -> 200); `summary` field reviewed and left unchanged (see Decisions).
- Regenerated: the deployed `.claude/**` tree (Phase 6).

## Decisions

- **Union, not sole, authority.** The shared function destroys the de-duplicated union of the
  caller's known identifier and everything the label query returns, rather than treating the
  listing as the only input — a listing that lags its own create call would otherwise destroy
  nothing on a path that today correctly destroys one resource.
- **The reaper script keeps its distinct out-of-process role**, unwired to run automatically from
  either of the other two scripts — every in-process exit now runs the same authority logic the
  reaper always did, so there is no longer a weaker exit-time check beside a stronger manual one.
- **Leak classification consumes the run record's own `resources[]` entries one-to-one** (by id
  match, then by unconsumed intent-entry type), not by resource type alone — a duplicate server
  from a retried create is exactly the case a type-only rule would have missed.
- **A destroyed leak does not change the exit status** — only an undestroyed resource does,
  unchanged from the transport's existing behavior.
- **No new dry-run harness for `solver-offload-snapshot.sh`** — `--create` performs real
  `scp`/`ssh` immediately after create, so an end-to-end harness would be a transport change, not
  a disposal guard. `cleanup_on_exit` is covered instead by the shared function's own unit suite
  plus the structural lint.
- **Both canonical `[ERROR]`/`[DESTROYED]` message templates were unified** into the one
  vocabulary the plan's Phase 1 contract named, superseding the two previously slightly different
  wordings `do_destroy`'s two branches used.
- **Registration descriptions need no update.** None of the extension README table row, the
  context README's one-line entry, or `index-entries.json`'s `summary` field ever named
  disposal/teardown as its own enumerated transport component, before or after this task — this
  task changes who holds authority over an already-existing teardown decision, not whether the
  transport disposes of resources at all.

## Plan Deviations

- Phase 3's own `files_touched` omitted `solver-offload-dispose-lib.sh` (a provider-name-leak-lint
  fix to its header comment, made during that phase's own verification work); the edit sat
  uncommitted until Phase 6's own working-tree check found it and landed it via a scoped
  follow-up commit, attributed to phase 3 in the commit message.

## Verification

- Build: N/A (bash scripts; `bash -n` syntax-checked on every edited script)
- Tests: `test-solver-offload-dispose.sh` 15/15, `test-solver-offload-run-dryrun.sh` 20/20,
  `test-solver-offload-runstate.sh` 16/16, `test-solver-offload-candidate-check.sh` and
  `test-solver-offload-provider-seam.sh` green — all passed again from the deployed tree in
  Phase 6.
- Both new regression cases (case 8 behaviorally; S2/S3 structurally) were independently
  confirmed to FAIL against a scratch copy carrying the pre-Phase-2 identifier-gated
  `do_destroy` body.
- Gates 3 (doc-lint), 4 (task-reference lint), 5 (manifest-parity), and 13 (whole-tree orphan
  detection) all pass after the redeploy.
- No live provider call and no cloud resource was created at any point — every suite runs
  against a hand-written stub adapter.
- Files verified: Yes.

## Impacts

- Every solver-offload disposal path (the run script's `EXIT` trap, the snapshot script's `EXIT`
  trap, and the standalone reaper) now shares one implementation; a future fix to the disposal
  logic lands once, not up to three times.
- Any future edit that reintroduces an identifier-emptiness gate around the label query, or
  bypasses the shared function at any of the three call sites, is now caught by the structural
  lint in `test-solver-offload-dispose.sh` before it can reach a live run.

## Follow-ups

- None.

## References

- Plan: `specs/800_solver_offload_disposal_guard/plans/01_disposal-authority-guard.md`
- Research: `specs/800_solver_offload_disposal_guard/reports/01_disposal-guard-general-research.md`
- New library: `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh`
- New suite: `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh`
