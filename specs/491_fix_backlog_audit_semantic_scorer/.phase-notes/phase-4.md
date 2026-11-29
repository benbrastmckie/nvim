# Phase 4 Notes — Deploy and close

## Scope confirmation

`git diff --name-only fcccf22f31b65de9bf54b13a797d9c60e8de234e..HEAD -- agent-system/` lists
exactly the four expected files — the Scope Hypothesis holds, no widening needed:
- `agent-system/extensions/core/scripts/audit-task-proposals.sh`
- `agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md`
- `agent-system/extensions/core/index-entries.json`

## Deploy

`timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool timeout raised to 600000) ran
to completion. Result: `RESULT=landed_verify_red` — the deploy itself landed (confirmed below),
but the post-deploy fast-gate sweep flagged one PRE-EXISTING, unrelated failure:
check 24 (`lint-dead-command-recommendations.sh`) reported 99 violations across 30 files, none
of which this task touched (confirmed by diffing the violation list's file paths against this
task's own four-file change set — zero overlap). This is repo-wide lint debt that predates this
task (e.g. `agent-system/extensions/books/commands/book.md`,
`agent-system/extensions/core/context/formats/command-structure.md`, and 28 other files this
task never opened). Recorded in `issues.jsonl` (class: "pre-existing unrelated gate failure
observed", severity minor) rather than investigated or fixed — out of this task's declared
`file_scope` and territory.

## Deployed-copy verification

Direct `diff` of each of this task's three edited files (source-store vs. deployed) reported
IDENTICAL for all three:
- `audit-task-proposals.sh` — identical
- `tests/test-audit-task-proposals.sh` — identical
- `context/patterns/backlog-reconciliation.md` — identical

(`index-entries.json` has no 1:1 deployed counterpart — it feeds the generated
`.claude/context/index.json`; `core`'s `.claude-extensions.json` entry status is `active`, no
longer flagged stale.)

No file under `.claude/**` was hand-edited at any point in this task — every `.claude/**` write
in this task's commits came from `deploy-headless.sh` itself (confirmed: this task's own Edit/
Write calls targeted only `agent-system/**` and `specs/**` paths, per the session's own tool-call
history).

## Scoped touched-path check (post-redeploy)

`bash .claude/scripts/verify-touched.sh --task-dir "<task-dir>" <all four touched paths>` ->
7/7 selected suites passed, now against the FRESH deployed tree. Re-ran
`bash .claude/scripts/tests/test-audit-task-proposals.sh` directly in default mode (no
`CORE_TEST_SUBJECT_MODE` override) to confirm the deployed copy itself, not just the
source-store copy, carries the fix: 24 passed, 0 failed.

## Batch gate deferral

Per the dispatch's Batch Gate Deferral directive, the complete gate set (full `verify-deploy.sh`
sweep) is deferred to the once-per-invocation batch close at the end of this `/orchestrate`
run, not independently run again in this dispatch. The one gate failure surfaced during the
deploy-headless.sh run above (check 24) is pre-existing and unrelated to this task's own
`modified_files`; it is not this task's responsibility to clear before that batch close.

## Follow-up note (not a task, per the dispatch's own instruction)

The post-fix `audit_verdict` blob size in `specs/state.json` is now measurable (the dispatch's
out-of-scope item 2 named this as downstream of this fix). Task 492's precondition — re-measure
verdict volume against the corrected scorer before implementing its consumer-side confirm-contract
work — is now satisfiable: this task's fixtures already demonstrate that the measured false
positives (Fixture F/G shapes) no longer clear threshold, which should materially reduce
non-genuinely-new, non-mechanically-corroborated verdict volume on a live corpus run.
