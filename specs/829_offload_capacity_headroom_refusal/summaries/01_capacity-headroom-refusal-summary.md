# Implementation Summary: Task #829

- **Task**: 829 - offload_capacity_headroom_refusal
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T00:00:00Z
- **Completed**: 2026-12-12T00:30:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Artifacts**: plans/01_capacity-headroom-refusal.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Gave the Hetzner offload adapter's `provider_quota_report` a real headroom comparison: a
measured, conservative dedicated-vCPU-core limit constant compared against the live
account-wide sum plus the requested shape's own cores, with an availability-correct shared
alternative listing on refusal. Wired its exit code into `solver-offload-preflight.sh`'s check
(f), which previously could only ever print `[INFO]` and never contribute a `[FAIL]`. Added
regression coverage for the new PASS/FAIL/boundary/shared/empty-argument behavior, then
redeployed.

## What Changed

- `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh` — added
  `SOLVER_OFFLOAD_HETZNER_DEDICATED_CORE_LIMIT_CONSERVATIVE=16` (measured `[16, 31]` interval,
  derivation in a comment); changed `provider_quota_report` to accept `<server_type>
  <location>`, refusing on either empty; added a `shared`-shape bypass (allowance stated as not
  consulted) and a `dedicated`-shape sum-and-compare path that returns 1 with an
  availability-correct (`locations[].available`-filtered, never `prices[]`-inferred) alternative
  listing on exceeding the limit; added `_hetzner_server_types_json` (shared single-fetch
  helper for `provider_server_types` and `provider_quota_report`) and
  `_hetzner_cost_lookup_shape` (best-effort, self-sourcing, silent-on-miss pricing for the
  alternative listing); corrected the now-false "NOT a headroom check" header comments, and the
  pre-existing displacement of `provider_quota_report`'s own header comment two functions above
  its actual definition.
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` — check (f)'s call site
  now passes `"$SERVER_TYPE" "$LOCATION"`, captures the exit code, and folds it into `FAILURES`
  like checks (a)-(e); corrected the matching header-comment and inline-comment language.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh` — the
  stub adapter's `provider_quota_report` is now a fixture mirroring the real contract shape
  (refuse-on-empty, shared bypass, dedicated sum-vs-16 comparison with a
  `STUB_QUOTA_FAKE_USED_CORES` seam announced loudly whenever active); added cases (e1)-(e5):
  dedicated-within-limit PASS, dedicated-over-limit FAIL (interval named, confirmed folded into
  the aggregate `FAILURES` count), an exact-boundary PASS, a shared PASS with "not consulted"
  wording and the seeded usage never appearing in output, and an empty-argument refusal tested
  directly against the real adapter (the full CLI path cannot reach that branch, since
  `solver-offload-preflight.sh`'s own upstream shape-resolution guard refuses first).
- Regenerated this repository's deployed `.claude/` tree via `deploy-headless.sh` (gitignored,
  not a tracked change).

## Decisions

- Absorbed the reference gate's mechanism (measured interval, dedicated-vs-shared bypass,
  availability-correct alternative listing) rather than its file, matching the plan's own
  framing — the reference script's CLI and inline-Python plumbing were not needed here.
- No lockfile: the live, unfiltered `hcloud server list` already is the authoritative registry
  this comparison reads, so the headroom check subsumes a lease at no extra cost.
- `cost_lookup_shape` for alternative-shape pricing is reached via a new adapter-local
  `_hetzner_cost_lookup_shape` helper that self-sources `solver-offload-cost-lib.sh` relative to
  the adapter's own file location, rather than an eager `source` line added to
  `solver-offload-preflight.sh` — the latter would have broken the preflight-shape test's
  isolated stub-scripts copy, which deliberately copies only three of the four libraries.
- Ported the conservative end (`16`) of the measured interval, not the looser single-sourced
  figure, per the plan's own risk framing: a false refusal costs only a re-read.

## Plan Deviations

- **Task 1 (extra)**: reached `cost_lookup_shape` via a new, self-sourcing adapter-local helper
  instead of an eager preflight.sh source line — see Decisions above and Phase 1 progress file.
- **Task 1 (extra)**: corrected a pre-existing file-ordering defect (the old
  `provider_quota_report` header comment sat two functions above the function it described) in
  the same edit rather than perpetuating it.
- **Task 2 (extra)**: the empty-`server_type`/`location` regression case is tested directly
  against the real adapter (not the stub end-to-end path), because
  `solver-offload-preflight.sh`'s own upstream shape-resolution refusal structurally prevents an
  empty value from ever reaching check (f) through the normal CLI.

None of these narrow the plan's own goals; all are recorded inline in the plan's phase
checklists and in each phase's progress file `deviations` array.

## Verification

- Build: N/A (bash scripts)
- Tests: Passed — `test-solver-offload-preflight-shape.sh` (22/22) and
  `test-solver-offload-provider-seam.sh` (14/14), both run directly from the source store during
  Phases 1-2 and again via the deployed mirror through `verify-touched.sh` in Phase 3.
- Files verified: Yes — `bash -n` clean on both edited scripts; a hand-written fixture smoke
  test (ad hoc, not committed) confirmed the adapter's FAIL/PASS/boundary/shared/empty behavior
  directly against the real `provider_quota_report`; deployed-vs-source drift confirmed clean
  via direct `diff` after redeploy.

## Impacts

- `solver-offload-preflight.sh`'s check (f) can now actually FAIL a run whose requested shape
  would exceed the measured conservative dedicated-core allowance, where previously it could
  only print `[INFO]` lines and always implicitly passed.
- A refusal now names an availability-correct shared alternative in the requested location
  (never inferring availability from `prices[]` presence), giving an operator a next step
  instead of only a cause.
- The measured incident's own two-invocation race (a standalone `solver-offload-preflight.sh`
  run, followed later by a `solver-offload-run.sh` invocation that never re-checks) is not yet
  closed by this task — only the standalone advisory script gained the real check. This matches
  the plan's own stated Non-Goals (no change to `solver-offload-run.sh`) and is recorded as a
  follow-up below.

## Follow-ups

- Wire the same headroom comparison into `solver-offload-run.sh`'s own preflight step, beside
  its existing `campaign_ceiling_check` call, to close the actual two-invocation race rather
  than only the standalone advisory script's false confidence.
- Add the shared alternative shapes this refusal can now name to the tracked
  `offload-pricing.json`, so a same-cycle fallback can be priced through
  `solver-offload-estimate.sh` instead of surfacing unpriced.
- `/home/benjamin/Projects/Sapience/sf1-engine` and `/home/benjamin/Projects/Sapience/sapience-hackathon`
  each carry their own deployed mirrors of the two edited scripts and must redeploy
  independently; neither repository was touched by this task.

## References

- Plan: `specs/829_offload_capacity_headroom_refusal/plans/01_capacity-headroom-refusal.md`
- Research report: `specs/829_offload_capacity_headroom_refusal/reports/01_capacity-headroom-refusal-research.md`
- Progress files: `specs/829_offload_capacity_headroom_refusal/progress/phase-{1,2,3}-progress.json`
