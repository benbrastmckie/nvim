# Implementation Plan: Task #807

- **Task**: 807 - Isolate the input that makes `lake build --no-build` report a transported target out-of-date after `lake cache unstage`, on a real control whose import closure is wider than the synthetic negative control's
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None
- **Research Inputs**: specs/807_offload_replay_gate_real_control_refusal/reports/01_replay_gate_real_control_refusal.md
- **Artifacts**: plans/01_replay-gate-non-native-closure.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `14175c911de6c09dfa4d7b726d408793912f4df7`

## Overview

The research round established that the replay gate refused *correctly*: the staged `.ltar`
bytes are byte-identical between the machine that solved and the machine that verified, so the
refusal is a cache-key/`depHash` mismatch, not a transport fidelity defect. It also established
that Lake's one-line "target is out-of-date" message is produced by at least three structurally
distinct causes, only one of which (the native dynlib content hash) the existing synthetic
negative control and the domain note model. This plan closes the three gaps that follow:
extend the synthetic control to the non-native shape that actually fired, make the gate print
the per-input comparison it has never printed, and write down the diagnosis — including the
negative answer about a transport ceiling — in the one domain note a future refusal will open.

### Research Integration

Four findings from `reports/01_replay_gate_real_control_refusal.md` drive the phases below:

1. **Three-tier cause taxonomy**, not two candidates: native dynlib content hash -> non-native
   dependency import-artifact hash -> the target module's own recorded source hash. The third
   tier was discovered during research and involves no dependency at all.
