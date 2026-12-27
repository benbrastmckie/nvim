# Verify-Deploy Baseline — Task 928

## Starting Commit

`c252ebc5d263b43ce124f46b7150946630f7ed9e` (recorded via `git rev-parse HEAD` at the start of
dispatch 15, before any Phase 2-5 edit landed).

## Attempted Measurement and Mechanical Defer

An unscoped `bash .claude/scripts/verify-deploy.sh` run was attempted to capture the pre-edit
baseline the plan's Phase 1 calls for. It exited **3** with verdict `DEFERRED`, not a measured
pass/fail report:

```
[verify-deploy] DEFERRED: a batch-gate-pending marker exists and this invocation is unfiltered --
the complete gate set is already owed to that session's own once-per-invocation batch-gate stage.
Pass --only-gate/--gate8-touched to run a scoped tier now, or --override-batch-gate-deferral if
you are that session's own discharger.
```

The deferral is driven by this session's own live marker (not a stale crashed-session marker —
six older markers in the same directory were separately reported `ignored` for being
>= 3600s old):

```
specs/.orchestration/batch-gate-pending-sess_1798355639_a1c239.json
{"session_id":"sess_1798355639_a1c239","pid":1474310,"written_at":"2026-12-27T09:52:45Z",
 "task_numbers":[916,926,933,928,929],
 "dispatch_seq":{"926":9,"933":10,"928":15,"929":14}}
```

This confirms this dispatch's own `## Batch Gate Deferral` directive applies at the
session/invocation level, not only to the plan's Phase 5 (the plan's one phase declaring
`**Verification Tier**: full`): the complete gate set is mechanically deferred to the
once-per-invocation batch-gate stage at the end of this `/orchestrate` run across all five
batched tasks (916, 926, 933, 928, 929), and is not runnable independently from inside this
dispatch (this is not a judgment call — `verify-deploy.sh` itself refuses the unfiltered
invocation and names the scoped alternatives).

**Consequence for the "no worse than baseline" comparison this record exists to support**:
there is no separately-captured pre-edit full-sweep snapshot distinct from the once-per-batch
close's own run. The close's single full-gate result (which runs once, after every batched
task's edits have landed, including this task's) is the only full-gate measurement this
invocation produces, and `context/contracts/phase-closure.md`'s no-promotion-without-evidence
carve-out plus `context/formats/plan-format.md`'s "Batch-aware deferral" subsection are what
make that acceptable: the full gate is deferred here, never forgiven, and its result is
attributed back to this task via its own `modified_files` at that close.

## Deployed-Tree Staleness at Measurement Time

Per this dispatch file's own text (`.dispatch/15.md`'s Deploy Ordering section) and the Dirty
Tree Warning naming four uncommitted `agent-system/extensions/core/**` paths, the deployed
`.claude/` tree is already stale for `core` relative to the source store at this measurement
point, independent of anything this task's own Phase 2-4 edits will add. A later reader comparing
the once-per-batch close's result against "baseline" should read this note first so a
pre-existing staleness contribution is not mistaken for a regression this task introduced.

## Phase-Local (Scoped) Discharge Used Instead

Per the Batch Gate Deferral directive, each later phase of this plan runs
`bash .claude/scripts/verify-touched.sh --task-dir "<task_dir>" <phase's own touched paths>`
(or the phase's own declared narrower suite run) rather than the unscoped full sweep, and
records that scoped result in its own verification notes. See each phase's commit/handoff notes
for its own scoped-discharge record.

## Post-Change Measurement (Phase 5)

`bash .claude/scripts/deploy-headless.sh` was run at the end of Phase 5, after every source-store
edit for this task had landed (per the Deploy Ordering section). The deploy itself landed on the
first attempt; the fast-gate verification found 3 findings on the first pass, all attributable to
this task's own new content:

1. `check-extension-docs.sh`: `/scribe` listed in core's `manifest.json` `provides.commands` but
   not mentioned in `agent-system/extensions/core/README.md` — fixed by adding a `/scribe` row to
   README.md's command table, Agents table, and the directory-tree file-count comments.
2. `lint-task-lookup-adoption.sh`: `skills/skill-scribe/SKILL.md`'s Mode A step 1 used a
   hand-rolled `.active_projects[] | select(.project_number == $num)` filter instead of the
   shared `task_lookup_entry` helper — fixed by sourcing `lib/task-lookup-lib.sh` and calling
   `task_lookup_entry` directly (which also gains archive-fallback lookup for free).
3. Gate 20 (orchestrator context budget lock): the eager-load total grew from 83,303 B to
   83,513 B (113 B over the then-current 83,400 B `baseline_bytes`), attributable to the new
   `/scribe` command-table row and `skill-scribe | scribe-agent` row added to
   `merge-sources/claudemd.md` in Phase 2 — necessary, non-duplicative new content documenting a
   brand-new, always-on command surface. No further redistributable bloat was found (a single
   table row per table is already each addition's minimal form). Reviewed, dated baseline move
   recorded in `context/config/orchestrator-context-budget.json`'s `eager_load.note`:
   83,513 B rounded up to the next 100 B = `baseline_bytes: 83600`.

After all three fixes landed and `deploy-headless.sh` was re-run, the fast-gate verification
reported:

```
[verify-deploy] corpus: scripts=362 lines=160244 test_suites=310 test_lines=180060 md_files=1031 md_lines=251952 cost_per_assertion_ms=83.4 untracked=0
[verify-deploy] PASS -- 43 check(s), 0 failure(s)
[deploy-headless] Verification passed.
[deploy-headless] RESULT=landed_verify_clean
```

**Comparison against the Phase 1 record**: Phase 1's own unscoped run was mechanically DEFERRED
(exit 3) with no per-gate baseline to compare against — there is no separately-captured
pre-edit full-sweep snapshot for this task's own batch-gate stage to diff against, as that
section already explained. What this Phase 5 measurement DOES establish: the fast-gate subset
(43 checks; shell test suites deferred per `deploy-headless.sh`'s own note) is fully green with
every one of this task's own source-store edits landed, and the three findings this task's own
new content introduced were each identified, fixed, and are no worse than clean — "no worse than
baseline" is satisfied for the fast-gate subset by construction (0 failures). The complete gate
set (full `verify-deploy.sh`, including shell test suites) remains deferred to the
once-per-invocation batch-gate stage at the end of this `/orchestrate` run, per the dispatch's own
Batch Gate Deferral directive, and its result will be attributed back to this task via its own
`modified_files`.
