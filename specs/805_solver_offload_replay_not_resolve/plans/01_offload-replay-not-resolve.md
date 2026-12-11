# Implementation Plan: Task #805

- **Task**: 805 - Make a remote solve replay locally instead of re-solving, and reconcile the preflight default shape with the authorized one
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: None
- **Research Inputs**: specs/805_solver_offload_replay_not_resolve/reports/01_offload-replay-not-resolve.md
- **Artifacts**: plans/01_offload-replay-not-resolve.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: 06e477847

## Overview

The cloud offload transport provisions, builds and returns correctly but never asks whether the
returned artifacts actually replayed, and it omits the one environment variable its own
documentation says the local side needs. This plan sets that environment at all three staging
call sites, adds a post-unstage `lake build --no-build` gate that turns a silent re-solve into a
loud run failure, seeds the negative control that keeps the gate honest, reconciles preflight's
hardcoded server type with the authorized shape, makes a missing `provider.conf` diagnose itself
on the terminal, and records the real freshness mechanism with its measurement. Done when the
transport fails loudly on a re-solve instead of paying twice, the negative control fails when the
fix is withheld, and the policy ceiling is restored because a re-solve can no longer pass
undetected.

### Research Integration

The research report refutes the task description's own diagnosis and replaces it, and this plan
is built on the replacement, not on the description:

- **Absolute build path is not a freshness input** (M2/M3): two independent builds at two
  different absolute paths produce identical `depHash` and identical per-input hashes; a
  transplanted tree replayed at a third unrelated path. The description's `DIAGNOSIS` paragraph
  is wrong.
- **The real discriminator is each native dependency's dynlib content hash** (M4/M5): a module
  whose import closure crosses a `precompileModules`/`extern_lib` dependency records an
  `import dynlibs` trace input carrying that `.so`'s content hash. The real control module's
  trace carries exactly three such entries (`libsmt_Smt.so`, `libcvc5_cvc5.so`,
  `libauto_Auto.so`). An Ubuntu-built and a NixOS-built `.so` of the same pinned revision differ
  in bytes, so the control is out-of-date locally however faithfully the root package is carried.
- **`LAKE_ARTIFACT_CACHE=true` on the local side flips the verdict on its own** (M8): on a tree
  built to the cross-machine failure shape, `lake build --no-build` returns exit 3 with no
  environment set and exit 0 under `LAKE_ARTIFACT_CACHE=true` alone. The transport sets it on the
  remote `lake build` only.
- **`lake build --no-build` is a clean binary gate** (M1): exit 0 with
  `All targets up-to-date (N jobs).` when fresh, exit 3 with
  `error: target is out-of-date and needs to be rebuilt` naming the module otherwise.
- **The dependency tree cannot be excluded of its native libraries** (M7): deleting the dynlibs
  while keeping everything else returns exit 3. The description's second candidate ("carry the
  tree while excluding native `.so` files") is refuted, which is a further reason the preferred
  design carries no dependency tree at all.

### Premise Re-Validation

The dispatch extracted four description lines as carried-figure triggers. Each is checked below
against the prior artifact and against live state; the result is stated even where it only
confirms the description.

| Description claim | Verdict |
|---|---|
| Prior-art path `specs/025_.../01_rented_machine_round_trip.md` marked `[UNRESOLVED PRIOR-ART PATH]` | **Resolved, not in this repository.** Research located it at `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/025_prove_one_control_round_trips_from_a_rented_machine/reports/01_rented_machine_round_trip.md` and read it in full. The dispatch's bracket is correct for this repository. |
| (1) `lake cache stage`/`unstage` re-solved; 3.3 MB staging set; confirmed twice | **Carried unchanged, cause re-diagnosed.** The outcome stands; research shows the prior art's local commands carried no `LAKE_ARTIFACT_CACHE`, which is exactly (M8)'s exit-3 cell. The re-solve is explained by the omission, not by path identity. |
| (2) `lake pack`/`unpack` root-only (29.8 MB) also re-solved despite byte-identical artifacts | **Carried unchanged, cause re-diagnosed.** Explained by the dynlib content hash (M4/M5), not by anything the root package carries. |
| (3) Full dependency-tree transplant replayed: 6.6 s, 1313 jobs, 592 MB compressed, vs 658 s cold | **Carried unchanged, and now believed to be a sound fix to a mis-diagnosed cause.** Research does not re-measure it and does not build on it: the preferred design carries no dependency tree. |
| (e) `solver_offload_provider_load` `exit 2`; preflight swallows into `/tmp/...$$`; 3 orphaned temp files | **Re-verified live at 06e477847, unchanged.** `scripts/lib/solver-offload-provider.sh` has `exit 2` at lines 105, 111, 117, 130. `scripts/solver-offload-preflight.sh:77` wraps the call in `if ... 2>/tmp/solver-offload-preflight-adapter-err.$$; then`, so its `else`-branch `cat` is unreachable. The other three callers (`run.sh:98`, `reap.sh:54`, `snapshot.sh:69`) write `|| exit 2`, dead today but live under `return 1`. 1 of 4 entry points swallows. |

Two further live checks made at plan time, beyond the extracted lines:

- `solver-offload-preflight.sh:54` is `SERVER_TYPE="ccx13"`; `solver-offload-run.sh:63` is
  `SERVER_TYPE="ccx43"`; `offload-policy.json` `default_shape.server_type` is `ccx43`. Confirmed
  unchanged. Preflight sources only `solver-offload-provider.sh` and
  `solver-offload-toolchain-lib.sh`, never `solver-offload-policy-lib.sh`.
- The source store's `offload-policy.json` carries `ceiling_usd: 0`; the deployed
  `.claude/` copy still carries `5.00`. Confirmed live. The description's claim that a $5.00
  standing ceiling "is in place" is true of the deployed mirror only; the source store holds the
  authorization at zero.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set, so no roadmap
consultation was made and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- A local `lake cache unstage` that leaves the offloaded target genuinely up-to-date, by setting
  the environment the transport's own documentation already requires at all three staging sites.
- A post-unstage gate that makes a re-solve a loud run failure instead of a silent double payment,
  plus process-census corroboration on the real build that follows it, as the owner's ruling asks.
- A negative control that fails when the fix is withheld, so a silent return to local solving
  trips a suite rather than costing money.
- `solver-offload-preflight.sh` defaulting its server type and location from the authorized
  `default_shape`, so a passing preflight establishes that the shape an automatic run would rent
  is available.
- A missing or unresolvable `provider.conf` that says so on the terminal, with no orphaned temp
  file.
- The real freshness mechanism and its 2x2 recorded in `cloud-offload.md`, findable from the Lean
  side.
- `ceiling_usd` restored to `5.00` in the source store and deployed, because the gate makes the
  condition the hold was waiting on observable.

**Non-Goals**:

- Switching transport verbs. `lake pack`/`unpack` is not adopted: a pack tarball has no
  `outputs.jsonl`, so `guard_check_mappings`'s remote-side ownership derivation would have
  nothing to read and would need re-anchoring on a tarball member list, a weaker check.
- Carrying the dependency tree, in whole or with native libraries excluded. The first poisons a
  live `.lake` with Ubuntu-linked libraries; the second is refuted by (M7).
- A scratch replay root. It leaves the repository's own `.lake` permanently cold, so every
  ordinary local `lake build` of an offloaded target still re-solves — what the owner's ruling
  forbids. Kept as a fallback in Rollback/Contingency, not adopted.
- Using `lake build --old`. Measured to work (M8) but semantically broader; see Decisions.
- Making the cloud the DEFAULT solve site. That is the separate downstream task this one unblocks.
- One live paid cross-machine confirmation run. Excluded with reasons below and surfaced as a
  non-blocking `user_decision`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The synthetic `precompileModules` reproduction does not carry to the real 12-package tree with an `extern_lib` and a binary-download package | H | M | Phase 2 adds a free real-repository `--no-build` probe against already-built controls before anything is claimed about them; the paid end-to-end confirmation is named as an explicit exclusion, not assumed |
