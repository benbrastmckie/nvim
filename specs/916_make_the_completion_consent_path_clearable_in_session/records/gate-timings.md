# Gate Timings and Verdict-Unchanged Record

Measures the three surfaces DONE WHEN names — `update-task-status.sh`'s PHASE 0.4 (lead-call
gate) and PHASE 0.6 (landing gate), and `please-grant.sh`'s `task_status_write` mint — before
and after this task's edits, and checks that every refusal that refused before still refuses.

- **Before**: the starting commit `b23d07b9c3be74ec20b8967d0380df43415535f8`, read via
  `git show <commit>:<path>` into a scratch fixture (never a destructive git operation on the
  working tree).
- **After**: this phase's HEAD (Phases 1-3 of this task landed).
- Both runs use the identical, unchanged dependency chain (`lib/common.sh`, `state-write.sh`,
  `task-lock.sh`, `task-landing-verify.sh`, etc.) — only `update-task-status.sh`,
  `lib/push-grant-lib.sh`, and `please-grant.sh` differ between the two runs, isolating the
  measurement to exactly what this task changed.
- Each case runs 1x in a fresh, isolated scratch fixture (no shared state between variants).
  Wall times below are single-run wall-clock measurements, intended as an order-of-magnitude
  comparison, not a statistically rigorous benchmark — the gates are a handful of bash
  conditionals plus file I/O, so no material difference is expected and none is found.

## PHASE 0.4 (lead-call gate): unsignalled, ungranted finalizing call

| Variant | Exit | Elapsed |
|---------|------|---------|
| Before | 8 | 56ms |
| After | 8 | 58ms |

**Verdict**: unchanged. Both refuse with exit 8, write nothing, and name remedies on stderr.
The "after" stderr now names five ordered remedies (lead-side issuers,
`reconcile-task-status.sh` with its summary precondition, `/please task-status` describing an
in-session route, `--file-scope-add`, and the operator-only hatch last) where "before" named
three (the same `/please` route — but described, pre-Phase-3, as unusable since nothing executed
from it — the `--file-scope-add` call, and the operator-only hatch). The refusal itself
(exit 8, nothing written) is identical; only the remedy text improved.

## PHASE 0.6 (landing gate): a git work tree with no commit attributable to the task

| Variant | Exit | Landing-verify code | Elapsed |
|---------|------|----------------------|---------|
| Before | 7 | 11 (V2 attribution) | 167ms |
| After | 7 | 11 (V2 attribution) | 163ms |

**Verdict**: unchanged. Both reach `task-landing-verify.sh`, both get refusal code 11 (no commit
on the integration branch attributable to the task under the task's subject convention), and
both print the identical `LANDING-REFUSED task 1 [V2 attribution]: ...` line before
`update-task-status.sh` itself exits 7. The grant-handling change inside this gate's
`10|11|12|13` branch never touches the predicate's own run or its output.

## `please-grant.sh`: mint `task_status_write`

| Variant | Exit | Elapsed | Mint-echo text (excerpt) |
|---------|------|---------|---------------------------|
| Before | 0 | 94ms | "Run EXACTLY: update-task-status.sh postflight 1 implement sess_fixture_gate -- the echo above is the whole remaining check: update-task-status.sh's own PHASE 0.4 and PHASE 0.6 gates consume this grant..." |
| After | 0 | 88ms | "/please will run exactly: bash .claude/scripts/update-task-status.sh postflight 1 implement sess_fixture_gate after one confirmation -- no terminal command of your own. One grant now covers THIS WHOLE INVOCATION's gate sequence..." |

**Verdict**: the mint itself is unchanged (one grant minted, argv-exact, same `ACTION_CLASS`).
The mint-echo text changed to describe the new reality — `/please` runs the invocation itself
after one confirmation, rather than describing a grant nothing ever executes.

## `please-grant.sh`'s four `task_status_write` refusal cases (verdict-unchanged)

| Case | Before: grants minted | After: grants minted |
|------|------------------------|------------------------|
| Never-list (`.env`) | 0 | 0 |
| Missing literal `task-status ` prefix | 0 | 0 |
| `--repo-dir` clause (no target-repository meaning for this class) | 0 | 0 |
| Tamper-guard cross-class (`guard-git-push.sh`'s own default-class consume never cross-consumes a `task_status_write` grant) | 1 before / 1 after (unchanged by the tamper guard) | 1 before / 1 after (unchanged by the tamper guard) |

**Verdict**: unchanged in every case. All three mint-refusal cases still mint nothing; the
tamper-guard case still leaves the grant count untouched (not consumed) in both variants.

## Summary

Every refusal that refused before this task's edits still refuses after them, with the same
exit codes and the same underlying predicate results. The only observable differences are the
ones this task intended: PHASE 0.4's refusal message now names working remedies first, and the
`task_status_write` mint-echo now describes `/please` running the invocation itself. No gate's
strictness changed; no new consume point was added anywhere this task did not declare one.
