# Research Report: Task #772

**Task**: 772 - Lint agent contracts suite parallel flake
**Started**: 2026-12-06T00:00:00Z
**Completed**: 2026-12-06T00:00:00Z
**Effort**: medium (measurement-heavy; root cause fully reproduced and confirmed)
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh, agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh, run-all.sh, common.sh), live reproduction experiments on this host
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The flake is a **SIGPIPE/`pipefail` race**, not a shared-state collision. The suite's
  assertion idiom `echo "$out" | grep -qF "pattern"` (`$out` is the captured, large,
  multi-hundred-line `--verbose` output of the real lint tool) is exposed to a classic bash
  hazard: `grep -q` exits the instant it finds a match, closing its stdin pipe; if the upstream
  `echo` of a large string is still mid-write when that happens (more likely the more the host
  is under real scheduling contention), `echo` receives `SIGPIPE` and exits 141, and because the
  test file declares `set -uo pipefail`, that 141 becomes the **pipeline's own exit status** even
  though `grep` itself found the pattern and would have reported success. The `if` branch then
  takes the false arm and fails an assertion whose target text was genuinely present in `$out`.
- **None of the three candidates named in the dispatch are the cause.** Measured and ruled out
  directly: no `RUN_ALL_NESTED`/`GATE_MUTEX_HELD` dependency exists anywhere in this suite or the
  lint tool it drives; `WORKDIR` is a unique `mktemp -d` per process (verified unique paths across
  10-way parallel runs, no collision); and the lint tool, run repeatedly against a frozen static
  fixture tree under heavy real background load, was **perfectly deterministic (129/129 identical
  FAIL counts across 16-way parallel, and across 20 further runs taken while 8 full noisy
  suites competed for the CPU)**.
- **Directly confirmed by controlled experiment**: a standalone harness repeating the exact
  `echo "$out" | grep -qF "known-present pattern"` idiom under real competing host load failed
  43-58% of 200 iterations (87-117/200 across four repeated batches) against a captured `$out`
  independently verified to contain the pattern verbatim. Replacing the idiom with
  `grep -qF "pattern" <<<"$out"` (herestring -- no pipe, no second process, no `SIGPIPE`
  exposure) under the **identical** competing load scored **0 failures across 1,600 iterations**
  (8 x 200).
- **Scope of the hazard is wider than this one suite.** The same `echo "$out" | grep -q` idiom
  (57 occurrences in this one file) also appears in 10 other `test-*.sh` files across the
  extension tree, and `test-lint-state-writer-boundary.sh` (independently documented as
  exhibiting the identical flake symptom in this task's memory-context) directly pipes the real
  lint script's own live stdout into `grep -q` -- the same SIGPIPE-exposed shape, one level more
  direct.
- **Recommended fix**: replace the pipe-based assertion idiom with a herestring or pure-bash
  pattern match wherever a producer's full captured output is tested against a fixed pattern
  under `pipefail`, in this suite first and as a documented convention for the others sharing it.

## Context & Scope

**What was researched**: the dispatch's live symptom -- `test-lint-agent-contracts.sh` (73 cases,
clean standalone) occasionally fails exactly one assertion when run under real parallel execution
load (as measured independently by two prior tasks: 0/73 failed across three isolated re-runs vs.
1 failure under a single parallel run). The ask was to find the actual shared-state cause by
measurement, not assumption, before proposing or making any fix.

**Constraints**: this is a research dispatch -- no production code was modified. All
reproduction work used a disposable scratch copy of the test file
(`agent-system/extensions/core/scripts/tests/zz-scratch-lint-copy.sh`, created, instrumented, and
deleted again within this same dispatch; confirmed via `git status --porcelain` that no trace of
it remains in the source-store tree) and scratch dumps under `/tmp`. The production files named
in the dispatch (`lint-agent-contracts.sh`, `test-lint-agent-contracts.sh`) were read but never
edited in this pass.

**What was explicitly NOT investigated further**, per the dispatch's own instruction not to fold
it in: `test-gate-cache-equivalence.sh`'s separate ">150s standalone, slow-vs-hung undistinguished"
signal. A cursory check (its own `set -uo pipefail` lines, grep for the `echo "$out" | grep -q`
shape) found no match for this task's root cause pattern in that file; this is recorded as its
own issue-log entry (see Appendix) rather than assumed to share this fix.

## Findings

### Codebase Patterns

- `test-lint-agent-contracts.sh` (1,683 lines) builds an isolated `mktemp -d` scratch
  `agent-system/extensions/` tree, writes ~100 fixture agent files into it via heredocs, invokes
  the real `lint-agent-contracts.sh` **exactly once** via `run_lint()`
  (`out="$(REPO_ROOT="$WORKDIR" bash "$LINT_SRC" --verbose 2>&1)"`), and then runs roughly 150
  assertions against the single captured `$out` string, almost all shaped as
  `if echo "$out" | grep -qF "exact substring"; then common_test_pass ...; else
  common_test_fail ...; fi`. This idiom occurs 57 times in this one file.