| `LAKE_ARTIFACT_CACHE=true` on the local side writes into a shared, experimental, toolchain-wide cache with non-atomic concurrent restores (lean4 #16924) | M | M | The new verify step runs INSIDE the existing exclusive `flock` around `unstage`, not after it is released |
| A `--no-build` exit 0 is read as a standing property rather than a verdict on the tree at that instant | M | M | It runs as the last step inside the unstage lock; the negative control in Phase 2 is what keeps it honest over time |
| The new verify step's real-build census is implemented with `pgrep -f`, matching its own command line and reporting a false positive | M | M | Phase 1 specifies `pgrep -x` for the census and `kill -0 $BUILD_PID` for writer liveness, and states why the two differ |
| `return 1` in `solver_offload_provider_load` silently changes three callers' behavior from dead `|| exit 2` to live | M | H | Phase 4 updates `test-solver-offload-provider-seam.sh` cases (a) and (b), which assert exit 2 on a direct function call, in the same phase as the change |
| New test suites need elan plus the pinned toolchain, absent on a bare CI host | M | M | Phase 2's suite declares a guarded skip-with-reason when elan or the pin is unavailable, never a silent pass |
| Restoring `ceiling_usd` to `5.00` re-authorizes spend before any live confirmation run | M | M | Justified in Decisions: after Phase 1 a re-solving run FAILS loudly rather than paying twice, which is the condition the hold's own note names |
| The carried Ubuntu `.so` hazard is read as disproved by (M6)/(M7) | H | L | It is not. The preferred design carries no dependency tree, removing the hazard rather than managing it; Phase 5 records this explicitly |

## Decisions

- **`LAKE_ARTIFACT_CACHE=true` is the instrument; `--old` is not adopted.** Both flip the verdict
  on their own (M8). `--old` is documented as "only rebuild modified modules (ignore transitive
  deps)", which would also suppress a genuine local dependency change, and it would have to be
  confined to the verify step with the fingerprint as the compensating guard. The cache variable
  is what the transport's own guard header and `cloud-offload.md` already assert is required, so
  setting it is a correction rather than a new mechanism.
- **A named wrapper in `solver-offload-toolchain-lib.sh`, not three inline `env` prefixes and not
  `toolchain_lake` itself.** Setting the variables inside `toolchain_lake` would apply them to
  every lake invocation including `toolchain_assert_staging_support`'s read-only
  `lake cache --help` probe — a wider blast radius than the fix needs. Three inline prefixes
  duplicate the variable names at three sites. A single `toolchain_lake_cached` wrapper that sets
  both variables and delegates keeps the names in one place and makes the opt-in visible at each
  call site.
- **`lake build --no-build` is the primary gate; process census is corroboration.** The owner's
  ruling asks that the local side not invoke a solver at all. `--no-build` answers prospectively,
  before any job starts; a `ps` sample can only report that it did not happen to see one, and
  cannot exclude a short solve. The census is retained on the real build that follows the gate, so
  a real run produces the evidence the ruling asks for automatically.
- **The staging transport is kept, and the guard needs no change.**
  `guard_write_verified_marker`/`guard_check_verified_marker` stamp and check a sha256 of whatever
  `outputs.jsonl` the remote validated, which is transport-independent; `guard_check_mappings` is
  anchored on `outputs.jsonl` and on `$LAKE_CACHE_DIR/outputs/<pkg>/<hash>.json`. Work item (b) is
  satisfied by the stronger statement that no guard change is required, with only the header's
  description of the environment-setting sites amended in Phase 5.
- **`ceiling_usd` is restored to `5.00` in the final phase without waiting for a live
  confirmation run.** The hold's own note names its condition as "nothing is authorized until the
  replay lands", and the hazard it guards is a run that rents a machine and then solves again
  silently. After Phase 1 that run cannot be silent: the verify step fails it. Restoring the
  ceiling therefore re-authorizes spend only under a transport that self-reports a re-solve, which
  is a materially different object from the one the hold was written against.
- **No early redeploy to make the hold real during implementation.** Deploying the `0` ceiling
  first was considered: the deployed mirror currently advertises `5.00` to every `lean4` dispatch
  through Stage 3.5, so the hold is not in force in this repository. It was rejected because it
  costs a second whole-tree regeneration to install a hold this task's own final phase removes,
  and because the window it narrows is the implementation window, during which this plan's own
  phases spend nothing. The gap is recorded in Phase 5's documentation instead.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3 | -- |
| 2 | 2, 4 | 1 (for 2); 3 (for 4) |
| 3 | 5 | 1, 2, 3, 4 |
| 4 | 6 | 5 |

Phases within the same wave can execute in parallel. Phase 4 depends on Phase 3 solely because
both edit `solver-offload-preflight.sh`; the dependency serializes a shared file rather than
expressing a logical ordering.

**Gate baselines measured at plan time against starting commit 06e477847** (via
`bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13 /home/benjamin/.config/nvim`):

| Gate | Verdict at 06e477847 |
|---|---|
| 3 (doc-lint, `check-extension-docs.sh`) | PASS |
| 5 (manifest parity + content-hash equality, `verify.lua`) | **FAIL, 1 finding**: `solver: Content differs from source: context/project/solver/domain/offload-policy.json` |
| 13 (whole-tree orphan detection) | PASS |

Gates 3, 5 and 13 are the gates whose `input_corpus` in `scripts/gate-registry.data` names both
`@extensions` and `.claude`, i.e. the deployed-vs-source drift gates. Every phase before Phase 6
commits correct-but-undeployed source-store edits, so each adds findings to gate 5. Phases 1-5
therefore defer gate 5 BY NAME to Phase 6 and assert only what they can discharge; Phase 6, after
the redeploy, asserts gate 5 absolutely clean — the redeploy also clears the one pre-existing
finding above.

**Solver suite baseline measured at plan time against starting commit 06e477847** (via
`bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-policy.sh,test-solver-offload-provider-seam.sh,test-solver-offload-runstate.sh,test-solver-offload-guard.sh`):
**7 passed, 0 failed, 0 skipped**. Absolute pass criteria are therefore correct for these suites,
not baseline-relative.

---

### Phase 1: Set the Replay Environment and Gate the Replay [COMPLETED]

**Goal**: The local side of the transport leaves the offloaded target genuinely up-to-date, and a
run that re-solves fails loudly instead of exiting 0.

**Tasks**:

- [x] Add `toolchain_lake_cached()` to `scripts/lib/solver-offload-toolchain-lib.sh`: sets
  `LAKE_ARTIFACT_CACHE=true` and `LAKE_RESTORE_ARTIFACTS=true` for the duration of one delegated
  `toolchain_lake` call, documenting in its header comment that it is the opt-in form for the
  three staging-path sites and that `toolchain_lake` itself is deliberately left unchanged so the
  read-only `lake cache --help` probe is unaffected. *(completed)*
- [x] In `scripts/solver-offload-run.sh`'s `build` step, stop relying on the `VAR=value cmd`
  prefix that scopes the assignment to `lake build` alone: `export LAKE_ARTIFACT_CACHE=true` once
  at the head of `BUILD_CMD`'s remote shell so the `lake cache stage` after the `&&` inherits it. *(completed)*
- [x] In the `unstage` step, replace `toolchain_lake "$REPO" cache unstage "$STAGING_LOCAL"` with
  the `toolchain_lake_cached` form, keeping the call inside the existing `flock`. *(completed)*
- [x] Add a `verify` step to the `STEPS` array between `unstage` and `destroy`, with its own
  `runstate_mark "$RUN_ID" "verify"`, so it participates in the existing resumable step loop
  exactly as the other steps do. *(completed)*
