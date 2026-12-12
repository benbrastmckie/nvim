# Implementation Summary: Task #826

- **Task**: 826 - Make a transported solve replay locally on a real control (offload replay artifact pinning)
- **Status**: [BLOCKED]
- **Started**: 2026-12-12T19:49:15Z
- **Completed**: 2026-12-12T20:33:15Z
- **Effort**: about 45 minutes of agent time; 0.00 USD rented; no solve run in either place
- **Dependencies**: One live cross-repository dependency: a real (non-dry-run) rented run of the
  consuming repository (`/home/benjamin/Projects/Sapience/sapience-hackathon`) reaching its
  `verify` step. None exists.
- **Artifacts**: plans/01_replay-transport-instruments.md, reports/01_offload-replay-artifact-pinning.md,
  handoffs/phase-{1..7}-handoff-*.md, records/full-sweep-owed.jsonl
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Six of seven phases are closed and committed. The four transport-side instruments the owner's
recorded decision named are landed in the source store and redeployed here: the same-source
link-divergence cases in the synthetic replay-gate control, a remote probe that captures the
native artifacts whether or not a module's key names them, a cross-machine diagnostic wired into
the `verify` step, and a corrected "Cross-Machine Freshness" account in `cloud-offload.md`.

**The task's completion criterion is not met.** No real control's transported artifacts have
been accepted by the local toolchain. The final phase is `[BLOCKED]`: no closed, non-dry-run run
record for the consuming repository carries a `verify` step. Nothing was rented, provisioned,
reaped or solved by this dispatch. A blocking decision on how to obtain the witness is returned.

## What Changed

**Phase 1, replay-gate control** (`4b8ee961f`).
`tests/test-solver-offload-replay-gate.sh` gained a second two-sided pair built from identical
source, one side's `Dep` library alone carrying `weakLinkArgs = ["-Wl,--build-id=0xdeadbeef"]`.
Case (ix): the gate exits 3 with `Dep.Basic:importArts` and the source hash equal, the
`libdep_Dep.so` dynlib input differing, and `Root/Basic.olean` byte-identical. Case (x):
`platformIndependent = true` on both sides, exit 0, the flagged trace carrying `import dynlibs`
at `00000000000006bb`. Case (xi): the flag on the solving side only, exit 3. The header's
recorded limit ("one machine cannot link two different `.so` from identical source") is gone,
and the different-rebuild cases (vii)/(viii) are described as what they are.

**Phase 2, remote probe** (`958ad5c89`). `lib/solver-offload-remote-probe.sh` resolves the dynlib
set as the union of trace-named `.so` strings and the two build-directory globs, and adds
`so-lake-hashes.txt`, `so-traces/<pkg>/<lib>.so.trace`, `so-link-traces.txt` and a path-preserving
`traces-by-path/`. `$HOME/.elan/bin` is put on PATH before the test for `elan`. The run script's
dry-run stand-in seeds a nil-`import dynlibs` trace, a package dynlib no trace names, and two
same-basename traces; the dry-run suite asserts all of it arrives.

**Phase 3, diagnostic library** (`fad49574d`). `lib/solver-offload-toolchain-lib.sh` gained
`toolchain_trace_cross_machine_diff`, `toolchain_remote_trace_path`,
`toolchain_gate_failed_targets`, `toolchain_gate_failure_class` and the entry point
`toolchain_replay_refusal_diagnostic`. The existing stored-against-recomputed comparison is kept
and every line it prints is labelled `local staleness`.

**Phase 4, verify step** (`76ae9f644`). On a non-zero gate the step classifies the failure list
first, words its failure by class (a dependency closure that was never built is a gate that
could not be evaluated, not a refused replay), calls the entry point once under the cache lock
with remote traces resolved through the new `runstate_evidence_path`, and preserves the
diagnostic's output with the refusal evidence.

**Phase 5, the account** (`027e920eb`). `cloud-offload.md` went from 708 to 923 lines. It states
the measured tier with both hash pairs, the tier-3 example as a source edit, a fourth refusal
shape, what the probe captures, the flag as adopted with its narrowed assertion and
discriminating measurement, where a replay is read from, and seed-pinning as designed, verified
on a synthetic pair and untaken. Both registration descriptions were rewritten.

