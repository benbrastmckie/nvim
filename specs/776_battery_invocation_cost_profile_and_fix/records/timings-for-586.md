# --timings Material Handed to the Suite-Corpus Consumer

This file hands the research report's own `run-all.sh --timings` measurement to the
suite-disposition-owning record as an input. No suite disposition (delete/keep/demote) is ruled
on here — that decision belongs to the record that owns the suite corpus. This is raw
measurement handoff, not a verdict.

## Live measurement command

Run from `agent-system/extensions/core/scripts/tests`, 2026-12-06, load average 2.32 at start:

```
bash run-all.sh --jobs auto --timings timings_run1.csv \
  --only "<199 of 200 discovered suites, excluding test-gate-cache-equivalence.sh>" --quiet
```

Result: `RC=1`, elapsed 454s, `TOTAL,449859,194/4/1/199`. `/proc/stat` `processes` field delta
over the same wall-clock window: 1,180,992 (≈2,602/s) — a SYSTEM-WIDE fork counter, not scoped to
this one invocation; reported as an upper-bound signal, not an attributed-to-this-command figure,
given concurrent sibling dispatches during that window.

## Top live-measured suite costs (ms) vs. the 2026-10-15 `suite-cost-hints.txt` baseline

| Suite | Live (2026-12-06) | Hints (2026-10-15) | Result |
|---|---|---|---|
| test-orchestrate-cycle-plan.sh | 205,449 | 106,551 | PASS |
| test-git-commit-scoped.sh | 158,013 | 65,620 | FAIL (reproduced isolated — pre-existing, unrelated) |
| test-verify-deploy-gate-selection.sh | 154,818 | not in top-8 | PASS |
| test-orchestrate-cycle-postflight.sh | 135,228 | 68,089 | PASS |
| test-verify-deploy-gate-selection-crash-net.sh | 102,438 | 148,607 | PASS |
| test-verify-deploy-context-budget.sh | 59,166 | not in top-8 | FAIL |
| test-claude-refresh-matcher.sh | 41,234 | 38,093 | PASS |
| test-gate-cache-equivalence.sh | 543,000 (hints only; excluded live) | 543,000 | n/a — the suite-corpus record's own disposition |

## Honesty notes

- This pass is **contention-contaminated**: five suites in the 100-205s range run markedly
  higher than the 2026-10-15 baseline, plausibly real drift, or (more likely, given the
  system-wide `/proc/stat` fork delta over the same window) contamination from concurrently
  dispatched sibling batteries sharing this machine. Documented honestly rather than presented
  as more precise than it is.
- `test-gate-cache-equivalence.sh`'s own disposition (its 543s isolated cost, whether to keep,
  split, or demote it) is the suite-corpus record's to rule on, not this one's. Cited here only
  as a cost input: it is the single largest cost block in the shell battery and is the suite
  this task's own instrumentation most frequently observes being skipped with
  `(EXPECTED)`-tagged flakiness under concurrent load.
- Two pre-existing defects were found and logged during this measurement, isolated-rerun
  confirmed (not flaky), out of this record's own scope: `test-lint-unit-integration-boundary.sh`
  fails because a deployed test suite has no row in `suite-classification.data` (also present,
  unattributed, in a historical batch-gate log from 2026-11-30, confirming it predates this
  record's work); `test-gate-out-repair-reporting.sh` Case 6b fails because
  `SKILL_VALIDATE_FIXED_FILES` appears to leak or omit paths across repeated calls.