- [x] Implement the `verify` step's gate: `toolchain_lake_cached "$REPO" build --no-build
  --package "$ROOT_PKG" "$TARGET"`, run INSIDE the same exclusive `flock` the `unstage` step uses
  (the same lock file, re-acquired or held), mirroring the remote build's own `--package` scoping.
  Exit 0 is the replay proof. A non-zero exit sets `RUN_FAILED=1` and breaks, reporting the
  module the gate named and that the run re-solved rather than replayed. *(completed)*
- [x] Implement the corroborating census on the real build that follows the gate: run
  `toolchain_lake_cached "$REPO" build --package "$ROOT_PKG" "$TARGET"` detached, capture its PID,
  and sample for solver processes until it exits. Writer liveness uses `kill -0 "$BUILD_PID"` per
  `context/patterns/bounded-build-waiter.md`; the solver census uses `pgrep -x lean` and
  `pgrep -x cvc5` — exact-name matching, deliberately NOT `pgrep -f`, which would match the
  sampler's own command line and the `lake build` invocation itself and report a false positive.
  Any census hit fails the run with the sampled process name, discharging the owner's ruling's
  "sample for the whole of a local run" requirement on a real run. *(completed)*
- [x] Extend the `DRY_RUN` branch of the new step so dry-run mode exercises the step's control
  flow and its lock without invoking the real toolchain, matching how the existing `unstage` step
  already handles dry-run. *(completed)*
- [x] Update the step list in `scripts/solver-offload-run.sh`'s own header comment block (the
  `# STEPS` comment at line 10) to name the new step. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh`
— the direct source-store run of the three suites `suite_selection_select` returns for this
phase's whole declared path set, named in source-store form because these edits are not redeployed
until Phase 6 and `verify-touched.sh` would read the deployed mirror.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - export the cache variable in
  `BUILD_CMD`; `toolchain_lake_cached` at the `unstage` call; new `verify` step in `STEPS` with
  gate, census, dry-run branch and `runstate_mark`; header step list
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` - new
  `toolchain_lake_cached` wrapper with header comment

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh`
  exits 0 with 3 of 3 passing (absolute, not baseline-relative: all three measured green at
  06e477847).
- `bash agent-system/extensions/solver/scripts/solver-offload-run.sh --dry-run` reaches and
  reports the new `verify` step, and the step appears in the run's own step output.
- `grep -n 'LAKE_ARTIFACT_CACHE' agent-system/extensions/solver/scripts/solver-offload-run.sh
  agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` shows the variable
  set on a path that reaches the remote `lake cache stage`, the local `cache unstage`, and the new
  verify step — not only the remote `lake build`.
- Gates 3, 5 and 13 are NOT asserted in this phase: gate 5 is the deployed-vs-source drift gate
  and these source-store edits are undeployed until Phase 6, where it is asserted clean. Deferred
  by name to Phase 6.

#### Verification Notes (measured)

- Source-store run (the true read for undeployed edits, as the Tier Justification specifies):
  `run-all.sh --only test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh`
  reports `3 passed, 0 failed, 0 skipped, 3 total`, exit 0.
- `solver-offload-run.sh --dry-run` against a scratch stub adapter prints
  `=== step: verify ===` between `unstage` and `destroy`, followed by both dry-run gate lines,
  and the run exits 0.
- `grep -n 'LAKE_ARTIFACT_CACHE\|LAKE_RESTORE_ARTIFACTS'` over the two edited files shows the
  variables set on three distinct paths: the remote `BUILD_CMD` shell (reaching both
  `lake build` and the `lake cache stage` after the `&&`), the local `cache unstage` call, and
  the verify step's gate and corroborating build -- no longer the remote `lake build` alone.
- `toolchain_lake_cached`'s subshell-export form was probed live with a stand-in
  `toolchain_lake`: both variables are visible in the delegated child's environment and neither
  leaks back into the caller's.
- Batch Gate Deferral honoured: the scoped discharge was
  `verify-touched.sh --task-dir <task dir>` over this phase's three touched paths, which selected
  and passed 3 suites (`0 owed, 0 no-suite-by-class`). That invocation reads the DEPLOYED mirror,
  which does not yet carry these edits -- the source-store run above is the true read. The
  complete gate set is deferred to the once-per-invocation batch close, not run independently
  here.

---

### Phase 2: Seed the Negative Control [COMPLETED]

**Goal**: A suite that fails when the Phase 1 fix is withheld, so a silent return to local solving
trips a gate rather than costing money.

**Tasks**:

- [x] Create `scripts/tests/test-solver-offload-replay-gate.sh`, building the synthetic
  two-package workspace shape from the research report's (M4): a `dep` library with
  `precompileModules = true` and a `root` library importing it, so the root module's `.trace`
  carries an `import dynlibs` input. No Lean dependency download is required. *(completed)*
- [x] Case (i) — staging withheld: build `root` in one tree, construct a second tree with the
  dependency built independently and the root build directory wiped, and assert
  `lake build --no-build` exits 3 naming the root module. This is the baseline negative control. *(completed)*
- [x] Case (ii) — staging applied, environment withheld: restore the root build via a real
  `lake cache stage` + `lake cache unstage`, perturb the dependency dynlib's `.hash` sidecar to a
  different value (modelling the NixOS/Ubuntu `.so` pair), and assert `lake build --no-build`
  exits 3 with `LAKE_ARTIFACT_CACHE` unset. This is the regression test for Phase 1 specifically:
  it is the case that would have caught the defect. *(completed)*
- [x] Case (iii) — staging applied, environment set: the same tree with
  `LAKE_ARTIFACT_CACHE=true` asserts exit 0 and `All targets up-to-date`. This is the positive
  control that keeps (i) and (ii) from passing vacuously. *(completed)*
- [x] Add a guarded skip-with-reason at the suite's head when `elan` is absent from `PATH` or the
  pinned toolchain cannot be resolved, reporting the skip explicitly rather than passing silently.
  Declare the suite's cost class so it is not pulled into a fast narrowed run. *(deviation: altered -- the skip guard is implemented as a named exit-2 refusal matching the sibling dryrun suite; the cost class is DERIVED from the mechanically-generated suite-cost-hints.txt rather than self-declared, and absence there buckets the suite `unknown`, never `free`, so a --cost-class free narrowed run already excludes it)*
- [x] Register the new suite in `agent-system/extensions/solver/manifest.json`'s
  `provides.scripts` as `tests/test-solver-offload-replay-gate.sh`, alongside the 11 sibling test
  entries already listed there. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-run-dryrun.sh` with an assertion that the
  `verify` step is a member of `STEPS` and is reached under `--dry-run`, so a future removal of
  the step fails a suite rather than passing quietly. *(completed: three assertions -- STEPS membership, dry-run reachability, and the gate line the step reports)*
- [x] Free real-repository probe, no rental: run `lake build --no-build --package
  LogosAgentSystems ControlsReach` against
  `/home/benjamin/Projects/Sapience/sapience-hackathon`'s already-built tree and record the exit
  code and output in the phase's notes. This confirms the gate's behaviour on the real 12-package
  tree with its `extern_lib` and binary-download packages before anything is claimed about them.
  It runs no jobs and costs nothing. This probe is read-only on that repository: do not build,
  clean, or stage anything there. *(completed: exit 3 under BOTH environments, naming LogosAgentSystems.SF1.Controls.Reach across 1313 jobs; the repository was left untouched)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: `agent-system/extensions/solver/manifest.json`'s `provides.scripts` is
the extension's script-registration surface, read by the deploy's manifest-driven category-parity
and content-hash gate, by the manifest/scripts sync lint, and by the deploy's own file-copy
enumeration — a cross-cutting surface no single-module build covers.

**Scope Hypothesis**: three cases are asserted sufficient for the negative control, and the new
suite is asserted to need no `utility-scripts-inventory.md` entry (confirmed at plan time:
`test-script-inventory.sh` excludes `tests/`-directory and flat `test-*.sh` scripts from
enumeration, so this is settled rather than hypothesised). The implementer confirms the case count
by checking that removing the Phase 1 edit makes case (ii) fail and that case (iii) passes on the
same tree; if case (ii) passes with the fix withheld, the synthetic tree does not reproduce the
failure shape and the suite must be strengthened before it is accepted.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - new suite,
  three cases plus the elan/toolchain skip guard
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - assertion
  that the `verify` step is in `STEPS` and reached under `--dry-run`
- `agent-system/extensions/solver/manifest.json` - register the new suite in `provides.scripts`

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` exits 0
  with all three cases passing, or reports an explicit skip naming the missing elan/toolchain.