**Phase 6, redeploy** (`a078c8887`). `deploy-headless.sh` landed `RESULT=landed_verify_clean`.

### Verification, as observed

| Check | Result |
|---|---|
| Replay-gate suite, run directly | 48 passed, 0 failed (26 at the starting commit) |
| Dry-run suite, run directly | 72 passed, 0 failed (65 at the starting commit) |
| Run-state suite, run directly | 49 passed, 0 failed (47 at the starting commit) |
| 10-suite selector set for the run script and run-state library | 10 passed, 0 failed |
| `lint-shellcheck.sh` on the seven edited scripts | 0 findings |
| `check-record-versioning.sh`, ten edited files | 0 BLOCKING; ADVISORY at or below every plan-time baseline |
| `check-task-references.sh`, ten edited files | 0 occurrences |
| `generate-context-line-counts.sh --check` | pass |
| Seven scripts and `cloud-offload.md`, source store vs deployed | byte-identical |
| `verify-deploy.sh --skip-slow --only-gate 3,4,5,13,26` after the redeploy | pass, 6 checks |
| `verify-touched.sh` over the 11 touched paths | 70 suites: 69 passed, 1 failed (1 expected, 0 new) |
| `verify-touched.sh` OWED fallback for `cloud-offload.md` | 102 passed, 0 failed |

The one failing suite is `test-gate-cache-equivalence.sh`, killed at the 600 s per-suite bound;
it is the plan-time baseline's one expected failure and the runner reports it as expected.

Hand mutations, each run in a scratch mirror tree and none left in the source store: removing the
`weakLinkArgs` line turns the link-divergence precondition red; restoring the flag on both sides
turns case (xi) red; removing the glob half of the probe's union turns three dry-run cases red;
removing key normalization turns eight replay-gate cases red, the real-control case among them.

**Batch gate deferral.** Phases 6 and 7 declare `Verification Tier: full`. Under this dispatch's
batch-gate deferral Phase 6 was discharged against the scoped tier above. The complete gate set
was not independently run by this dispatch and is deferred to the once-per-batch close.
`deploy-headless.sh` runs its own verification as part of the redeploy (43 checks, 0 failures);
that is the redeploy's own step, not a separate sweep.

**Not covered by any suite.** The `verify` step's real-mode non-zero-gate branch cannot be
reached under `--dry-run`. It was checked by reading, by `lint-shellcheck.sh`, and by sourcing
the branch, extracted verbatim from the shipped script, against a real refused gate on a scratch
synthetic pair with a scratch run record. A suite pins its call strings and the library
functions it calls, not its runtime behaviour.

### Premise re-validation

Each description claim was checked against the report, the plan and live state.

| Claim | Result |
|---|---|
| The flag awaits an owner ruling | Refuted, unchanged: the ruling is recorded in the consuming repository and in this task's `.decisions.json`. |
| Stored `0fb8d22ffde46adb` against fresh `47b7b2c1c8174ed5` "on byte-identical content" | Refuted, and now verified here rather than carried: `Hash.ofText` of `Reach.lean` at the consuming repository's `3a09b05` is `0fb8d22ffde46adb`; at `9dd1254` and `HEAD` it is `47b7b2c1c8174ed5`. |
| Remote key `f06271cf338d8065`, flagged local `2d29b0f688fbcfc6`, stale built `1d8fc34e1a2c893e` | Confirmed: re-read from the three traces, and each reproduced by the key fold. |
| Dynlib hash pairs for `smt`, `cvc5`, `auto` | Confirmed: re-read from the traces and the local `.so.hash` sidecars. |
| Every remote run reports `verify=FAIL` | Half refuted, unchanged. No real run reached `verify` at all. |
| A local re-solve costs roughly 47 minutes | Not re-measured. [CARRIED-UNVERIFIED: task description] |
| No run record has both a consuming-repository `target_repo` and a `verify` step (plan) | **Refuted.** `t39-dryrun-1797096615` has both. It is a `--dry-run` record. |

## Decisions

- **The dry-run record is not a witness.** The run script marks `verify` under `--dry-run`
  without running a gate, and `run.json` has no field recording a dry run. `cloud-offload.md`
  states this limit instead of the unqualified "a `verify` step means the gate passed".
- **The diagnostic entry point takes the probe's evidence directory**, so the preference for
  path-preserving traces lives in the library. A flat trace is used only when it carries
  `Module.name: <module>` itself.
