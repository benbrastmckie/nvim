# Research Report: Task #475

**Task**: 475 - Audit-evidence gate internal --argjson spill bypass
**Started**: 2026-11-30T00:00:00Z
**Completed**: 2026-11-30T00:00:00Z
**Effort**: research
**Dependencies**: 435 (serializing-only file-territory edge; no content dependency)
**Sources/Inputs**: - Codebase (agent-system/extensions/core/scripts/state-write.sh, its test
  suite, git history), empirical isolated-temp-root verification run
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **The defect this task was filed to fix is already fixed in the source store.** Both internal
  jq call sites the dispatch names (the `--dry-run` branch and the live-write branch of the
  audit-evidence gate) already bind the `--audit-verdict` content via `jq --slurpfile`, not
  `--argjson`. The bash variable the dispatch names, `AUDIT_VERDICT_JSON`, no longer exists in
  the script except as a comment documenting the historical bug it replaced.
- The fix landed in commit `614922216` ("orchestrate conclusion: channel (a) direct fixes",
  2026-11-09), five days after this task's description was recorded (2026-11-04,
  per the dispatch's own "Recorded Starting Position"). That commit's message states it was
  independently observed during a live run and verified against a 438KB fixture across
  write-with-match, write-without-match (exit 5), `--audit-override`, and `--dry-run`.
- I independently re-verified the fix empirically in an isolated temp root (the same
  copy-the-script-byte-for-byte pattern the existing test suite uses): an 833KB `--audit-verdict`
  NDJSON file succeeds with exit 0 on both `--dry-run` and a real write, with the matching
  `audit_verdict` field correctly recorded on the new entry.
- A sweep of every remaining internal `--argjson` call site in the script (the allocation
  prefix's literal `[]`, the single allocated project-number scalar, and the pre/post/new
  `active_projects` project-number-array diffs used by the audit gate itself) found no other
  call site that passes an unboundedly large script-constructed value as `--argjson`. The sweep
  the dispatch asked for is complete and finds nothing further to fix.
- **What remains genuinely open**: the regression-test gap. Neither
  `test-state-write-large-payload.sh` nor `test-state-write-spill-names.sh` has any case
  exercising `--audit-verdict` at all (confirmed: `grep -n audit` on both returns zero hits).
  The fix is unlocked by no regression test, so a future edit to the audit-evidence gate could
  silently reintroduce the `--argjson` round-trip with nothing to catch it.
- **Recommendation**: skip source-code changes to `state-write.sh` entirely (there is nothing
  left to fix there) and scope the plan/implementation phase to adding ONE regression test case
  to `test-state-write-large-payload.sh`, following that file's existing Case A-F pattern, that
  constructs an oversized `--audit-verdict` file and asserts both a `--dry-run` and a real write
  succeed against it.

## Context & Scope

The dispatch (`.dispatch/18.md`) describes a defect in `state-write.sh`'s audit-evidence gate:
its own internal jq invocations were said to pass the whole audit verdict as a single
`--argjson` value (`$AUDIT_VERDICT_JSON`), bypassing the transparent spill mechanism the same
script implements for caller-supplied `--argjson`/`--argjson-file` values, and hitting Linux's
`MAX_ARG_STRLEN` (131,072 bytes) ceiling on a large verdict. The dispatch asked for (a)
verification of the defect by reading the source store, (b) a fix at both the live-write and
dry-run call sites, (c) a sweep for other internal call sites with the same shape, and (d) a
regression test in the large-payload suite proving failure before and success after the fix.

Per the dispatch's own "Recorded Starting Position" section, the task description was written
2026-11-04 and is flagged as unverified against current code at run time. That flag turned out
to be load-bearing: the description is stale.

## Findings

### Codebase Patterns

**Current state of `state-write.sh` (read directly from the source store,
`agent-system/extensions/core/scripts/state-write.sh`, 1038 lines):**

- Line 253-260 (comment) and lines 507-541: `AUDIT_VERDICT_NORMALIZED_FILE` is a private
  `mktemp` file, always created (holding literal `[]` when `--audit-verdict` is not given), and
  the normalized verdict JSON is written straight to it via `jq -c -s ... > "$AUDIT_VERDICT_NORMALIZED_FILE"`
  -- never round-tripped through a bash variable.
- Dry-run branch, lines 790-803: binds it via
  `--slurpfile verdicts "$AUDIT_VERDICT_NORMALIZED_FILE"` and dereferences `$verdicts[0][]`.
- Live-write branch, lines 923-936 (coverage check) and 976-1005 (recording): both bind it via
  the same `--slurpfile verdicts "$AUDIT_VERDICT_NORMALIZED_FILE"` / `$verdicts[0][]` pattern.