- With the Phase 1 edit reverted in a scratch copy, case (ii) FAILS — the negative control is
  demonstrated to be live, not merely present.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-run-dryrun.sh,test-manifest-scripts-sync.sh` exits 0.
- `jq -r '.provides.scripts[]' agent-system/extensions/solver/manifest.json | grep -c
  test-solver-offload-replay-gate.sh` returns 1.
- The real-repository probe's exit code and output are recorded in the phase notes, with its
  verdict stated either way — a non-zero exit there is a finding to record, not a phase failure,
  since the controls' freshness in that repository is not this task's to establish.
- Gate 5 deferred by name to Phase 6, as in Phase 1.

#### Verification Notes (measured)

- `test-solver-offload-replay-gate.sh` exits 0 with **8 of 8** assertions passing: the
  `import dynlibs` non-vacuousness precondition, the two case-(i) assertions, the real
  stage/unstage round trip, case (ii), both case-(iii) assertions, and case (iv) pinning the
  shipped gate's `-o` form. Wall time ~1.8s, no network, no cloud spend.
- **The negative control is demonstrated LIVE, in both directions**, against scratch copies of
  the toolchain library:
  - `toolchain_lake_cached` reverted to a plain delegation (the Phase 1 edit withheld): the suite
    exits 1 with `[FAIL] staging path: 'lake cache stage' succeeds on the stand-in remote tree`,
    naming the cause, and cases (ii)/(iii) are explicitly withheld rather than reported against an
    unrestored tree.
  - the cache variables moved INTO `toolchain_lake` (the wider blast radius the Decisions section
    rejected): the suite exits 1 with case (ii) red (`rc=0`, up-to-date where out-of-date is
    required).
  This is a clarification of the plan's own phrasing, which expected case (ii) to fail on the
  revert: because cases (ii) and (iii) differ only in which real library function they call, the
  Phase-1 revert surfaces first at the staging round trip (which also runs through the wrapper),
  and the wider-blast-radius variant is what turns case (ii) red. Both are loud, named failures.
- `run-all.sh --only test-solver-offload-run-dryrun.sh,test-manifest-scripts-sync.sh,test-solver-offload-replay-gate.sh`
  exits 0, 3 of 3 passing. `test-manifest-scripts-sync.sh` required the new suite file to be
  git-tracked first (it reads tracked files, not the filesystem), which the green sub-step commit
  supplied.
- `jq -r '.provides.scripts[]' agent-system/extensions/solver/manifest.json | grep -c
  test-solver-offload-replay-gate.sh` returns `1`.
- **Free real-repository probe** (read-only; the repository was left untouched, confirmed by an
  empty `git status --porcelain` there afterward):
  `lake build --no-build -o <scratch> --package LogosAgentSystems ControlsReach` against
  `/home/benjamin/Projects/Sapience/sapience-hackathon` (Lean 4.35.0, 1313 jobs enumerated) exits
  **3** with `error: target is out-of-date and needs to be rebuilt` naming
  `LogosAgentSystems.SF1.Controls.Reach` -- under BOTH `LAKE_ARTIFACT_CACHE` unset and
  `LAKE_ARTIFACT_CACHE=true`. Verdict stated either way, as the criterion requires: the gate
  behaves correctly on the real 12-package tree with its `extern_lib` and binary-download
  packages, and that tree's control is currently out-of-date locally -- which is the pre-condition
  the transport exists to resolve, not a finding against the fix. The cache variable is not
  expected to flip a tree no `lake cache unstage` has populated; (M8)'s flip required exactly
  that. This probe neither confirms nor refutes sufficiency on the real tree, which remains the
  excluded paid rental's question.
- **The probe also found a real defect in the Phase 1 code and it was corrected here**: Lake
  refuses `--package` without `-o` (`error: ``--package`` requires ``-o```). Phase 1's gate and
  its corroborating build both passed `--package` bare and would have exited 1 on every real run,
  reading as a refused replay rather than an invalid command line. Both now pass `-o` into the
  run's own scratch directory, never into the target repository, and case (iv) of the new suite
  pins the form.
- Batch Gate Deferral honoured: the scoped discharge was
  `verify-touched.sh --task-dir <task dir> --session <sid> --dispatch-seq 3` over this phase's
  four touched paths, run DETACHED under a bounded `kill -0` waiter because the manifest
  registration surface resolves to 50 suites and exceeded a single foreground budget. Result:
  **49 passed, 1 failed (1 EXPECTED, 0 NEW), 50 total**, plus the OWED fallback set
  (`--cost-class free`, selected because the brand-new suite file maps to no covering suite of its
  own) at **102 passed, 0 failed, 102 total**. The single expected failure is
  `test-gate-cache-equivalence.sh`, a documented pre-existing `load-sensitive` /
  `needs-owner` row in `known-failures.txt` with no relation to this work; its OWED record was
  written to this task's own `records/full-sweep-owed.jsonl`. The complete gate set is deferred to
  the once-per-invocation batch close, not run independently here.

---

### Phase 3: Default Preflight's Shape From the Authorized Policy [COMPLETED]

**Goal**: A passing preflight establishes that the shape an automatic run would rent is
available, rather than probing a literal nothing authorizes.

**Tasks**:

- [x] Source `scripts/lib/solver-offload-policy-lib.sh` in
  `scripts/solver-offload-preflight.sh`, alongside the two libraries it already sources.
  `solver_offload_default_shape` already resolves its own policy path correctly from either tree
  (`${lib_dir}/../../context/...` lands in both the source store and `.claude/`), so no path
  handling is added. *(completed: confirmed at HEAD that solver_offload_default_shape takes no argument and resolves its own path)*
- [x] Replace the `SERVER_TYPE="ccx13"` and `LOCATION="hel1"` literals at lines 54-55 with values
  read from `solver_offload_default_shape`. *(completed)*
- [x] On a policy miss (absent file, malformed JSON, or no readable `default_shape` — the same
  conditions `solver_offload_policy_read` already treats as absent), do NOT fall back to a
  literal: print that no authorized shape could be read, and refuse to continue unless
  `--server-type` was passed explicitly. Silently probing an unauthorized shape is the defect
  being fixed, and a literal fallback reintroduces it. *(deviation: altered -- the refusal covers BOTH server-type and location, not only server-type: an unresolved location would make check (c) probe `provider_server_types ""`, a nonsense query whose verdict establishes nothing)*
- [x] Keep `--server-type` and `--location` as overrides that win over the policy value, with the
  argument parse order unchanged. *(completed: a half-override keeps its partner from the policy, asserted by the new suite)*
- [x] Reflect the new default source in the preflight header comment block, which currently
  describes the provider-config resolution only. *(completed)*
- [x] Create `scripts/tests/test-solver-offload-preflight-shape.sh` with three cases: a present
  policy yields its `default_shape` as the default; an explicit `--server-type` overrides it; a
  policy miss refuses with a named diagnostic and a non-zero exit rather than falling back. Use
  the fixture-policy pattern `test-solver-offload-policy.sh` already uses so no real policy file
  is mutated. *(completed: 14 assertions, three miss shapes, stubbed adapter so no live API call)*
- [x] Register the new suite in `agent-system/extensions/solver/manifest.json`'s
  `provides.scripts` as `tests/test-solver-offload-preflight-shape.sh`. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: this phase writes the same extension script-registration surface Phase 2
names — the manifest's `provides.scripts`, read by the deploy's manifest-parity and content-hash
gate, the manifest/scripts sync lint and the deploy's file-copy enumeration — and no cheaper tier
reaches it, since neither `solver-offload-preflight.sh` nor the not-yet-existing suite resolves to
any covering suite of its own.

**Scope Hypothesis**: `solver_offload_default_shape` is asserted to be callable from preflight
with no signature change and no new argument. The implementer confirms by reading
`scripts/lib/solver-offload-policy-lib.sh`'s own definition at HEAD before wiring the call; if it
requires a path argument preflight cannot supply, the refusal branch above still applies and the
wiring is adjusted rather than the refusal weakened.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` - source the policy lib;
  default `SERVER_TYPE`/`LOCATION` from `solver_offload_default_shape`; refuse on a policy miss;
  header comment
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh` - new
  suite, three cases
- `agent-system/extensions/solver/manifest.json` - register the new suite in `provides.scripts`

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`
  exits 0 with all three cases passing.
