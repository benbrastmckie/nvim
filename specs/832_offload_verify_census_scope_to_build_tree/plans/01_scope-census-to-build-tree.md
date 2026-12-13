# Implementation Plan: Task #832

- **Task**: 832 - Scope the offload verify step's process census to the corroborating build's own process tree, and preserve the verify step's outputs on success as well as on failure
- **Status**: [IMPLEMENTING]
- **Effort**: 4.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/832_offload_verify_census_scope_to_build_tree/reports/01_scope-census-to-build-tree.md
- **Artifacts**: plans/01_scope-census-to-build-tree.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The offload verify step's process census matches solver processes by name across the whole
machine, so any unrelated Lean language server fails a run whose replay gate already passed, and
the `verify` mark is never written. This plan lifts the census into a new sourced library that
counts a process only when it is a descendant of the corroborating build's own pid (a
`/proc/<pid>/stat` ppid-chain walk), covers it with two mutation-checked tests that spawn real
same-named processes, then wires the library into `solver-offload-run.sh` and adds the three
missing `runstate_preserve_evidence` calls so a passing verify step leaves its gate output, pin
log, build log and census result in the durable run record. The documentation correction and the
redeploy land last.

### Research Integration

- The defect is at `agent-system/extensions/solver/scripts/solver-offload-run.sh`'s census
  sampling loop, which calls bare `pgrep -x "$_proc"` while `_build_pid` is already in scope one
  line above. The task description's cited line 956 has drifted; the live site is around line
  1028. Immaterial — the fix is identified by code shape.
- Neither failure branch (`build_rc != 0`, non-empty `CENSUS_HITS`) nor the pass branch calls
  `runstate_preserve_evidence`; the gate-refusal branch (`verify-gate-failure`) and the pin-gate
  branch (`verify-pin-gate-failure`) already do, so this is extending an established pattern.
- `runstate_preserve_evidence` is best-effort by contract: an empty or missing path argument is
  skipped, never an error, so `$LOCAL_PINS_LOG` (set only when `check-pins.sh` exists) needs no
  guard at the call site.
- `exec -a NAME` does NOT rewrite `/proc/<pid>/comm` (it rewrites `argv[0]` only), and this
  machine's `coreutils-full` multicall binary refuses an unrecognized `argv[0]` outright.
  Executing a tiny script file literally **named** `lean` does produce `comm == lean` and is
  matched by `pgrep -x lean` — this is the technique the tests must use.
- `.claude-extensions.json`'s `extensions.solver.source_dir` resolves to
  `agent-system/extensions/solver`; every script/lib/test/doc edit belongs under that source
  store, with a redeploy as the final phase.
- No existing suite reaches the real (non-dry-run) census branch, so the new library plus its
  new suite is additive.

### Premise Re-Validation (dispatch obligation, re-checked at `adb67f06c`)

Every checkable claim the dispatch's `## Description` carries was re-confirmed against live
code and live state during this planning round, not inherited from the research report's prose:

| Claim | Verdict at `adb67f06c` |
|-------|------------------------|
| Census uses bare `pgrep -x lean` / `pgrep -x cvc5` with `_build_pid` already in scope | CONFIRMED — read directly in the `verify` step's non-dry-run branch |
| Cited line 956 | DRIFTED — the live site is ~line 1028; immaterial, the fix is shape-identified |
| `runstate_mark "$RUN_ID" "verify"` sits after the census check and its `break` | CONFIRMED |
| Pass branch and both of those failure branches preserve nothing | CONFIRMED — only `[PASS]`/`[FAIL]` echoes plus `RUN_FAILED=1; break` |
| Gate-refusal and pin-refusal branches already preserve | CONFIRMED |
| `cloud-offload.md` states the passing gate's output and census are not preserved | CONFIRMED at line 806 |
| `cloud-offload.md` describes the census as `pgrep -x` with no build-tree scoping | CONFIRMED at line 897 |
| `agent-system/extensions/solver` is the source store; `.claude/` copies are mirrors | CONFIRMED via `.claude-extensions.json` |
| `test-solver-offload-run-dryrun.sh` does not assert on the dry-run census echo string | CONFIRMED — no match for that text in the suite |
| The three named suites pass at the starting commit | CONFIRMED — see Measured Baseline below |

### Measured Baseline (starting commit `adb67f06c`)

