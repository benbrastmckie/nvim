# Implementation Summary: Task #826

- **Task**: 826 - Make a transported solve replay locally on a real control (offload replay artifact pinning)
- **Status**: [BLOCKED]
- **Started**: 2026-12-12T19:49:15Z
- **Completed**: 2026-12-12T22:10:00Z (dispatch 6; not a completed task: the last phase is held)
- **Effort**: about 45 minutes of agent time in dispatch 3 and 80 in dispatch 6; **0.4431 USD
  rented** (one run, `ccx43`/`hel1`, one billed hour, against the 5.00 USD ceiling); the solve
  ran on the rented machine only, nothing was solved locally
- **Dependencies**: One owner ruling: whether the completion criterion is met without a `verify`
  mark in a run record (see Overview).
- **Artifacts**: plans/01_replay-transport-instruments.md, reports/01_offload-replay-artifact-pinning.md,
  records/replay-witness.md, records/local-gate-preflight.md, handoffs/phase-{1..9}-handoff-*.md,
  records/full-sweep-owed.jsonl
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Eight of nine phases are closed and committed. Phases 1-6 landed the four transport-side
instruments the owner's first decision named and redeployed them. Dispatch 6 spent the owner's
second authorization: one rented run of one control, `ControlsReach`, from this repository's
deployed transport against the durable consuming checkout at its committed flag.

**The replay gate passed on a real control for the first time on record.** Run
`t826-witness-reach-1797109054` returned its artifacts, the local toolchain accepted them
(`lake build --no-build` exit 0, `Replayed LogosAgentSystems.SF1.Controls.Reach`, `All targets
up-to-date (1313 jobs).`), and the pin gate was clean. Remote and local keys agree at
`2d29b0f688fbcfc6`, where the same gate had exited 3 one minute before launch.

**The run nonetheless closed as FAILED and the completion criterion is not claimed.** The
`verify` step's process census matches `lean` machine-wide, and another Claude Code session's
Lean language server was running; one census sample named `lean`, the step failed, and `steps[]`
carries no `verify`. A PID-recording sampler attributes the hit to that server's two processes
and nothing else, and an `strace` execve census of the same build repeated at zero cost shows no
`lean` and no `cvc5`. Whether that satisfies the criterion without the mark is returned as a
blocking owner decision. The final phase is `[BLOCKED]` on it.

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

**Phases 7-9, dispatch 6** (`3cf628996`, `2983124c6`; Phase 9 uncommitted, held).

- *The run* (Phase 8). `solver-offload-run.sh --repo
  /home/benjamin/Projects/Sapience/sapience-hackathon --package LogosAgentSystems --target
  ControlsReach`, warm snapshot `467988095`, 3230 s wall (remote module build 2773 s), server
  destroyed, 0 servers on the account afterwards. Cost as the ledger recorded it: 0.4431 USD,
  `billed-hours`. Steps: `opened, preflight, provision, sync, build, stage, return, unstage,
  destroy`.
- *The verify step, part by part.* Replay gate: exit 0. Pin gate: `every pin agrees`.
  Corroborating build: exit 0, `Build completed successfully (1313 jobs).` Process census: one
  sample, `lean`; `[FAIL] verify: process census observed a LOCAL SOLVER`.
- *Attribution.* 2684 one-second samples over the run: `cvc5` in none; from `unstage` to close,
  all 238 read `lean=[3656852,4171582]`, the `--worker` and `--server` of a `lean-lsp-mcp` server
  under a separate session in `hackathon-frontend`, started 08:03 and 00:41 local. Seen before
  launch, not touched, and reported to the orchestrator at launch.
- *Exact census, zero cost, 21:52:55Z.* Gate form again: exit 0, output byte-identical to the
  transport's. Corroborating build under `strace -f -e trace=execve`: `bash` 1, `tr` 1, `elan` 1,
  `lake` 1, `git` 36; no `lean`, no `cvc5`.
- *The pre-flight* (Phase 7, closed with exclusions). Before launch: checkout clean at `7f208c0`,
  gate exit 3, class `refused-replay` at job 1312/1313, stored `1d8fc34e1a2c893e` against
  recompute `2d29b0f688fbcfc6`. The plan revision that sequenced a local evaluation of
  `task808-run3c`'s payload before the rental landed three minutes after launch; its unstage
  half is closed as four reasoned exclusions.
- *Found along the way.* `task808-run3c`'s archives (no flag, 2026-12-11) and this run's are
  byte-identical; only the key differs, `f06271cf338d8065` against `2d29b0f688fbcfc6`.
- *Evidence.* The transport preserves nothing when the census fails after a passing gate. The
  step's scratch files and this dispatch's sampler and execve logs were copied into the run
  record with `runstate_preserve_evidence` under two new labels; `steps[]`, `closed_at` and the
  cost fields are as the run wrote them.