- The string `AUDIT_VERDICT_JSON` (the variable the dispatch names as the culprit) appears
  exactly once in the file, in a comment at line 258, explicitly describing it as the *historical*
  bug this fix replaced: "...which is what previously hit the argv-length limit when the
  normalized JSON was round-tripped through a bash variable and re-passed via
  `--argjson verdicts "$AUDIT_VERDICT_JSON"`."

**Git history confirms the fix and its timing:**

```
git log -S "AUDIT_VERDICT_NORMALIZED_FILE" -- agent-system/extensions/core/scripts/state-write.sh
=> 614922216 orchestrate conclusion: channel (a) direct fixes   (2026-11-09 12:23:25 -0800)
```

The commit's own message: "state-write.sh: --audit-verdict normalization now flows through a
private temp file bound via jq --slurpfile instead of a bash variable re-passed as --argjson at
three call sites, removing the argv-length failure on large verdict files. Verified against a
438KB fixture: write-with-match, write-without-match (exit 5), --audit-override, and --dry-run
all behave to contract." The diff touches exactly the usage-validation normalization step plus
both call sites the dispatch names (dry-run and live), i.e. three sites total, matching the
commit message's count.

This task's own description was recorded 2026-11-04 (per the dispatch), five days *before* the
fixing commit -- i.e. the description accurately reflected the code at `b5b730454` ("task 312
phase 5: audit-evidence gate inside state-write.sh", 2026-11-03, which introduced the gate with
the `--argjson` bug), but an unrelated "orchestrate conclusion" cleanup pass fixed the same
defect (observed independently, in a different repository per the commit message: "observed
during a live run in BimodalLogic") before this task was ever dispatched for research/plan/
implement.

**Independent empirical re-verification** (isolated temp root, script copied byte-for-byte,
following the existing test suite's own pattern -- no testability hooks added, nothing in the
real `specs/` tree touched):

- Built an 832,902-byte NDJSON verdict file (1200 objects, each carrying 5 verdict sub-objects),
  comfortably larger than both the originally observed 150KB failure and the fix commit's own
  438KB verification fixture.
- `state-write.sh '.active_projects += [...]' --audit-verdict <833KB file> --dry-run` -> exit 0,
  "filter applies cleanly."
- The same call without `--dry-run` -> exit 0, real write succeeded.
- `jq '.active_projects[] | select(.project_number==100) | has("audit_verdict")'` on the
  resulting `state.json` -> `true`: the matched verdict was correctly recorded.

This directly contradicts the dispatch's premise that "a large verdict file... kills the write
with 'Argument list too long'" -- that was true against the code as of `b5b730454`, and is no
longer true against the code as of `614922216` onward (current HEAD).

**Sweep for other internal `--argjson` call sites** (per dispatch scope: "A sweep for other
internal jq invocations in this script passing large script-constructed values as --argjson is
in scope"):

| Line | Call | Value | Bounded? |
|------|------|-------|----------|
| 501 | `--argjson __alloc_archive_raw '[]'` | literal `[]` | yes (constant) |
| 619 | `--argjson __alloc_n "$n"` | one allocated project number | yes (single small integer) |
| 788, 913 | `--argjson pre/post "$AUDIT_*_NUMBERS"` | arrays of `active_projects[].project_number` | bounded by live task count (tens-hundreds of short integers; would need tens of thousands of active tasks to approach the ceiling) |
| 792, 924, 977 | `--argjson newnums "$AUDIT_NEW_NUMBERS*"` | array of *newly introduced* project numbers in this one write | bounded by how many new entries a single write introduces (normally 1, rarely more than a handful) |
| 980 | `--argjson detail_cap 25` | literal constant | yes |

No other call site passes an unboundedly large, script-constructed value as `--argjson`. The
sweep confirms the two sites the dispatch named were the only genuine instances of this bug
class, and both are already fixed.

**Regression-test coverage (the genuinely open item):**

```
grep -n audit agent-system/extensions/core/scripts/test-state-write-large-payload.sh  # 0 hits
grep -n audit agent-system/extensions/core/scripts/test-state-write-spill-names.sh    # 0 hits
```

Both suites follow an isolated-`$TMPROOT` pattern: copy `state-write.sh` and its runtime
dependencies (`task-lock.sh`, `generate-todo.sh`, `deploy-root-guard.sh`,
`lib/common.sh`, `lib/task-lookup-lib.sh`, `lib/project-number-inuse.sh`) byte-for-byte into a
throwaway root, run the real script unmodified against a disposable `specs/state.json`, assert
exit codes and content via `jq`/`diff`, and report `pass()`/`fail()` counts with a final exit
0/1. `test-state-write-large-payload.sh`'s existing Cases A-F already establish every mechanical
piece a new `--audit-verdict` case would need: `gen_payload()` for synthesizing an
oversized-array JSON blob of a target byte length, the `reset_state_json` fixture helper, and
the `(cd "$TMPROOT" || exit 1; "$SW" ... ; echo $? > ...)` subshell-capture idiom used throughout.

### External Resources

Not applicable -- this is a pure codebase-and-git-history question with no external API or
library surface; no web research was performed.

## Recommendations

1. **No further source-store code change to `state-write.sh` is needed.** The fix the dispatch
   asked for already exists at HEAD, at both named call sites, and the sweep found no other
   instance of the bug class to fix.
2. **Scope the plan/implementation phase to a single regression test addition**: one new Case
   (e.g. "Case G") in `test-state-write-large-payload.sh`, built the same way as Cases A/D (an
   oversized JSON fixture via the file's own `gen_payload()` helper or an NDJSON-shaped
   equivalent matching `audit-task-proposals.sh`'s actual emission format), that:
   - constructs a `--audit-verdict` file comfortably over 131,072 bytes (the dispatch's own
     suggested target, >150KB, is sufficient; this report's own verification used 833KB),
   - runs a write that introduces a genuinely new `active_projects` entry whose `project_name`
     matches one `.proposal.id` in the verdict file, confirming exit 0 and that the resulting
     entry carries a correctly-populated `audit_verdict` field, and
   - runs the identical write with `--dry-run` added, confirming exit 0 there too (the gate's
     dry-run polarity, lines 778-811 of the current script).
3. **Do not attempt to reproduce the pre-fix failure inside the test** (e.g. by reverting
   `state-write.sh` to an older commit or hand-rolling a broken copy) merely to satisfy the
   dispatch's literal "failing before, passing after" framing -- the live source-store script
   already passes, and the pre-fix behavior is already documented, byte-for-byte, in commit
   `614922216`'s diff and message. The test's value is as a durable regression guard going
   forward, not as a demonstration of a bug that no longer exists in the tree it will run
   against.
4. This task's own description (and its `proposed_file_scope`, which lists both
   `state-write.sh` and `test-state-write-large-payload.sh`) should be revised at the plan stage
   to reflect that only the second file needs a change.

## Decisions

- Treated the dispatch's "verified by reading the source store" framing as a claim to
  re-verify, not as settled fact, per this task's own "Recorded Starting Position" disclosure
  that the description's claims are unverified against live code at run time. Re-verification
  (both static reading and an empirical isolated-root run) found the claim false against current
  HEAD, though it was almost certainly true at the time the task was filed.
- Performed the sweep for other internal `--argjson` call sites as in-scope per the dispatch,
  and report it as closed with no further findings (see table above), rather than leaving it
  unaddressed.
- Did not attempt to write or modify the regression test myself -- this is a research dispatch;
  the concrete test addition is left to the plan/implementation phase per the recommendation
  above.

## Risks & Mitigations

- **Risk**: a future edit to the audit-evidence gate's jq bindings silently reintroduces the
  `--argjson`-with-bash-variable pattern, since nothing currently fails if it does.
  **Mitigation**: the recommended regression test (Recommendation 2) closes exactly this gap.
- **Risk**: closing this task with "nothing to fix" could read as a non-answer if the
  plan/implementation phase does not carry forward the test-only scope explicitly.
  **Mitigation**: this report's Recommendations section states the narrowed scope explicitly,
  and the `.return-meta.json` for this dispatch records a `claim_invalidations` entry so the
  narrowing is machine-visible, not only in report prose.

## Context Extension Recommendations

None. This finding is task-specific (a since-fixed defect and a residual test gap in one
script); it does not reveal a gap in existing `.claude/context/` documentation.

## Appendix

- Searches/commands used: `git log --oneline -- state-write.sh`; `git log -S
  "AUDIT_VERDICT_NORMALIZED_FILE" -- state-write.sh`; `git show --stat 614922216`; `git show
  614922216 -- state-write.sh`; `grep -n '\-\-argjson ' state-write.sh`; `grep -n audit
  test-state-write-large-payload.sh test-state-write-spill-names.sh`; an isolated-temp-root
  manual run of `state-write.sh` against an 832,902-byte NDJSON `--audit-verdict` fixture
  (`--dry-run` and real write, both exit 0; result verified via `jq`).
- Files read: `agent-system/extensions/core/scripts/state-write.sh` (full, 1038 lines),
  `agent-system/extensions/core/scripts/test-state-write-large-payload.sh` (full, 415 lines).
- Commit referenced: `614922216b2e9c68a330bd0bc0bc2fd9b0f47cd8` ("orchestrate conclusion:
  channel (a) direct fixes").
