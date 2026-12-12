# Implementation Plan: Task #826

- **Task**: 826 - Make a transported solve replay locally on a real control (offload replay artifact pinning)
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: None at task level. The final phase alone waits on a rented run of the
  consuming repository (`/home/benjamin/Projects/Sapience/sapience-hackathon`) reaching its own
  `verify` step; no other phase does.
- **Research Inputs**: specs/826_offload_replay_artifact_pinning/reports/01_offload-replay-artifact-pinning.md
- **Artifacts**: plans/01_replay-transport-instruments.md (this file)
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

**Solving site, stated for every phase**: no phase of this plan runs a solve, locally or
remotely, and no phase rents, provisions or reaps a machine. Phases 1-4 build only synthetic
Lake workspaces with no solver in their closure; Phase 7 reads run records. The standing cloud
default is not overridden to local anywhere, because there is nothing to site.

### Research Integration

Integrated from `reports/01_offload-replay-artifact-pinning.md`:

- Finding 2 (tier 1 fires, two of three dynlibs differ) drives the doc correction and the real-
  shape unit fixture in Phase 3.
- Finding 3 (the tier-3 example is a source edit) and Finding 4 (three of four gate failures
  never reached the target) drive the doc correction and the fourth-shape classifier.
- Finding 8 (E1a/E1b/E1c) is Phase 1. Finding 9's three transport gaps are Phases 2-4.
- Finding 7 (seed-pinning) and the rejected key-rewriting shape are recorded in Phase 5, not
  built.
- Recommendation 5 (witness from the consuming repository's run) is Phase 7.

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

**Obligation check for the recorded decision.** The decision's obligation is that the real-
control acceptance be shown by a consuming-repository run record. The route can discharge it,
and at plan time it has not: no such record exists. Phase 7 is written as a real hold on that
condition and never as a step that can close on the prediction.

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
- The real-control replay is recorded from a run record, or the task stops honestly short of it.

**Non-Goals**:
- No rental, no provisioning, no solve from this repository, under any outcome of Phase 7.
- No artifact-set pinning in `solver-offload-snapshot.sh` or the fingerprint library, and no
  key rewriting on arrival.
- No change to the consuming repository: no edit, no `lake` invocation, no redeploy there.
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
  solve the same suite in two places, which the standing policy names as a failure.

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

### Phase 7: Record the Real-Control Replay From a Consuming-Repository Run [BLOCKED]

**Goal**: The task's completion criterion is shown by a run record, or the task stops with the
condition it is waiting on stated exactly.

**Tasks**:
- [x] List closed run records for the consuming repository that carry a `verify` step
      *(run 2026-12-12T20:30:34Z: one record matches, `t39-dryrun-1797096615`, and it is a
      `--dry-run` record -- `build` through `verify` share the timestamp 17:31:22Z and its
      `remote-build-probe` `so-digests.txt` names the stand-in's `libFakeDryRun.so` -- so it is
      not a witness; see the third outcome)*:
      `for f in "${XDG_STATE_HOME:-$HOME/.local/state}"/solver-offload/runs/*/run.json; do jq -r 'select(.target_repo | endswith("/sapience-hackathon")) | select(.closed_at == null | not) | select([.steps[].phase] | index("verify")) | "\(.run_id) \(.target) \(.closed_at)"' "$f"; done`
- [ ] *(deviation: skipped — this outcome did not occur: no real run record carries `verify`)*
      **A run passed `verify`**: write `records/replay-witness.md` naming the run, its target
      and shape, its `steps`, its cost, and the consuming repository's commit for that run with
      the flag present. State what the `verify` mark certifies (gate exit 0, pin gate clean,
      census clean) and cite the gate and census lines wherever the consuming repository's own
      artifacts captured them; if nothing captured them, say the record rests on the step mark.
- [ ] *(deviation: skipped — this outcome did not occur under the mechanism of record: the one
      consuming-repository record with `verify-gate-failure` evidence,
      `run-20261211T195406Z-1253823`, closed 2026-12-11T20:03:02Z, before the flag was committed
      there, and carries no `remote-build-probe` evidence)*
      **A run reached the gate and was refused** (evidence label `verify-gate-failure`): record
      the refusal and the diagnostic's output in `records/replay-witness.md`, do not mark the
      criterion met, and return it as a finding that needs a plan revision.
- [x] **No such run exists**: mark this phase `[BLOCKED]`, state the condition (a closed
      consuming-repository run record with a `verify` step), and return `partial` with that as
      the one live blocker. Rent nothing and solve nothing. *(THIS OUTCOME. Condition, stated
      exactly: a closed, non-dry-run run record under
      `~/.local/state/solver-offload/runs/` whose `target_repo` is the consuming repository and
      whose `steps[]` carries `verify`. The newest real run there, `t39-controlsgen-1797096728`,
      closed 2026-12-12T18:38:43Z with steps `opened, preflight, provision, sync, destroy`.
      Nothing was rented and nothing was solved.)*
- [x] In every outcome, read and record whether the consuming repository's deployed
      `solver-offload-remote-probe.sh` and `solver-offload-toolchain-lib.sh` equal the source
      store's. Change nothing there. *(Both DIFFER: 126 and 228 lines deployed there against 201
      and 586 in the source store. A run launched from that repository's own deployed scripts
      before a redeploy there carries neither the key-independent probe nor the cross-machine
      diagnostic. Nothing was changed there.)*

**Timing**: 0.5 hours

**Depends on**: 6

**Verification Tier**: full

**Scope Hypothesis**: at plan time the command above returns nothing: the newest consuming-
repository run (`t39-controlsgen-1797096728`) closed at its build step. Re-run it at phase
entry; the answer is a fact about another repository's work and may have changed.

**Files to modify**:
- `specs/826_offload_replay_artifact_pinning/records/replay-witness.md` - the witness record,
  created only in the first two outcomes

**Verification**:
- Exactly one of the three outcomes is recorded, with the run record path it was read from.
- The completion criterion is claimed only in the first outcome.
- This phase's own touched path lies under `specs/`, so its scoped check is a read-through of
  the record against the run record it cites.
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
- [ ] The witness record names a run that passed `verify`, or the task is `partial` on that
      condition.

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
- `specs/826_offload_replay_artifact_pinning/records/replay-witness.md` (Phase 7, conditional)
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
Phase 7 changes nothing outside `specs/`. If it stays blocked, the task remains `partial` with
Phases 1-6 landed, and no rental is the remedy from this repository.