- *Scoped verification.* `verify-touched.sh --task-dir` over the two records and the plan: 102
  passed, 0 failed (1 suite selected, 2 owed, 1 no-suite-by-class). Phases 7 and 8 declare
  `Verification Tier: full`; the complete gate set was not run by this dispatch and is deferred
  to the once-per-batch close. No source-store path was touched, so no redeploy was needed.

### Verification, as observed (Phases 1-6)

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
- **One rental, on the owner's cycle-3 authorization**, estimated 0.44-0.89 USD from the
  ledger's own spread, under the 5.00 USD ceiling; the campaign check admitted it at 0 spent.
  The authorization is spent and no second run was launched.
- **The other session's `lean` processes were left alone.** They were seen before launch and
  would foreseeably trip the census. Stopping them was not this task's to do, and wrapping or
  narrowing the census to get a mark would have been changing a gate to pass it. The run went
  ahead because the gate verdict was the open question and is independent of the census.
- **The criterion is not claimed.** The revised plan admits a claim on a local gate exit 0
  against a flagged payload, which is on record; the owner's recorded obligation names the
  `verify` mark only, and the transport reported FAIL. Setting that FAIL aside is the owner's
  call.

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
- **Tasks 7.2 and 7.3** (of the plan as it stood in dispatch 3) skipped: neither outcome occurred.
- **Dispatch 6, ordering**: the rental (now Phase 8) ran before the local pre-flight (now Phase
  7) was in the plan. Phase 8's first task, the go/no-go gate, is skipped with that reason.
- **Phase 7** closed `[COMPLETED WITH EXCLUSIONS]`: the unstage of `task808-run3c`'s payload, the
  refusal diagnostic, the two `records/local-gate*.out` files and the go/no-go sentence.
- **Phase 9, record order** altered: the witness record leads with the run's verdict and points
  to `records/local-gate-preflight.md` for the pre-flight.
- **Evidence preservation** added: two labels appended to a closed run record's `evidence[]`.

## Impacts

- A refused gate on the next real run names the input the two machines disagree on, for a module
  never built locally, and leaves the build directory as found.
- A run under the flag brings home native digests, Lake hashes and link traces. The link traces
  are the capture that answers both open questions about seed-pinning on a real pair.
- **The consuming repository now has these instruments.** Read at 21:57Z, its deployed
  `solver-offload-remote-probe.sh`, `solver-offload-toolchain-lib.sh` and `solver-offload-run.sh`
  equal this source store's; another session regenerated that tree at 21:15:48Z. Dispatch 3
  measured 126 and 228 lines there. Nothing was changed there by this task.
- **In the consuming checkout**, untracked only: two artifacts in the toolchain's shared Lake
  cache, the restored `Reach` build products, and regenerated variants under the ignored
  `Controls/Generated/`. `git status --porcelain` is empty at `7f208c0`.
- **`ControlsReach` is now up to date locally** from the rented build. A local `lake build` of
  that target replays and does not solve, for as long as the checkout's sources and pins stand.
- The redeploy here carried the pre-existing uncommitted edit to
  `agent-system/extensions/core/index-entries.json` into the deployed tree. This task did not
  stage that file.
- `specs/826_offload_replay_artifact_pinning/working-progress-1797106541.patch` is Phase 6's
  non-reverting checkpoint and is left in place.

## Follow-ups

- **The criterion.** Blocked on the returned decision: accept the gate's exit 0, the clean pin
  gate and the attributed census as the witness; or require a clean `verify` mark, which needs
  the other session's language server stopped and a new authorization for a second run; or fix
  the census first.
- **The census cannot pass beside a Lean language server.** `pgrep -x lean` is machine-wide. A
  census scoped to the corroborating build's own process tree would keep everything it is there
  to detect. Not built here: it changes a gate, and needs its own plan, suite cases and redeploy.
- **A census failure after a passing gate preserves nothing.** Only the gate-refusal branch
  calls `runstate_preserve_evidence`. Not built here.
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
- Witness record: specs/826_offload_replay_artifact_pinning/records/replay-witness.md
- Pre-flight record: specs/826_offload_replay_artifact_pinning/records/local-gate-preflight.md
- Hold: specs/826_offload_replay_artifact_pinning/handoffs/phase-9-handoff-20261212T220501Z.md
- Run record: `~/.local/state/solver-offload/runs/t826-witness-reach-1797109054/`
- Decision of record: specs/826_offload_replay_artifact_pinning/.decisions.json
- Run records read: `~/.local/state/solver-offload/runs/{t39-dryrun-1797096615,t39-controlsgen-1797096728,run-20261211T195406Z-1253823,task808-run1,task808-run2,task808-run3c}/`
- Issue log: specs/826_offload_replay_artifact_pinning/issues.jsonl (dispatch 3: five entries;
  dispatch 6: six entries, two wins and four issues)