- `bash agent-system/extensions/solver/scripts/solver-offload-preflight.sh` prints
  `server-type=ccx43 location=hel1` in its own header line, matching
  `offload-policy.json`'s `default_shape`, with no `ccx13` anywhere in its output.
- `grep -c 'ccx13' agent-system/extensions/solver/scripts/solver-offload-preflight.sh` returns 0.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-policy.sh,test-manifest-scripts-sync.sh` exits 0.
- Gate 5 deferred by name to Phase 6, as in Phase 1.

#### Verification Notes (measured)

- `test-solver-offload-preflight-shape.sh` exits 0 with **14 of 14** assertions passing: the
  present-policy default (both the printed header AND the location that actually reached the
  provider's own query, read back from a stub probe log), both override directions plus a
  half-override, all three policy-miss shapes (absent / malformed / no `default_shape`) refusing
  with a named diagnostic and a non-zero exit AND naming no fallback shape, the explicit-values
  escape hatch, and a structural check that no `SERVER_TYPE=`/`LOCATION=` literal survives. No
  live API call: the preflight script and its three libraries run from a scratch tree beside a
  stub adapter, and every case points `SOLVER_OFFLOAD_POLICY_FILE` at its own fixture, so the
  real tracked policy file is never read or written. The fixture provider name is `stubprov` and
  the stub adapter `stubshape`, keeping the provider-name leak lint green.
- Live `bash agent-system/extensions/solver/scripts/solver-offload-preflight.sh` prints
  `=== solver-offload-preflight: provider=<default> server-type=ccx43 location=hel1
  ssh-key=hamsa ===` as its own header line and ends `=== preflight PASS: all checks succeeded
  ===` with **exit 0** -- so the shape an automatic run would rent is now the shape that was
  actually probed. `ccx13` appears **0** times in the output.
- `grep -c 'ccx13' agent-system/extensions/solver/scripts/solver-offload-preflight.sh` returns
  **0**.
- `run-all.sh --only test-solver-offload-policy.sh,test-manifest-scripts-sync.sh,test-solver-offload-preflight-shape.sh`
  exits 0, 3 of 3 passing.
- Batch Gate Deferral honoured: the scoped discharge was
  `verify-touched.sh --task-dir <task dir> --session <sid> --dispatch-seq 3 --jobs 4` over this
  phase's three touched paths, run DETACHED under a bounded `kill -0` waiter (the manifest
  registration surface resolves to 47 suites). Result: **46 passed, 1 failed (1 EXPECTED,
  0 NEW), 47 total**, plus the OWED fallback set at **102 passed, 0 failed, 102 total**. The one
  expected failure is again `test-gate-cache-equivalence.sh`, the documented pre-existing
  `load-sensitive` / `needs-owner` row in `known-failures.txt`, unrelated to this work. The
  complete gate set is deferred to the once-per-invocation batch close, not run independently
  here.

---

### Phase 4: Make a Missing provider.conf Diagnose Itself [COMPLETED]

**Goal**: An unresolved provider, an unknown provider, or an adapter that fails to source says so
on the terminal, from every entry point, leaving no orphaned temp file.

**Tasks**:

- [x] Change all four `exit 2` calls in `solver_offload_provider_load`
  (`scripts/lib/solver-offload-provider.sh` lines 105, 111, 117, 130) to `return 1`, leaving each
  failure path's existing stderr `ERROR:` line exactly as written. *(completed: confirmed four sites at lines 105/111/117/135 and four callers before editing, exactly as the Scope Hypothesis predicted; each failure path's stderr ERROR line is unchanged)*
- [x] Record in the function's header comment that it returns non-zero rather than exiting, so
  every caller is responsible for its own report — the contract change is the point of the fix and
  must be discoverable at the definition. *(completed: the contract note states the return semantics, the sanctioned `|| exit 2` caller shape, and the failure mode an in-library exit produces -- written without narrating the file's own prior wording, per no-record-versioning-in-deliverables.md)*
- [x] Remove preflight's `2>/tmp/solver-offload-preflight-adapter-err.$$` capture, the `cat` of
  that file in the `else` branch, and both `rm -f` calls, letting the function's own stderr reach
  the terminal directly. This removes the swallowing and the orphaned temp files in one change;
  the `[FAIL] (a)` line and the `exit 1` stay. *(completed: 0 occurrences of the temp-file name remain)*
- [x] Verify the three `|| exit 2` arms at `solver-offload-run.sh:98`,
  `solver-offload-reap.sh:54` and `solver-offload-snapshot.sh:69` are now live and need no edit.
  The audit work item (e) asks for is complete and recorded: 1 of 4 entry points swallowed, and
  that one is preflight. *(completed: audit result 1 of 4 entry points swallowed, and that one was preflight; run/reap/snapshot need no edit and their arms are now live, pinned by a new structural assertion)*
- [x] Update `scripts/tests/test-solver-offload-provider-seam.sh` cases (a) and (b), which each
  invoke the function as the last command of a `bash -c` and assert `code -eq 2`: under
  `return 1` those subshells exit 1. Either assert 1, or re-point each case at a real entry point
  whose `|| exit 2` preserves the 2. Keep each case's existing output assertion
  (`provider_destroy`, `unknown provider`) intact — the diagnostic text is what the fix is about. *(deviation: altered -- BOTH halves asserted rather than either/or: the direct call returns 1, and an entry point's `|| exit 2` arm yields 2; each case's existing output assertion is kept intact)*
- [x] Add a case to the same suite asserting that a missing `provider.conf` produces its
  diagnostic on the TERMINAL (captured stderr, non-empty, naming the unresolved provider) and
  leaves no `/tmp/solver-offload-preflight-adapter-err.*` file behind. *(completed: case (e), four assertions, using XDG_CONFIG_HOME pointed at an empty scratch dir so the real provider.conf is never read or moved)*

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
— the direct source-store run of the four real suites `suite_selection_select` returns for this
phase's whole declared path set (its output also contains `__FULL_SWEEP__` for
`solver-offload-preflight.sh`, which is not a claimable suite name and is therefore not named
here), in source-store form because these edits are undeployed until Phase 6.

**Scope Hypothesis**: four `exit 2` sites are asserted to be the complete set in
`solver_offload_provider_load`, and preflight the only swallowing caller. The implementer confirms
both with `grep -n 'exit 2' agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh`
and `grep -rn 'solver_offload_provider_load' agent-system/extensions/solver/scripts/` at HEAD
before editing, and reports any additional site rather than silently widening the phase.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh` - four `exit 2` ->
  `return 1`; header contract note
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` - drop the temp-file
  capture, the `cat`, and both `rm -f`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh` - cases (a)
  and (b) exit-code assertions; new terminal-diagnostic and no-orphan-temp-file case

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
  exits 0 with 4 of 4 passing (absolute: all four measured green at 06e477847).