- `lint-agent-contracts.sh` fully honors a `REPO_ROOT` environment override (set at the very top,
  before any `git rev-parse` fallback runs), so every invocation in the test is completely
  sandboxed to its own scratch tree -- there is no path by which one parallel instance's lint run
  can see another instance's or the real repo's files.
- `enumerate_dispatchable_agents()` (the lint tool's own file-discovery helper) pipes `find | sort`
  into a `while read` loop that only ever `echo`s paths back out (no state mutation inside that
  inner pipe), and every call site consumes it via process substitution (`< <(enumerate_...)`),
  not a trailing pipe -- so the classic "variables set inside a piped while-loop are lost" bash
  pitfall does **not** apply here. This was checked and ruled out explicitly.
- `run_lint()` is called **once**, after all fixtures exist, so staleness between fixture-write
  and fixture-scan inside a single process is not the mechanism either (confirmed independently,
  see Measurements below).

### Measurements (reproduction and elimination, in the order performed)

1. **Baseline**: three standalone runs of the unmodified suite -- 73/73 passed, 0 failed, every
   time.
2. **Self-competition reproduction**: 8 unmodified copies of the suite launched concurrently
   produced results ranging from 73/0 to 40/33 (pass/fail), confirming the flake is real and that
   its *severity* scales with how much competing load is present at the moment of the run (a
   later, lower-ambient-load repeat of the same 8-way experiment mostly passed, with only one
   1-failure outlier -- consistent with load-dependence, not a fixed-probability bug).
3. **`WORKDIR` collision, ruled out**: traced 8 concurrent runs with `bash -x` and extracted each
   process's `mktemp -d` path -- all eight were distinct (`/tmp/tmp.JYJDnOV6aK`,
   `/tmp/tmp.JtqYTm1po5`, ... no repeats).
4. **Lint-tool determinism, ruled out as the cause**: captured one clean scratch fixture tree to a
   stable location (`/tmp/stable_fixture`, via a one-line instrumented scratch copy of the test
   file, deleted after use) and then ran `REPO_ROOT=/tmp/stable_fixture bash
   lint-agent-contracts.sh --verbose` 16 times in parallel, and again 20 times sequentially while
   8 full noisy copies of the real suite competed for the CPU in the background. **Every single
   run produced exactly 129 `[FAIL]` lines** -- the lint tool's own check logic is fully
   deterministic against a fixed input regardless of host load.
5. **Fixture-creation-at-rest, ruled out as the cause**: dumped the just-built `$WORKDIR` (via
   `cp -a`) at the exact point `run_lint()` is normally called, across 10 concurrent runs, and
   `diff -rq`'d each dump against the clean reference tree -- **zero differences in every run**.
   Fixture content is byte-identical regardless of concurrent load.
6. **Root cause isolated**: dumped the real `$out` content immediately after `run_lint()` returns
   (via `printf` -- a shell builtin, not an external pipe) for a run that had reported several
   failed assertions, and grepped the dump directly for the exact substrings those assertions
   claimed were "not found in output". **They were present, verbatim**, in every case checked
   (confirmed for the Check F conforming-agent PASS line, the Check E exclusion INFO line for
   `meta-builder-agent.md`, and both collision-detector lines for `collision-fixture-a`). The
   content the assertions were looking for was never actually missing from `$out` -- the
   assertion's own evaluation of `$out` was lying.
7. **Mechanism confirmed directly**: wrote a standalone harness that repeats
   `echo "$out" | grep -qF "<verbatim substring confirmed present in step 6>"` 200 times under
   `set -uo pipefail`, run concurrently with 4-8 full copies of the real noisy suite as background
   load. Result: 43-58% of iterations (87, 100, 97, 101, 108, 110, 116, 117 out of 200 across two
   batches) reported "not found" against a pattern independently confirmed present. A second
   instrumented run captured the exact failure mode: every failing iteration's pipeline exit
   status was **141** (`128 + SIGPIPE`), with `grep` having already matched and exited early,
   closing the pipe out from under `echo`'s still-in-flight write of the remaining large string.
8. **Fix direction confirmed**: the identical harness, with the assertion rewritten as
   `grep -qF "pattern" <<<"$out"` (herestring: no pipe stage, so no process for `grep` to starve
   or kill via `SIGPIPE`), run under the **same** 8-way competing-load conditions as step 7:
   **0 failures across 1,600 iterations**.

### Generated/Derived Companion Surfaces

