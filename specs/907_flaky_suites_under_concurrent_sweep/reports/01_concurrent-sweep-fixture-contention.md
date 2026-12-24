# Research Report: Flaky suites under concurrent sweep

**Task**: 907 - Make test-handoff-dispatch-identity.sh and test-orchestrate-recover-outcome.sh
pass under a concurrent run
**Started**: 2026-12-23T18:40:00Z
**Completed**: 2026-12-23T19:05:00Z
**Effort**: medium (two distinct root causes, each a small localized fix; no architectural change)
**Dependencies**: None
**Sources/Inputs**:
- Codebase read: `agent-system/extensions/core/scripts/tests/test-handoff-dispatch-identity.sh`,
  `test-orchestrate-recover-outcome.sh`, `test-orchestrate-check-dispatch-fresh.sh`,
  `orchestrate-cycle-postflight.sh`, `orchestrate-recover-outcome.sh`, `task-lock.sh`,
  `lib/common.sh`, `tests/run-all.sh`
- A live timing probe (`git add` + `git commit` of a ~70-file sandbox copy, built from the real
  fixture file list) run in the scratch directory to measure how much of the suite's own
  1-second race margin a plain fixture-setup step consumes
- `grep -rn "/tmp/case[0-9]"` across `tests/*.sh` to find literal-path collisions between suites
**Artifacts**:
- This report: `specs/907_flaky_suites_under_concurrent_sweep/reports/01_concurrent-sweep-fixture-contention.md`
**Standards**: report-format.md, subagent-return.md
**Landing Target**: `agent-system/extensions/core/scripts/tests/test-orchestrate-recover-outcome.sh`
(fixed-path fixture) and `agent-system/extensions/core/scripts/tests/test-handoff-dispatch-identity.sh`
(timestamp-ordering fixture), both existing library-module test files — `library-module` kind,
`resolved: true`.

## Executive Summary

- The two suites fail under a concurrent sweep for **two different, independent root causes**,
  not one shared mechanism — the task description's three candidate causes (fixed path / shared
  session id / test runner's own working directory) split one-per-suite rather than applying to
  both.
- `test-orchestrate-recover-outcome.sh` redirects every case's stderr to a **hardcoded, non-unique
  path** (`/tmp/case1.stderr` … `/tmp/case8.stderr`) instead of a process-scoped location. This is
  a confirmed "fixed path" collision — not hypothetical: `test-orchestrate-check-dispatch-fresh.sh`
  uses the **identical literal filenames** `/tmp/case1.stderr`, `/tmp/case2.stderr`,
  `/tmp/case7.stderr`, `/tmp/case8.stderr` for the same purpose, and both suites are scheduled into
  `run-all.sh`'s default parallel pool (`--jobs auto`) with no load-sensitive exclusion. Two
  concurrent `bash` processes truncating/writing the same path race, corrupting the content
  `grep -c` reads back.
- `test-handoff-dispatch-identity.sh` has **no** shared-path or shared-session-id issue — its
  `$WORKDIR` is a fresh `mktemp -d` per process and every mutex/lock directory the copied
  collaborator scripts resolve (`task-lock.sh`'s `specs/.scope-lock/` etc.) lands inside that
  per-process sandbox via `common_repo_root`'s path arithmetic, not a git-aware or shared lookup.
  Its real defect is a **timestamp-granularity ordering bug**: `run_case()` captures
  `window_start=$(now_ts)` *after* `make_case_dir()` has already written
  `.orchestrator-handoff.json` (and done a non-trivial `git init && git add && git commit` of
  ~20+ copied collaborator files). The SUT's staleness gate requires
  `handoff_mtime >= dispatch_start_ts`; because the handoff's mtime is fixed at write time,
  *before* `window_start` is captured, the "mtime_offset=0 (written 'just now')" cases only pass
  when the whole fixture-setup sequence completes within the same whole epoch second as the
  later `now_ts()` call — there is no real margin by construction. This is exactly the shape of
  bug that gets worse, not just "sometimes worse," under concurrent CPU load.
- Neither suite's issue is literally "a shared session id" or "the test runner's own working
  directory" in the strict sense of a value or a `cd` target shared between two processes. The
  one thing both symptoms share is the proximate *trigger*: `run-all.sh`'s own default
  `--jobs auto` parallel pool (capped at 4, confirmed by its own header to cause
  "transient contention-shaped failures" on a real battery) runs many suites, including both
  named ones and the third colliding suite, as truly concurrent sibling processes on one host —
  this is what exposes each suite's latent defect, not a new third mechanism of its own.
- Recommended fix is per-suite and local: give `test-orchestrate-recover-outcome.sh`
  process-/case-unique stderr capture paths (the obvious analogue of its own already-unique
  `$WORKDIR/task.XXXXXX` task dirs), and reorder
  `test-handoff-dispatch-identity.sh`'s `run_case()` to capture `window_start` *before*
  `make_case_dir()` writes the fixture, matching the real system's causal order (dispatch window
  opens, then the dispatch writes its handoff) instead of a backwards, margin-free race.