- With `~/.config/solver-offload/provider.conf` temporarily moved aside,
  `bash agent-system/extensions/solver/scripts/solver-offload-preflight.sh` prints a diagnostic
  naming the unresolved provider on the terminal — not only its header line — and
  `ls /tmp/solver-offload-preflight-adapter-err.* 2>/dev/null` finds nothing. Restore the file
  afterwards.
- `grep -c 'exit 2' agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh`
  returns 0.
- Gate 5 deferred by name to Phase 6, as in Phase 1.

#### Verification Notes (measured)

- `run-all.sh --only test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
  exits 0 with **4 of 4** passing. `test-solver-offload-provider-seam.sh` itself is **14 of 14**.
- **With `~/.config/solver-offload/provider.conf` moved aside**, live
  `bash agent-system/extensions/solver/scripts/solver-offload-preflight.sh` exits **1** and
  prints on the terminal:
  `ERROR: solver_offload_provider_load: no provider resolved. Set SOLVER_OFFLOAD_PROVIDER or
  write a provider name to /home/benjamin/.config/solver-offload/provider.conf.` followed by
  `[FAIL] (a) ...` and `=== preflight cannot continue without a resolved adapter ===` -- a named
  diagnostic reaching the terminal, not only a header line.
  `ls /tmp/solver-offload-preflight-adapter-err.* 2>/dev/null` finds **nothing**. The file was
  restored afterwards and its content confirmed byte-identical to the backup.
- The `grep -c 'exit 2'` criterion: **0 executable `exit 2` statements** remain
  (`grep -cE '^[[:space:]]*exit 2'` returns 0). A raw `grep -c 'exit 2'` returns 2, and both hits
  are PROSE in the contract note this phase's own task list required -- the sanctioned caller
  shape `solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2`, quoted twice so a caller
  reading the definition sees what to write. Removing the string from the note would delete the
  usage guidance the task asked for, so the criterion is discharged against its intent
  (no in-library exit) rather than against a literal count that the required note makes
  unattainable. Stated here rather than silently reinterpreted.
- `grep -c 'solver-offload-preflight-adapter-err'
  agent-system/extensions/solver/scripts/solver-offload-preflight.sh` returns **0** -- the
  capture-and-re-present shape is gone from the script, not merely inert, and case (e) asserts
  that structurally.
- Audit result for work item (e), recorded: **1 of 4** entry points swallowed the diagnostic, and
  that one was `solver-offload-preflight.sh`. `solver-offload-run.sh:104`,
  `solver-offload-reap.sh:54` and `solver-offload-snapshot.sh:69` each already wrote
  `solver_offload_provider_load "${SCRIPT_DIR}/lib" || exit 2`; those arms need no edit and are
  now live rather than unreachable. A new structural assertion in case (a) fails if any of the
  three loses its arm.
- Batch Gate Deferral honoured: the scoped discharge was
  `verify-touched.sh --task-dir <task dir> --session <sid> --dispatch-seq 3 --jobs 4` over this
  phase's three touched paths, run DETACHED under a bounded `kill -0` waiter. Result:
  **4 passed, 0 failed, 4 total** selected, plus the OWED fallback set at **102 passed, 0 failed,
  102 total** -- `verify-touched.sh: touched-path run complete -- 4 suite(s) selected, 1 owed,
  0 no-suite-by-class, across 3 touched path(s)`. Fully clean, with no expected-failure
  exception this time. The complete gate set is deferred to the once-per-invocation batch close,
  not run independently here.

---

### Phase 5: Record the Mechanism, the Measurement and the Decision [COMPLETED]

**Goal**: The real freshness mechanism, the 2x2 that settles the design, and the decision to keep
the staging transport are recorded where the next reader of this transport will find them, and
findable from the Lean side.

**Tasks**:

- [x] Add a new section to
  `context/project/solver/domain/cloud-offload.md` recording: the `import dynlibs` `.trace` input
  structure, quoted, with the three real entries measured on the control module
  (`libsmt_Smt.so c8f8de6e29e5bc92`, `libcvc5_cvc5.so 26547c7ed1e8e936`,
  `libauto_Auto.so 1fba1ebee78d0403`); that a dependency dynlib must be PRESENT but is not
  re-read without `--rehash`; the four cells of the `LAKE_ARTIFACT_CACHE` x `--old` 2x2 with their
  exit codes; the decision to set the cache variable at all three staging sites and not to adopt
  `--old`; the decision to keep the staging transport, with `guard_check_mappings`'s
  `outputs.jsonl` anchoring as the reason; and that absolute build path is NOT a freshness input,
  so the carried-Ubuntu-library hazard is removed by carrying no dependency tree rather than
  managed. *(completed: "Cross-Machine Freshness: Why a Returned Solve Can Fail to Replay", with the trace structure quoted, all three measured entries, and every decision named)*
- [x] Record in the same section that the carried `.so` hazard is not disproved: on a replay the
  library is never read and its bytes are trusted via the `.hash` sidecar, so any future design
  that does carry a dependency tree into a live `.lake` faces the hazard exactly as measured. *(completed)*
- [x] Record the gap left open by this task: the deployed mirror advertised `ceiling_usd 5.00`
  while the source store held `0`, so the hold was not in force in this repository; Phase 6's
  redeploy is what synchronises the two, and the ceiling it synchronises to is `5.00`. *(completed: recorded as the operative-value rule -- the deployed mirror is what a dispatch reads, and the two converge only on a redeploy)*
- [x] Amend `scripts/lib/solver-offload-guard-lib.sh`'s header so its existing assertion that
  "both the remote build and the local `unstage` need `LAKE_ARTIFACT_CACHE=true`" names the three
  sites the code now actually sets it at, including the new verify step. The guard's own logic is
  NOT changed — work item (b) is satisfied by the stronger statement that no guard change is
  required under the retained staging transport. *(completed: the three sites are now named, with the reason the remote `export` is not a `VAR=value cmd` prefix; the guard's logic is unchanged and the header now says so explicitly)*
- [x] Add a one-line pointer from
  `context/project/lean4/patterns/dependency-tracing.md` to the new `cloud-offload.md` section, so
  a proof author hitting an unexpected rebuild finds the mechanism from the Lean side. That file
  covers declaration dependencies; the pointer distinguishes build freshness as a separate
  question. *(completed: added to the See Also section, distinguishing build freshness from declaration dependency)*
- [x] Review `agent-system/extensions/solver/index-entries.json`'s `summary` for
  `project/solver/domain/cloud-offload.md` against the new content and reach a stated conclusion.
  The current summary ENUMERATES the file's subjects ("provider adapter seam, two-sided
  root-package guard, native-building-set fingerprint, resumable run script, warm image, the cost
  model ..., and the toolchain's own caveats"), so adding a cross-machine-freshness section makes
  that enumeration incomplete: expect to extend it. Do not record "no change required" without
  having read it against the written section. *(completed: EXTENDED -- the summary enumerates the file's subjects, so a new section made the enumeration incomplete)*
- [x] Review `agent-system/extensions/solver/README.md`'s table row for the same file (line 75)
  against the new content and reach a stated conclusion. It carries the same enumeration as the
  index summary plus a prior review note, so the same expectation applies. *(completed: EXTENDED, with the stated conclusion written into the row's own Review conclusion column)*
- [x] Review `agent-system/extensions/lean/index-entries.json`'s `summary` for
  `project/lean4/patterns/dependency-tracing.md` against the one-line pointer and reach a stated
  conclusion. Its summary describes four probe shapes and the `#print axioms` limitation, which a
  cross-reference pointer plausibly does not change — but state that conclusion from a read, not
  as an assumption. There is no README table row for this file in
  `agent-system/extensions/lean/README.md` (confirmed at plan time), so only the index summary
  applies on the Lean side. *(completed: NO CHANGE REQUIRED, concluded from a read of the summary and keywords -- the file's subject is unchanged and the addition is a See Also entry pointing at a different question; the pre-existing See Also entry is likewise unnamed in that summary. Confirmed 0 README table rows on the lean side)*
- [x] Reconcile both extensions' `index-entries.json` `line_count` fields for the two edited
  markdown files by running `bash .claude/scripts/generate-context-line-counts.sh --write`, which
  writes to the source store and needs only the already-deployed `scripts/` tree, not a redeploy
  of this phase's own edits. No phase of this plan edits that script, so it carries no stale-logic
  hazard. Current values at plan time: `cloud-offload.md` 200 lines, `dependency-tracing.md` 286
  lines. *(completed: 2 changed of 616 checked; both confirmed by direct comparison against wc -l, 332 and 292, not by the generator's exit code alone)*

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Tier Justification**: the two extensions' `index-entries.json` and `README.md` are the
registration metadata that the deploy's doc-lint line-count and summary-presence rules, the
README-table lint, the index-entries schema check and the context-reachability check all read — a
cross-cutting surface no single-file lint covers.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - new
  cross-machine-freshness section with the mechanism, the 2x2, and the decisions (exists, 200
  lines; if absent, stop and report rather than creating a replacement)
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` - header assertion
  amended to name the three environment-setting sites; no logic change
- `agent-system/extensions/solver/index-entries.json` - `summary` review for cloud-offload.md and
  `line_count` reconciliation
- `agent-system/extensions/solver/README.md` - table row review for cloud-offload.md (line 75)
- `agent-system/extensions/lean/context/project/lean4/patterns/dependency-tracing.md` - one-line
  pointer to the new section (exists, 286 lines)
- `agent-system/extensions/lean/index-entries.json` - `summary` review for dependency-tracing.md
  and `line_count` reconciliation

**Verification**:

- `bash .claude/scripts/validate-artifact.sh` is not applicable here (no `specs/**` artifact);
  instead, `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4
  /home/benjamin/.config/nvim` exits 0 — the task-reference lint is a real check in this
  repository and both edited markdown files are deliverables outside `specs/**`.
- `jq -r '.. | objects | select((.path // "") == "project/solver/domain/cloud-offload.md") |
  .line_count' agent-system/extensions/solver/index-entries.json` equals the file's actual
  `wc -l`, and the same holds for the lean entry — the `line_count` reconciliation is confirmed by
  comparison, not by the generator's exit code alone.
- The phase notes state, for each of the three registration descriptions reviewed, the conclusion
  reached and the content it was read against — "no change required" is recorded only with that
  reading behind it.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-lint-extension-readme-table.sh,test-solver-offload-guard.sh`
  exits 0.
- Gates 3, 5 and 13 are NOT asserted clean here. Gate 3's doc-lint Rule R could pass after the
  `line_count` reconciliation, but gate 5 cannot: five phases of undeployed source-store edits are
  now committed. All three are deferred BY NAME to Phase 6.

#### Verification Notes (measured)

- `verify-deploy.sh --skip-slow --only-gate 4` exits **0**: `[PASS] task-reference lint reports
  no findings`, `1 check(s), 0 failure(s)`. Both edited markdown files are deliverables outside
  `specs/**` and neither cites a task number.
- `line_count` reconciliation confirmed BY COMPARISON, not by the generator's exit code:
  `project/solver/domain/cloud-offload.md` recorded **332** / actual **332**;
  `project/lean4/patterns/dependency-tracing.md` recorded **292** / actual **292**. The generator
  reported 616 entries checked, 614 exact, 2 changed.
- `run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-lint-extension-readme-table.sh,test-solver-offload-guard.sh`
  exits 0, **4 of 4** passing.
- **Registration-description conclusions, each from a read of the written content**:
  - `agent-system/extensions/solver/index-entries.json`, `project/solver/domain/cloud-offload.md`:
    **EXTENDED.** The summary ENUMERATES the file's subjects, so a new section on cross-machine
    freshness made the enumeration incomplete rather than merely less detailed. It now names the
    replay gate on the run script and cross-machine freshness (the dependency dynlib content hash,
    the `LAKE_ARTIFACT_CACHE` 2x2, and why no dependency tree is carried).
  - `agent-system/extensions/solver/README.md`, same file's table row: **EXTENDED**, with the
    conclusion written into the row's own `Review conclusion` column. The row's separate
    authorization-ladder note remains correct and is still properly absent from an enumeration of
    the transport's own subjects.
  - `agent-system/extensions/lean/index-entries.json`,
    `project/lean4/patterns/dependency-tracing.md`: **NO CHANGE REQUIRED** -- and this conclusion
    is from a read, not an assumption. The summary names the file's own subject (tracing whether
    one declaration depends on another; four probe shapes; why `#print axioms` cannot answer it),
    which the addition does not alter: the addition is a `## See Also` entry pointing at a
    DIFFERENT question (why Lake considers a built module out of date). The file's pre-existing
    See Also entry is likewise not named in that summary, so naming only the new one would make
    the summary inconsistent with its own convention. `grep -c 'dependency-tracing.md'
    agent-system/extensions/lean/README.md` returns **0**, confirming the plan's prediction that
    only the index summary applies on the Lean side.
- Batch Gate Deferral honoured: the scoped discharge was
  `verify-touched.sh --task-dir <task dir> --session <sid> --dispatch-seq 3 --jobs 4` over this
  phase's six touched paths, run DETACHED under a bounded `kill -0` waiter (29 suites selected).
  Result: **28 passed, 1 failed (1 EXPECTED, 0 NEW), 29 total**, plus the OWED fallback set at
  **102 passed, 0 failed, 102 total**. The one expected failure is again
  `test-gate-cache-equivalence.sh`, the documented pre-existing `load-sensitive` / `needs-owner`
  row, unrelated to this work. Worth noting: the selected set included
  `test-check-record-versioning.sh` and `test-record-version-patterns.sh`, both of which passed --
  so the new prose carries no record-versioning language. The complete gate set is deferred to the
  once-per-invocation batch close, not run independently here.

---

### Phase 6: Restore the Authorized Ceiling and Redeploy [COMPLETED]

**Goal**: The source store's authorization matches what the transport now warrants, and the
deployed tree matches the source store.

**Tasks**:

- [x] Set `ceiling_usd` to `5.00` in
  `context/project/solver/domain/offload-policy.json`, and rewrite its `source` note so it states
  the current authorization and the reason it is safe — a re-solving run now fails at the
  transport's own verify step rather than paying twice — without narrating the note's own prior
  wording. *(completed: written as the literal 5.00, with the note stating the current authorization and the gate that makes it safe, and no phrasing relative to an unstated past)*
- [x] Update `read_at` to the date of this change. *(completed)*
- [x] Redeploy the whole tree: `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the
  Bash tool's `timeout` parameter raised to 600000, per
  `context/patterns/external-process-wait.md` Rule 1. Do not hand-patch any file under
  `.claude/**` as a substitute. *(completed: RESULT=landed_verify_clean; the deploy's own verification reported 43 check(s), 0 failure(s); nothing under .claude/** was hand-patched)*
- [x] Confirm the deployed `offload-policy.json` now carries `5.00` and that the pre-existing
  gate-5 finding (`solver: Content differs from source:
  context/project/solver/domain/offload-policy.json`, present at 06e477847) is cleared along with
  every finding this task's own phases added. *(completed: deployed and source both report 5.00, and gates 3/5/13 all PASS absolutely -- the pre-existing gate-5 policy-drift finding is cleared along with every finding this task's phases added)*

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` -
  `ceiling_usd` to `5.00`, `source` note rewritten, `read_at` updated
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, regenerating the entire deployed
  tree

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13
  /home/benjamin/.config/nvim` exits 0 with gates 3, 5 and 13 all PASS. Gate 5 is asserted
  ABSOLUTELY clean here, not baseline-relative: its one finding at 06e477847 was the policy-file
  drift this phase's own redeploy resolves.
- `jq -r '.ceiling_usd' .claude/context/project/solver/domain/offload-policy.json` and the same
  query against the source-store copy both return `5`.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-policy.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh`
  exits 0.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths, which is a true
  read here because the redeploy has already run in this same phase — plus an explicit deferral of
  the complete gate set to the orchestration close
  (`context/contracts/batch-gate-stage.md`). The complete set is owed once per invocation and is
  discharged there, never independently re-run as this phase's own criterion. On a standalone,
  non-orchestrated run with no orchestration close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.

#### Verification Notes (measured)

- `deploy-headless.sh` reported `RESULT=landed_verify_clean`, its own verification pass
  `[verify-deploy] PASS -- 43 check(s), 0 failure(s)`. Nothing under `.claude/**` was
  hand-patched.
- `verify-deploy.sh --skip-slow --only-gate 3,5,13` exits **0**:
  `[PASS] doc-lint reports no failures`, `[PASS] STRICT_CORE_DEPLOY reports no undeployed event
  files`, `[PASS] declared-vs-deployed parity and content-hash equality (all loaded extensions)`,
  `[PASS] no deployed-but-undeclared files or ghost context/index.json rows` --
  `4 check(s), 0 failure(s)`. Gate 5 is clean **absolutely**, as this phase's criterion requires:
  the one finding standing at the task's starting commit (`solver: Content differs from source:
  context/project/solver/domain/offload-policy.json`) is cleared, along with every finding the
  five preceding phases' undeployed source-store edits had added.
- `jq -r '.ceiling_usd'` returns **5.00** against BOTH
  `.claude/context/project/solver/domain/offload-policy.json` and the source-store copy -- the two
  are synchronised.
- `run-all.sh --only test-solver-offload-policy.sh,test-solver-offload-provider-seam.sh,test-source-store-path-lib.sh`
  exits 0, **3 of 3** passing.
- Batch Gate Deferral honoured: this phase's own in-dispatch obligation was the scoped
  touched-path check, `verify-touched.sh --task-dir <task dir> --session <sid> --dispatch-seq 3
  --jobs 4` over its one touched path -- a TRUE read here, because the redeploy has already run in
  this same phase. Result: `3 suite(s) selected, 0 owed, 0 no-suite-by-class, across 1 touched
  path(s)`, **3 passed, 0 failed**. The complete gate set is owed once per invocation and is
  discharged at the orchestration close, not independently re-run as this phase's own criterion.
  (The 43-check pass above is the redeploy's own mandated verification, not a second independent
  sweep.)

---

## Reasoned Exclusions

- **One live paid cross-machine confirmation run.** The research report's recommendation 3 — one
  real rental with the Phase 1 fix in place, to answer whether the 3.3 MB root-package-only
  staging set now replays on the real repository — is excluded from this plan's scope and marked
  `[CORPUS-UNVERIFIED]` in the report it comes from. It is the one question that genuinely needs a
  rental and it costs real money, which is the user's to authorize, not this plan's to spend. It
  is surfaced as a non-blocking `user_decision` on this dispatch's return. Everything this plan
  does land is independent of its outcome: the gate makes a re-solve loud either way, and the
  negative control is demonstrated on a synthetic tree that reproduces the failure shape. What the
  rental would add is confirmation that the fix is SUFFICIENT on the real tree; what is already
  established without it is that an insufficient fix can no longer pass silently.
- **The end-to-end process-sampled proof the owner's ruling describes.** The sampler is
  implemented in Phase 1 and runs on every real run, so the evidence is produced automatically the
  first time a real offload happens. Producing it within this task would require the excluded
  rental above.
- **Making the cloud the default solve site.** Named in the task description as a separate task
  that depends on this one.

## Testing & Validation

- [ ] `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh`
  passes all three cases, or skips with an explicit elan/toolchain reason.
- [ ] The negative control is demonstrated live: with the Phase 1 edit reverted in a scratch copy,
  case (ii) FAILS.
- [ ] `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh`
  passes all three cases, including the policy-miss refusal.
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-candidate-check.sh,test-solver-offload-cost.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-fingerprint.sh,test-solver-offload-guard.sh,test-solver-offload-ledger.sh,test-solver-offload-policy.sh,test-solver-offload-provider-seam.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
  exits 0 — the whole solver offload suite family, 7 of which were measured green at 06e477847.
- [ ] `bash agent-system/extensions/solver/scripts/solver-offload-preflight.sh` reports
  `server-type=ccx43` and no `ccx13`.
- [ ] With `provider.conf` moved aside, preflight prints its diagnostic on the terminal and leaves
  no `/tmp/solver-offload-preflight-adapter-err.*` file.
- [ ] `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13` exits 0 after
  Phase 6's redeploy.
- [ ] The free real-repository `--no-build` probe's exit code and output are recorded.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — cache environment on the
  staging path; new `verify` step with the `--no-build` gate and the process census
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` —
  `toolchain_lake_cached`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` — new negative
  control suite
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-preflight-shape.sh` — new
  preflight default-shape suite
- `agent-system/extensions/solver/scripts/solver-offload-preflight.sh` — policy-sourced default
  shape; no swallowed provider diagnostic
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider.sh` — `return 1` contract
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-provider-seam.sh` — updated
  exit-code assertions plus the terminal-diagnostic case
- `agent-system/extensions/solver/manifest.json` — two new suites registered
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the mechanism,
  the 2x2 and the decisions
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` — header amended
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json` —
  `ceiling_usd` restored
- `agent-system/extensions/lean/context/project/lean4/patterns/dependency-tracing.md` — pointer to
  the new section
- `agent-system/extensions/solver/index-entries.json`,
  `agent-system/extensions/solver/README.md`, `agent-system/extensions/lean/index-entries.json` —
  registration descriptions and line counts reconciled
- A regenerated deployed `.claude/` tree

## Rollback/Contingency

Every change is confined to the solver and lean extensions' source stores plus one whole-tree
regeneration, and each phase commits separately, so reverting is per-phase rather than wholesale.

- **If the Phase 1 verify step proves too strict** — a legitimately up-to-date tree that
  `--no-build` nonetheless calls out-of-date — do not weaken the gate to a warning. Record the
  tree's state and the module the gate named, and treat it as a finding about the transport, since
  a gate that warns instead of failing reinstates exactly the silent double payment this task
  exists to close.
- **If `LAKE_ARTIFACT_CACHE=true` on the local side proves insufficient on the real repository**
  (the excluded rental's possible negative outcome), the fallback is NOT to carry the dependency
  tree. The two candidates, in order, are: confine `--old` to the verify step alone, leaning on
  the existing fingerprint's pinned-revision assertion over every native-building dependency as
  the compensating guard (measured to work, M8); or a scratch replay root whose results are
  harvested, accepting that the repository's own `.lake` stays cold. Neither is in this plan's
  scope.
- **To revert a landed phase**, revert that phase's own commit and redeploy. Before any rollback
  that would discard uncommitted work, take a snapshot per
  `context/contracts/recovery.md`'s rollback rung — including its out-of-scope override flag where
  the revert reaches beyond this task's `file_scope` — rather than running a destructive git
  command directly.