None identified. `lint-agent-contracts.sh` and `test-lint-agent-contracts.sh` are hand-authored
shell scripts with no generator/derived-surface relationship to any other file; the fixtures the
test builds are inline heredocs written directly into the test file, not generated artifacts.

### External Resources

- This is a well-known, if easy to forget, class of bash pitfall: `grep -q` (or any consumer that
  can exit before fully draining stdin) combined with `set -o pipefail` can promote a producer's
  `SIGPIPE` exit status (141) into an otherwise-successful pipeline's reported result. The
  severity is strictly load-dependent: it requires the producer's output to be large enough to
  need more than one `write()` to the pipe, **and** the consumer to finish matching (and exit)
  before all of those writes land -- both far more likely under real process-scheduling
  contention than on an idle host, which is exactly why 3 isolated re-runs (task #765's prior
  diagnosis) saw 0 failures while a single real parallel run saw 1.

## Decisions

- Treated the dispatch's three named candidates (`RUN_ALL_NESTED`/`GATE_MUTEX_HELD` env-var
  vacuity, fixture-workdir collision, unserialized lock) as genuinely open hypotheses and
  disproved each one by direct measurement before pursuing any other theory, per the dispatch's
  explicit instruction.
- Did not attempt to fix `lint-agent-contracts.sh` or `test-lint-agent-contracts.sh` in this
  research pass -- scoped to diagnosis only, per the research-phase contract.
- Did not fold `test-gate-cache-equivalence.sh`'s separate slow/possibly-hung signal into this
  diagnosis; recorded it as a distinct, unresolved issue-log entry instead (see Appendix), per the
  dispatch's explicit instruction to keep the two apart unless proven the same.
- Removed all scratch instrumentation (`zz-scratch-lint-copy.sh` under the source-store
  `scripts/tests/` directory, and all `/tmp` dump files) before finishing this dispatch; confirmed
  via `git status --porcelain` that the source-store tree carries no trace of the investigation
  scaffolding.

## Risks & Mitigations

- **Risk**: a mechanical fix that blindly replaces every `echo "$out" | grep -q` with a
  herestring across all 57 occurrences in this file, without re-running the full suite under the
  same load conditions used here, could leave a second, less-frequently-triggered instance of the
  same idiom (or a variant such as a multi-stage pipe) unfixed. **Mitigation**: the next
  (implementation) phase should re-run this report's step 7/8 style harness -- or simply the full
  suite under genuine 8-way self-competition -- after the fix, and require zero failures across
  many repeated batches before considering it closed, not just a single clean run (a single clean
  run is not evidence here; the baseline standalone case was *always* clean even before any fix).