Measured in this planning round, so no phase's criterion rests on an inherited figure:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-solver-offload-run-dryrun.sh,test-solver-offload-replay-gate.sh,test-solver-offload-runstate.sh`
  -> `3 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 3 total`.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh`
  -> `4 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 4 total`.

All seven suites any phase of this plan names are GREEN at the starting commit, so every
criterion below is phrased absolutely (a clean pass), not baseline-relative.

### Decision: ppid-chain walk, not a cgroup v2 scope

The task text requires the implementation to state which mechanism was taken and why. **Taken:
the `/proc/<pid>/stat` ppid-chain walk.** Reasons, recorded here so the implementer does not
re-litigate them: it is the task's own literal FIX text; it changes nothing about how the
corroborating build is launched, whereas a cgroup v2 scope needs a
`systemd-run --user --scope`-style wrapper around a `toolchain_lake_cached` invocation that
already runs backgrounded inside an exclusive `flock` subshell, adding a second failure mode to
the one arm whose verdict this task exists to make trustworthy; and the walk's blind spot is
narrow for this specific workload (a descendant that re-parents to init escapes it, and neither
`lean` nor `cvc5` daemonizes away from a `lake build`). The library's own header comment MUST
state that blind spot and name cgroup v2's single `cgroup.procs` read per sample as the cheaper
mechanism that closes it (this machine was confirmed to run cgroup v2, `cgroup2fs` with a `pids`
controller), together with this decision and its reason — that is a deliverable of Phase 1, not
an optional note.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided to this dispatch, and no `roadmap_flag` was set; this plan
neither reads nor writes ROADMAP.md.

## Goals & Non-Goals

**Goals**:

- Count a `lean`/`cvc5` process as a census hit only when it is a descendant of the
  corroborating build's pid, via a `/proc/<pid>/stat` ppid-chain walk in a new sourced library
  function taking the root pid as an argument.
- Make a hit attributable from the run record alone: record the matched pid, its parent, and its
  command line beside the process name.
- Cover the scoping with two tests — a foreign same-named process must NOT hit; a genuine
  grandchild-depth descendant MUST hit — and mutation-check both, leaving no mutant in the tree.
- Preserve the gate output, gate mappings, pin log, corroborating build log and census result
  through `runstate_preserve_evidence` on the pass branch and on both previously-unpreserved
  failure branches, under labels that distinguish a pass from each failure.
- Correct `cloud-offload.md` where it states the passing gate's output and census are not
  preserved and where it describes the census as unscoped, then redeploy.

**Non-Goals** (from the task's own NON-GOALS; none of these is in scope for any phase):

- No rental and no solve. Nothing in this plan provisions a machine or runs a remote build.
- No change to the replay gate, the pin gate, or the `verify` mark's meaning as a conjunction of
  every check in the arm.
- No switch to `pgrep -f`, whose command-line match hits the sampler and the `lake build`
  invocation themselves.
- No signalling or stopping of any process the census finds.
- No cgroup v2 scope wrapper around the build invocation (see Decision above — named and
  rejected, not silently dropped).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The ppid walk's blind spot (a descendant re-parented to init escapes it) trades the old false positive for a false negative | M | L | Named explicitly in the library header with cgroup v2 as the closing mechanism, per the task's own requirement; neither `lean` nor `cvc5` daemonizes away from `lake build` |
| A test's "foreign" fixture is accidentally a descendant of the test harness's own process tree, making case (a) pass vacuously | H | M | The foreign fixture is rooted away from the test's declared root pid (`setsid`/double-fork), and the mutation check — restoring bare `pgrep -x` must turn (a) RED — is exactly what detects a vacuous pass |
| Spawned `lean`/`cvc5`-named fixtures leak as orphans on this machine, which already runs a real `lean` tree | M | M | Every spawned pid is captured and explicitly killed/`wait`ed in a trap, following the `kill -0` idiom in `context/patterns/bounded-build-waiter.md` |
| `/proc` TOCTOU: a candidate or an ancestor exits mid-walk | L | H | Contract: a vanished `/proc` entry at any point of the walk is not-a-descendant — never an error, never a hit |
| Parsing ppid by field index breaks when `comm` contains spaces or parentheses | H | L | Read the ppid as the field after the **last** `)` in the stat line, never by fixed field offset; asserted in the library's own doc comment |
| An edit lands under `.claude/**` and is wiped by the redeploy | H | L | Every edit targets `agent-system/extensions/solver/...`; the redeploy in Phase 5 regenerates the mirrors |
| Concurrent sibling dispatches on this shared tree run overlapping suite batteries, inflating wall time and surfacing foreign red | M | M | Narrowed `--only` runs throughout; before treating a red suite as a regression, check whether its corpus references any path this plan declares |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 2, 4 |

Phases within the same wave can execute in parallel.

### Phase 1: Census Library and Its Two Tests [COMPLETED]

**Goal**: A new sourced library whose one entry point takes the corroborating build's pid and
reports only descendant solver processes, plus a new suite proving the foreign-process and
grandchild-descendant cases.

**Tasks**:

- [x] Create `agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh`, matching
      the six sibling libs' conventions: a `Sourced only, never executed directly.` header, a
      per-function doc comment, `local` throughout, no `set -e`/`set -u`/`set -o pipefail`, and
      no `exit`. *(completed)*
- [x] In that header, record the Decision from the Overview verbatim in substance: the ppid-chain
      walk was taken; its one known blind spot is a descendant that re-parents to init; cgroup v2
      (`cgroup.procs` read once per sample from the build's own scope, this machine runs cgroup
      v2) is the cheaper single read that closes it; and why the walk was chosen anyway. *(completed)*
- [x] Implement an internal ancestry helper (`_census_is_descendant_of <pid> <root_pid>`) that
      walks `/proc/<pid>/stat`, reading the ppid as the field after the **LAST** `)` in the line
      (never a fixed field offset — `comm` may itself contain spaces and parentheses), returning
      success on reaching `root_pid`, failure on reaching pid `1` or `0`, and failure — never an
      error — when `/proc/<pid>` vanishes at any step. Bound the walk with a hop limit so a
      pathological chain cannot spin. *(completed: hop_limit=1024)*
- [x] Implement the public entry point `census_descendant_hits <root_pid> <name> [<name>...]`:
      for each name, `pgrep -x "$name"` (unchanged matching mode — `pgrep -f` is a NON-GOAL),
      then for each candidate pid run the ancestry helper against `<root_pid>`, and for each hit
      emit one record carrying the name, the matched pid, its parent pid, and its command line
      read from `/proc/<pid>/cmdline` (NUL-separated; translate to spaces). No output means no
      hit; the function always returns 0 (the caller reads the output, not the status). *(completed: emits "<name> pid=<pid> ppid=<parent> cmdline=<cmdline>")*
- [x] Create `agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh`,
      auto-discovered by the `agent-system/extensions/*/scripts/tests/test-*.sh` glob (no
      registration needed), sourcing ONLY the new library — never `solver-offload-run.sh`. *(completed)*
- [x] Test fixture technique, per the research round's live measurement: write a tiny executable
      script file literally NAMED `lean` (`#!/bin/sh` + a bounded `sleep`) into the test's own
      scratch directory and execute it directly, so its `comm` reads exactly `lean`. Do NOT use
      `exec -a`, which rewrites `argv[0]` only and leaves `comm` unchanged. *(completed)*