- **One gate re-run serves every never-built module**, under an exit trap in a subshell.
- **The real-control fixtures carry verbatim hashes and a placeholder checkout prefix.**
- **Seed-pinning was re-run here before being recorded as verified**: seed unstaged in the
  dependency's directory gives `Unpacked Dep.Basic`, `Unpacked Dep`, equal `.so` sha256, equal
  root key and gate exit 0; unstaged in the root's directory it is missed silently, gate exit 3.
- **No rental.** The plan forbids one under every outcome of the final phase.

## Plan Deviations

- **Task 3.7** altered: the flag case's agreement verdict is obtained on a refusal produced by
  withholding `Root.Basic`'s own staged mapping, since a replaying gate leaves nothing to
  diagnose. The keys are untouched.
- **Task 3 (suite pin)** altered: the suite's call-site pin accepts
  `toolchain_replay_refusal_diagnostic "$REPO"` as well as `toolchain_trace_input_diff "$REPO"`,
  because Phase 4 does not list that suite among its files.
- **Task 4.4** altered: the preserved refusal evidence gains one file, `verify-gate-diagnostic.out`.
- **Task 5.6** altered: "where a replay is read from" adds the dry-run limit and that only the
  mark survives a pass.
- **Phase 5 verification** altered: six output-artifact hashes are quoted from the report's
  Finding 6, not its Finding 2 or Appendix; each was re-read from both traces.
- **Task 7.1** altered: each record matching the query is additionally checked for being a real
  run.
- **Tasks 7.2 and 7.3** skipped: neither outcome occurred.

## Impacts

- A refused gate on the next real run names the input the two machines disagree on, for a module
  never built locally, and leaves the build directory as found.
- A run under the flag brings home native digests, Lake hashes and link traces. The link traces
  are the capture that answers both open questions about seed-pinning on a real pair.
- **The consuming repository does not have these instruments.** Its deployed
  `solver-offload-remote-probe.sh` and `solver-offload-toolchain-lib.sh` differ from the source
  store (126 and 228 lines there, 201 and 586 here). A run launched from its own deployed scripts
  before a redeploy there carries neither. Nothing was changed there.
- The redeploy here carried the pre-existing uncommitted edit to
  `agent-system/extensions/core/index-entries.json` into the deployed tree. This task did not
  stage that file.
- `specs/826_offload_replay_artifact_pinning/working-progress-1797106541.patch` is Phase 6's
  non-reverting checkpoint and is left in place.

## Follow-ups

- **The witness.** Blocked on the returned decision. Measured for it: three earlier real
  `ControlsReach` runs on `ccx43`/`hel1` took 56-65 minutes end to end and are recorded at
  0.4431, 0.8862 and 0.8862 USD.
- **Record a dry run on the run record.** A `dry_run` field would let a reader tell a real
  `verify` mark from a dry-run one without inspecting evidence. Not built here.
- **Preserve a passing gate's output and census.** Only the `verify` mark survives a pass.
- **The discriminating measurement for the flag**: per-command verdict agreement between a
  remote and a local build over the whole suite, refuted variants included. Unmeasured.
- **Unconfirmed**: that the probe's `cache-env.txt` failure on a real remote was `elan` missing
  from PATH. The change is inert if the cause is something else.
- Recorded by the plan as not planned: the `LEAN_NUM_THREADS` passthrough for the remote build,
  and a `lake-trace-key-arithmetic.md` pattern file.

## References

- Plan: specs/826_offload_replay_artifact_pinning/plans/01_replay-transport-instruments.md
- Report: specs/826_offload_replay_artifact_pinning/reports/01_offload-replay-artifact-pinning.md
- Hold: specs/826_offload_replay_artifact_pinning/handoffs/phase-7-handoff-20261212T203214Z.md
- Decision of record: specs/826_offload_replay_artifact_pinning/.decisions.json
- Run records read: `~/.local/state/solver-offload/runs/{t39-dryrun-1797096615,t39-controlsgen-1797096728,run-20261211T195406Z-1253823,task808-run1,task808-run2,task808-run3c}/`
- Issue log: specs/826_offload_replay_artifact_pinning/issues.jsonl (five entries this dispatch:
  two wins, three issues)