## Context & Scope

Scope: determine the concrete contention mechanism(s) behind the single observed sweep event
(2 suites reported NEW-failing by `verify-touched.sh`, 85 passed/0 NEW on an otherwise-identical
sweep minutes earlier, both named suites PASS in isolation immediately afterward), **before**
either suite is modified. The dispatch asked specifically whether the contention is a fixed path,
a shared session id, or the test runner's own working directory. This report answers that
question per suite (they differ) and locates the exact lines responsible, so the follow-on plan
can scope a minimal, suite-local fix to each rather than a shared refactor.

Out of scope: actually editing either suite (implementation, not research) and auditing the rest
of the ~150-suite corpus for the same two defect classes beyond the one additional suite
(`test-orchestrate-check-dispatch-fresh.sh`) this investigation surfaced as corroborating
evidence for the fixed-path class.

## Findings

### `test-orchestrate-recover-outcome.sh` — fixed, non-unique stderr-capture paths (confirmed)

`agent-system/extensions/core/scripts/tests/test-orchestrate-recover-outcome.sh` redirects every
case's SUT invocation stderr to a literal, hardcoded path under `/tmp/`, never under its own
process-unique `$WORKDIR` (set via `common_test_workdir_init`'s `mktemp -d`) or even under its
own per-case `new_task_dir()` (`mktemp -d "$WORKDIR/task.XXXXXX"`, already correctly unique):

```
out=$(bash "$SUT" "$task_dir" "$window_start" 2>/tmp/case1.stderr)        # :59
out=$(bash "$SUT" "$task_dir" "$window_start" 42 2>/tmp/case2.stderr)     # :72
out=$(bash "$SUT" "$task_dir" "$window_start" 7 2>/tmp/case3.stderr)      # :86
out=$(bash "$SUT" "$task_dir" "$window_start" 1 2>/tmp/case4.stderr)      # :99
out=$(bash "$SUT" "$task_dir" "$window_start" 1 2>/tmp/case5.stderr)      # :117
out=$(bash "$SUT" "$task_dir" "$window_start" 2 2>/tmp/case6.stderr)      # :160
out=$(bash "$SUT" "$task_dir" "$window_start" 1 2>/tmp/case7.stderr)      # :174
out=$(bash "$SUT" "$task_dir" "$window_start" 7 2>/tmp/case8.stderr)      # :190
```

Case 2's assertion specifically depends on reading that file back afterward:

```
warn_seen=$(grep -c "WARN: orchestrate-recover-outcome.sh: .return-meta.json has no dispatch_seq field" /tmp/case2.stderr || true)
```

This is **not hypothetical sharing** — a second suite in the same test corpus uses the identical
literal names for the identical purpose. `grep -rn "/tmp/case[0-9]" tests/*.sh` (excluding this
file) found:

```
tests/test-orchestrate-check-dispatch-fresh.sh:84:  ...2>/tmp/case1.stderr
tests/test-orchestrate-check-dispatch-fresh.sh:97:  ...2>/tmp/case2.stderr
tests/test-orchestrate-check-dispatch-fresh.sh:219: ...2>/tmp/case7.stderr
tests/test-orchestrate-check-dispatch-fresh.sh:232: ...2>/tmp/case8.stderr
```

i.e. `case1`, `case2`, `case7`, and `case8` collide exactly between
`test-orchestrate-recover-outcome.sh` and `test-orchestrate-check-dispatch-fresh.sh`. Both files
are discovered and scheduled by `tests/run-all.sh`'s default run; neither basename appears in
`run-all.sh`'s `LOAD_SENSITIVE_BASENAMES` exclusion list (`run-all.sh:1035-1043`, 7 entries,
neither of these three suites among them), so both are eligible for the same default parallel
pool (`--jobs auto`, capped at 4, `run-all.sh:1171-1180`'s `run_one() { ... } &` / `wait -n`
loop). Two bash subprocesses opening the same path for stdout/stderr redirection each truncate
(`>`) it on open; whichever process's `grep -c` runs against the file while a sibling invocation
has it open/truncated/mid-write reads corrupted or truncated content — exactly the kind of
one-off, host-load-sensitive, non-reproducible-in-isolation failure the task description
describes.