2. **Reproduction 1** (perturb a Lean-only dependency's `.olean.hash` sidecar) produces the exact
   failure signature with no native dynlib involved — the shape the two-module synthetic control
   cannot reach.
3. **Reproduction 2**: the consuming repository's own `Reach.trace` records a source hash for
   `Reach.lean` that a fresh recompute of the same bytes does not reproduce, which alone yields
   the identical exit-3 refusal.
4. **No ceiling on the transport**: the staging/`ltar` mechanism is faithful; the real gap is
   that the warm-snapshot fingerprint covers only native-building dependency pins, while Lake's
   freshness check depends on every transitively and meta-imported input.

### Premise Re-Validation (dispatch obligation)

Every triggering claim in the dispatch `## Description` was checked against live state at plan
time. Results, stated even where they only confirm the description unchanged:

| Claim | Verdict at plan time | How checked |
|---|---|---|
| The mismatching input and its two differing hashes | **CONFIRMED, re-derived first-hand.** `Reach.lean` reads `0fb8d22ffde46adb` in the stored `Reach.trace` and `47b7b2c1c8174ed5` in `Reach.trace.nobuild`; enclosing `depHash` is `1d8fc34e1a2c893e` vs `a1ddd00c04e0d393` | Parsed both trace files directly under `/home/benjamin/Projects/Sapience/sapience-hackathon/.lake/build/lib/lean/LogosAgentSystems/SF1/Controls/` |
| `lake build --no-build` writes a `*.trace.nobuild` the diagnostic can diff against | **CONFIRMED.** `Reach.trace.nobuild` and `Counter.trace.nobuild` both present, mtime 2026-12-11 11:48 (a `--no-build` run), alongside their stored `*.trace` | Directory listing of the control module's build directory |
| The three-site `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` fix is present | **CONFIRMED PRESENT** in the source store: `toolchain_lake_cached` exports both variables in a subshell; the `unstage` and `verify` steps both call it | Source read of `lib/solver-offload-toolchain-lib.sh` and `solver-offload-run.sh` |
| `run.json` for the failing run carries no `evidence[]` | **CONFIRMED, and now explained.** `.evidence` is absent and the run directory holds only `run.json`. The explanation is a date, not a wiring defect: `runstate_preserve_evidence` and its `verify` call site landed in commit `6dcd9ce74` (2026-12-11 07:38:23 -0800), *after* the failing run's record was written (2026-12-11 01:03 local) | `jq` over the run record; `git log -S runstate_preserve_evidence` |
| The failing run is not reproducible in place; the gate now exits 0 on that tree | **SUPERSEDED, in the direction research reported.** That tree's `Reach.trace` is stale against `Reach.lean`'s current bytes, so the gate refuses there again today — for the tier-3 reason, not the original one. The dispatch's own premise no longer holds, as research already stated | The hash comparison in row 1 |
| The native-dynlib hazard is ruled out for the failing run | **CARRIED-UNVERIFIED**, source `reports/01_replay_gate_real_control_refusal.md` and the dispatch description. Not re-derived: the three sidecars named were read off a tree whose relevant build state has since moved, and nothing in this plan's scope turns on re-confirming it — the plan treats the native tier as already-modelled either way |

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set; no roadmap
consultation applies.

### Measured baselines at the starting commit

Measured at plan time against `14175c911de6c09dfa4d7b726d408793912f4df7`, recorded here so the
implementer compares against numbers this plan committed to:

| Check | Verdict at starting commit |
|---|---|
| `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` | **GREEN** — `Results: 8 passed, 0 failed`, exit 0 (`elan` present, `leanprover/lean4:v4.35.0` installed, so the suite's named skip does not fire) |
| `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` | **GREEN** — `Results: 16 passed, 0 failed`, exit 0 |
| `bash .claude/scripts/check-task-references.sh` (gate 4) | **GREEN** — `PASS: 0 unexempted task-reference occurrences`, exit 0 |
| `bash .claude/scripts/check-extension-docs.sh` (gate 3) | **RED — 7 FAIL items.** Six are deployed-vs-source script content drift (`scripts/lake-build-guard.sh`, `scripts/lib/solver-offload-provider-hetzner.sh`, `scripts/lib/solver-offload-provider.sh`, `scripts/lib/solver-offload-runstate-lib.sh`, `scripts/solver-offload-reap.sh`, `scripts/solver-offload-run.sh`); one is Rule R, `project/solver/domain/cloud-offload.md` `line_count` declared 332 vs actual 358 |

Gate 3's `input_corpus` in `scripts/gate-registry.data` is `@extensions,.claude` — it names both
the source store and the deployed tree, so it is a deployed-vs-source drift gate, and this plan
contains a later phase declaring `` `__WHOLE_TREE__` ``. Every pre-redeploy phase's criteria
below are therefore phrased as that phase's own dischargeable checks plus gate 3's drift
component deferred by name to Phase 5, never as an absolute clean pass. Gate 4 is green at the
starting commit, so an absolute criterion on it is correct and is used as such.

## Goals & Non-Goals

**Goals**:

- Extend `tests/test-solver-offload-replay-gate.sh` so the failure shape that actually fired on
  the real control — a Lean-only dependency one hop away, plus a sibling module meta-imported
  from inside the same root package — is reproduced synthetically, with no rented machine and no
  Lean dependency download.
- Make the `verify` step print, on refusal, the per-input hash comparison the gate has never
  printed: the specific trace input whose hash differs, with both values.
- Give the evidence-capture path (`runstate_preserve_evidence`, today carrying zero test
  coverage) a test, so the next real refusal preserves its own diagnostic payload durably.
- Record in `cloud-offload.md` the three-tier diagnostic order, the verified
  `Hash.ofText`/`mixHash` basis, the named mismatching input with both hashes, the no-ceiling
  verdict for the transport, and the fingerprint's non-native coverage gap as an explicitly
  accepted gap.
- Converge the deployed `.claude/` tree, which is stale for the `solver` extension before this
  task begins and which is what a real run actually reads.

**Non-Goals**:

- **Widening the warm-snapshot fingerprint to cover the non-native dependency closure**
  (research recommendation 5's first branch). Excluded deliberately, with the reason stated
  rather than left implicit: the fingerprint's documented job is deciding *snapshot reuse for
  native-build cost*, and changing what invalidates it changes what the transport is willing to
  spend money provisioning. That is a cost-policy change, it is outside this task's own DONE
  WHEN bar, and the actionable half of the same recommendation — detecting the inconsistency at
  the `verify` boundary — is delivered here instead by Phase 2's per-input diagnostic. The
  remaining prevention-side half is a follow-up worth filing on its own terms.
- Renting a machine. Nothing below needs one; the one end-to-end claim that would have, the
  "gate passes on a real control" disjunct of DONE WHEN, is discharged from the already-measured
  local replay of the real control's full import closure instead (see Phase 4).
- Recovering the original failing run's specific culprit. Research established this is
  unrecoverable (the remote's own `Reach.trace` was never preserved and the local pre-fix one was
  overwritten); this plan treats it as settled and does not re-task it.
- Any change to the controls' own encoding, or to the consuming repository's build state. The
  consuming repository is not maintained by this task, and forcing a fresh local rebuild there
  would re-pay the real SMT solve cost for a side effect unrelated to the transport.
- The unexplained remote-solve slowdown measured on the same run — a separate task per the
  dispatch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The synthetic three-package workspace does not actually reproduce the non-native refusal (Lake's artifact cache may resolve the perturbed dependency's outputs out of the cache the way it does for the native case) | H | M | Phase 1 carries an explicit non-vacuousness precondition asserting the new root trace carries the `transitive imports`/`importArts` inputs before any verdict is asserted, mirroring the existing `import dynlibs` precondition. If the cache *does* rescue the perturbed non-native sidecar under `toolchain_lake_cached`, that is itself a finding that changes the tier taxonomy, and Phase 1 records it as the assertion's measured outcome rather than forcing the expected one |
| The per-input diagnostic reads a `*.trace.nobuild` that Lake writes only under some invocation shapes, making the diagnostic silently empty on a real refusal | M | L | The file's existence under the shipped `--no-build -o ... --package` form is confirmed live at plan time (two such files present in the real control's build directory). Phase 2's helper reports an explicit, named "no recomputed trace to compare against" line rather than exiting silently when the file is absent |
| Phase 2's covering suite set includes `test-orchestrate-build-dispatch.sh`, which is inside concurrent sibling task 811's declared `file_scope` on this shared working tree | M | M | A failure in that one suite is checked against `git log` and `git status` before being treated as this task's regression, per the dispatch's concurrency note item (4). If the work is confirmed foreign, STOP and report rather than proceeding or dismissing it |
| Phase 5's redeploy regenerates the whole `.claude/` tree, carrying along an uncommitted source-store edit this task did not make (`agent-system/extensions/core/scripts/lake-build-guard.sh`, flagged by the dispatch's dirty-tree warning) | M | H | `.claude/` is a gitignored, disposable deploy artifact and redeploy is the dispatch's own named remedy, so this is acceptable rather than avoidable — but it is a real behavioural change to what the next session reads. Phase 5 re-reads `git status --short` immediately beforehand, never stages that path, and records in its own notes which foreign uncommitted edits the regeneration carried |
| Writing the no-ceiling verdict into a durable domain note on the strength of a measurement this plan did not make first-hand | M | M | Phase 4 re-establishes the measurement itself, or falls back to the synthetic positive control Phase 1 produces, and names the research report as provenance for anything it genuinely carries. It never states a carried figure as the note's own measurement |
| `cloud-offload.md` is a deliverable under the no-task-references and no-record-versioning rules; a diagnosis write-up naturally reaches for "the failing run" narration and task citation | L | M | Phase 4's tasks state the constraint explicitly and its criteria run gate 4 (green at the starting commit, so an absolute pass is owed) plus the record-versioning patterns check |

## Decisions

- **The per-input diagnostic compares the stored `*.trace` against the `*.trace.nobuild` Lake
  itself writes, not against the staged `outputs.jsonl`.** This is what the research round
  actually did by hand to isolate the mismatching input, it needs no additional Lean invocation
  beyond what `verify` already runs, and it works for all three cause tiers — including tier 3,
  where no dependency and therefore no staged mapping entry is involved at all. An
  `outputs.jsonl`-derived comparison would have been blind to exactly the tier research
  discovered.
- **The diagnostic's logic lives in `lib/solver-offload-toolchain-lib.sh` as a named function,
  not inline in the `verify` step.** A library function is unit-testable against synthetic trace
  files, which is what lets Phase 2 assert the diagnostic's output shape without driving a full
  transport run.
- **The new assertions go into the existing `tests/test-solver-offload-replay-gate.sh` rather
  than a new suite file.** A new suite file would need registration in
  `agent-system/extensions/solver/manifest.json`, whose coupling widens the covering suite set
  for its phase from 7 suites to 52 — a real cost for no gain, since the replay-gate suite is
  already the home of both the failure-shape reproductions and the existing case (iv) pin on the
  shipped `verify` step's invocation form.
- **No fix is made to the evidence-capture wiring.** It is present and correct; its absence from
  the failing run's record is explained by the wiring postdating that run by about six hours
  (commit `6dcd9ce74`). What is genuinely missing is test coverage, which Phase 3 adds.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3 | -- |
| 2 | 2 | 1 |
| 3 | 4 | 1, 2, 3 |
| 4 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Extend the synthetic control to the non-native closure shape [COMPLETED]

**Goal**: Reproduce, synthetically and without renting anything, the two refusal tiers the
existing two-module control cannot reach — a Lean-only dependency one hop away whose
import-artifact hash drifts, and a root module whose own recorded source hash goes stale.

**Tasks**:

- [x] Re-read `tests/test-solver-offload-replay-gate.sh` immediately before editing (shared
      working tree, concurrent sibling dispatch this cycle). *(completed)*
- [x] Extend `build_workspace` from two synthetic packages to four surfaces: the existing `dep`
      (`precompileModules = true`), a new Lean-only dependency package declaring **no**
      `precompileModules` and no `extern_lib`, a sibling module inside the `root` package that
      `Root/Basic.lean` imports, and the existing `Root` target. Mirror the real control's shape:
      the Lean-only dependency is `public import`-ed and the sibling is meta-imported.
      *(completed: `leandep` package + `Root/Sibling.lean`, meta-imported; all four of
      `dep`/`leandep`/`root`/`Root.Sibling` now require `module` headers on both ends of every
      `public import`/`meta import`, confirmed live against Lake 4.35.0)*
- [x] Add a non-vacuousness precondition, in the same shape as the existing `import dynlibs`
      check: assert the new root trace's `inputs` carry both a
      `<lean-only-dep> transitive imports` entry and a `<sibling>:importArts` entry. Without
      them the new cases assert nothing, and the suite must say so by name rather than pass.
      *(completed)*
- [x] Add case (v): perturb the Lean-only dependency's own top-level `.olean.hash` sidecar after
      the real `stage`/`unstage` round trip, then run the shipped gate form through
      `toolchain_lake_cached`. Assert out-of-date (non-zero exit, `out-of-date` in the output,
      the root module named). This is the load-bearing new assertion: unlike the native tier, the
      cache environment is expected **not** to rescue it, which is exactly why the three-site fix
      was necessary but not sufficient on the real control.
      *(deviation: altered — measured directly that a bare `.olean.hash` sidecar tamper IS
      rescued by `toolchain_lake_cached` on this toolchain, for the non-native surface exactly as
      for the native one: `LAKE_ARTIFACT_CACHE=true` recomputes `depHash` fresh from the real
      files and finds a matching cache entry regardless of sidecar content. Implemented instead
      via the plan's own explicit contingency: `leandep` is rebuilt on the LOCAL tree with
      genuinely different real content, so the fresh recompute itself no longer matches any
      cached entry. Confirmed non-rescuable: exit 3, `out-of-date`, under the cache environment)*
- [x] Add case (vi): restore the sidecar byte-for-byte, confirm the gate flips back to exit 0 on
      the same tree (the positive control that keeps case (v) non-vacuous), then rewrite the root
      module's own recorded source-hash input in its stored `.trace` to a different value and
      assert the identical refusal signature with no dependency involved. Restore from a backup
      afterwards.
      *(deviation: altered — case (v)'s own restore reverts leandep's content and rebuilds,
      confirmed back to exit 0. For case (vi): measured directly that editing only the `depHash`
      field inside `Root/Basic.trace` by hand is ALSO rescued the same way (recompute-from-real-
      files bypasses the on-disk trace edit entirely). Implemented instead by editing
      `Root/Basic.lean`'s own real file content, confirming refusal, then reverting the file
      byte-for-byte via a backup copy and confirming the gate flips back to exit 0 on the same
      tree)*
- [x] Add an assertion that the three tiers are not distinguishable from the gate's own message:
      capture cases (i), (v) and (vi) outputs and assert all three contain the same bare
      `out-of-date` line — the measured justification for Phase 2's diagnostic existing at all.
      *(completed)*
- [x] Extend the suite's header block to describe the four surfaces, the three tiers, and why
      case (v) expects refusal *under* the cache environment. *(completed, including the
      "MEASURED CORRECTION" subsection documenting the sidecar/trace-field rescue finding above)*
- [x] Keep every lake invocation inside the suite's existing per-side `LAKE_CACHE_DIR` scratch
      isolation; never touch the real toolchain cache. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set resolved exactly one suite and no sentinel, so
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
is the complete covering check for this edit.

**Scope Hypothesis**: this phase asserts the suite grows from its plan-time-measured baseline of
8 passing assertions (measured first-hand at `14175c911`, not carried) to roughly 13-15, and
asserts that perturbing a non-native dependency's `.olean.hash` reproduces exit 3 *under*
`toolchain_lake_cached`. Confirm both at implementation time by running the suite and reading its
own `Results:` line; if the cache environment *does* rescue the perturbed non-native sidecar, record
that measured outcome and carry the correction into Phase 4's write-up rather than forcing the
expected assertion.

**Measured at implementation time**: the suite grows to **15 passing assertions, 0 failed**
(within the predicted 13-15 range). The cache environment DOES rescue a bare `.olean.hash`
sidecar tamper for the non-native surface — the predicted contingency fired. Measured mechanism:
`toolchain_lake_cached` drives a content-addressed cache lookup keyed by a freshly recomputed
`depHash`; recomputing from the real, untampered files reproduces the original (correct) depHash
regardless of sidecar content, and that depHash already has a matching cache entry (root's own
earlier `-o outputs.jsonl` staging was measured to cover `dep`'s and `leandep`'s own artifacts
too, not only root's own). The same rescue was independently measured for a bare `.trace`
`depHash`-field edit (the literal mechanism case (vi) originally specified). Both cases were
therefore implemented via genuine content divergence instead (leandep rebuilt with different
real content for case v; `Root/Basic.lean`'s own real file content edited-then-reverted for case
vi) — carried into Phase 4's write-up per this note's own instruction. See the suite's own
"MEASURED CORRECTION" header subsection for the full account.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - extend the
  synthetic workspace to four surfaces; add cases (v), (vi) and the same-message assertion; update
  the header block

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` exits 0
  with a `Results: N passed, 0 failed` line, N strictly greater than the measured baseline of 8.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh`
  passes (the direct source-store run is the real evidence here, since this is a source-store edit
  that Phase 5 has not yet redeployed).
- Reverting either new case's perturbation step by hand turns that case red, demonstrating it is
  not vacuous.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**; this phase does
  not assert a clean pass on it.

---

### Phase 2: Print the per-input comparison on gate refusal [COMPLETED]

**Goal**: Convert the gate's bare "target is out-of-date" refusal into a verdict that names the
specific trace input whose hash differs, with both values — the comparison the gate has never
printed and whose absence cost a multi-hour forensic reconstruction.

**Tasks**:

- [x] Re-read all three target files immediately before editing. *(completed)*
- [x] Add `toolchain_trace_input_diff <repo_dir> <module_name>` to
      `lib/solver-offload-toolchain-lib.sh`: resolve the module's dotted name to its build-directory
      path, read the stored `*.trace` and the `*.trace.nobuild` Lake's own `--no-build` run just
      wrote, and print each input key whose hash differs with both values plus the enclosing
      `depHash` pair. Print a named, explicit line when either file is absent or unparseable —
      never exit silently, and never fail the caller (the gate's verdict stands either way).
      *(completed: flattens the trace's nested `inputs` tree to a flat `{leaf-key: hash}` map via
      a jq helper, keyed by the deepest string key whose value is scalar, then diffs depHash and
      every leaf key between stored and fresh)*
- [x] Classify each differing input against the three-tier order in its output: an
      `import dynlibs` entry (tier 1, native), a `transitive imports`/`importArts` entry (tier 2,
      non-native dependency), or the module's own source-file entry (tier 3, stale root trace).
      *(completed)*
- [x] Call the new function from `solver-offload-run.sh`'s `verify` step at the refusal site,
      after the existing `grep` of the gate output and before `runstate_preserve_evidence`, so its
      output is on the captured stream the evidence capture preserves. Derive the module name from
      the gate output's own `out-of-date` line rather than assuming the target name.
      *(completed: derives the failing module name(s) from the gate's own "Some required targets
      logged failures:" bullet list via `awk`, looping `toolchain_trace_input_diff` once per
      named module)*
- [x] Extend the `verify` step's dry-run branch to announce the diagnostic the same way it
      announces the gate, so the dry-run suite keeps covering this step's control flow.
      *(completed)*
- [x] Add assertions to `tests/test-solver-offload-replay-gate.sh` driving
      `toolchain_trace_input_diff` against synthetic trace-file pairs — one differing in a native
      `import dynlibs` entry, one in a non-native `importArts` entry, one in the module's own
      source entry, one identical pair, and one with the recomputed file absent — asserting each
      output names the right input, both hashes, and the right tier. *(completed)*
- [x] Add an assertion, in the shape of the suite's existing case (iv), that the shipped `verify`
      step actually calls the diagnostic at its refusal site. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returned seven real suites and no sentinel —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-orchestrate-build-dispatch.sh`
is the complete covering check, and the new function adds no symbol any module outside this
extension's own scripts calls.

**Scope Hypothesis**: this phase assumes `lake build --no-build -o ... --package ...` leaves a
`*.trace.nobuild` beside the stored `*.trace` for the refused module. Confirmed first-hand at
plan time against the real control's build directory (two such files present), not carried from
the research report. Confirm again at implementation time by listing that directory after the
synthetic gate run in Phase 1's workspace; if the synthetic case does not produce one, the
helper's absent-file branch is what the suite asserts instead, and the real-run path is recorded
as untested rather than claimed.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` - add
  `toolchain_trace_input_diff` with its three-tier classification
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - call the diagnostic at the
  `verify` step's refusal site; announce it in the dry-run branch
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` - unit
  assertions over synthetic trace pairs; a call-site pin in the shape of case (iv)

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` and
  `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` both exit 0.
- The seven-suite source-store `run-all.sh --only` run named in the Tier Justification passes.
  **Concurrency caveat**: `test-orchestrate-build-dispatch.sh` is inside sibling task 811's
  declared `file_scope` this cycle — on a failure there, check `git log` and `git status --short`
  first and STOP and report if the work is foreign, rather than treating it as this task's
  regression.
- Driving the diagnostic by hand against Phase 1's case (v) and case (vi) trees prints a differing
  input with both hashes, and names a different tier for each.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

---

### Phase 3: Cover the evidence-capture path with a test [COMPLETED]

**Goal**: Give `runstate_preserve_evidence` test coverage, so the mechanism that makes the next
real refusal diagnosable at all cannot regress silently. It carries none today.

**Tasks**:

- [x] Re-read `tests/test-solver-offload-runstate.sh` immediately before editing. *(completed)*
- [x] Add a case asserting a happy-path capture: given a run directory and three existing paths,
      the function copies all three under `evidence/<label>/`, appends exactly one `evidence[]`
      entry carrying `label`, `path`, `items` and `at`, and leaves the rest of `run.json`
      unchanged. *(completed)*
- [x] Add a case asserting append-only behaviour across two calls with different labels: two
      entries, in call order, neither overwriting the other. *(completed)*
- [x] Add a case asserting the best-effort contract: a mix of existing and absent paths copies
      only what exists and records the real count; an all-absent call writes no `evidence[]` entry
      at all and still returns 0. *(completed)*
- [x] Add a case asserting non-fatality: a call against an unknown run id returns 0 and writes
      nothing. *(completed)*
- [x] Add a case asserting a directory argument is captured recursively, since the real call site
      passes the returned staging tree as one of its three arguments. *(completed)*
- [x] Use the suite's existing scratch-root isolation so no real run record under
      `~/.local/state/solver-offload/` is read or written. *(completed: reuses the file's own
      `XDG_STATE_HOME="${WORKDIR}/state-atomic"` override set at the top of the suite)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set resolved six real suites and no sentinel, so
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh`
is the complete covering check for this edit.

**Scope Hypothesis**: this phase asserts the suite grows from its plan-time-measured baseline of
16 passing assertions (measured first-hand at `14175c911`, not carried) to roughly 22-24, and
asserts that `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` needs
**no** change — the function is already present and correct, and what is missing is only coverage.
That library file is declared below as a contingency path precisely because the hypothesis names
it: confirm by reading the function before writing the cases, and if any case genuinely cannot
pass without a library change, make it there (declared, therefore commit-safe) and record the
deviation rather than widening scope silently.

**Measured at implementation time**: the suite grows to **25 passing assertions, 0 failed**
(slightly above the predicted 22-24 range — nine new cases rather than six to eight, since the
happy-path case decomposes into three separate assertions). `solver-offload-runstate-lib.sh`
needed **no** change, confirming the hypothesis: `runstate_preserve_evidence` was already present
and correct. Confirmed non-vacuous directly: stubbing the function to a bare `return 0` (via a
temporary library edit, reverted immediately after, confirmed via `git diff` to leave no trace)
turned 6 of the 9 new cases red.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - five new cases
  over `runstate_preserve_evidence`
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - contingency only;
  expected unchanged, declared so a needed correction is not dropped from the commit pathspec

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` exits 0 with
  `Results: N passed, 0 failed`, N strictly greater than the measured baseline of 16.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-runstate.sh`
  passes.
- Temporarily stubbing `runstate_preserve_evidence` to a bare `return 0` turns the new cases red,
  demonstrating they are not vacuous.
- Gate 3's deployed-vs-source drift component is **deferred by name to Phase 5**.

---

### Phase 4: Record the diagnosis, the no-ceiling verdict and the accepted fingerprint gap [IN PROGRESS]

**Goal**: Put the three-tier taxonomy, the named mismatching input with both hashes, the
no-ceiling answer, and the fingerprint's non-native coverage gap into the one domain note a
future refusal on this transport will open — so the next reader starts from a reproducible recipe
rather than re-deriving it.

**Tasks**:

- [ ] Re-read all three target files immediately before editing.
- [ ] Add a subsection to `cloud-offload.md`'s `## Cross-Machine Freshness` section stating the
      three-tier diagnostic order — native dynlib content hash, then non-native dependency
      import-artifact hash, then the target module's own recorded source hash — and stating
      plainly that Lake's one-line "target is out-of-date" message does not distinguish them,
      with Phase 1's same-message assertion as the ground for that claim.
- [ ] Record the verified hash basis: `Hash.ofText str = Hash.mix Hash.nil (mk (hash str.crlfToLf))`
      with `Hash.nil = mk 1723`, reproduced independently against Lake v4.35.0's own source, plus
      the two measured negatives that a reader would otherwise re-test — absolute build path is
      not a freshness input for the full real import closure, and mtime is irrelevant.
- [ ] Record the worked tier-3 example with both hashes: the control module's own source input
      reads `0fb8d22ffde46adb` in its stored trace against `47b7b2c1c8174ed5` on a fresh
      recompute of byte-identical content, enclosing `depHash` `1d8fc34e1a2c893e` against
      `a1ddd00c04e0d393`. State that this names the mismatching input for a *reproduced* refusal,
      and that the original run's own culprit is unrecoverable because the remote's trace was
      never preserved — a limit, stated as one, not an open question.
- [ ] Record the no-ceiling verdict: the staging/`ltar` mechanism is faithful (staged and local
      `.ltar` hashes and byte sizes match for both staged modules), and the real control's full
      import closure does replay. Establish the replay measurement first-hand where feasible — a
      bind-mounted copy of the consuming repository at a foreign absolute path, replayed under
      `LAKE_ARTIFACT_CACHE=true`/`LAKE_RESTORE_ARTIFACTS=true`. If that is not feasible (the
      tree's own trace is currently stale for the unrelated tier-3 reason, which would make the
      replay refuse for a cause the measurement is not about), fall back to Phase 1's synthetic
      positive control as the note's own measurement and cite the research report by path as
      provenance for the bind-mount observation — never state a carried figure as the note's own
      measurement.
- [ ] Record the fingerprint's coverage gap as an explicitly accepted gap in `## The Fingerprint`,
      in the same register as that section's existing accepted gap: the native-building-set
      derivation is correct for its stated purpose, and a Lean-only dependency is equally capable
      of invalidating a replay, so nothing currently predicts a non-native drift before a remote
      run is spent. Name the `verify`-boundary diagnostic as what covers the detection half, and
      the prevention half as unaddressed.
- [ ] Point `### The replay gate` at the extended negative control's new cases and at the
      per-input diagnostic by function name.
- [ ] **Review both of this note's registration descriptions against the new content and reach a
      stated conclusion about each**, rather than assuming either is stable: the
      `index-entries.json` `summary` field and the `README.md` table row both *enumerate* this
      file's subjects, so a new subsection makes each enumeration incomplete rather than merely
      less detailed. Extend both to name the three-tier diagnostic order and the per-input
      comparison, and record the conclusion in the README row's own review-conclusion column.
- [ ] Reconcile the coupled `line_count` for this file by running
      `bash .claude/scripts/generate-context-line-counts.sh --write` — fixable in this phase, not
      deferred, since it writes to the source store and needs only the already-deployed `scripts/`
      tree.
- [ ] Write every one of the above with no task-number citation and no record-versioning
      language: `cloud-offload.md`, `README.md` and `index-entries.json` are deliverables outside
      `specs/**`, so cite durable anchors (filenames, section headings, verified facts) and state
      the current design only.

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returned a mixed output — real suites alongside the sentinel for the pure-guidance markdown
file — so no sentinel claim is made and the covering check is named as the one command "narrow"
means: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/README.md`.

**Scope Hypothesis**: this phase asserts `cloud-offload.md` grows from its plan-time-measured 358
lines (measured first-hand; the declared `line_count` of 332 is already stale by 26 at the
starting commit) by roughly 60-80 lines, and asserts that both registration descriptions need
extending rather than one. Confirm the line delta with `wc -l` after the edit and the
registration conclusion by reading both descriptions against the written content; the note's
subject enumeration in each is the thing to check, and "no registration change required" is only
recordable after that reading, never before it.

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the three-tier
  diagnostic subsection, the verified hash basis, the worked tier-3 example with both hashes, the
  no-ceiling verdict with its measurement, the fingerprint's accepted non-native gap, and the
  replay-gate pointers
- `agent-system/extensions/solver/index-entries.json` - this note's `summary` (an enumeration the
  new subsection makes incomplete) and its coupled `line_count`, regenerated
- `agent-system/extensions/solver/README.md` - this note's table row: the enumerating description
  and its review-conclusion column

**Verification**:

- `bash .claude/scripts/check-task-references.sh` exits 0 with `PASS: 0 unexempted
  task-reference occurrences` — an absolute criterion, correct because gate 4 is green at the
  starting commit.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-lint-extension-readme-table.sh,test-context-reachability.sh,test-check-record-versioning.sh,test-check-task-references.sh`
  passes — the direct source-store run, since these edits are not yet redeployed.
- `bash .claude/scripts/check-extension-docs.sh` no longer reports the Rule R `line_count`
  mismatch for `project/solver/domain/cloud-offload.md`, and its FAIL count is **baseline-relative**:
  no new FAIL item relative to the 7 measured at `14175c911`, with the Rule R item cleared and the
  deployed-vs-source drift items (which this task's own source edits will have increased)
  **deferred by name to Phase 5**. Read per-item, never by the script's exit code alone.
- A read-through of the written subsections confirms every number in them is either measured in
  this phase or named with the record it came from.

---

### Phase 5: Redeploy the converged tree and close [NOT STARTED]

**Goal**: Put this task's source-store edits into force in the deployed tree a real run actually
reads, clear the deployed-vs-source drift this plan's earlier phases deferred, and close out the
task's verification.

**Tasks**:

- [ ] Re-read `git status --short` and `git log --oneline -5` immediately beforehand. Record which
      uncommitted source-store edits outside this task's `file_scope` are present — at the start
      of this invocation that was `agent-system/extensions/core/scripts/lake-build-guard.sh` — and
      which of them the regeneration will therefore carry into `.claude/`. If a foreign *commit*
      or a build nobody in this task started is observed, STOP and report rather than proceeding.
- [ ] Run the redeploy under a bounded wait, never the Bash tool's default timeout:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the tool timeout raised to
      600000ms per `context/patterns/external-process-wait.md` rule 1.
- [ ] Re-run `bash .claude/scripts/check-extension-docs.sh` and compare per-item against this
      plan's recorded 7-FAIL baseline at `14175c911`.
- [ ] Re-run the extended suites from the **deployed** tree now that it is current, confirming the
      edits are in force where a real run reads them.
- [ ] Record, in the phase's own verification notes, that the complete gate set is deferred to the
      orchestration close rather than independently run here.

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`; the
  reserved sentinel declares that implicit scope claim over the entire deployed tree, which no
  real path can express

**Verification**:

- `timeout 540 bash .claude/scripts/deploy-headless.sh` completes without error.
- `bash .claude/scripts/check-extension-docs.sh`: the six deployed-vs-source script-drift FAILs
  deferred from Phases 1-4 are cleared for every `solver` script, and the Rule R `line_count`
  item is cleared. Read per-item against the recorded baseline of 7 FAILs at `14175c911`; a
  residual drift FAIL for `scripts/lake-build-guard.sh` is reported with the foreign uncommitted
  edit that explains it rather than silently absorbed.
- `bash .claude/scripts/tests/run-all.sh --only test-solver-offload-replay-gate.sh,test-solver-offload-runstate.sh,test-solver-offload-run-dryrun.sh`
  passes from the deployed tree.
- **In-dispatch obligation**: `bash .claude/scripts/verify-touched.sh` over this task's own
  touched paths, which is a true read now that the redeploy has landed. The **complete gate set
  is deferred to the orchestration close** (the once-per-invocation batch gate stage), not
  independently invoked here.

## Testing & Validation

- [ ] `test-solver-offload-replay-gate.sh` exits 0 with more passing assertions than the measured
      baseline of 8, and its new non-native and stale-root-trace cases each turn red when their
      perturbation step is reverted by hand.
- [ ] `test-solver-offload-runstate.sh` exits 0 with more passing assertions than the measured
      baseline of 16, and its new cases turn red when `runstate_preserve_evidence` is stubbed out.
- [ ] `test-solver-offload-run-dryrun.sh` exits 0 — the `verify` step's dry-run branch still
      covers the step's control flow after the diagnostic is added to it.
- [ ] Driving `toolchain_trace_input_diff` against the synthetic trees names a differing input with
      both hashes and the correct tier, for each of the three tiers.
- [ ] `check-task-references.sh` exits 0 absolutely (green at the starting commit).
- [ ] `check-extension-docs.sh` read per-item against the recorded 7-FAIL baseline at
      `14175c911`: Rule R cleared, every `solver` drift item cleared after Phase 5, no new item.
- [ ] Complete gate set discharged once at the orchestration close, not per phase.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-replay-gate.sh` — extended to
  four synthetic surfaces, three refusal tiers, and unit coverage of the per-input diagnostic
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` —
  `toolchain_trace_input_diff` with three-tier classification
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` — the diagnostic wired into the
  `verify` step's refusal site and announced in its dry-run branch
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` — coverage of the
  evidence-capture path
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` — the three-tier
  diagnostic order, the verified hash basis, the worked tier-3 example with both hashes, the
  no-ceiling verdict, and the fingerprint's accepted non-native gap
- `agent-system/extensions/solver/index-entries.json`, `agent-system/extensions/solver/README.md`
  — both registration descriptions reviewed against the new content and extended
- A regenerated deployed `.claude/` tree carrying all of the above

## Rollback/Contingency

Every edit in Phases 1-4 is a source-store file edit, committed per green sub-step, so the
ordinary reversion path is a targeted revert of the specific commit — no working-tree discard is
required or appropriate, and the shared tree carries a concurrent sibling dispatch and a foreign
uncommitted edit this task must not touch.

Should a genuine rollback of uncommitted work become necessary, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape, including its out-of-scope override flag — never a bare `git-snapshot.sh` in its default
reverting form as a precautionary checkpoint. For an ordinary defensive checkpoint before a risky
step, `bash .claude/scripts/git-snapshot.sh 807 --no-revert` is the correct call: durable, and it
does not revert the working tree.

Phase 5's redeploy is not separately revertible and does not need to be: `.claude/` is a
gitignored, disposable deploy artifact, and re-running `deploy-headless.sh` from a reverted source
store restores it.

If Phase 1 establishes that the non-native perturbation does **not** reproduce the refusal under
`toolchain_lake_cached`, Phases 2-4 still stand on their own terms — the diagnostic and the
evidence coverage are independently valuable, and Phase 4 records the measured outcome and the
revised taxonomy instead of the expected one. That is a correction to the write-up, not a failed
task.
