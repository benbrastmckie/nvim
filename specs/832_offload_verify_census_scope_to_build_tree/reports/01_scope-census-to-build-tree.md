# Research Report: Task #832

**Task**: 832 - Scope the offload verify step's process census to the corroborating build's own process tree, and preserve the verify step's outputs on success as well as on failure
**Started**: 2026-12-13T03:00:00Z
**Completed**: 2026-12-13T03:00:00Z
**Effort**: medium (one defect, one library addition, two mutation-checked tests, evidence preservation on three branches, one doc correction + redeploy)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/solver/scripts/solver-offload-run.sh` and its `lib/`, `tests/`), `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`, `specs/826_offload_replay_artifact_pinning/records/replay-witness.md`, live measurement on this machine (`/proc`, cgroup mount, a spawned test process)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is real and precisely located: `agent-system/extensions/solver/scripts/solver-offload-run.sh`'s `verify` step samples `pgrep -x lean` / `pgrep -x cvc5` machine-wide (currently at line 1028, inside the loop starting at line 1021) even though the loop already holds the corroborating build's own pid in `_build_pid` (line 1025). The task's cited line number (956) has drifted from the live file but the code and defect are otherwise exactly as described.
- Neither of the two failure branches (corroborating build exit != 0; census hit) nor the pass branch calls `runstate_preserve_evidence` today — confirmed by direct read of lines 1036-1050. The gate-refusal branch (lines 927-987) and the pin-refusal branch (lines 998-1003) already do.
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` is the source-store copy; `.claude/context/project/solver/domain/cloud-offload.md` is its byte-identical deployed mirror (confirmed via `diff`). The fix's doc correction must land in the source-store path and be redeployed, not hand-edited under `.claude/`.
- `.claude/scripts/solver-offload-run.sh` is likewise the deployed mirror of `agent-system/extensions/solver/scripts/solver-offload-run.sh` (`.claude-extensions.json`'s `solver.source_dir` resolves to `agent-system/extensions/solver`) — every script/lib/test edit belongs in the source-store tree, with a redeploy as the plan's final step.
- The proposed PID-based test strategy (exec a tiny script file literally named `lean`, not `exec -a`) was verified live on this machine: a process executed from a file named `lean` reports `comm == lean` and is matched by `pgrep -x lean`; `exec -a lean <real-binary>` does **not** rename `comm` (it only rewrites `argv[0]`), and this machine's `coreutils-full` multicall binary additionally refuses an unrecognized `argv[0]` outright. Tests should spawn real same-named script processes, not try to mock `/proc`.
- This machine is itself running a real, long-lived `lean` process tree right now (an active language-server session), which independently reproduces the exact hazard the task record describes and gives the scoped-vs-unscoped test pair a live foreign-process backdrop for free.
- This machine confirmed cgroup v2 (`cgroup2fs` at `/sys/fs/cgroup`, controllers `cpuset cpu io memory hugetlb pids rdma misc dmem`), matching the task description's "this machine runs cgroup v2" premise.
- No existing suite in `agent-system/extensions/solver/scripts/tests/` exercises the real (non-dry-run) census branch at all; the dry-run suite only echoes what the real branch *would* do. A new library function plus a new or extended test file is additive, not a modification of covered behavior — low regression risk to the three named suites, provided the public call sites they already exercise (`toolchain_lake_cached`, `runstate_mark`, `runstate_preserve_evidence`) keep their existing signatures.
- Recommended route: `phased_plan` (see Decisions). The change has a real dependency order — library function before the `solver-offload-run.sh` wiring, both before the two new tests, the doc correction last before redeploy — and a mandatory redeploy step after the doc edit, matching the `phased_plan` rubric's "files plus a redeploy step" example.

## Context & Scope

Scoped to confirming the defect's exact current location and shape, the state of evidence
preservation on the `verify` step's branches, the source-store/deploy pairing for every file the
fix must touch, and a concrete, pre-validated test technique for faking `lean`/`cvc5`-named
processes without renting anything or needing the real Lean/cvc5 binaries. Out of scope (per the
task's own NON-GOALS): the replay gate, the pin gate, `pgrep -f`, signalling any census-found
process, and rental/solve of any kind.

## Findings

### Codebase Patterns

**The defect site**, `agent-system/extensions/solver/scripts/solver-offload-run.sh`:

- Lines 1018-1035: the corroborating build is launched backgrounded
  (`toolchain_lake_cached "$REPO" build ... &`), `_build_pid=$!` captures its pid, and a
  `kill -0 "$_build_pid"`-gated loop (the project's own bounded-build-waiter idiom) samples
  `pgrep -x lean` / `pgrep -x cvc5` every second into `$CENSUS_FILE` — machine-wide, with no
  reference to `$_build_pid` at the sampling call itself (line 1028).
- Lines 1036-1050: `build_rc != 0` breaks with `RUN_FAILED=1` and **no** `runstate_preserve_evidence`
  call (line ~1037-1040); a non-empty `$CENSUS_HITS` likewise breaks with `RUN_FAILED=1` and
  **no** preservation (line ~1041-1044); the pass path only echoes `[PASS]` (line ~1046) with no
  preservation either. `runstate_mark "$RUN_ID" "verify"` is the very next statement (line 1051),
  confirming the task's claim that the mark sits after the census check and its `break` — a
  census hit (true or false) always prevents the mark from being written.
- Contrast: the gate-refusal branch (around lines 927-987) already calls
  `runstate_preserve_evidence "$RUN_ID" "verify-gate-failure" "$GATE_OUT_FILE" "$GATE_MAPPINGS"
  "$STAGING_LOCAL" "$GATE_DIAGNOSTIC_FILE"`, and the pin-gate-refusal branch (line 1002) calls
  `runstate_preserve_evidence "$RUN_ID" "verify-pin-gate-failure" "$LOCAL_PINS_LOG"`. The fix's
  preservation work is extending an already-established pattern to the two remaining failure
  branches plus the pass branch, not inventing a new mechanism.
- Files available to preserve at the census/corroborating-build point: `$GATE_OUT_FILE`,
  `$GATE_MAPPINGS` (both still in scope from the gate above), `$LOCAL_PINS_LOG` (only set when
  `${REPO}/scripts/check-pins.sh` exists — an unset/empty variable passed to
  `runstate_preserve_evidence` is silently skipped by its own contract, so no extra guard is
  needed at the call site), `$BUILD_LOG`, and the census result (`$CENSUS_FILE` plus/or the
  computed `$CENSUS_HITS` summary — a plan should decide whether to preserve the raw per-second
  hit log, a one-line summary file, or both; the dry-run branch's own echoed description
  suggests at minimum the per-hit detail belongs in the preserved evidence).

**`runstate_preserve_evidence`** (`agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh:271`):
best-effort, fail-silent-but-logged, copies each existing path into
`<run dir>/evidence/<label>/` and records the copy on `run.json`'s append-only `evidence[]`
array. A missing/empty path argument is skipped, not an error — confirmed by reading its body
(`[ -n "$file" ] || continue; [ -e "$file" ] || continue`). This means the three new call sites
can share one line each naming a distinct `<label>` (e.g. a pass label distinct from each failure
label, per the task's "under labels that distinguish a pass from each failure") without any
extra existence-guarding beyond what the function already does.

**Existing ppid-chain-walk precedent** (not currently reused by the census, and the task
explicitly wants a different technique — `/proc/<pid>/stat`, not a `ps` snapshot):
`agent-system/extensions/core/scripts/lake-build-guard.sh`'s `is_descendant_of_holder()`
(around line 820) walks a candidate pid's ppid chain to a recorded holder pid, but it does so
over a single frozen `ps -eo pid,ppid,comm,args` snapshot, stopping at `pid = 1` or after 50
hops. That snapshot-based technique is a reasonable analogue for the walk's *shape* (stop at
holder-pid-or-1, treat an unresolvable parent as "not found") but the task's FIX explicitly
specifies the `/proc/<pid>/stat` form instead (one read per candidate per sample, not one
snapshot of the whole machine), and is explicit that a vanished `/proc` entry mid-walk is
"never an error, never a hit" — i.e. the walk must tolerate a TOCTOU race where the candidate or
an ancestor exits between the `pgrep -x` match and the walk's own reads, which a one-shot `ps`
snapshot does not have to contend with in the same way. No existing function in this codebase
reads `/proc/<pid>/stat` to extract ppid past the last `)` — this is new code, correctly
identified by the task as something to "lift into a sourced library function", since nothing
sourced already does it.

**Library/file conventions** confirmed from the seven existing libs under
`agent-system/extensions/solver/scripts/lib/`: one concern per file
(`solver-offload-runstate-lib.sh`, `-toolchain-lib.sh`, `-guard-lib.sh`, `-dispose-lib.sh`,
`-fingerprint-lib.sh`, `-policy-lib.sh`, `-remote-probe.sh`), each opening with a
"Sourced only, never executed directly." header comment and a per-function doc comment
immediately above its definition, `local` variables throughout, and fail-closed-by-default
error handling with explicit, named failure reasons on stderr. A new
`solver-offload-census-lib.sh` (or equivalent name) fits this convention; `solver-offload-run.sh`
already sources six sibling libs via a flat list of `source "${SCRIPT_DIR}/lib/..."` lines
(lines 41-53), so wiring in a seventh is a one-line addition.

**Test conventions**: `agent-system/extensions/solver/scripts/tests/test-*.sh` files are
auto-discovered by the core suite runner's documented glob
(`agent-system/extensions/*/scripts/tests/test-*.sh`, per
`agent-system/extensions/core/scripts/tests/run-all.sh`'s own header) — a new
`test-solver-offload-census.sh` (or similarly named) file needs no separate registration. No
existing suite currently invokes the real (non-dry-run) `verify` branch's census at all:
`test-solver-offload-run-dryrun.sh` exercises only the dry-run branch (which merely echoes what
the real branch would do, per lines ~886-896 of `solver-offload-run.sh`), and
`test-solver-offload-replay-gate.sh` is scoped to the replay-gate's toolchain-level trace/key
comparisons, never the process census. This matches the task's own "no suite reaches it today"
claim.

**Validated test technique (measured live on this machine, not merely designed)**: to make a
process whose `comm` reads exactly `lean` or `cvc5` without the real binaries:
- `exec -a NAME real-binary` does **not** change `/proc/<pid>/comm` or `/proc/<pid>/stat`'s comm
  field — it rewrites `argv[0]` only, which is what the kernel's `comm` field is *not* derived
  from (comm is set from the executed file's own basename, truncated to 15 bytes). This was
  confirmed directly: `bash -c "exec -a fakename sleep 2"`'s resulting process reports
  `comm == bash`, not `fakename`, and this machine's `coreutils-full` multicall `sleep` binary
  additionally refuses to run at all under an argv[0] it does not recognize
  ("`coreutils: unknown program 'fakename'`") — a second, independent reason not to reach for
  `exec -a` here (this is the technique `test-lake-build-guard.sh` already uses, but for testing
  an **argv-matching** guard, a different matching mode than this census's `comm`-exact match).
- Writing a tiny executable script file literally **named** `lean` (or `cvc5`) — e.g. a two-line
  `#!/bin/sh` + `sleep N` — and executing it directly does produce `comm == lean`: confirmed live
  (`/proc/<pid>/comm` read back as `lean`, and `pgrep -x lean` matched the spawned pid). This is
  the technique the two required tests should use: one script-file process launched as a
  descendant of a test "root pid" (direct child for a baseline, or spawned at grandchild depth
  for test (b)), and one launched detached/reparented away from the root pid (e.g. via a
  double-fork/`setsid`, or simply left running under its own unrelated parent) for test (a).
- **This machine is itself currently running a real `lean --server`/`lean --worker` tree** from
  an unrelated live session (observed directly: `pgrep -x lean` returned two long-lived PIDs
  during this research pass, consistent with the task record's own description of the originally
  observed false positive). A test suite does not need to construct this hazard
  synthetically to prove the fix matters — it already exists on this machine — but the two
  required tests still need their own synthetic foreign/descendant pair, because the real
  background `lean` tree is not reliably a *descendant* of any pid a test suite controls, and
  its presence/absence is not something a suite should depend on.

### External Resources

None consulted — this is a pure codebase-internal defect with no external library/API surface
involved (no new tooling, no third-party documentation needed beyond what the task description
and the existing code already supply).

### Generated/Derived Companion Surfaces

- `.claude/scripts/solver-offload-run.sh` is the deployed mirror of
  `agent-system/extensions/solver/scripts/solver-offload-run.sh`; `.claude/scripts/lib/` mirrors
  `agent-system/extensions/solver/scripts/lib/`; and
  `.claude/context/project/solver/domain/cloud-offload.md` is the deployed mirror of
  `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` (confirmed
  byte-identical via `diff` at research time). `.claude-extensions.json`'s
  `extensions.solver.source_dir` resolves to `agent-system/extensions/solver`, confirming the
  mirror direction. Every edit (the new library file, the `solver-offload-run.sh` wiring, the new
  test file(s), and the doc correction) belongs under `agent-system/extensions/solver/`; the
  `.claude/` copies are regenerated by a redeploy, never hand-edited (`rules/source-store-deploy-boundary.md`).
  The doc correction is explicitly called out as needing "and redeploy" in the task description
  itself, confirming this is not merely a style note but a required final step.
- No other generated/derived surface (no index, no manifest, no registry entry) depends on the
  specific contents of the census code or the doc section being corrected — the `test-*.sh` glob
  discovery is structural (any matching filename), not a registry that needs a new entry.

## Recommendations

1. **New library file** `agent-system/extensions/solver/scripts/lib/solver-offload-census-lib.sh`
   (naming to match the existing `solver-offload-<concern>-lib.sh` convention), exposing one
   function taking the root pid as its argument (e.g. `census_scoped_hit <root_pid> <proc_name>`
   or a single call that checks both `lean` and `cvc5` and echoes/returns which, if any, matched)
   that: (a) finds every pid whose `comm` is exactly the target name (`pgrep -x`, unchanged — the
   task's NON-GOALS forbid switching to `pgrep -f`); (b) for each, walks `/proc/<pid>/stat`'s
   ppid chain (parsing the field after the **last** `)`, per the task's own instruction, since
   `comm` can itself contain spaces/parens) until it reaches the root pid (hit), or pid `1`/`0`
   (not a hit), or a vanished `/proc/<pid>` entry at any step of the walk (not a hit, never an
   error); (c) on a hit, also captures the matched pid, its parent, and its command line
   (`/proc/<pid>/cmdline`, NUL-separated) so the run record is self-attributable per the task's
   requirement.
2. **State the blind spot and the cgroup v2 alternative explicitly in the library's own header
   comment**, as the task requires: a descendant that re-parents to init (double-forks/daemonizes
   away from the build's process group) escapes a ppid-chain walk; cgroup v2's `cgroup.procs`
   read (one read per sample, naming every pid in the build's own cgroup scope regardless of
   re-parenting) is the cheaper single-read alternative that closes it, and this machine was
   confirmed at research time to run cgroup v2 (`cgroup2fs`, controllers including `pids`).
   A planning decision is needed on whether to take the ppid-walk alone (simpler, matches the
   task's literal FIX text) or additionally/instead start the build in its own cgroup scope and
   read `cgroup.procs` (closes the blind spot, costs a `systemd-run --user --scope`-style wrapper
   around the already-backgrounded `toolchain_lake_cached` call) — the task text asks the
   implementation to "say which was taken and why," so this is a decision the plan or the
   implementation must make and record, not one this research round should preempt.
3. **Wire the new function into `solver-offload-run.sh`** at the existing sampling loop
   (replacing the bare `pgrep -x "$_proc"` call with a call through the new library,
   `_build_pid` already in scope), and extend the per-hit record (`$CENSUS_FILE` or its
   replacement) to carry matched-pid/parent/cmdline rather than only the process name.
4. **Add the three missing `runstate_preserve_evidence` calls** — one on the pass path, one on
   `build_rc != 0`, one on a non-empty census result — each under a distinct label (so a reader
   of the run record can tell which outcome produced which evidence directory), preserving
   `$GATE_OUT_FILE`, `$GATE_MAPPINGS`, `$LOCAL_PINS_LOG` (when set), `$BUILD_LOG`, and the census
   result file together on every one of the three branches.
5. **New test file** `agent-system/extensions/solver/scripts/tests/test-solver-offload-census.sh`
   (auto-discovered, no registration needed), sourcing only the new library (not the whole
   `solver-offload-run.sh`), covering exactly the task's two named cases using real spawned
   script-file processes named `lean`/`cvc5` (per the validated technique above): (a) a foreign
   `lean`-named process NOT a descendant of the test's root pid must not register a hit; (b) a
   genuine `lean`-named descendant at grandchild depth (not only direct-child) must register a
   hit. Mutation-check both by temporarily restoring the bare `pgrep -x` form (must turn (a) red)
   and by temporarily truncating the walk to one hop (direct-parent-only) (must turn (b) red),
   per the task's explicit mutation-check instruction — leaving neither mutant in the tree
   afterward.
6. **Correct `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`**
   in at least two places confirmed at research time: the "Where a replay is read from" section's
   "a passing gate's output and census are not preserved" sentence (around line 804-806), and the
   "The replay gate" section's description of the census as `pgrep -x lean` and `pgrep -x cvc5`
   with no mention of build-tree scoping (around line 896-898) — both need to describe the
   corrected, scoped-and-preserved behavior. Redeploy after this edit (and after the script/lib
   edits) so `.claude/`'s mirrors reflect the fix.
7. **Optional, not required by DONE WHEN**: the dry-run branch's own echoed description ("would
   then sample for 'lean' and 'cvc5' processes for the whole of the real build") could be updated
   to mention the scoping, for consistency with the corrected doc — a cosmetic improvement, not a
   behavioral requirement, and the plan should treat it as optional polish rather than a gate.

## Decisions

- **Route verdict: `phased_plan`.** The change touches a new library file, a multi-site edit to
  `solver-offload-run.sh` (the sampling call plus three new evidence-preservation call sites), a
  new test file with two mutation-checked tests, and a source-store documentation correction
  followed by a mandatory redeploy — a real dependency order (library before wiring, wiring
  before tests can meaningfully exercise it end-to-end, doc correction and redeploy last) that
  the `research-route-rubric.md`'s `phased_plan` example ("a change touching many files ... plus
  a redeploy step — the redeploy must come last") matches directly. `light_plan` was considered
  and rejected: this is not a two-file edit with one verification command — it spans a new
  library, a three-site caller edit, a new test file exercising a real process tree (with two
  mutation checks each), and a cross-file (script + doc) redeploy dependency.
- **No premise in the task description was refuted.** Every checkable claim (the `pgrep -x`
  line's bare, build-pid-blind form; the absence of `runstate_preserve_evidence` on the pass and
  two failure branches; the mark sitting after the census `break`; the source-store/deploy
  mirror relationship; cgroup v2 on this machine) was confirmed against live code or live state
  during this round. The only drift found was the cited line number (956 vs. the live file's
  1028) — immaterial to scoping, since the fix is identified by code shape, not by line number.

## Risks & Mitigations

- **Risk**: a ppid-chain walk alone leaves the stated blind spot (a re-parented descendant
  escapes it), which could reintroduce a false-negative (missing a real local solve) rather than
  the original false-positive. **Mitigation**: the task requires the implementation to name this
  blind spot and record which of the two alternatives (ppid-walk vs. cgroup v2 scope) was taken
  and why — this is a decision for planning/implementation, not something this research round
  should decide, but the plan should budget time for whichever is chosen (cgroup v2 needs a
  `systemd-run --user --scope`-style wrapper around the build invocation, which
  `lake-build-guard.sh` already has working precedent for).
- **Risk**: testing with real spawned processes named `lean`/`cvc5` could collide with this
  machine's own live `lean` session if a test's "foreign, non-descendant" fixture is itself
  accidentally made a descendant of the test harness's own process tree, or if cleanup fails and
  leaves orphaned script processes. **Mitigation**: each test should capture and explicitly
  `kill`/`wait` every pid it spawns (following the existing `kill -0`/`wait` idiom already used
  by the census loop itself and by `bounded-build-waiter.md`), and name its own foreign-process
  fixture independently of whatever `lean`/`cvc5` processes happen to already be running on the
  machine — the fix under test must ignore the latter regardless, which the two required tests
  already prove.
- **Risk**: regressing the three suites the task requires to keep passing
  (`test-solver-offload-run-dryrun.sh`, `test-solver-offload-replay-gate.sh`,
  `test-solver-offload-runstate.sh`). **Mitigation**: none of the three currently exercises the
  real census branch (confirmed above), so the wiring change is additive from their point of
  view; the only shared surface is `runstate_preserve_evidence` and `runstate_mark`, whose
  existing call signatures the fix does not need to change.

## Context Extension Recommendations

- **Topic**: `/proc/<pid>/stat`-based ppid-chain walking as a sourced library pattern.
- **Gap**: `context/project/solver/` (and the broader `context/patterns/` tree) has no existing
  reference for walking a process's ancestry via `/proc/<pid>/stat` with the "stop at root pid,
  treat pid 1/0 and a vanished entry alike as not-a-hit" shape this task introduces; the one
  existing ppid-walk (`lake-build-guard.sh`'s `is_descendant_of_holder`) uses a frozen `ps`
  snapshot instead, a different technique with different TOCTOU properties.
- **Recommendation**: once this task lands, consider a short pattern note (e.g.
  `context/patterns/proc-ppid-chain-walk.md`) documenting the `/proc/<pid>/stat` field-parsing
  gotcha (split after the last `)`, never the first, since `comm` may itself contain `)`), the
  vanished-entry-is-not-an-error rule, and the cgroup v2 `cgroup.procs` alternative with its own
  trade-off — so a future descendant-of-pid check elsewhere in this codebase does not have to
  re-derive the same two gotchas from scratch.

## Appendix

### Search queries / commands used

- `grep -n "runstate_preserve_evidence\|runstate_mark\|runstate_evidence_path" lib/solver-offload-runstate-lib.sh`
- `grep -rln "pgrep\|/proc/\|ppid\|cgroup" agent-system/extensions/solver/...`
- `grep -rln "/proc/.*stat\b\|ppid chain\|cgroup.procs" --include="*.sh" .`
- `grep -rln "exec -a" --include="*.sh" agent-system/ .claude/`
- Live measurement: `cat /sys/fs/cgroup/cgroup.controllers`; `mount | grep cgroup2`;
  `stat -fc %T /sys/fs/cgroup`
- Live measurement: `bash -c "exec -a fakename sleep 2 &"` then read back `/proc/<pid>/comm` and
  `pgrep -x fakename` (no match; comm stayed `bash`; `coreutils-full` additionally refused the
  unrecognized argv0 on a direct `sleep` invocation)
- Live measurement: wrote an executable file literally named `lean` running `sleep 5`, executed
  it directly, confirmed `/proc/<pid>/comm == lean`, `pgrep -x lean` matched it, and
  `/proc/<pid>/stat`'s field after its own closing `)` is the state, with ppid the field after
  that

### References

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` (lines 886-1051, the whole
  `verify` step; defect and missing-preservation sites)
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh:257-305`
  (`runstate_preserve_evidence`, `runstate_evidence_path`)
- `agent-system/extensions/solver/scripts/lib/solver-offload-toolchain-lib.sh` (library-file
  header/doc-comment convention; `toolchain_lake_cached`'s subshell-export rationale, relevant to
  how deep `_build_pid`'s descendants actually nest)
- `agent-system/extensions/core/scripts/lake-build-guard.sh:802-850` (`is_descendant_of_holder`,
  the codebase's one existing ppid-chain-walk precedent, `ps`-snapshot based)
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh:377` (`exec -a` usage —
  confirmed to be for argv-matching, not `comm`-matching, tests)
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` (lines
  ~180-200, ~780-915 — the sections needing correction)
- `specs/826_offload_replay_artifact_pinning/records/replay-witness.md` (the measured incident
  this task's description cites; not re-derived here, read only to confirm the task description's
  framing matches the record)
- `.claude-extensions.json` (`extensions.solver.source_dir`)