### `test-handoff-dispatch-identity.sh` — not a path/session-id collision; a margin-free mtime-vs-window ordering race (confirmed)

Unlike the above, this suite's isolation is actually well-built: `common_test_workdir_init`
(`lib/common.sh:527-530`) assigns `$WORKDIR="$(mktemp -d)"` once per process, `setup_sandbox()`
copies all collaborator scripts under `$WORKDIR/.claude/scripts/`, and every copied script's own
`PROJECT_ROOT="$(common_repo_root "$SCRIPT_DIR" 2)"` (`orchestrate-cycle-postflight.sh:352`,
`task-lock.sh:273`) resolves via pure path arithmetic (`cd "$SCRIPT_DIR/../.."`, `lib/common.sh:146-165`)
— **not** a git-aware `rev-parse --show-toplevel` lookup — so it resolves to the sandbox
`$WORKDIR` itself, not the real repository. `task-lock.sh`'s mutex directories
(`specs/.scope-lock/`, `specs/.commit-lock/`, `specs/.gate-lock/`, `specs/.sessions/`) therefore
land inside the per-process sandbox, never a shared location. The literal session ids used
(`sess_801`…`sess_805`) and candidate numbers (801–805) are likewise scoped inside that same
unique sandbox. **There is no fixed-path, shared-session-id, or shared-cwd mechanism in this
suite** — the "contends over a fixed path" hypothesis from the dispatch description does not hold
for this one.

The actual defect is an ordering/granularity bug in `run_case()`
(`test-handoff-dispatch-identity.sh:173-214`):

```bash
run_case() {
  ...
  setup_sandbox                                    # mkdir, ~12 cp's, chmod +x, git init
  make_case_dir "$num" "$handoff_seq" "$mtime_offset"   # writes state.json, TODO.md, commits
                                                          # fixture (git add + git commit of the
                                                          # whole sandbox tree), writes
                                                          # .orchestrator-loop-guard AND
                                                          # .orchestrator-handoff.json
  local window_start
  window_start=$(now_ts)                           # captured AFTER the handoff file already
                                                     # exists on disk
  run_sut "specs/${num}_candidate" --session "sess_${num}" --phase implement \
    ... --dispatch-start-ts "$window_start" "$num"
}
```

The SUT's staleness gate (`orchestrate-cycle-postflight.sh:796-801`) is:

```bash
handoff_mtime=$(stat -c %Y "$handoff_file" ...)
if [ "$handoff_mtime" -lt "$dispatch_start_ts" ]; then
  handoff_stale=true
  echo "... ERROR: STALE HANDOFF ..." >&2
fi
```

i.e. it requires `handoff_mtime >= dispatch_start_ts`. Because the test writes the handoff file
*before* it captures `window_start` (the value passed as `--dispatch-start-ts`), the comment at
`make_case_dir`'s header ("`MTIME_OFFSET_SECONDS: 0 = written "just now" (inside window)`",
`:136-137`) is only true when the whole preceding `setup_sandbox` + `make_case_dir` sequence
(mkdir, ~12 file copies, `chmod +x`, `git init`, `git add`, `git commit`, three more file writes)
completes within the **same whole epoch second** as the subsequent `now_ts()` call — `date +%s`
has 1-second resolution, so there is zero margin by construction. Cases 1, 2, 4, and 5 all use
`mtime_offset=0` and therefore all depend on this same-second coincidence; only case 3
deliberately backdates the handoff by 3600s and is unaffected.

