# Implementation Plan: Task #826

- **Task**: 826 - Make a transported solve replay locally on a real control (offload replay artifact pinning)
- **Status**: [IMPLEMENTING]
- **Effort**: 12.5 hours
- **Dependencies**: None at task level. Phase 7 depends only on a durable local checkout of the
  consuming repository (`/home/benjamin/Projects/Sapience/sapience-hackathon`) and on artifacts
  already preserved in a run record. Phase 8 depends on the owner's single-run authorization of
  2026-12-12T20:45:50Z and on Phase 7's go/no-go. No phase waits on another repository's task.
- **Research Inputs**: specs/826_offload_replay_artifact_pinning/reports/01_offload-replay-artifact-pinning.md;
  specs/826_offload_replay_artifact_pinning/.dispatch/5-aux-plan-revision.md and
  specs/826_offload_replay_artifact_pinning/.dispatch/8-aux-plan-revision.md (two blocker-research
  rounds' findings, carried in those dispatch prompts, which produced no report files of their own)
- **Artifacts**: plans/01_replay-transport-instruments.md (this file); records/local-gate-preflight.md,
  records/local-gate.out, records/local-gate-diagnostic.out, records/replay-witness.md (Phases 7-9);
  summaries/01_replay-transport-instruments-summary.md (Phase 9)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: solver
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The owner has ruled (`.decisions.json`, 2026-12-12T18:41:10Z) that `platformIndependent = true`,
already committed in the consuming repository, is the mechanism of record for making a real
control's keys agree. This plan therefore builds no artifact-set pinning into the transport. It
lands the four transport-side instruments that hold under either mechanism: the same-source
link-divergence cases in the synthetic replay-gate control, a remote probe that keeps capturing
native artifacts when the key stops naming them, a verify-step diagnostic that compares the
remote trace against the local recompute, and a corrected "Cross-Machine Freshness" account in
`cloud-offload.md` that records seed-pinning as designed, synthetically verified and untaken.
Done means those four are landed and redeployed, and one real control's replay is recorded from
a consuming-repository run record rather than assumed from the key-agreement prediction.

**What this revision changes.** The mechanism of record is unchanged and Phases 1-6 are landed.
The WITNESS ROUTE is replaced. The prior route polled for a closed consuming-repository run
record carrying a `verify` step; that condition is reachable only on success, because
`runstate_mark "$RUN_ID" "verify"` fires once, as the last statement of a fully passing verify
arm, so a refused gate can never produce it and polling for it can never learn why a refusal
happened. No such record existed and the task stopped there. Two things since make a cheaper and
a sounder route available. The replay gate is now evaluable locally at zero cost, against
artifacts a real remote run already returned and that are still on disk, so the first genuine
evaluation of the gate against transported artifacts rents nothing and costs nothing. And the
owner has authorized exactly one rented single-control run (`.decisions.json`, cycle 3,
2026-12-12T20:45:50Z) to earn the `verify` mark the obligation names. The free evaluation runs
first and decides whether the paid one is worth spending the authorization on. The plan tier
stays `phased`.

**The owner has since settled the criterion, and that is all Phase 9 now carries.** Phases 1-8
are closed and Phase 8's rented run is spent: the gate passed on the real control
(`lake build --no-build` exit 0, "Replayed LogosAgentSystems.SF1.Controls.Reach"), the pin gate
was clean, and the run then failed its own `verify` arm on a machine-wide `pgrep -x lean` that
matched another session's Lean language server, so `steps[]` carries no `verify` mark. The owner
answered that question on 2026-12-12T22:09:06Z (`.decisions.json`, cycle 5): accept as witnessed
on the second of the two grounds this plan admits, close with the record stating that no `verify`
mark exists and why, and let the census-scoping defect become its own task. Phase 9 is therefore
no longer a decision to return and no longer an experiment to run. Every fact a settled record
must cite is already captured on disk and already cited correctly by
`records/replay-witness.md`; what remains is a bounded edit to that record and to the round
summary, converting an open question into a claim on the named ground. No further rental is
authorized and none is needed. The plan tier stays `phased`.

**Solving site, stated for every phase**: Phases 1-6 run no solve and rent nothing -- Phases 1-4
build only synthetic Lake workspaces with no solver in their closure. Phase 7 runs no solve and
rents nothing either: its gate is `--no-build`, and the payload it reads is already on disk.
Phase 8 is the one phase that rents, once, under the owner's explicit single-run authorization,
and its solve is sited on the rented machine by the standing cloud default and never locally -- a
local re-solve of the same target is the exact double payment the transport exists to prevent.
Phase 9 reads records only.

### Research Integration

Integrated from `reports/01_offload-replay-artifact-pinning.md`:

- Finding 2 (tier 1 fires, two of three dynlibs differ) drives the doc correction and the real-
  shape unit fixture in Phase 3.
- Finding 3 (the tier-3 example is a source edit) and Finding 4 (three of four gate failures
  never reached the target) drive the doc correction and the fourth-shape classifier.
- Finding 8 (E1a/E1b/E1c) is Phase 1. Finding 9's three transport gaps are Phases 2-4.
- Finding 7 (seed-pinning) and the rejected key-rewriting shape are recorded in Phase 5, not
  built.
- Recommendation 5 (witness from the consuming repository's run) is Phases 8 and 9.

Integrated from the blocker-research round carried in `.dispatch/5-aux-plan-revision.md` (that
dispatch's `## Prompt` is the only record of it; the round produced no report file):

- The three `task808-*` `verify=FAIL` records are void as evidence about the returned artifacts:
  the gate aborted inside the cvc5 package's own native static libraries in an ephemeral clone, a
  branch the transport itself classifies as not a refused replay. This retires the plan's
  "Every remote run reports `verify=FAIL`" premise outright rather than halving it, and it
  rewrites Phase 9's recording obligation.
- `runstate_mark ... verify` is a success-only marker, which makes the prior route's refusal
  outcome unreachable through the condition that route polled on. This is why the witness route
  is replaced rather than retried.
- The gate is evaluable now in the durable checkout, reaching job 1312/1313 with zero
  native-library misses, which is what makes Phase 7 possible at zero cost.
- `t39-controlsgen-1797096728` was OOM-killed at batch 7 of 35 on a whole-suite build, not
  refused, which is why Phase 8's authorized shape is one module.

Integrated from the blocker-research round carried in `.dispatch/8-aux-plan-revision.md` (same
shape: that dispatch's `## Prompt` is the only record of it):

- Phase 9 needs no new measurement and no further run. Every fact a settled record must cite is
  already on disk, and `records/replay-witness.md` already cites all of it correctly; the record's
  only defect is that it was written before the owner's cycle-5 ruling, so it declines the claim
  and returns the question. This is what turns Phase 9 from a decision-and-possible-experiment
  into the bounded two-file edit its task list now carries.
- The witness evidence named by that round, each item already cited in the record: `pre-gate.out`
  refusing before the unstage at job 1312/1313; `verify-gate.out` accepting after it with
  "Replayed LogosAgentSystems.SF1.Controls.Reach" and "All targets up-to-date (1313 jobs)";
  `check-pins` reporting "every pin agrees"; the gate and build mappings agreeing byte-for-byte on
  `2d29b0f688fbcfc6` -> `8665757a74b7bb40.ltar`; the corroborating build's "Build completed
  successfully (1313 jobs)"; and the strace execve census of that same build with zero `lean` and
  zero `cvc5`.
- That round's execve figure (436 calls, `git` 432) and the record's (`git` 36) are both correct
  and count different things -- attempts against successes. Read at revision time from
  `post/execve.log`: 436 `execve` attempts, 432 of them `git`; 40 successful, `git` 36 plus one
  each of `bash`, `tr`, `lake`, `elan`. Phase 9 states both with their filters rather than
  choosing one, because a reader comparing the two sources would otherwise take one for an error.
- The census-scoping defect is a separate, cheap source-store fix and belongs in its own task; no
  further rental is authorized or needed.

Found at revision time, beyond what either round reported: the transported payload itself is
durable. `task808-run3c/evidence/verify-gate-failure/staging/` still holds both `.ltar` archives
with their `outputs.jsonl` and guard digest, and three further run records hold the same shape.
Phase 7 rests on this; without it the local evaluation would have nothing to unstage.

### Premise Re-Validation

The report's Finding 1 checked nine description claims. Re-read at plan time against live
state, starting commit `4477da4be`:

| Claim | Result at plan time |
|---|---|
| The flag awaits an owner ruling | Refuted, unchanged from the report. `grep -c 'platformIndependent = true' lakefile.toml` returns 10 at the consuming repository's `HEAD` `7f208c0`; the ruling is that repository's `.decisions.json` entry of 2026-12-12T00:25:29Z. |
| Remote `Reach` key `f06271cf338d8065`; local flagged recompute `2d29b0f688fbcfc6`; local stale built trace `1d8fc34e1a2c893e` | Re-derived: read from `task808-run3c`'s captured `Reach.trace` and the local `Reach.trace` / `Reach.trace.nobuild`. |
| Remote dynlib hashes `296109e3aaa73869` (smt), `26547c7ed1e8e936` (cvc5), `6fc04ba60366fd22` (auto); local `c8f8de6e29e5bc92`, `26547c7ed1e8e936`, `1fba1ebee78d0403` | Re-derived from the same three files. |
| Stored source hash `0fb8d22ffde46adb` in the local built trace | Re-derived. The `Hash.ofText` attribution to commit `3a09b05` is [CARRIED-UNVERIFIED: report Finding 3]. |
| The consuming repository's task is implementing with a rented run in flight | **Stale since the report.** Run `t39-controlsgen-1797096728` closed 2026-12-12T18:38:43Z with `steps` `opened, preflight, provision, sync, destroy`; its `build.log` ends `Lean exited with code 137` on a single-module batch; `cost_usd` 0.8862. That task is now `partial`, waiting on a cost decision there. |
| Every remote run reports `verify=FAIL` | Half refuted, unchanged: the newest run did not reach `verify` at all. No run record on this machine has both a consuming-repository `target_repo` and a `verify` step. |
| A local re-solve costs roughly 47 minutes | Not re-measured. [CARRIED-UNVERIFIED: task description] |
| The probe's dynlib capture goes empty under the flag | Confirmed on real evidence: `so-paths.txt` and `so-digests.txt` are both 0 bytes in `t39-controlsgen-1797096728`'s captured probe output. |
| Every remote run reports `verify=FAIL`, and that says the returned artifacts were refused | **Refuted outright at revision time**, where the prior reading had it half-refuted. The three records that do carry a gate failure aborted inside the cvc5 package's native static libraries (`libcvc5.a`, `libcadical.a`, `libgmp.a`) at job 666-703 of 1308, in the ephemeral clone `/tmp/claude-1000/s/603830884813/scratchpad/sf1-pinned` which no longer exists. `solver-offload-run.sh`'s `verify` arm classifies that as `dependency-closure-not-built` and says in its own words it is not a refused replay. |
| The task must wait on a consuming-repository run record carrying `verify` | **Refuted as a route.** That mark is written once, as the last statement of a fully passing `verify` arm, so it cannot exist on a refusal and polling for it cannot learn why one happened. |
| The transported artifacts are gone with the ephemeral clone | **Refuted at revision time.** `task808-run3c/evidence/verify-gate-failure/staging/` holds `8665757a74b7bb40.ltar` (4710252 bytes), `56a9d343d2f93b3b.ltar` (78269 bytes), an `outputs.jsonl` mapping `f06271cf338d8065` and `ef3e3ed55dcdc35c` to them, and `outputs.jsonl.guard-verified`. `task808-run1`, `task808-run2` and `run-20261211T195406Z-1253823` hold the same shape. |
| The gate cannot be evaluated without a rental | **Refuted at revision time.** `lake build --no-build -o <map> --package LogosAgentSystems ControlsReach` in the durable checkout reaches job 1312/1313 -- the target module `LogosAgentSystems.SF1.Controls.Reach` itself -- with zero native-library misses, reporting only `target is out-of-date and needs to be rebuilt`. Checkout re-read at revision time: `7f208c0`, clean, flag present 10 times in `lakefile.toml`, `.lake` 12 GB, `lean-toolchain` `leanprover/lean4:v4.35.0`. |
| No machine may be rented until the cross-repository concurrency question is settled | **Superseded for exactly one run** by the owner's ruling of 2026-12-12T20:45:50Z (`.decisions.json`, cycle 3): one `ControlsReach` single-module run within the 5.00 USD standing ceiling. The standing non-goal holds for every other run. |

**Obligation check for the recorded decisions.** Two decisions are now on file. Cycle 1
(2026-12-12T18:41:10Z) made the flag the mechanism of record and asked that acceptance be shown
by a consuming-repository run record. Cycle 3 (2026-12-12T20:45:50Z) answered where that record
comes from by authorizing one rented single-control run, and restated the obligation as a
non-dry-run record whose `steps[]` carries `verify`. Neither obligation is discharged at revision
time, and neither is dischargeable by prediction. Phase 8 is the only step that can discharge
them. Phase 7 is the free evidence that decides whether Phase 8 is worth spending the
authorization on, and Phase 7 cannot itself discharge them, because the payload it reads was
keyed without the flag.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap path was provided to this dispatch. The task record's own `roadmap_annotation`
anticipates a `PARTIAL` at the cross-repository boundary; Phase 7 is that boundary.

## Goals & Non-Goals

**Goals**:
- The synthetic control reaches the shape that fires on the real control exactly: one dynlib
  input differing from a link-only divergence over identical source, with the flag's positive
  case and its one-sided mutant.
- The remote probe records native artifact digests, Lake content hashes and link traces whether
  or not a staged trace names them, and module traces without basename collisions.
- A refused gate names the differing input by comparing remote against local, labels local
  staleness separately, and says when the consumer's dependency closure was never built.
- `cloud-offload.md` states the measured tier with both hash pairs, the tier-3 example as a
  source edit, the flag as adopted with its narrowed assertion and discriminating measurement,
  and seed-pinning as designed, synthetically verified and untaken.
- The replay gate is EVALUATED against artifacts a remote run returned -- first for nothing
  against the preserved payload, then on the one authorized rented run -- and the outcome is
  recorded from the records it was read out of, or the task stops honestly short with the one
  input that still disagrees named.

**Non-Goals**:
- No rental beyond the single owner-authorized run in Phase 8, and no second run on that one
  authorization. Phases 1-7 and 9 rent nothing, provision nothing and solve nothing.
- No artifact-set pinning in `solver-offload-snapshot.sh` or the fingerprint library, and no
  key rewriting on arrival.
- No change to the consuming repository's SOURCE: no source edit, no redeploy, no solve there.
  Phase 7 does write into that checkout's `.lake/` build cache, by `lake cache unstage` through
  the transport's own locked call -- that is the gate's precondition, it is reversible by an
  ordinary rebuild, and the source tree is verified unchanged at phase exit.
- No soundness ruling on the flag.
- Not planned, recorded as follow-up candidates: preserving a *passing* gate's output and census
  into the run record (today only the `steps[]` `verify` mark survives a pass); the
  `LEAN_NUM_THREADS` passthrough for the remote build; a
  `context/project/lean4/patterns/lake-trace-key-arithmetic.md` pattern file.
- The widened fingerprint, label-scoped disposal, the reaper's ownership rule and the three
  offload guards are untouched.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| No consuming-repository run reaches `verify` for a long time | M | H | Phase 7 is last and alone carries the hold; Phases 1-6 land and redeploy without it. |
| A consuming-repository run refuses despite key agreement | H | L | Phase 7 records the refusal with the diagnostic's output and returns it as a finding for plan revision; it is never patched in-phase. |
| Shared territory: `solver-offload-run.sh`, the dry-run suite and `cloud-offload.md` were edited by four other tasks on 2026-12-12, and agents for some are still listed in this session | M | M | Re-read each file at phase entry; cite constructs, never line numbers; stage only this phase's own declared paths. |
| The real-mode `verify` wiring cannot run under dry-run | M | M | All diagnostic logic lives in one library function unit-tested against real `lake` on the synthetic workspace; the wiring is one call per run. |
| The placeholder trace is left behind on interruption | M | L | Created only where no trace exists, under a trap that removes it; a suite case asserts the build directory is left as found. |
| `--build-id` link arguments do not change the `.so` bytes on some linker | M | L | Each new case asserts the two libraries' sha256 differ before asserting anything about the gate, so the case fails loudly instead of passing vacuously. |
| The redeploy carries an unrelated uncommitted source-store edit (`agent-system/extensions/core/index-entries.json`, dirty before this dispatch) into the deployed tree | L | H | Named here; this task's commits never stage it. |
| Evidence under `~/.local/state/solver-offload/runs/` is not durable | M | M | Phase 3 embeds the three real `Reach` input trees inline in the suite early; if the files are gone, the case is built from the report's quoted leaves and says so. |
| The preserved payload refuses because it is keyed without the flag, and the refusal is read as a verdict on the flag | H | H | Phase 7 states up front that run3c's stored key is `f06271cf338d8065` against the flagged recompute `2d29b0f688fbcfc6`, so a refusal on a flag-sensitive input is the expected result and is not evidence against the mechanism. Only a disagreeing input the flag does not touch changes the rental decision. |
| `lake cache unstage` leaves the consuming checkout's `.lake/` in a state its own task does not expect | M | M | Pre-state recorded before the unstage; the unstage goes through the transport's own `flock`ed library call and never a hand-rolled copy; source tree verified clean at phase exit. The remedy is an ordinary rebuild there, which that task would run anyway. |
| The one authorization is spent on a shape that cannot pass | H | M | Phase 8's first task is a hard gate on Phase 7's go/no-go, and the single-module target is fixed by the authorization rather than chosen at run time. |
| The authorized run is OOM-killed like `t39-controlsgen-1797096728` | M | M | That kill was a whole-suite build at batch 7 of 35; the authorized shape is one module. If it still OOMs, the phase closes at `build` with its cost recorded, and the cross-repository concurrency question the description names becomes the live blocker -- it is not re-answered here. |

## Decisions

- **The flag is the mechanism of record; nothing here makes keys agree.** Ground: the owner's
  answer in this task's `.decisions.json` (2026-12-12T18:41:10Z), which names the four
  instruments planned below and nothing else.
- **The witness is last and the redeploy does not wait for it.** An undeployed source-store edit
  turns the deployed-vs-source gates red for every other task's close in this repository, so
  Phase 6 runs as soon as Phase 5 lands.
- **The doc states where a replay is read from, not whether one has happened.** A sentence
  asserting "not yet observed" would be false the day a run passes and would need a second
  redeploy to correct. The observation lives in a run record and in this task's `records/`.
- **Remote module traces are captured path-preserving, and path-bearing keys are normalized
  before comparison.** Measured: the probe copies every trace into one flat directory, and the
  two sides' leaf keys are absolute paths (`/root/offload-repo/...` against the local repository
  path) for both the dynlib members and the module's own source. Without both changes a
  cross-machine diff reports every path-keyed input as absent on one side.
- **One read-only accessor is added to the run-state library.** The verify step can run in a
  resumed invocation whose scratch directory is new, so the remote traces are resolved from the
  durable run record. That adds `solver-offload-runstate-lib.sh` and its suite to this task's
  scope, beyond the eight paths declared at creation.
- **The doc phase names direct source-store lints, not the selector's suite list.** Measured at
  plan time: the selector's 27 suites for those three paths take 10m05s. The lints named in
  Phase 5 check the edited files themselves.
- **The real-shape fixture is inline.** A fixture file would need a `manifest.json` entry, which
  is outside this plan.
- **Rejected on its merits: a second rental from this repository to witness the gate.** It would
  solve the same suite in two places, which the standing policy names as a failure. The one run
  Phase 8 takes is a single control module under an explicit owner authorization, not a second
  solve of the same suite.
- **The historical `verify=FAIL` record is void as evidence about the returned artifacts.**
  Measured: `task808-run1`, `task808-run2` and `task808-run3c` each reached `unstage` and then
  aborted the gate at job 666-703 of 1308 inside the cvc5 package's own native static libraries
  (`libcvc5.a`, `libcadical.a`, `libgmp.a`, "no such file or directory") in the ephemeral clone
  `/tmp/claude-1000/s/603830884813/scratchpad/sf1-pinned`, which no longer exists.
  `solver-offload-run.sh`'s `verify` arm classifies exactly that branch as
  `dependency-closure-not-built` and states in its own words that it is not a refused replay and
  says nothing about the returned artifacts. Three runs of apparent evidence are three runs of
  none.
- **A `verify` mark is a success-only marker, so polling for it can never explain a refusal.**
  Measured: `runstate_mark "$RUN_ID" "verify"` occurs exactly once in `solver-offload-run.sh`, as
  the last statement of the `verify` arm, after the gate, the pin gate and the process census
  have all passed. The prior route's "a run reached the gate and was refused" outcome was
  therefore unreachable through the condition that route polled on. A refusal is read from the
  run's own stderr and its `evidence/verify-gate-failure/`, never from `steps[]`.
- **The free evaluation runs before the paid one.** Measured: the transported payload is durable,
  and the durable checkout now reaches the target module itself at job 1312/1313 with zero
  native-library misses, and the gate is `--no-build`. So the first genuine evaluation of the gate
  against returned artifacts costs nothing. The transport's own failure message already prescribes
  exactly this route -- "the returned artifacts are preserved in the run record ... build this
  repository's dependency closure locally, then re-run".
- **The preserved payload is a pre-flight, not the witness.** Ground: run3c's stored remote key
  for `Reach` is `f06271cf338d8065`, while the flagged recompute agrees at `2d29b0f688fbcfc6` on
  both sides (`.decisions.json`, cycle 1), so that payload was keyed without the flag. The
  owner's obligation names artifacts built under the committed flag; only Phase 8's run produces
  those.
- **The owner's single-run authorization is this task's entire rental budget.** Ground:
  `.decisions.json`, cycle 3, 2026-12-12T20:45:50Z -- one run, `ControlsReach`, one module, from
  this repository's deployed transport, against the consuming checkout at its committed flag,
  within the 5.00 USD standing ceiling. The description's standing "rent nothing until the
  concurrency question is settled" non-goal is superseded for that one run by that ruling, and for
  no other run.
- **The criterion is settled on ground 2, by ruling, not by re-measurement.** Ground:
  `.decisions.json`, cycle 5, 2026-12-12T22:09:06Z. The rented run's gate exit 0 and clean pin
  gate, with the PID-attributed census and the execve census, are accepted as the witness; the
  absent `verify` mark is recorded with its reason rather than earned. Two things follow and bind
  Phase 9. A second rental is not covered -- the cycle-3 authorization was spent on
  `t826-witness-reach-1797109054` and the cycle-5 answer authorizes no replacement. And the
  acceptance rests on this task's own attribution of the census hit to another session's language
  server, so that attribution is stated in the record as the thing accepted rather than folded
  into the verdict.
- **The census-scoping defect is recorded, not repaired here.** Ground: the same ruling names it
  a follow-up. The machine-wide `pgrep -x` census in `solver-offload-run.sh` cannot be clean on
  this machine while any Lean language server runs, which is a real defect in the transport's
  verify arm; but repairing it is a source-store edit with its own suites and its own redeploy,
  and this task's remaining scope is one record and one summary. Phase 9 names the file and the
  construct so the follow-up can be created from the record, and edits neither.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |
| 6 | 7 | 6 |
| 7 | 8 | 7 |
| 8 | 9 | 8 |

Phases within the same wave can execute in parallel.

**Baselines measured at plan time against starting commit `4477da4be`** (source-store runs):
`test-solver-offload-replay-gate.sh` 26 passed, 0 failed; `test-solver-offload-run-dryrun.sh`
65 passed, 0 failed; `test-solver-offload-runstate.sh` 47 passed, 0 failed;
`test-solver-offload-preflight-shape.sh` 22 passed, 0 failed; the 7-suite and 10-suite selector
sets named in Phases 2 and 4 each pass in full (about 15 s each); `lint-shellcheck.sh` reports
0 findings on all seven scripts this plan edits; `check-task-references.sh` reports 0 on every
path this plan edits; `check-record-versioning.sh` reports 0 BLOCKING on every such path, with
ADVISORY counts of 1 (`solver-offload-remote-probe.sh`), 3 (`solver-offload-run.sh`), 1
(`solver-offload-runstate-lib.sh`), 3 (`test-solver-offload-replay-gate.sh`), 1
(`test-solver-offload-run-dryrun.sh`) and 0 elsewhere; `verify-deploy.sh --skip-slow --only-gate
3,4,5,13,26` passes; `generate-context-line-counts.sh --check` passes.

**Rules that bind every script and doc edit below**: deliverables carry no task numbers and no
draft-history phrasing ("no longer", "previously", "now does"); they state the current design.
Deployed-vs-source gates 3, 5 and 13 are deferred by name to Phase 6 from every earlier phase.
Suites are run from the source store until Phase 6, because `verify-touched.sh` reads the
deployed mirror first.

### Phase 1: Same-Source Link-Divergence Cases in the Replay-Gate Control [COMPLETED]

**Goal**: The negative control reproduces the shape that fires on the real control with nothing
riding along: identical source, identical exported artifacts, one differing dynlib input.

**Tasks**:
- [x] Add a two-sided synthetic pair of the suite's existing `dep`/`root` shape in which side B's
      `Dep` library alone carries `weakLinkArgs = ["-Wl,--build-id=0xdeadbeef"]`, each side
      with its own scratch `LAKE_CACHE_DIR` under the suite's work directory.
- [x] Assert, before any gate assertion, that the two sides' `libdep_Dep.so` differ in sha256.
- [x] Link-divergence case: stage on A, unstage on B, run the shipped gate form through
      `toolchain_lake_cached` and assert exit 3. Assert from the two sides' traces that
      `Dep.Basic:importArts` and the root source hash are equal, that the `import dynlibs`
      entry for `libdep_Dep.so` differs, and that `Root/Basic.olean` is byte-identical.
- [x] Flag case: `platformIndependent = true` on the `Root` library on both sides; the same round
      trip exits 0, and the flagged trace carries `import dynlibs` at the nil hash
      `00000000000006bb`.
- [x] One-sided case: the flag on the solving side only; the round trip exits 3. This is the case
      that shows the flag case passes because of the consuming side's flag.
- [x] Rewrite the suite header's case enumeration and its account of what the control models so
      it describes the link-only cases; the existing different-rebuild cases stay, described as
      what they are (a dependency's exported artifacts moving together with its dynlib).
- [x] By hand, not committed: confirm the link-divergence case fails when the `weakLinkArgs`
      line is removed, and the one-sided case fails when the flag is restored on both sides.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's one declared path,
returns `test-solver-offload-replay-gate.sh`, which is the edited suite itself, run from the
source store.

**Scope Hypothesis**: the recipes and the measured outcomes (exit 3, exit 0, exit 3) are
[CARRIED-UNVERIFIED: report Finding 8 and Appendix, experiments E1a/E1b/E1c]. The suite must
assert relations (equal, differ, nil), never the report's literal synthetic hashes, which depend
on file content. Confirm each outcome by running the case; a case that does not reproduce is a
finding to record, not an assertion to weaken.

**Files to modify**:
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - three new
  cases, the two-sided fixture, the header's case list and modelling account

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
  exits 0; run directly, the suite reports 0 failed and more than the 26 passes measured at
  `4477da4be`.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` on the edited file exits 0.
- `check-record-versioning.sh` on the edited file: 0 BLOCKING, ADVISORY not above 3.
- Both hand mutations turn their case red, and neither is left in the tree.
- Gates 3, 5 and 13 are deferred to Phase 6.

---

### Phase 2: Remote Probe Captures Native Artifacts Independently of the Key [COMPLETED]

**Goal**: A run under the flag brings home the native digests, Lake content hashes and link
traces it brings home without the flag, and every module trace is resolvable by its path.

**Tasks**:
- [x] Resolve the dynlib set as the union of the `.so` strings the captured traces name and the
      libraries found by globbing `<repo>/.lake/packages/*/.lake/build/lib/*.so` and
      `<repo>/.lake/build/lib/*.so`. No library name is hard-coded.
- [x] For each resolved dynlib, record its `.so.hash` sidecar value beside its sha256, and copy
      its `.so.trace` into a package-qualified location in the evidence directory. A missing
      sidecar or trace writes a named `[WARN]` line into the evidence itself.
- [x] Copy module traces path-preserving (relative to `.lake/build`) in addition to the existing
      flat `traces/` directory, which stays for its current readers.
- [x] Make `$HOME/.elan/bin` visible before the probe tests for `elan`, so the cache-environment
      capture does not depend on the remote shell's inherited `PATH`.
- [x] Keep the probe's contract: always exit 0, every step best-effort, output bounded to
      kilobytes. Bring its header comment in line with what it captures.
- [x] In `solver-offload-run.sh`: extend the dry-run stand-in with a staged trace whose
      `import dynlibs` is the nil hash, a fake dynlib with `.so.hash` and `.so.trace` under a
      fake package's build directory, and two module traces sharing a basename in different
      directories; bring the build step's capture comments and messages in line.
- [x] In the dry-run suite: assert a digest line and a Lake-hash line for the fake package
      dynlib although no staged trace names it; assert its link trace arrived; assert both
      same-basename traces are present path-preserving; keep the existing arrival and
      non-fatality cases green.
- [x] By hand, not committed: confirm the new digest assertion fails when the glob half of the
      union is removed.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select`, run once over this phase's three declared
paths, returns `test-orchestrate-build-dispatch.sh`, `test-solver-offload-candidate-check.sh`,
`test-solver-offload-dispose.sh`, `test-solver-offload-preflight-shape.sh`,
`test-solver-offload-provider-seam.sh`, `test-solver-offload-replay-gate.sh` and
`test-solver-offload-run-dryrun.sh`, the dependents of the run script whose evidence layout
this phase extends, run from the source store.

**Scope Hypothesis**: (a) that `.so.hash` and `.so.trace` sit beside each dynlib is confirmed on
the local consuming tree for four libraries (`smt`, `auto`, `cvc5`, `Qq`; traces of 2-21 KB) and
is unobserved on a remote host; the probe must tolerate their absence. (b) That the
cache-environment capture fails for want of `elan` on `PATH` is inferred from the probe's own
warning text in four real captures and from the order of its `PATH` export; it cannot be
confirmed without a remote, so the change must be harmless if the cause is something else.
Confirm (a) with `ls` on a local dependency build directory; record (b) as unconfirmed.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` - dynlib
  resolution, Lake hashes, link traces, path-preserving module traces, `elan` resolution
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - dry-run stand-in for the
  build step, and that step's capture comments and messages
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - evidence
  arrival cases for the flagged shape

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` with the seven suites
  named above exits 0 with 0 failed (7 passed, 0 failed at `4477da4be`); the dry-run suite,
  run directly, reports 0 failed and more than 65 passes.
- `lint-shellcheck.sh` on the three edited files exits 0.
- `check-record-versioning.sh`: 0 BLOCKING on each edited file; ADVISORY not above 1, 3 and 1
  respectively.
- The hand mutation turns the new digest assertion red and is not left in the tree.
- Gates 3, 5 and 13 are deferred to Phase 6.

---

### Phase 3: Cross-Machine Trace Diagnostic in the Toolchain Library [COMPLETED]

**Goal**: One library function turns a refused gate's output and a directory of remote traces
into named, labelled findings, and is tested against real `lake` and the real control's inputs.

**Tasks**:
- [x] First, embed inline in the suite the `{depHash, inputs}` projection of three real `Reach`
      traces (about 1.3 KB each): the remote one from
      `~/.local/state/solver-offload/runs/task808-run3c/evidence/remote-build-probe/remote-evidence/traces/Reach.trace`,
      and the consuming repository's local `Reach.trace` and `Reach.trace.nobuild`. If any is
      gone, build the case from the leaves the report's Finding 2 table quotes and state that
      in the case's own comment.
- [x] Add a cross-machine comparison beside `toolchain_trace_input_diff`: remote captured trace
      against the local recompute. Normalize path-bearing leaf keys first (a dynlib to its path
      below `.lake/packages/`, the module's own source to its path below its repository root).
- [x] Label every line by comparison: cross-machine lines distinctly from the existing
      stored-against-recomputed lines, which are kept and relabelled as local staleness.
- [x] Classify each cross-machine difference: a native dynlib hash; a dependency's import
      artifacts; the module's own source (the two sides built different source); one side
      carrying `import dynlibs` at the nil hash while the other lists members (the flag set on
      one side only); unclassified. Report explicit agreement when no input differs.
- [x] Recompute for a module never built locally: where no local trace exists, create an empty
      placeholder, run the shipped gate form once to obtain the recomputed inputs, then remove
      the placeholder and what the run wrote beside it. Never touch an existing trace; remove
      the placeholder under a trap.
- [x] Classify a gate output whose failure list names no root-package module as "consumer
      dependency closure not built", distinct from a refused replay.
- [x] Expose these through one entry function taking the repository, the gate's output file, a
      remote-traces directory and the gate's own package and target arguments. Best effort and
      never fatal, as the existing diagnostic is.
- [x] Unit cases: the real remote trace against the real local built trace names exactly
      `libsmt_Smt.so` and `libauto_Auto.so` with both hash pairs and does not name
      `libcvc5_cvc5.so`; the real remote trace against the flagged local recompute reports the
      one-sided-flag shape; on Phase 1's pair the link-divergence case names the one dynlib, the
      flag case reports agreement, the one-sided case reports the one-sided-flag shape; a
      never-built module yields a named input and leaves the build directory as found; a
      dependency-closure failure list and a root-module failure list (text taken from two real
      gate outputs, consumer path replaced by a placeholder) classify differently.
      *(deviation: altered — the flag case's agreement verdict is obtained on a refusal produced
      by withholding Root.Basic's own staged mapping, since a replaying gate leaves nothing to
      diagnose; and the suite's call-site pin accepts the entry function as well, so Phase 4's
      wiring does not turn it red)*
- [x] By hand, not committed: confirm the real-shape case fails when key normalization is
      removed.

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select`, run once over this phase's two declared paths,
returns `test-solver-offload-preflight-shape.sh`, `test-solver-offload-replay-gate.sh` and
`test-solver-offload-run-dryrun.sh`, the three suites that source the toolchain library, run
from the source store.

**Scope Hypothesis**: (a) that an empty placeholder trace makes `--no-build` write the full
recomputed inputs for a never-built module, building nothing, is [CARRIED-UNVERIFIED: report
Finding 9 and Appendix, "Placeholder trace"]; the never-built unit case confirms or refutes it.
(b) That a failure-list entry is a root-package module exactly when its dotted name maps to a
`.lean` file under the repository is a plan-time guess that ignores a library `srcDir`; confirm
it against the two real gate outputs' entries (`cvc5/cvc5Enums` and `libcadical` on one side,
`LogosAgentSystems.SF1.Controls.Generated.*` on the other) and widen the test if it fails.
(c) The four hash pairs in the real-shape case are re-derived at plan time from the three files
named in the first task.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` - cross-machine
  comparison, key normalization, placeholder recompute, failure-list classifier, entry function
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - inline
  real-shape fixtures and the unit cases above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` with the three suites
  named above exits 0 with 0 failed; the replay-gate suite, run directly, reports 0 failed and
  more passes than at the end of Phase 1.
- `lint-shellcheck.sh` on both edited files exits 0.
- `check-record-versioning.sh`: 0 BLOCKING on each; ADVISORY not above 0 and 3 respectively.
- After the never-built case, the synthetic build directory holds no placeholder and no
  recomputed sidecar the case itself caused.
- The hand mutation turns the real-shape case red and is not left in the tree.
- Gates 3, 5 and 13 are deferred to Phase 6.

---

### Phase 4: Wire the Diagnostic Into the Verify Step [COMPLETED]

**Goal**: A refused gate in a real run prints the cross-machine findings, reading remote traces
from the durable run record so a resumed invocation behaves the same as an uninterrupted one.

**Tasks**:
- [x] Add one read-only accessor to the run-state library that echoes a run's durable evidence
      path for a label, with a unit case in its suite.
- [x] In the verify step's refusal branch, call Phase 3's entry function once, inside the same
      exclusive lock the gate holds, passing the run's `remote-build-probe` evidence resolved
      through the accessor. Prefer Phase 2's path-preserving traces; fall back to the flat
      directory only when a basename is unique there.
- [x] Print the failure-list classification before the per-module lines, and word the step's
      failure message accordingly: a dependency closure that was never built is not reported as
      a refused replay.
- [x] Keep the gate's verdict untouched by anything the diagnostic does, and keep preserving the
      refusal evidence as it is preserved today. *(deviation: altered — the preserved set gains
      one file, the diagnostic's own output, verify-gate-diagnostic.out)*
- [x] Bring the dry-run branch's announcement of the diagnostic, and the step's comments, in
      line; assert the new announcement in the dry-run suite.

**Timing**: 1.5 hours

**Depends on**: 2, 3

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select`, run once over this phase's four declared
paths, returns `test-orchestrate-build-dispatch.sh`, `test-solver-offload-candidate-check.sh`,
`test-solver-offload-dispose.sh`, `test-solver-offload-estimate.sh`,
`test-solver-offload-ledger.sh`, `test-solver-offload-preflight-shape.sh`,
`test-solver-offload-provider-seam.sh`, `test-solver-offload-replay-gate.sh`,
`test-solver-offload-run-dryrun.sh` and `test-solver-offload-runstate.sh`, the dependents of the
run script and the run-state library, run from the source store.

**Scope Hypothesis**: that the run-state library exposes no public evidence-path accessor is a
plan-time read of its function list (`_runstate_dir` is private; `runstate_preserve_evidence`
writes under `evidence/<label>/`). Confirm by reading the library at phase entry; if a public
accessor exists by then, use it and leave the library and its suite unedited. The real-mode
refusal branch is not reachable under dry-run, so its wiring is confirmed by reading and by
`lint-shellcheck.sh`, not by a suite; say so in the phase notes.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - verify step's refusal branch,
  failure wording, dry-run announcement, comments
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - read-only
  evidence-path accessor
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - assertion
  on the verify step's dry-run announcement
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - unit case for
  the accessor

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only` with the ten suites named
  above exits 0 with 0 failed (10 passed, 0 failed at `4477da4be`).
- `lint-shellcheck.sh` on the four edited files exits 0.
- `check-record-versioning.sh`: 0 BLOCKING on each; ADVISORY not above 3, 1, 1 and 0
  respectively.
- A read-through confirms the refusal branch still sets the run failed and still preserves the
  `verify-gate-failure` evidence on every path through the diagnostic.
- Gates 3, 5 and 13 are deferred to Phase 6.

---

### Phase 5: Correct the Cross-Machine Freshness Account [COMPLETED]

**Goal**: `cloud-offload.md` says what was measured, what is adopted, and what is designed and
untaken, and its two registration descriptions match it.

**Tasks**:
- [x] State the tier that fires on a real control as measured: the per-input comparison for one
      control, the two differing dynlib hash pairs, the agreeing third dynlib (equal on Lake's
      hash and on sha256), and tier 2 excluded by direct observation. Replace the
      by-elimination and not-independently-excluded statements this supersedes.
- [x] Restate the worked tier-3 example: the stored value is the hash of the file's earlier
      committed content, so tier 3 is a local staleness shape and not a cross-machine cause.
- [x] Add the fourth refusal shape: the consumer's dependency closure was never built.
- [x] Record the flag as adopted in the consuming repository under an owner ruling: the
      mechanism, key agreement for one control by a fold that reproduces Lake's own keys, the
      assertion in its narrowed form (independence from byte differences between two links of
      the same Lean modules, the solver binary being identical on both machines), the pin gate
      that stands in for the omitted inputs, and Lake's own statement that it does not check
      the flag.
- [x] Record what a control artifact carries: a `sat trace` leaves nothing in the olean, so
      output equality says nothing about verdicts and is not evidence for the flag. Name the
      discriminating measurement: per-command verdict agreement between a remote and a local
      build over the whole suite, refuted variants included.
- [x] State where a replay is read from: a run record's `verify` step, written only after the
      gate exits 0, the pin gate passes and the census is clean. Assert no particular run.
      *(deviation: altered — the note adds that a `--dry-run` record marks `verify` without
      running a gate and carries no field saying so, and that only the mark survives a pass)*
- [x] Record seed-pinning as designed, verified on a synthetic pair and untaken: the direction
      and timing, the three constraints (cache scope, saved trace before cache, the shared
      facet), the two questions open on a real pair, its cost, and the recipe that reproduces
      the synthetic result. Record key rewriting on arrival as rejected on its merits.
- [x] Bring the replay-gate, evidence-capture and synthetic-control passages in line with
      Phases 1-4.
- [x] Read the `README.md` reference row and the `index-entries.json` `summary` for this note
      against the rewritten content and reach a stated conclusion on each. Both currently
      enumerate subjects this phase overturns.
- [x] Regenerate the note's `line_count`:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
      (the full repository-relative path; the bare index path is refused with exit 2).

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: prose

**Tier Justification**: Prose and registration-description edits with no executable surface,
covered by a diff read-through plus the source-store lints on the edited files themselves:
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4,26 /home/benjamin/.config/nvim`,
`check-record-versioning.sh` and `generate-context-line-counts.sh --check`.

**Scope Hypothesis**: the passages listed are a plan-time read of the note's "Cross-Machine
Freshness" section at `4477da4be` (708 lines), not an exhaustive audit, and the file is shared
territory. At phase entry, grep the note at `HEAD` for `tier`, `platformIndependent`,
`elimination`, `byte-identical`, `import dynlibs`, `parked` and `ranked`, and true up every
claim Phases 1-4 or the report make newly true or newly false. The seed-pinning cost figures
are [CARRIED-UNVERIFIED: report Finding 7]; re-read the hourly price from `offload-pricing.json`
before writing it, and cite the note's own "The Warm Image" section for the build duration. The
tools this phase invokes from the deployed tree are not edited by any phase of this plan, so
their deployed copies are current.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the
  "Cross-Machine Freshness" section and the capture and replay-gate passages
- `agent-system/extensions/solver/README.md` - registration-description review target (the
  reference row for `cloud-offload.md`)
- `agent-system/extensions/solver/index-entries.json` - registration-description review target
  (`summary`) and the regenerated `line_count` for `project/solver/domain/cloud-offload.md`

**Verification**:
- Every changed hunk lies in prose or in the two registration descriptions; the `line_count`
  change is the generator's.
- `verify-deploy.sh --skip-slow --only-gate 4,26` on the repository root passes (both pass at
  `4477da4be`).
- `check-record-versioning.sh` on each of the three files reports 0 BLOCKING and 0 ADVISORY, as
  at `4477da4be`.
- `generate-context-line-counts.sh --check` passes.
- Both registration descriptions carry a recorded conclusion in the phase notes.
- Every hash quoted in the note appears in the report's Finding 2 table or its Appendix.
  *(deviation: altered — six output-artifact hashes are quoted from the report's Finding 6 and
  were re-read from both traces)*
- Gates 3, 5 and 13 are deferred to Phase 6.

---

### Phase 6: Redeploy and Discharge the Deferred Gates [COMPLETED]

**Goal**: The deployed tree carries Phases 1-5, and the deployed-vs-source gates they deferred
are read clean.

**Tasks**:
- [x] Take a non-reverting checkpoint: `bash .claude/scripts/git-snapshot.sh 826 --no-revert`.
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh`.
- [x] Confirm each of the seven edited scripts is byte-identical between the source store and
      its deployed copy.
- [x] Run `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4,5,13,26 /home/benjamin/.config/nvim`.
- [x] Run `bash .claude/scripts/verify-touched.sh` with this task's touched paths as explicit
      arguments.
- [x] Record in the phase notes that the redeploy also carried the pre-existing uncommitted edit
      to `agent-system/extensions/core/index-entries.json`, which this task does not stage.

**Timing**: 0.5 hours

**Depends on**: 5

**Verification Tier**: full

**Tier Justification**: Whole-tree regeneration rewrites every deployed file, and it is the only
point at which the deployed-vs-source gates 3, 5 and 13 deferred by Phases 1-5 can be read, a
surface no single-module or enumerated-dependent check covers.

**Scope Hypothesis**: that `verify-touched.sh` over the touched set selects a suite set
including the 27 suites the selector maps to the doc-phase paths is a plan-time measurement in
source-store mode: 26 passed and 1 failed, the failure being `test-gate-cache-equivalence.sh`,
reported by the runner as expected and not new, in 10m05s. Confirm the deployed-mode result
against that baseline.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect

**Verification**:
- `verify-deploy.sh --skip-slow --only-gate 3,4,5,13,26` passes on the repository root (all five
  pass at `4477da4be`).
- `verify-touched.sh` over the touched paths reports no new failure against the plan-time
  baseline: `test-gate-cache-equivalence.sh` is the one expected failure, and any other is new.
- The seven scripts' deployed copies equal their source-store copies.
- Under `/orchestrate` the complete gate set is not this phase's own criterion; it is deferred
  to the orchestration close. Run standalone, this phase runs `bash .claude/scripts/verify-deploy.sh`
  in full.

---

### Phase 7: Evaluate the Replay Gate Locally Against the Preserved Transported Artifacts [COMPLETED WITH EXCLUSIONS]

**Goal**: The replay gate is EVALUATED, for the first time on record, against artifacts a real
remote run actually returned -- at zero cost, renting nothing -- and the diagnostic names which
input disagrees. This phase cannot and does not claim the completion criterion.

**Ground this phase rests on** (measured at revision time; do not re-derive):
- The gate is evaluable in the durable checkout. The verify step's own gate form, `lake build
  --no-build -o <map> --package LogosAgentSystems ControlsReach` in
  `/home/benjamin/Projects/Sapience/sapience-hackathon`, reaches job 1312/1313 -- the target
  module `LogosAgentSystems.SF1.Controls.Reach` itself -- with zero native-library misses, and
  reports only `target is out-of-date and needs to be rebuilt`. That is the genuine pre-unstage
  verdict on the target, and a different failure mode from every historical record.
- The transported payload is durable.
  `~/.local/state/solver-offload/runs/task808-run3c/evidence/verify-gate-failure/staging/` holds
  `8665757a74b7bb40.ltar` (4710252 bytes), `56a9d343d2f93b3b.ltar` (78269 bytes), an
  `outputs.jsonl` mapping `f06271cf338d8065` and `ef3e3ed55dcdc35c` to those two archives, and
  `outputs.jsonl.guard-verified`. That directory layout is exactly what the transport's `unstage`
  step passes to `lake cache unstage`.
- The payload is keyed WITHOUT the flag, which is why this is a pre-flight and not the witness:
  run3c's stored remote key for `Reach` is `f06271cf338d8065`, while the flagged recompute agrees
  at `2d29b0f688fbcfc6` on both sides.
- Nothing has been unstaged into that checkout yet.

**Tasks**:
- [x] *(altered: `du -sh .lake` was read after the run, not before it; everything else was read
      at 20:53-20:56Z)* Record the checkout's pre-state before touching it, into `records/local-gate-preflight.md`:
      `git -C <checkout> rev-parse HEAD`, `git -C <checkout> status --porcelain`, the flag count in
      `lakefile.toml`, `cat <checkout>/lean-toolchain`, and `du -sh <checkout>/.lake`. If the
      checkout is dirty, STOP and record that instead; never unstage into a dirty tree.
- [x] *(done 20:56Z: exit 3, class `refused-replay`, job 1312/1313; output preserved in the run
      record's `evidence/witness-dispatch-census/pre-gate.out`)* Re-run the gate once BEFORE the unstage and capture it, so the phase holds its own
      pre-unstage baseline rather than citing the revision-time measurement. Record its exit code
      and its failure class from `toolchain_gate_failure_class`.
- [x] *(PASS, Lake 5.0.0-src+eb6cafb)* Confirm staging support on that checkout's pinned toolchain via
      `toolchain_assert_staging_support`. If `lake cache unstage` is unavailable there, record
      that, skip the remaining gate tasks, and go straight to the classification task with that
      as the result.
- [ ] *(deviation: skipped -- excluded, see Reasoned Exclusions below)* Unstage the preserved payload into the checkout through the transport's own locked call --
      `toolchain_lake_cached <checkout> cache unstage <run3c staging dir>`, holding `flock` on the
      cache directory's `.solver-offload-unstage.lock` exactly as `solver-offload-run.sh`'s
      `unstage` step does. Do not reimplement the unstage and do not copy archives by hand.
- [x] *(altered: run against the witness run's flagged payload, which the transport's own locked
      `unstage` step had put there; exit 0 at 21:51:07Z and again at 21:52:55Z; output preserved
      in the run record's evidence, not copied to `records/local-gate.out`, see Reasoned
      Exclusions)* Run the gate again in the same form, capturing output to `records/local-gate.out`, and
      record the exit code.
- [ ] *(deviation: skipped -- excluded, see Reasoned Exclusions below)* Run `toolchain_gate_failure_class`, then `toolchain_replay_refusal_diagnostic <checkout>
      records/local-gate.out <run3c>/evidence/remote-build-probe/remote-evidence LogosAgentSystems
      ControlsReach`, capturing both into `records/local-gate-diagnostic.out`. That evidence
      directory carries `traces/Reach.trace` but no `traces-by-path/` -- it predates Phase 2's
      path-preserving capture -- so the library's flat-copy fallback is the path exercised. Say so
      in the record, because it is a degradation of the diagnostic and not its designed input.
- [x] *(gate exit 0, against a payload built UNDER the flag -- not the un-flagged payload this
      item anticipated)* Classify the result as exactly one of: gate exit 0 (the artifacts replay -- unexpected under
      an un-flagged key, and a finding in its own right); `refused-replay` with the diagnostic's
      per-input lines; `dependency-closure-not-built` (the gate still could not be evaluated);
      `no-failure-list`.
- [ ] *(deviation: skipped -- excluded, see Reasoned Exclusions below)* State the rental go/no-go in one sentence: whether a freshly flagged remote build would be
      expected to agree on every input the diagnostic names as disagreeing here, and if not, which
      input it would not fix. This sentence is Phase 8's gate.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Unstage `task808-run3c`'s preserved payload into the checkout | Its purpose was to evaluate the gate against returned artifacts before any rental. The authorized run was already past `preflight` when this phase was written into the plan, and its own flagged payload reached the checkout first; the target is now up to date there, so unstaging an un-flagged key for the same archives could no longer change or test anything. | `.plan-revised.json` `revised_at` 1797109283 (21:01:23Z) against run `t826-witness-reach-1797109054` `preflight` at 20:57:37Z; gate exit 0 at 21:51:07Z and 21:52:55Z; both runs' archives byte-identical (sha256 in `records/local-gate-preflight.md`). |
| `toolchain_gate_failure_class` and `toolchain_replay_refusal_diagnostic` on the post-unstage gate | The diagnostic reads a refused gate's failure list. The post-unstage gate exited 0 and has none. | `All targets up-to-date (1313 jobs).`, exit 0, in the run record's `evidence/verify-step-outputs-census-hit/verify-gate.out`. |
| `records/local-gate.out` and `records/local-gate-diagnostic.out` as files in this directory | The gate output is 271 KB of replayed elaboration messages and is preserved once, in the run record; no diagnostic output exists. | sha256 `083b32fe43ecd2ea150e589df9b27cfa026c539a0d96a3a128a27ac91ac1393a` for both gate outputs under `~/.local/state/solver-offload/runs/t826-witness-reach-1797109054/evidence/`. |
| The rental go/no-go sentence | It gates a rental that had already been launched on the owner's authorization and whose gate has since passed. | Run record `steps[]`: `provision` 20:58:19Z; `.decisions.json` cycle 3. |

**Timing**: 1.5 hours

**Depends on**: 6

**Verification Tier**: full

**Tier Justification**: This phase declares only `specs/` record paths, so `suite_selection_select`
returns nothing for it and no suite covers the surface it touches. The surface is another
repository's 12 GB build cache and a real `lake` gate against it, which no enumerated suite
reaches, so the tier is read from the live checkout: its source tree clean at phase exit, the gate
rerun from both sides of the unstage, and no new run directory under
`~/.local/state/solver-offload/runs/`.

**Scope Hypothesis**: the post-unstage gate refuses with class `refused-replay`, naming the
module's own recorded source hash and/or its import-dynlib members, because run3c's payload is
keyed without the flag. A `dependency-closure-not-built` result would contradict the
revision-time measurement and means the checkout changed; re-measure before going further.

**Files to modify**:
- `specs/826_offload_replay_artifact_pinning/records/local-gate-preflight.md`
- `specs/826_offload_replay_artifact_pinning/records/local-gate.out`
- `specs/826_offload_replay_artifact_pinning/records/local-gate-diagnostic.out`

**Verification**:
- The pre-unstage and post-unstage gate exit codes and failure classes are both recorded, each
  with the command that produced it quoted verbatim.
- The diagnostic's per-input lines are present, or the class is one of the two that produce no
  per-input comparison and the record names which.
- The consuming checkout's source tree is unchanged: `git -C <checkout> status --porcelain` is
  empty at phase exit. Only `.lake/` differs, and only by the unstage.
- No solve happened: the gate runs `--no-build`, and a process census over the phase observes no
  `cvc5` and no `lean` process this phase started.
- Nothing was rented: no new directory appears under `~/.local/state/solver-offload/runs/`, and
  no `solver-offload-preflight.sh`, `-run.sh` or `-snapshot.sh` was invoked.

### Phase 8: The Authorized Single-Control Witness Run [COMPLETED]

**Goal**: One rented run of one control module produces a run record whose `steps[]` carries
`verify`, or the phase holds with the reason the rental was not taken.

**Authorization**: the owner's ruling of 2026-12-12T20:45:50Z (`.decisions.json`, cycle 3): one
rented run, target `ControlsReach` (one module), launched from this repository's deployed
transport against the consuming checkout at its committed flag, within the 5.00 USD standing
ceiling. Three earlier real `ControlsReach` runs on `ccx43`/`hel1` took 56-65 minutes at 0.4431
to 0.8862 USD. This authorization covers exactly one run; a second needs a new ruling.

**Tasks**:
- [ ] *(deviation: skipped -- this gate did not exist when the run was launched: launch 20:57:34Z
      on the owner's cycle-3 authorization, plan revision 21:00:50Z. The pre-launch control it
      stands for was run: gate exit 3 `refused-replay` on the target alone, local recompute
      `2d29b0f688fbcfc6` equal to the fold-predicted flagged key.)* Gate on Phase 7's go/no-go sentence. If Phase 7 named an input that a freshly flagged build
      would not make agree, do NOT rent: mark this phase `[BLOCKED]`, state that input, and return
      it as the one live blocker for plan revision. Renting into a key known to refuse is the
      failure the standing policy names, and it would spend the only authorization on file.
- [x] *(checkout clean at `7f208c0` with the flag on `ControlsReach`; every deployed
      `solver-offload-*.sh` script and library `cmp`-identical to the source store, gates 3, 5 and
      13 carried from Phase 6 and not re-run; target `ControlsReach`, one module)* Record the three preconditions before launching: the consuming checkout is clean and at a
      commit carrying the flag; this repository's deployed transport equals its source store
      (gates 3, 5 and 13 green, from Phase 6); and the target launched is the one-module shape.
      The whole-suite shape is what OOM-killed `t39-controlsgen-1797096728` at batch 7 of 35
      (`Lean exited with code 137`); a single-module run is a different shape, not a smaller
      version of the same risk.
- [x] *(run `t826-witness-reach-1797109054`, id written to a file before launch; `ccx43`/`hel1`,
      warm snapshot `467988095`; the transport ran its own preflight and campaign check)* Launch the single run through the transport's own entry point against target
      `ControlsReach`, with no `--dry-run`. Do not hand-assemble any step and do not bypass
      preflight. Record the `run_id` before the run leaves `preflight`.
- [x] *(closed 21:51:24Z at `verify`, exit 1; the trap destroyed server `180304252`; `cost_usd`
      0.4431; not relaunched)* Watch the run to a closed record. On any non-zero step, let the disposal trap run, then
      record the step it closed at and its `cost_usd`. Never relaunch.
- [x] *(no `verify` entry. Of the three: gate exit 0 -- PASSED, a genuine evaluation, not an
      unevaluated gate; pin gate clean -- PASSED; process census -- FAILED, one sample naming
      `lean`, attributed to another session's language server. There is no
      `evidence/verify-gate-failure/` because the gate did not fail; the step's files were
      preserved by hand under `evidence/verify-step-outputs-census-hit/`.)* Read the closed record's `steps[]`. A `verify` entry certifies three things together -- gate
      exit 0, pin gate clean, process census clean -- because that mark is written only as the last
      statement of a fully passing `verify` arm. Its ABSENCE discriminates nothing on its own: read
      the run's own stderr and its `evidence/verify-gate-failure/`, and the gate's failure class,
      to say which of the three it was and whether it was a refusal at all rather than an
      unevaluated gate.
- [x] *(0.4431 USD against 5.00; the transport recorded it itself: `cost_basis` `billed-hours`,
      1 billed hour)* Record the run's `cost_usd` against the 5.00 USD ceiling, and append the run to the offload
      ledger if the transport did not.

**Timing**: 2 hours (mostly the run's own 56-65 minute wall clock)

**Depends on**: 7

**Verification Tier**: full

**Tier Justification**: This phase declares no source path at all, so `suite_selection_select`
returns nothing and no suite can cover it. Its surface is one rented machine and one durable run
record, read from the record's own `steps[]`, `cost_usd` and captured evidence; it is also
unrepeatable, which is why the tier is full rather than narrowed.

**Scope Hypothesis**: the run reaches `verify` and the gate exits 0, because the artifacts are
built and consumed under the same committed flag on both sides. The live alternative is a refusal
on the module's own recorded source hash, which the flag does not touch.

**Files to modify**:
- No source file in either repository. This phase produces one run record under
  `~/.local/state/solver-offload/runs/<run_id>/` and writes nothing into a tracked tree.

**Verification**:
- Exactly one new run record exists, with a `closed_at` and a `cost_usd` at or under 5.00 USD.
- Its `target_repo` is the consuming checkout and its `target` is `ControlsReach`.
- It is not a `--dry-run` record: its `build` and `verify` marks carry different timestamps, and
  its probe's `so-digests.txt` names real libraries rather than a stand-in.
- No second run was launched on this authorization.

### Phase 9: Record the Replay Witness and Close Honestly [COMPLETED]

**Goal**: `records/replay-witness.md` states exactly what was shown and what was not, from the
records it was read out of, and settles the completion criterion on the ground the owner named.

**Authority**: the owner's cycle-5 answer in `.decisions.json` (2026-12-12T22:09:06Z): "Accept
as witnessed: the gate's exit 0 and the clean pin gate from the run's own verify step, with the
PID-attributed census and the execve census in `records/replay-witness.md`, satisfy the
criterion; close the task with the record stating that no verify mark exists and why; the
census-scoping defect becomes a follow-up task." Of the two grounds the plan admits, ground 1 (a
`verify` mark from Phase 8) was not earned and is not re-attempted; ground 2 is accepted. That
ruling is the condition this phase discharges, in place of cycle 3's wording.

**No new measurement, and nothing left to run.** `records/replay-witness.md` (12566 bytes,
written 2026-12-12T22:05Z at dispatch 6) already cites every fact a settled record needs, and
every file it cites is on disk: `pre-gate.out` (the gate REFUSING before the unstage, "target is
out-of-date and needs to be rebuilt" at job 1312/1313), `verify-gate.out` (the gate ACCEPTING
after it, "Replayed LogosAgentSystems.SF1.Controls.Reach", "All targets up-to-date (1313 jobs)"),
`verify-pins.log` ("check-pins: every pin agrees"), the gate and build mappings agreeing on
`2d29b0f688fbcfc6` -> `8665757a74b7bb40.ltar`, `verify-realbuild.log` ("Build completed
successfully (1313 jobs)") and `post/execve.log`. What is wrong with that record is only its date
relative to the owner: written before the ruling, it declines the claim by design, calls the
obligation "NOT discharged as worded", and returns the question as an owner decision. This phase
is therefore a bounded edit to that one file and the round summary -- no rental, no gate re-run,
no re-measurement, no write into the consuming checkout, and no revisiting of Phases 1-8.

**Tasks**:
- [x] *(altered: the record leads with the run's verdict and points to
      `records/local-gate-preflight.md` for the pre-flight, which evaluated the gate before the
      unstage only)* Write `records/replay-witness.md` covering, in order: Phase 7's free local evaluation -- the
      first genuine evaluation of the gate against returned artifacts on record -- with its failure
      class and its diagnostic lines; Phase 8's outcome with its run id and cost; and which of the
      two, if either, meets the criterion.
- [x] *(re-read from the four run records: last job tags `[702/1308]`, `[701/1142]`,
      `[703/1308]`; seven native libraries named, not three)* State what the historical record does NOT show, so it is not re-read as evidence later:
      `task808-run1`, `task808-run2` and `task808-run3c` each reached `unstage` and then failed
      `verify` inside the cvc5 package's own native static libraries (`libcvc5.a`, `libcadical.a`,
      `libgmp.a`) at job 666-703 of 1308, in the ephemeral clone
      `/tmp/claude-1000/s/603830884813/scratchpad/sf1-pinned` which no longer exists. The transport
      classifies that branch as `dependency-closure-not-built` and says in its own words that it is
      not a refused replay and says nothing about the returned artifacts. The one record carrying a
      `verify` mark, `t39-dryrun-1797096615`, marked `build` through `verify` at the same timestamp
      17:31:22Z under `--dry-run` and ran no gate.
- [x] *(two lines now: "Authority for the run", cycle 3, and "Authority for the criterion",
      cycle 5 quoted in full with its timestamp)* Re-point the record's **Authority** line. It cites the cycle-3 authorization only; add the
      cycle-5 ruling with its timestamp as the authority for the verdict, and keep the existing
      sentence that the cycle-3 authorization is spent on exactly one run.
- [x] *(the three sentences are untouched; a paragraph was added that the ruling does not
      rewrite the transport's report, and a labelled line on why no mark exists)* Settle the **Verdict** section. Keep its first three sentences as they stand -- the gate
      passed on a real control on a real rented run for the first time on record; the run closed
      FAILED at `verify` on the process census and its `steps[]` carries no `verify` mark; the
      census hit is attributable to another session's Lean language server and to nothing else.
      Replace only the closing clause: the criterion IS met, on ground 2, by the owner's
      acceptance of 2026-12-12T22:09:06Z. The absence of the `verify` mark stays stated plainly,
      with its reason (the mark is written only as the last statement of a fully passing arm, and
      the machine-wide `pgrep -x lean` failed that arm), and is no longer phrased as an
      outstanding condition or as an open owner decision.
- [x] *(altered: ground 1 keeps its two sentences and gains one on why this run could not have
      earned the mark, citing lines 956, 973-975 and 979 of `solver-offload-run.sh`; the two
      recorded obligations are each read against the result)* Settle **"Which evidence meets the criterion"**. Ground 1 stays as written: not earned.
      Ground 2 becomes a claim rather than a question -- the facts it already lists (gate exit 0
      against the witness run's payload, whose remote trace carries the flagged key
      `2d29b0f688fbcfc6` and which was built from `7f208c0`; the clean pin gate; the attributed
      census; the execve census) are accepted by the ruling. Remove the two sentences that hand
      the call back ("That is the owner's call, not this record's, and it is the one condition
      outstanding", and the reading of the obligation as naming ground 1 only), and state in
      their place that accepting ground 2 means accepting this dispatch's attribution of the
      census hit -- named as the thing accepted, not hidden.
- [x] *(both tallies re-run from `post/execve.log`: 436 and 40; all 396 `ENOENT` lines are
      `git`)* Disambiguate the two execve counts, which differ for a reason and would otherwise read as
      one of them being wrong. `post/execve.log` records 436 `execve` attempts, 432 of them
      `git`; of those, 40 SUCCEEDED -- `git` 36 and one each of `bash`, `tr`, `lake`, `elan` --
      the rest being `ENOENT` PATH probes. Zero `lean` and zero `cvc5` on either count. State
      both figures with the file and the filter that produces each, so the record's own "every
      successful `execve`" table is reproducible from the file it names.
- [x] *(altered: named in the record's own section, and also CREATED as task 832 on the
      orchestrator's instruction, which wrote `specs/state.json` and `specs/TODO.md` in commit
      `299493c8c`; no script, test or doc changed)* Record the census-scoping defect as a named follow-up and fix nothing. The census reads
      machine-wide (`solver-offload-run.sh`, the `pgrep -x` block whose own comment explains why
      it is not `pgrep -f`), so on this machine it cannot be clean while any Lean language server
      runs; the fix is to scope it to the corroborating build's own process tree, in the source
      store under `agent-system/extensions/solver/`, and it is cheap. Name it as belonging to its
      own task, with the file and the construct a future task would edit. Change no script, no
      test and no doc in this phase.
- [x] Reconcile `summaries/01_replay-transport-instruments-summary.md` with the settled record,
      so no artifact of this round still reports the criterion as unclaimed. Edit only the
      statements about the criterion and the outstanding decision; leave the per-phase account,
      the costs and the exclusions as they stand.
- [x] *(read 21:57Z: both now EQUAL this source store's, 201 and 586 lines, as does
      `solver-offload-run.sh`; that tree was regenerated at 21:15:48Z by another session. Nothing
      changed there by this task.)* Record whether the consuming repository's deployed `solver-offload-remote-probe.sh` and
      `solver-offload-toolchain-lib.sh` equal this source store's, and change nothing there.
      Measured at the prior round: both DIFFER (126 and 228 lines deployed there against 201 and
      586 in the source store), so a run launched from THAT repository's own deployed scripts would
      carry neither the key-independent probe nor the cross-machine diagnostic. The authorized run
      launches from THIS repository's transport, so the divergence does not block it; it is
      recorded because it would block any run launched from there.

**Timing**: 0.5 hours

**Depends on**: 8

**Verification Tier**: prose

**Files to modify**:
- `specs/826_offload_replay_artifact_pinning/records/replay-witness.md`
- `specs/826_offload_replay_artifact_pinning/summaries/01_replay-transport-instruments-summary.md`

**Verification**:
- Every hash, run id and step list in the record is traceable to a file path the record names.
- The criterion is claimed in at most one place, and only on ground 2 as the ruling accepts it;
  no sentence in the record or the summary still returns it as an open owner decision.
- The record still states, in its own words, that `steps[]` carries no `verify` mark and why, and
  its "What this does not establish" section is intact.
- Both execve figures in the record reproduce from `post/execve.log` with the filters the record
  names.
- `git status --short` shows this phase touched nothing outside
  `specs/826_offload_replay_artifact_pinning/`: no path under `agent-system/`, `.claude/` or the
  consuming checkout, and no new run record under `~/.local/state/solver-offload/runs/`.
- This phase's touched paths lie under `specs/`, so its scoped check is a read-through of the
  record against the records it cites.
- Under `/orchestrate` the complete gate set is deferred to the orchestration close. Run
  standalone, this phase runs `bash .claude/scripts/verify-deploy.sh` in full.


## Testing & Validation

- [ ] Replay-gate suite: the link-divergence case refuses on one differing dynlib input over
      identical source and identical output; the flag case passes; the one-sided case refuses.
- [ ] Replay-gate suite: the cross-machine comparison names exactly the two differing dynlibs of
      the real control with both hash pairs, and reports the one-sided-flag shape against the
      flagged recompute.
- [ ] Replay-gate suite: a never-built module is diagnosed and the build directory is left as
      found; the two real failure-list shapes classify differently.
- [ ] Dry-run suite: native digests, Lake hashes and a link trace arrive for a dynlib no staged
      trace names; same-basename module traces both arrive.
- [ ] Run-state suite: the evidence-path accessor returns the durable path for a label.
- [ ] Every hand mutation named in Phases 1-3 turns its case red and none is left in the tree.
- [ ] After the redeploy: gates 3, 4, 5, 13 and 26 pass; `verify-touched.sh` shows no failure
      beyond the one expected at the starting commit.
- [ ] The local gate's pre-unstage and post-unstage exit codes, failure classes and per-input
      diagnostic lines are recorded, with the consuming checkout's source tree clean at phase exit.
- [x] At most one new run record exists, its `target` is `ControlsReach`, and its `cost_usd` is at
      or under 5.00 USD.
- [x] The witness record claims the criterion on the ground the owner's cycle-5 ruling accepts,
      cites that ruling by date, and still states plainly that the run's `steps[]` carries no
      `verify` mark and why; no sentence in it or in the round summary returns the criterion as an
      open owner decision.
- [x] The witness record names the census-scoping defect as a follow-up, with the file and the
      construct a future task would edit, and no script, test or doc is changed for it in this
      round.
- [x] The witness record states what the three `task808-*` records do NOT show.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` (Phases 1, 3)
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` (Phase 2)
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (Phases 2, 4)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` (Phases 2, 4)
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` (Phase 3)
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` (Phase 4)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` (Phase 4)
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`,
  `agent-system/extensions/solver/README.md`, `agent-system/extensions/solver/index-entries.json`
  (Phase 5)
- The regenerated deployed tree and `.claude-extensions.json` (Phase 6)
- `specs/826_offload_replay_artifact_pinning/records/local-gate-preflight.md`,
  `records/local-gate.out`, `records/local-gate-diagnostic.out` (Phase 7)
- One run record under `~/.local/state/solver-offload/runs/<run_id>/` (Phase 8, conditional on
  Phase 7's go/no-go; outside both repositories' tracked trees)
- `specs/826_offload_replay_artifact_pinning/records/replay-witness.md` (Phase 9)
- `specs/826_offload_replay_artifact_pinning/summaries/01_replay-transport-instruments-summary.md`

## Rollback/Contingency

Each of Phases 1-5 is one commit over its own declared paths and is reverted by reverting that
commit, followed by a redeploy if Phase 6 has already run. Phases 1 and 2 are independent of
each other; reverting Phase 3 requires reverting Phase 4 first, and reverting Phase 2 requires
reverting Phase 4 first. The probe and the diagnostic are both best-effort by contract, so a
defect in either degrades evidence and never a run's verdict; the fallback for a diagnostic that
misbehaves on a real refusal is to revert Phase 4 alone, which restores the stored-against-
recomputed comparison. Phase 6's checkpoint is the non-reverting one named in its first task;
for a rollback of uncommitted work, follow `context/contracts/recovery.md`'s rollback rung.
Phase 7 writes under `specs/` and into the consuming checkout's `.lake/` cache only; its rollback
is an ordinary `lake build` of the affected targets there, and its source tree is verified
unchanged at phase exit, so nothing in it needs reverting. Phase 8 has no rollback -- a rented run
is spent once, which is why its first task is a hard gate rather than a retry. Phase 9 changes
nothing outside `specs/`. If Phase 7's read says no freshly flagged build would make the
disagreeing input agree, the task remains `partial` with Phases 1-7 landed, the rental untaken and
its authorization unspent, and that input is the one live blocker.
