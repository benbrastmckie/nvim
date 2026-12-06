# Parallel Flake Measurements

Measurements taken during implementation of the fix to
`agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`'s pipe-into-grep
assertion idiom.

## Pre-fix control (8-way self-competition, unmodified suite)

Command:

```
d=$(mktemp -d)
for i in $(seq 8); do
  (bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh >"$d/o$i.log" 2>&1) &
done
wait
grep -H "^Results:" "$d"/o*.log
```

Result: 1 of 8 runs red.

```
o1.log: Results: 73 passed, 0 failed
o2.log: Results: 73 passed, 0 failed
o3.log: Results: 73 passed, 0 failed
o4.log: Results: 73 passed, 0 failed
o5.log: Results: 72 passed, 1 failed
o6.log: Results: 73 passed, 0 failed
o7.log: Results: 73 passed, 0 failed
o8.log: Results: 73 passed, 0 failed
```

The single failure in `o5.log`:

```
[FAIL] (b) positive: expected Check L failure for lean-implementation-agent.md near-miss fixture, not found in output
```

This assertion is the single-stage pipe-into-grep site at line 1374 of the test file:

```bash
if echo "$out" | grep -qF "lean/agents/lean-implementation-agent.md: missing the modified_files MUST-DO bullet pair"; then
```

## SIGPIPE signature confirmation

The lint tool's output (`$out`) is deterministic — the same fixture tree is linted the same way
on every run — so the exact substring the failing assertion reported "not found" was extracted
and checked against an independently captured copy of `$out` using a builtin, pipe-free command
(`grep -cF` against a file, not a pipe):

```
printf '%s' "$out" > out-dump.txt   # instrumented standalone run, scratch mirror
grep -cF "lean/agents/lean-implementation-agent.md: missing the modified_files MUST-DO bullet pair" out-dump.txt
# => 1
```

The substring IS present in the captured lint output. Since the lint tool's output does not vary
run to run, this proves the "not found" result on `o5.log` was not a genuine absence — it is the
`echo "$out" | grep -qF "..."` pipeline's own SIGPIPE/`pipefail` race: `grep -q` can exit the
moment it finds its match, closing the pipe while `echo` (74,510 bytes of output in this case) is
still writing, so `echo` receives `SIGPIPE` and exits 141, and `set -o pipefail` (declared at line
65 of the test file, no `errexit`) promotes that 141 into the pipeline's own exit status even
though the pattern was genuinely matched upstream in `grep`. This reproduces exactly the
mechanism root-caused in the Phase 0 research report
(`specs/772_lint_agent_contracts_suite_parallel_flake/reports/01_lint_agent_contracts_parallel_flake.md`).

A 200-iteration standalone (idle-host) trial of the same `echo "$out" | grep -qF "<pattern>"`
pipeline under `set -o pipefail` produced exit 0 in all 200 iterations — consistent with the
hazard being load-dependent (the race requires scheduling pressure delaying `echo`'s writes past
the point `grep -q` would otherwise have finished draining stdin), and consistent with the
standalone-vs-parallel asymmetry already measured in this task's research report and plan.

## Post-fix proof (5 consecutive 8-way self-competition batches, 40 runs)

After rewriting all 53 single-stage sites (herestring form) and all 10 two-stage sites (the new
`lines_matching_contain` pipe-free helper), the same 8-way self-competition command used for the
pre-fix control was run 5 consecutive times (40 runs total):

```
for b in 1 2 3 4 5; do
  d=$(mktemp -d)
  for i in $(seq 8); do
    (bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh >"$d/o$i.log" 2>&1) &
  done
  wait
  grep -H "^Results:" "$d"/o*.log
done
```

| Batch | Results |
|-------|---------|
| 1 | 8 of 8 runs: `73 passed, 0 failed` |
| 2 | 8 of 8 runs: `73 passed, 0 failed` |
| 3 | 8 of 8 runs: `73 passed, 0 failed` |
| 4 | 8 of 8 runs: `73 passed, 0 failed` |
| 5 | 8 of 8 runs: `73 passed, 0 failed` |

**40 of 40 runs green.** Against the pre-fix control's 1 of 8 red (and the plan's starting-commit
baseline of 8 of 8 red under 8-way self-competition and 3 of 5 red standalone), this satisfies
the dispatch's "a case that fails under parallel execution BEFORE the fix and passes after" clause
and the plan's Phase 1 acceptance bar.

## Coverage check

- Standalone run after both rewrites still reports `Results: 73 passed, 0 failed` — the same
  case count as the pre-fix baseline.
- `git diff <starting-commit> -- agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`
  (1 file changed, 75 insertions, 63 deletions) touches only: the 53 single-stage sites rewritten
  from `echo "$VAR" | grep -qF "..."` to `grep -qF "..." <<<"$VAR"` (including the two
  compound-condition sites, `[ "$frag_code" -eq 1 ] && ...` and `[ "$help_code" -eq 0 ] && ...`,
  whose prefixes survived unchanged); the 10 two-stage sites rewritten from
  `echo "$VAR" | grep -F "<fixed>" | grep -q "FAIL"` to `lines_matching_contain "$VAR" "<fixed>" "FAIL"`
  (including the `"$repaired_fixture"`-as-fixed-argument and `"$rel: ..."`-as-pattern sites,
  which preserved their variable arguments and indentation exactly); and the one new
  `lines_matching_contain()` helper added above `run_lint()`. No assertion's matched substring,
  message text, or pass/fail polarity changed anywhere in the diff.
- The suite's own checks (`Check A` through `Check P`, minus `Check J`, which the file's header
  comments reference but whose own assertion text does not literally contain the string
  "Check J" — true of this file both before and after this task's edit, unrelated to the fix) are
  exercised identically before and after: `grep -oE 'Check [A-Z]\b'` against both the file's
  source and a standalone run's stdout returns the same set pre- and post-fix. Combined with the
  unchanged 73-case count and the line-for-line diff above, no coverage was lost.

## Post-deploy confirmation

After Phase 3's redeploy, the deployed copy of `test-lint-agent-contracts.sh` (and of
`shell-script-testing.md`) is byte-identical to its source-store original (`diff -q` clean), and
the deployed suite reports `73 passed, 0 failed`. One trailing fix was required: the new
`lines_matching_contain()` helper's own explanatory comment originally contained the literal
substring `| grep -q` as prose, which made `grep -cE '\| *grep'` on the file report 1 instead of
0 — not a functional pipe, but a literal match against the acceptance criterion's own regex. The
comment was reworded to describe the hazard without that substring, the file was re-verified
(`bash -n` clean, 73/0 standalone, `grep -cE '\| *grep'` now 0), and `deploy-headless.sh` was
re-run as a genuinely new final deploy step per this dispatch's Deploy Ordering requirement. The
scoped drift gates (`verify-deploy.sh --only-gate 3,5 --skip-unchanged`) were re-confirmed green
after this trailing fix.