To quantify how much of that implicit margin a plain fixture commit alone consumes, this
investigation reproduced the fixture-setup shape (copy the same ~12 collaborator scripts plus
`lib/*.sh` into a scratch sandbox, `git init`, then `git add` + `git commit` the ~70 resulting
files) in the scratch directory and timed just the add+commit step on an otherwise idle host:
**≈0.33s**, not counting the preceding `mkdir -p`/`cp` calls, `chmod +x`, or the three further
JSON/`jq` writes `make_case_dir` performs afterward. On an idle host that is already a third of a
full second with no other work counted; `run-all.sh`'s own header independently documents that a
real `--jobs 4` battery induces measurable host contention ("1-min load 0.28 before, 0.62 within
seconds after... five further suites with transient contention-shaped failures" —
`tests/run-all.sh:104-108`), which directly slows down exactly the `git`/`cp`/`mkdir` fork-exec
work this suite's fixture setup is made of. Under that contention it is entirely plausible for
the full setup sequence to cross a whole-second boundary between writing the handoff file and
capturing `window_start`, flipping `handoff_mtime < window_start` and firing a spurious
`STALE HANDOFF` rejection for a case that expects `ACCEPTED` (cases 1, 4) or masking the intended
`DISPATCH_SEQ MISMATCH` stderr pattern the mtime-gate-first short-circuit skips past for cases 2
and 5. This matches the observed symptom precisely: flaky only under concurrent sweep load,
reliably green when run alone immediately afterward (no contention, setup completes well inside
one second).

### Why the task description's three candidate causes do not both apply to both suites

The dispatch's own framing ("a fixed path, a shared session id, or the test runner's own working
directory") is a reasonable set of hypotheses to check, but the evidence shows they resolve
differently per suite rather than one mechanism explaining both:

| Candidate cause | `test-orchestrate-recover-outcome.sh` | `test-handoff-dispatch-identity.sh` |
|---|---|---|
| Fixed path | **Confirmed** — `/tmp/caseN.stderr`, colliding with `test-orchestrate-check-dispatch-fresh.sh` | Not present — `$WORKDIR` is `mktemp -d`-unique |
| Shared session id | Not applicable — this suite uses no session ids at all | Not present — session ids are scoped inside the unique per-process sandbox |
| Test runner's own working directory | Not applicable | Not literally present — each suite's sandbox is its own `mktemp -d`; `run-all.sh`'s `run_one()` forks each suite as an independent `bash` process and never mutates a shared cwd |

The one thing genuinely shared between the two failures is the *proximate trigger*, not a new
fourth mechanism: `run-all.sh`'s default `--jobs auto` parallel pool runs many suites —
including both named suites and the third, path-colliding suite — as truly concurrent sibling
processes on one host, and neither named suite is in the `LOAD_SENSITIVE_BASENAMES` exclusion
list that would otherwise force it to run alone. That shared scheduling context is what exposes
each suite's own latent, suite-local defect.

### Generated/Derived Companion Surfaces

None identified. Both target files are hand-authored shell test suites with no generator that
regenerates them from another source, and no companion surface (fixture file, golden output,
documentation table) depends on their current literal `/tmp` paths or timestamp-capture ordering
in a way that a fix here would leave stale.

## Decisions

- Treat this as **two independent, suite-local defects**, not one shared-fixture bug with a
  single fix — the plan phase should scope one phase/commit per suite rather than a unified
  helper, since the mechanisms (shared literal path vs. timestamp-capture ordering) are unrelated.
- Did not expand scope to audit the full ~150-suite corpus for every other occurrence of the
  `/tmp/caseN.stderr` fixed-path pattern; `test-orchestrate-check-dispatch-fresh.sh` was
  identified only as corroborating evidence that the pattern is real and already duplicated
  elsewhere, which the plan phase may choose to also fix (it shares the exact defect class) or
  explicitly leave out of this task's scope — see Recommendations.

## Recommendations

1. **`test-orchestrate-recover-outcome.sh`**: replace every `2>/tmp/caseN.stderr` with a
   process-scoped path under the suite's own `$WORKDIR` (e.g.
   `"$WORKDIR/case${N}.stderr"`, or `mktemp "$WORKDIR/case${N}.stderr.XXXXXX"` if even
   within-process reruns should never collide) so no two concurrent invocations of this suite, or
   of any other suite reusing the same literal basename, can race on the same path. `$WORKDIR` is
   already torn down by the suite's own `trap ... EXIT`, so no new cleanup burden is added.