- [x] Test (a): a `lean`-named process that is NOT a descendant of the test's declared root pid
      (rooted away via `setsid`/double-fork) must register NO hit. *(completed: double-fork detach, not setsid — setsid changes session id, not ppid, so it would not actually break the ppid chain)*
- [x] Test (b): a `lean`-named process that IS a genuine descendant of the root pid at
      **grandchild** depth — not merely a direct child — must register a hit, and the emitted
      record must carry its pid, its parent, and its command line. *(completed)*
- [x] Capture every spawned pid and kill/`wait` it in an `EXIT` trap, so no `lean`-named orphan
      survives the suite on a machine that already runs a real `lean` tree. *(completed; verified no orphan "lean"-named processes survive a run)*
- [x] Run the new suite directly from the source store and observe both cases green. *(completed: "2 passed, 0 failed")*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returns `__FULL_SWEEP__` as its entire output (measured at `adb67f06c`: neither path exists
yet and no corpus file references them), so NO suite covers this edit and none is claimed — the
covering check is the new executable this phase itself authors, run directly from the source
store (the exact command is named under Verification below).

**Scope Hypothesis**: this phase asserts exactly two new files and no edit to any existing file —
no `source` line is added to `solver-offload-run.sh` here (that is Phase 3's). Confirm at
implementation time with `git status --short` before committing: anything beyond these two new
paths means the phase overran its own scope.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh` - NEW: the ancestry
  helper, the `census_descendant_hits` entry point, and the header recording the blind spot, the
  cgroup v2 alternative, and which was taken and why
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh` - NEW: the
  foreign-process and grandchild-descendant cases with their spawn/cleanup fixtures

**Verification**:

- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh` exits 0 with
  both cases reported passing.
- `bash -n` is clean on both new files.
- NOTE on the honest check: the selector's sentinel output means no existing suite maps to either
  path, and `plan-format.md`'s three sentinel sub-cases (a)/(b)/(c) all address markdown or
  `specs/**` files, none of which this phase touches — a brand-new source-store shell file with
  its own brand-new suite is outside their coverage. The suite above IS the covering check; it is
  run directly from the source store rather than through `verify-touched.sh`, which resolves
  against the DEPLOYED `.claude/` mirror that will not carry these files until Phase 5's
  redeploy.
- The deployed-vs-source drift gate is NOT claimed clean here: it is deferred by name to Phase
  5's redeploy, which declares `__WHOLE_TREE__`.

---

### Phase 2: Mutation-Check Both Tests [COMPLETED]

**Goal**: Prove each test actually constrains the behavior it names, and leave neither mutant in
the tree.

**Tasks**:

- [x] Mutant A: in `solver-offload-census-lib.sh`, temporarily replace the descendant filter with
      the pre-fix bare `pgrep -x` behavior (every name match counts as a hit). Run the new suite
      and observe test (a) turn RED. Revert the mutant. *(completed: test (a) FAILED, reporting 3
      foreign "lean" hits including this machine's own real lean --worker/--server processes;
      test (b) stayed green)*
- [x] Mutant B: temporarily truncate the ancestry walk to inspect only the candidate's DIRECT
      parent (one hop, no chain). Run the new suite and observe test (b) turn RED. Revert the
      mutant. *(completed: implemented as hop_limit=1; test (b) FAILED, test (a) stayed green)*
- [x] Confirm the tree holds neither mutant: `git diff` against the Phase 1 commit shows only the
      documentation comment added below, and the full suite is green again. *(completed)*
- [x] Record the mutation check in the test file itself as a `# MUTATION-CHECKED` header comment
      naming both mutants and the test each turned red, so a future reader knows the two cases
      were falsified rather than merely written. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returns `__FULL_SWEEP__` as its entire output (measured at `adb67f06c`), so NO suite covers
these paths and none is claimed — the covering check is the executable authored in Phase 1, run
directly from the source store four times (clean, mutant A, mutant B, clean again), named under
Verification below.

**Scope Hypothesis**: this phase asserts exactly two mutants are sufficient to falsify the two
tests, and that both are reverted so the phase's only net change is the `# MUTATION-CHECKED`
comment. Confirm by reading `git diff` for the phase before committing: any surviving mutant
line in the library is a hard stop, not a note.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh` - the
  `# MUTATION-CHECKED` header comment (the phase's only net change)
- `agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh` - transient mutant
  edits only, reverted within the phase; declared because the phase touches the file, with no net
  change expected at commit time

**Verification**:

- Mutant A applied -> test (a) RED; mutant B applied -> test (b) RED; both reverted -> suite
  green.
- `git diff` for this phase shows only the added `# MUTATION-CHECKED` comment.
- The deployed-vs-source drift gate is deferred by name to Phase 5's redeploy.

---

### Phase 3: Wire the Scoped Census into `solver-offload-run.sh` [COMPLETED]

**Goal**: The verify step's sampling loop counts only descendants of `$_build_pid`, and each hit
is attributable from the census file alone.

**Tasks**:

- [x] Add `source "${SCRIPT_DIR}/lib/solver-offload-census-lib.sh"` to the flat source list at
      the top of `agent-system/extensions/solver/scripts/solver-offload-run.sh`, matching the
      `# shellcheck source=/dev/null` comment style of its six siblings. *(completed)*
- [x] In the verify step's corroborating-build sampling loop, replace the
      `for _proc in lean cvc5; do if pgrep -x "$_proc" ...` body with one
      `census_descendant_hits "$_build_pid" lean cvc5` call per sample, appending whatever it
      emits to `$CENSUS_FILE`. `pgrep -x` stays the matching mode inside the library; `pgrep -f`
      is a NON-GOAL. *(completed)*
- [x] Keep the loop's existing `kill -0 "$_build_pid"` writer-liveness gate and its `wait`
      exactly as they are — the bounded-build-waiter idiom is not what this task changes. *(completed: unchanged)*
- [x] Update the comment block above the sampling loop so it describes the scoped census (why
      `_build_pid` is the root, and the blind spot named in the library) rather than the
      machine-wide one. *(completed)*
- [x] Adjust the `CENSUS_HITS` summary so the `[FAIL]` message still reads as a short name list
      while the per-hit pid/parent/cmdline detail survives in `$CENSUS_FILE` for the run record
      — a hit must be attributable from the record alone, and the message must stay readable.
      *(completed: CENSUS_HITS derived via `awk '{print $1}' | sort -u`, [FAIL] message also
      names $CENSUS_FILE for per-hit detail)*
- [x] Update the dry-run branch's echo (`would then sample for 'lean' and 'cvc5' processes for
      the whole of the real build`) to say the sampling is scoped to the build's own process
      tree, so the dry-run narration does not contradict the corrected documentation.
      `test-solver-offload-run-dryrun.sh` does not assert on that string (measured at
      `adb67f06c`), so this is a safe text change rather than a suite-coupled one. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returns `test-orchestrate-build-dispatch.sh`, `test-solver-offload-candidate-check.sh`,
`test-solver-offload-dispose.sh`, `test-solver-offload-provider-seam.sh`,
`test-solver-offload-replay-gate.sh` and `test-solver-offload-run-dryrun.sh` (measured at
`adb67f06c`), which are exactly the consumer suites covering this file's edited surface, so
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <those six>` is the cheapest
covering check.

**Scope Hypothesis**: this phase asserts the verify step holds exactly ONE `pgrep -x` sampling
site (the `for _proc in lean cvc5` loop) and that `_build_pid` is already in scope at it. Confirm
at implementation time with `grep -n "pgrep" agent-system/extensions/solver/scripts/solver-offload-run.sh`
before editing: a second sampling site means the phase's task list is incomplete and must be
widened before any edit lands.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - the new `source` line, the
  scoped census call replacing the bare `pgrep -x` loop body, the rewritten comment block, the
  attributable per-hit record, and the dry-run echo text

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh`
  passes with 0 failed (all six are green at the starting commit, so a clean pass is the bar).
- `bash agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh` still green.
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean.
- Run from the source store, not via `verify-touched.sh`, which would resolve against the
  not-yet-redeployed `.claude/` mirror; the deployed-vs-source drift gate is deferred by name to
  Phase 5's redeploy.

---

### Phase 4: Preserve the Verify Step's Evidence on Three Branches [COMPLETED]

**Goal**: A passing verify step, a failing corroborating build, and a census hit each leave the
gate output, gate mappings, pin log, build log and census result in the durable run record under
a distinguishing label.

**Tasks**:

- [x] On the pass path (immediately before `runstate_mark "$RUN_ID" "verify"` is reached for a
      real run), call `runstate_preserve_evidence "$RUN_ID" "verify-pass" "$GATE_OUT_FILE"
      "$GATE_MAPPINGS" "$LOCAL_PINS_LOG" "$BUILD_LOG" "$CENSUS_FILE" || true`. *(completed)*
- [x] On the `build_rc != 0` branch, add the same preservation under a label naming that failure
      (e.g. `verify-corroborating-build-failure`), before `RUN_FAILED=1; break`. *(completed)*
- [x] On the non-empty `CENSUS_HITS` branch, add the same preservation under a label naming that
      failure (e.g. `verify-census-hit`), before `RUN_FAILED=1; break`. *(completed)*
- [x] Rely on `runstate_preserve_evidence`'s own contract for absent paths: `$LOCAL_PINS_LOG` is
      set only when the repository has `scripts/check-pins.sh`, and an empty or non-existent
      argument is skipped, never an error — add no extra existence guard at any of the three call
      sites, and append `|| true` so preservation can never turn a reached verdict into a
      different one. *(completed: also declared `LOCAL_PINS_LOG=""` unconditionally before the
      existence-gated block, since the three new call sites are reached whether or not
      check-pins.sh exists, and this script runs under `set -u` — an unset reference there would
      abort the script, not merely skip; deviation beyond the plan's literal text, recorded
      because the plan's "no extra existence guard" referred to runstate_preserve_evidence's own
      best-effort file-argument contract, not to bash's unbound-variable behavior under `set -u`)*
- [x] Confirm the three labels are mutually distinct and distinct from the existing
      `verify-gate-failure` and `verify-pin-gate-failure`, so a reader of `run.json`'s
      `evidence[]` array can tell which outcome produced which directory. *(completed: five
      distinct labels total — verify-gate-failure, verify-pin-gate-failure,
      verify-corroborating-build-failure, verify-census-hit, verify-pass)*
- [x] Leave the `verify` mark's meaning untouched: it still follows the whole arm as a conjunction
      of every check, and preservation is added beside it, never in place of a check. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select` run once over this phase's whole declared path
set returns the same six consumer suites as Phase 3 (measured at `adb67f06c`), and
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <those six>` plus the
run-state suite covering `runstate_preserve_evidence` is the cheapest check over this file's
edited surface.

**Scope Hypothesis**: this phase asserts exactly three branches in the verify step lack
preservation (pass, `build_rc != 0`, non-empty `CENSUS_HITS`) and that the other two already have
it. Confirm at implementation time with
`grep -n "runstate_preserve_evidence" agent-system/extensions/solver/scripts/solver-offload-run.sh`
before editing — a fourth unpreserved branch widens the task list rather than being skipped.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - the three new
  `runstate_preserve_evidence` call sites with their distinguishing labels

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --jobs auto --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
  passes with 0 failed (all seven green at the starting commit).
- `bash -n agent-system/extensions/solver/scripts/solver-offload-run.sh` clean.
- The three labels are visibly distinct in the diff, and each call site is `|| true`-suffixed.
- The deployed-vs-source drift gate is deferred by name to Phase 5's redeploy.

---

### Phase 5: Correct `cloud-offload.md`, Reconcile Its Registration, and Redeploy [COMPLETED]

**Goal**: The documentation describes the scoped census and the preserved evidence, its
registration descriptions and derived `line_count` agree with the new content, and the deployed
`.claude/` tree carries every change.

**Tasks**:

- [x] Correct the sentence at `cloud-offload.md` line 806 ("a passing gate's output and census
      are not preserved") so it states what a pass now preserves and under which label. If the
      line has moved, locate it by its text (`grep -n "are not preserved"`), never by the line
      number recorded here. *(completed: now names all five distinct evidence labels)*
- [x] Correct the census description at line 897 (`pgrep -x lean` and `pgrep -x cvc5`,
      exact-name matching, with no mention of scoping) so it states that a match counts only when
      the process is a descendant of the corroborating build's own pid, names the ppid-chain-walk
      mechanism and its re-parenting blind spot, and keeps the existing, still-correct point that
      `pgrep -f` is deliberately not used. Locate it by text if the line has moved. *(completed)*
- [x] Re-read the whole `### The replay gate` section and the `Two properties of the record`
      list for any third site that contradicts the new behavior, and correct it too. The two
      sites above were confirmed to exist at the starting commit; a third is possible and is in
      scope for this phase. *(completed: no third contradicting site found — grep for
      pgrep/census/machine-wide/"whole machine" across the file matched only the two corrected
      sites)*
- [x] Registration-description review (both targets, each reaching a stated conclusion rather
      than an assumption): read `agent-system/extensions/solver/README.md`'s table row for
      `context/project/solver/domain/cloud-offload.md` — whose description already names "where
      a replay is read from", the very subject being corrected — against the new content, and
      update it if it now misdescribes the note; and read the same note's `summary` field in
      `agent-system/extensions/solver/index-entries.json`, which likewise names "where a replay
      is read from", and update it on the same test. Record the conclusion for each even when it
      is "no change required". *(completed: NO CHANGE REQUIRED for either — both are
      high-level topic lists naming "where a replay is read from" generically; neither asserts
      the now-corrected "not preserved"/unscoped-census claims, so neither misdescribes the
      corrected note)*
- [x] Reconcile the derived `line_count` for this note in
      `agent-system/extensions/solver/index-entries.json` (973 at the starting commit) with
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`.
      The narrowed `--only` form is mandatory here, not stylistic: a bare `--write` would sweep a
      concurrent sibling's unrelated drift — including the already-dirty
      `agent-system/extensions/core/index-entries.json` this dispatch must never stage — into
      this commit. *(completed: 973 -> 991; core's index-entries.json confirmed untouched by this
      call)*
- [x] Redeploy so every `.claude/` mirror (`solver-offload-run.sh`, `lib/`, `tests/`, the context
      note, the regenerated index) reflects the source store:
      `bash .claude/scripts/deploy-headless.sh`. *(completed: also found and fixed a shellcheck
      SC2034 (unused `state` var) and a manifest-registration gap for the two new Phase 1 files,
      both via deploy-headless.sh's own fast-gate verification; final run: `[verify-deploy] PASS
      -- 43 check(s), 0 failure(s)`, `RESULT=landed_verify_clean`)*
- [x] Verify the deployed mirrors match: `diff` the source-store and deployed copies of
      `solver-offload-run.sh`, `lib/solver-offload-census-lib.sh` and
      `context/project/solver/domain/cloud-offload.md`. *(completed: all three byte-identical)*

**Timing**: 0.75 hours

**Depends on**: 2, 4

**Verification Tier**: full

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the
  not-preserved sentence, the unscoped-census description, and any third contradicting site
- `agent-system/extensions/solver/README.md` - registration-description review target: the table
  row describing this note
- `agent-system/extensions/solver/index-entries.json` - registration-description review target
  (`summary`) and the coupled derived surface (`line_count`), regenerated in this same phase
  because the check that detects its drift is commit-blocking
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration (`deploy-headless.sh`), so the
  reserved sentinel is declared alongside the real paths above

**Verification**:

- `bash .claude/scripts/generate-context-line-counts.sh --check` reports no drift for this
  note.
- `diff` reports no difference between each edited source-store file and its deployed mirror.
- In-dispatch obligation under `/orchestrate`, scoped to this phase's own touched paths:
  `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/README.md agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/scripts/solver-offload-run.sh agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh`
  — run AFTER the redeploy, so it resolves against mirrors that already carry this task's work.
- The COMPLETE gate set is explicitly DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run as
  this phase's own independent full battery. Nothing is forgiven — only who discharges it moves.

---

## Testing & Validation

- [ ] Test (a): a foreign `lean`-named process that is not a descendant of the root pid registers
      no hit.
- [ ] Test (b): a genuine `lean`-named descendant at grandchild depth registers a hit carrying
      its pid, parent and command line.
- [ ] Mutant A (restored bare `pgrep -x`) turns test (a) RED; mutant B (direct-parent-only walk)
      turns test (b) RED; neither mutant remains in the tree.
- [ ] `test-solver-offload-run-dryrun.sh`, `test-solver-offload-replay-gate.sh` and
      `test-solver-offload-runstate.sh` still pass (all three green at `adb67f06c`).
- [ ] The three new `runstate_preserve_evidence` labels are distinct from each other and from the
      two existing verify-step labels.
- [ ] `cloud-offload.md` describes the scoped census and the preserved evidence; its `line_count`
      and both registration descriptions agree with the new content.
- [ ] The deployed `.claude/` mirrors match the source store after the redeploy.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh` (new)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh` (new)
- Edits to `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
  `.../context/project/solver/domain/cloud-offload.md`, `.../README.md`,
  `.../index-entries.json`
- Regenerated `.claude/` deploy mirrors
- A completion summary under `specs/832_offload_verify_census_scope_to_build_tree/summaries/`

## Rollback/Contingency

Each phase commits separately, so a single `git revert` of the offending phase's commit restores
the prior behavior; the library and its suite are additive, so reverting Phase 1 alone removes the
new surface entirely. Before any intentional rollback that would discard uncommitted work, take a
durable checkpoint first with
`bash .claude/scripts/git-snapshot.sh 832 --no-revert` for an ordinary defensive checkpoint, or
the default reverting form only for a genuine rollback per
`context/contracts/recovery.md`. If Phase 5's redeploy produces unexpected drift elsewhere in the
tree, the correct response is to re-run the redeploy from a clean source store, never to
hand-edit under `.claude/**`.