- **Risk**: the other 10 files across the extension tree sharing the exact `echo "$out" | grep -q`
  idiom (and `test-lint-state-writer-boundary.sh`'s more direct `producer | grep -q` form) carry
  the identical latent hazard, gated only by whether their own captured output is large enough to
  need multiple pipe writes. **Mitigation**: see Recommendations -- flagged as a follow-up rather
  than scope-crept into this task, since the dispatch's own territory is this one suite's fix.
- **Risk**: a reviewer re-deriving "is `echo "$out" | grep -q` actually unsafe under `pipefail`"
  from first principles alone (without re-running the measurement) could reasonably doubt it,
  since on an idle host the idiom is overwhelmingly likely to work. **Mitigation**: this report's
  Findings section documents the exact reproduction steps and the controlled 1,600-iteration
  counter-experiment; re-running steps 7-8 reproduces the same disparity on this host.

## Recommendations

- **Primary fix** (scoped to this task's named file): in
  `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`, replace every
  `echo "$out" | grep -qF "..."` (and the one analogous `echo "$out" | grep -F "..." | grep -q
  "FAIL"` compound form used for the "repaired shared fixtures" loop near the end of the file)
  with the herestring form `grep -qF "..." <<<"$out"`. This removes the pipe stage entirely, so
  there is no second process for `grep`'s early exit to starve via `SIGPIPE`, while leaving every
  assertion's matched substring and pass/fail semantics completely unchanged (re-derive-checked
  directly in this report's step 8: identical match decisions, zero `pipefail`-induced false
  negatives under the same load that produced 43-58% false-negative rates with the old idiom).
  `grep -qF "pattern" <<<"$out" | grep -q "FAIL"`-style compound pipes (if any survive after the
  first substitution) should be flattened similarly, e.g. via `grep -A0` chaining replaced with a
  single `grep -qF`, or, where a literal second-stage filter is unavoidable, by capturing the
  first grep's own output into a variable rather than piping it onward.
- **Verification the implementation phase should run** (restating the dispatch's own VERIFY
  clause with the concrete mechanism now known): (a) reproduce a pre-fix failing case under load
  -- this report's step 2 (8-way self-competition) or step 7's harness both work and are cheap;
  (b) after the fix, re-run the same 8-way self-competition at least 3-5 times and require 73/73
  every time, not just once; (c) run the suite standalone once more to confirm no coverage was
  lost (still 73 cases, still exercising every check named in the file's own header).
- **Follow-up, not this task's scope**: survey the 10 other `test-*.sh` files using the bare
  `echo "$out" | grep -q` idiom (`sapience/scripts/tests/test-sapience-{publish,
  project-bind,capture}.sh`; `lean/scripts/tests/test-lean-{plan-compliance-check,
  comparator-run,challenge-snapshot}.sh`;
  `core/scripts/tests/test-{validate-artifact,orchestrate-suggest-next-batch,
  lint-scoped-commit-boundary,git-commit-phase}.sh`) and `test-lint-state-writer-boundary.sh`'s
  more direct `bash "$LINT_SCRIPT" ... | grep -q "..."` form, for the same latent hazard. None of
  these were measured to actually flake in this pass (only `test-lint-agent-contracts.sh` was in
  scope and in-hand for direct reproduction); this is a plausibility-ranked list by idiom
  shape, not a confirmed-flaky list, and is offered as a scoped follow-up task rather than
  expanded into here.
- **Context Extension**: see the dedicated section below -- this SIGPIPE/`pipefail` + early-exit
  `grep -q` hazard is not documented anywhere in
  `context/standards/shell-script-testing.md` today, and the file already has a closely-related
  "inherited shell option surprises a test author" section (`## Inherited SHELLOPTS and the
  errexit trap`) that this finding sits naturally beside.

## Context Extension Recommendations

- **Topic**: `pipefail` + early-exiting `grep -q` as a load-dependent flake source in test suites.
- **Gap**: `context/standards/shell-script-testing.md` documents the inherited-`SHELLOPTS`/
  `errexit` surprise (a different pipefail-adjacent hazard) but has no section on this one: a
  producer piped into `grep -q` (or any consumer that exits before draining stdin) can have its
  `SIGPIPE` exit status promoted into the whole pipeline's result under `set -o pipefail`,
  non-deterministically, depending on process-scheduling timing -- false NEGATIVES on an assertion
  whose target text was genuinely present, triggered only under real host contention (so it is
  essentially invisible in isolated/CI-quiet reruns and shows up specifically as a "passes alone,
  flakes under parallel load" symptom).
- **Recommendation**: add a section to `shell-script-testing.md` (immediately after the existing
  `## Inherited SHELLOPTS and the errexit trap` section reads naturally) documenting: the hazard
  shape (`producer | grep -q pattern` under `pipefail`), the diagnostic signature (an assertion
  reports "not found" for text independently confirmed present in the captured output; the
  pipeline's own exit code, if captured, is 141), and the fix (`grep -qF pattern <<<"$var"` for an
  already-captured variable, or capture-then-grep rather than live-pipe-then-grep for a producer
  invoked directly in the conditional). This task's measurement steps 6-8 above are a ready-made
  worked example if a future editor wants one.

## Appendix

### Search queries / commands used

- `grep -n "mktemp\|WORKDIR\|trap EXIT" scripts/tests/test-lint-agent-contracts.sh`
- `grep -rn "RUN_ALL_NESTED\|GATE_MUTEX_HELD" --include="*.sh" scripts/`
- `grep -n "find \|sort\b\|mapfile" scripts/lint/lint-agent-contracts.sh`
- Multiple rounds of `bash scripts/tests/test-lint-agent-contracts.sh &` x N with `wait`, varying
  N and ambient load, comparing `tail -1` pass/fail summaries
- `bash -x scripts/tests/test-lint-agent-contracts.sh` traced runs, grepping for `WORKDIR=` to
  check for path collisions across concurrent processes
- A disposable, instrumented scratch copy of the test file (created and deleted within this
  dispatch) used to dump `$WORKDIR` and `$out` at the exact point `run_lint()` normally runs, for
  direct content inspection independent of the suite's own assertion logic
- A standalone harness repeating `echo "$out" | grep -qF "pattern"` vs. `grep -qF "pattern"
  <<<"$out"` 200x per process, run under identical competing-load conditions, to isolate and then
  confirm the fix for the SIGPIPE/`pipefail` mechanism

### References

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`
- `agent-system/extensions/core/scripts/tests/run-all.sh` (`LOAD_SENSITIVE_BASENAMES`
  mechanism -- a different, already-documented class of load-sensitivity that does **not**
  include this suite today and does not need to, since the fix is a code change in the suite
  itself rather than a scheduling workaround)
- `agent-system/extensions/core/context/standards/shell-script-testing.md`
- Issue-log entries recorded during this dispatch (win: diagnosis breakthrough; issue: unresolved
  `test-gate-cache-equivalence.sh` slow-suite signal, recorded separately per the dispatch's
  instruction not to fold it in)
