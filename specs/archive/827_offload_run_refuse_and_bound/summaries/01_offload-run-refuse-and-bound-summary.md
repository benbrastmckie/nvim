# Implementation Summary: Task #827

- **Task**: 827 - Offload run refuse and bound
- **Status**: [COMPLETED]
- **Started**: 2026-12-12T16:30:00Z
- **Completed**: 2026-12-12T18:50:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: Task 825 (completed)
- **Artifacts**: plans/01_offload-run-refuse-and-bound.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed all five described defects in `solver-offload-run.sh` as six serial phases: a
configurable build deadline that records expiry as failure, a hard refusal on a missing
fingerprint-matching snapshot, an additive `&&`-joined pin gate after each side's dependency
closure materializes, an optional caller-supplied batch-list mode with a per-batch bounded
build loop, and a final redeploy. The dry-run suite grew from 47 to 65 passing cases; the
deployed mirror is byte-identical to the source store and `deploy-headless.sh` reports a clean
43/43-check verification.

## What Changed

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — all five fixes:
  - `--build-deadline-seconds N` / `SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS` (default 7200,
    validated at parse time); the poll loop now tracks completion and records an expired
    deadline as `BUILD_REMOTE_FAILED=1` instead of silently passing.
  - Provisioning refuses (`[FAIL]`, `RUN_FAILED=1`) when no fingerprint-matching snapshot
    exists; `--force-cold` remains the one explicit opt-in to the cold path (now a `[WARN]`,
    not a silent `[INFO]`).
  - An additive, existence-gated, `&&`-joined `check-pins.sh` invocation runs after the real
    dependency build on the remote hop and after the local replay gate on the local hop,
    leaving the pre-existing `;`-joined `check-controls.sh --dry-run` regeneration clauses
    byte-unchanged. Both hops' logs (`offload-pins.log`, `offload-controls-regen.log`) are
    now captured in the remote evidence fetch.
  - `--batch-list FILE` accepts a caller-supplied JSON-Lines module partition (the exact shape
    `check-controls.sh --emit-batches` writes), validated at CLI-parse time (shape, non-empty
    `modules`, alphanumeric-and-dot module names) with a hard refusal on any malformed line,
    never a silent fallback to the whole-target build.
  - With `--batch-list` present, the remote build issues one `lake build` per batch, in order,
    aborting on the first non-zero batch; per-batch `outputs-<N>.jsonl` files are merged into
    one `outputs.jsonl` before the single staging call that runs once, after the last batch.
    A coupling warning fires when batch mode runs at the bare 7200s deadline default.
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` — 18 new
  passing cases covering every fix (cold-boot refusal, the pin gate's blocking behavior,
  batch-list validation and the per-batch loop, deadline expiry via an extracted-logic
  reproduction of the real poll block, since that block only runs in real mode).

## Decisions

- Fix 3's pin-gate clause uses `{ ! [ -f scripts/check-pins.sh ] || bash scripts/check-pins.sh
  ... ; }` rather than the plan's literal `[ -f ... ] && ...` shape: the literal shape's own
  brace-group exit status is non-zero whenever the file is simply absent, which under
  `&&`-joining on both sides would have aborted the whole `BUILD_CMD` for any repo-agnostic
  consumer lacking the check — a correctness fix, not a style preference.
- Fix 1's `--batch-list` module names are resolved locally (this machine, where `jq` runs in
  an ordinary, unnested shell context) and embedded into `BUILD_CMD` as literal text, exactly
  like `${TARGET}` already is, rather than re-parsed with `jq` on the remote: a jq pipe filter
  containing a space (e.g. `.modules | join(" ")`) would break the existing
  `$(tr -d '[:space:]' < lean-toolchain)` single-quote-balance idiom BUILD_CMD already depends
  on to survive its own outer `bash -c '...'` wrapping.
- Added a defensive alphanumeric-and-dot character-class check on every `--batch-list` module
  name, mirroring `check-controls.sh --emit-batches`'s own write-time guard, enforced at
  CLI-parse time: module names are embedded directly into a remotely-executed command line, so
  an unchecked name is a command-injection vector.

## Plan Deviations

- **Phase 2**: edited the test file even though its own Files-to-modify list named only the
  main script, because its Verification section required "a case asserting the refusal path."
- **Phase 3**: pin-gate clause shape altered from the plan's literal text for correctness (see
  Decisions above); the local-hop mirror uses native `if`/`break` control flow rather than a
  single `&&`-chain string, since the local hop is already native bash control flow.
- **Phase 5**: added the alphanumeric-and-dot module-name injection-safety check, not named in
  the plan's literal task text, required for the chosen local-embedding approach to be safe.

## Verification

- Build: N/A (shell scripts; `bash -n` clean on every edit)
- Tests: `test-solver-offload-run-dryrun.sh` 65/65 passed; `test-solver-offload-replay-gate.sh`
  26/26 passed; `verify-touched.sh` scoped to this phase's own touched paths selected 7 suites,
  7 passed, 0 failed.
- Files verified: Yes — deployed `.claude/scripts/solver-offload-run.sh` and
  `.claude/scripts/tests/test-solver-offload-run-dryrun.sh` are byte-identical to the
  source-store copies (`diff -q`); `deploy-headless.sh` reports `RESULT=landed_verify_clean`
  (43/43 checks).

## Impacts

- A future paid offload run of a memory-heavy whole-target build (the motivating
  `ControlsGenerated` OOM incident) can now be bounded via `--batch-list` instead of risking a
  77-OOM-event failure, and a run that times out, loses its snapshot, or drifts off its pinned
  solver stack now fails loudly instead of silently reporting success or proceeding into an
  unsurvivable path.
- Any existing caller of `solver-offload-run.sh` that relied on the pre-fix `[INFO]`-then-cold-
  create fallback on a snapshot miss will now see a hard refusal unless it passes
  `--force-cold` explicitly — an intended behavior change, not a regression.

## Follow-ups

- The consumer-contract documentation recommendation from this task's own research (adding the
  `--emit-batches` JSON-Lines schema and the `LEAN_NUM_THREADS` concurrency lever to
  `context/project/solver/domain/cloud-offload.md`) was explicitly out of this task's
  described scope and remains open for a future task.
- `lib/solver-offload-remote-probe.sh` still does not natively capture the controls-regen and
  pin-gate logs on its own; this task worked around that from the calling script rather than
  editing the probe (out of this task's declared file scope). A future task touching that probe
  could fold the copy step in directly.

## References

- `specs/827_offload_run_refuse_and_bound/plans/01_offload-run-refuse-and-bound.md`
- `specs/827_offload_run_refuse_and_bound/reports/01_offload-run-refuse-and-bound.md`
- `agent-system/extensions/solver/scripts/solver-offload-run.sh`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh`