2. **`test-handoff-dispatch-identity.sh`**: move the `window_start=$(now_ts)` capture in
   `run_case()` to *before* `make_case_dir` writes the fixture (i.e. before the `git init`/
   `git add`/`git commit`/JSON-write sequence), matching the real dispatch's causal order
   (dispatch window opens, then the dispatch's own work writes the handoff after that). This
   removes the margin-free same-second race entirely rather than merely narrowing it, and
   requires no change to `make_case_dir`'s own `mtime_offset` semantics (case 3's explicit
   3600s backdate stays correct either way, since it only matters that the final mtime predates
   `window_start` by a wide margin).
3. **Regression guard** (per the task's own ask): add a small new test, or a new case appended to
   one of the existing suites' own `run-all.sh` discovery, that launches both suites as true
   concurrent sibling processes (`bash suiteA.sh & bash suiteB.sh & wait`, the same shape
   `run-all.sh`'s own `run_one() { ... } &` / `wait` loop already uses) and asserts both exit 0.
   This directly encodes "the pair must pass concurrently" rather than relying on the full
   ~150-suite `run-all.sh` battery to incidentally schedule them together.
4. **Out-of-scope but worth flagging for a follow-up task**: `test-orchestrate-check-dispatch-fresh.sh`
   shares the identical `/tmp/caseN.stderr` fixed-path defect class (confirmed, not just
   plausible — see Findings). Fixing only the two suites this task names leaves that third suite
   able to collide with whichever other suite(s) still use the same literal names, including a
   still-possible collision with the other two named suites' near neighbors in the schedule.
   Recommend a follow-up task (or a scope widening in the implementation plan, if the user
   prefers to land it now) to apply the same `$WORKDIR`-scoped-path fix there.

## Risks & Mitigations

- **Risk**: fixing only the two named suites leaves `test-orchestrate-check-dispatch-fresh.sh`'s
  identical defect in place, so the same class of flake can resurface via that suite colliding
  with some other suite in the future. **Mitigation**: recommendation 4 above; a cheap, low-risk
  follow-up, not a blocker for this task.
- **Risk**: moving `window_start`'s capture earlier in `run_case()` changes what "inside the
  window" means for the suite's own cases — case 3's deliberate 3600s backdate and case well
  beyond the window should be re-verified as still unaffected once the reorder lands.
  **Mitigation**: case 3 only depends on the handoff mtime being far in the past relative to
  `window_start`, which holds regardless of exactly when within `run_case()` `window_start` is
  captured; this is a verification step for the implementation phase, not a design risk.
- **Risk**: the regression guard (recommendation 3) could itself become flaky if given a tight
  timeout under a loaded host. **Mitigation**: size the guard's wait generously (mirror
  `run-all.sh`'s own `RUN_ALL_SUITE_TIMEOUT_S` convention) rather than inventing a new timeout
  constant.

## Context Extension Recommendations

None — the relevant conventions (`mktemp -d` scratch directories, `common_repo_root`'s
path-arithmetic resolution, `run-all.sh`'s parallel-pool scheduling and `LOAD_SENSITIVE_BASENAMES`
exclusion mechanism) are already documented in-line in the source files themselves and in
`context/standards/shell-script-testing.md`; no new context file is warranted for a fix this
localized.

## Appendix

- Search queries / commands used:
  - `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh <task_dir> 6 907` (freshness
    precheck)
  - `grep -n "/tmp\b\|mktemp\|session_id" tests/test-handoff-dispatch-identity.sh tests/test-orchestrate-recover-outcome.sh`
  - `grep -rn "/tmp/case[0-9]" tests/*.sh`
  - `grep -n "PROJECT_ROOT\s*=" task-lock.sh orchestrate-cycle-postflight.sh orchestrate-recover-outcome.sh`
  - `grep -n "^common_repo_root" -A 30 lib/common.sh`
  - `grep -n "LOAD_SENSITIVE_BASENAMES=" -A 20 tests/run-all.sh`
  - Live timing probe: scratch-dir copy of the suite's own collaborator-file list, `git init`,
    then timed `git add` (per-file, to avoid the directory-pathspec guard) + `git commit` of the
    resulting ~70 files — measured ≈0.33s on an idle host.
- Key file references:
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-recover-outcome.sh:59,72,86,99,117,160,174,190`
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-check-dispatch-fresh.sh:84,97,219,232`
  - `agent-system/extensions/core/scripts/tests/test-handoff-dispatch-identity.sh:173-214`
  - `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:796-801`
  - `agent-system/extensions/core/scripts/lib/common.sh:146-165,527-530`
  - `agent-system/extensions/core/scripts/tests/run-all.sh:1035-1043,1171-1180`
