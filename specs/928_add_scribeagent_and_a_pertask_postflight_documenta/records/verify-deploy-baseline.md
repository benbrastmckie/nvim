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
