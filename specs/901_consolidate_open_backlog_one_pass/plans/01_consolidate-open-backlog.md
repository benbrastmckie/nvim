# Implementation Plan: Task #901

- **Task**: 901 - Consolidate the open backlog in one pass: merge clusters, hold dormant work, shorten every record
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None in `dependencies`. Runs alongside 868, 900, 902 and 903, which this pass never writes. Runtime precondition for the rest of Phase 2 only: task 900's implement lock is released (see Decision 7).
- **Research Inputs**: specs/901_consolidate_open_backlog_one_pass/reports/01_consolidate-open-backlog.md; specs/901_consolidate_open_backlog_one_pass/reports/01_consolidation-map.json; revision input: specs/901_consolidate_open_backlog_one_pass/handoffs/phase-2-handoff-20261218T083827Z.md
- **Reports Integrated**: 01_consolidate-open-backlog.md, 01_consolidation-map.json
- **Artifacts**: plans/01_consolidate-open-backlog.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

92 tasks are open and 87 of them are in scope. The pass rewrites 34 surviving records, archives 53 constituents through the abandon path, holds the clusters whose worth is the operator's call, and repairs the milestone batches that name an archived task. Every write goes through `state-write.sh`, `update-task-status.sh` or the abandon mode; nothing is hand-edited. Done when `validate-state.sh` passes, a verdict table accounts for every task open at the start, and the open count and median description length are reported before and after.

### Research Integration

The report's proposal is adopted whole: 34 groups in `reports/01_consolidation-map.json`, the per-constituent acceptance lines under its "The proposal" heading, the rehearsed filters in its Appendix. Two things in this plan differ from the report's recommended steps, both recorded under Decisions: the milestone repair runs before the archive moves, and four held constituents are unheld immediately before they are archived, because the abandon mode's gate-in refuses a held task.

Figures re-derived at plan time against live state (all match the report): 92 open, 81 meta, median 4,394 (middle pair 4,380 and 4,408), longest 20,415, 84 over 2,500, 506,699 characters in total, 136 edges, 7 held (342, 498, 670, 671, 672, 674, 686). The map covers all 92 ids with none missing, extra or duplicated. None of the 12 records due a creation verdict has `route_verdict` or `route_verdict_usage`. 18 constituent directories exist and 5 hold a tracked file.

### Revision (blocker, dispatch 12)

Phase 2 stopped with six constituents still open: 561, 769, 895, 876, 842 (not_started) and 686 (held). The abandon path's gate-in sources `command-gate-in.sh`, which mints a fresh session id per call, so `task-lock.sh acquire` treats the orchestrate session's implement locks as foreign and refuses any `file_scope` overlap; the same-session bypass never applies. The condition is temporary: a sibling's implement lock is released at that sibling's implement postflight. This revision changes only the unfinished part of Phase 2 and the start of Phase 3:

- Phase 2's two unfinished archive bullets become one lock-gated step for the six, with a per-task `task-lock.sh check` precondition, a fixed order (686 last), and a stop rule that returns partial without forcing.
- Measured at revision time (`task-lock.sh check N`, 2026-12-18T08:45Z): task 868's lock is gone (868 is `partial`); all six are now refused only by task 900's lock, each on a different overlap path (561 `core/context/contracts/batch-gate-stage.md`, 769 `__WHOLE_TREE__`, 895 `.claude-extensions.json`, 876 `core/scripts/tests/run-all.sh`, 842 `core/scripts/tests/suite-cost-hints.txt`, 686 `core/manifest.json`). Nothing of the six can move until 900's lock releases.
- Phase 3 gains the handoff's regeneration steps (`build-table.py`, `row-notes.json` cleanup) and its discharge command set.

Phase 1 and every completed Phase 2 item are unchanged.

### Prior Plan Reference

This file, revised in place. No earlier plan for this task.

### Roadmap Alignment

Task 901 sits in M8, Batch 1 ("Filed together: slow-suite tier, backlog consolidation, cause-based intake, smaller /meta"). The pass also rewrites batch membership in M22, M17, M4, M27, M7, M18, M14 and M13 through `roadmap_milestones` in state; `specs/ROADMAP.md` re-renders on its own. No phase regenerates the roadmap by hand. Follow-up for `/roadmap`, not done here: four gate clauses end up carried by a record in a different milestone (M4's generated-path clause on 880, M18's `--deep` clause on 593, M27's solving-site clause on 883, M22's eager-load clause met with 769 abandoned).

## Goals & Non-Goals

**Goals**:
- 34 surviving records, each stating what and why, edit targets, what it carries from each archived constituent, measured facts, and done-when.
- 53 records archived through the abandon path with an `abandon_reason` naming the survivor or the measurement.
- 8 held records: 862, 880, 858, 530, 529 newly; 670 and 342 with a replaced reason; 498 unchanged.
- 9 dependency edges left on open tasks, 6 of them in scope.
- 12 creation-set route verdicts.
- A verdict table for every task open at the start.

**Non-Goals**:
- Any write to 868, 900, 902, 903 or a completed task.
- Building anything a surviving record describes.
- Changing `active_topics`. Survivors keep their own topic. `solver-extension` is left with no open task, but archived records still carry it, so it is not orphaned and `manage-topics.sh remove` does not apply.
- A `/roadmap` pass over goals, aims or gates.
- Fixing `test-batch-admission-lib.sh`, which task 877 owns.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A constituent's acceptance condition is dropped in a rewrite | H | M | Drafts are written to a file and gated before any state write: every member number must appear in its survivor's text. Constituents stay live until Phase 2. The archive keeps each full original. |
| A survivor's original text is lost | M | L | Phase 1 saves all 34 originals to `drafts/pre-pass-survivors.json` before the first write. |
| An archived constituent in a batch reads as done and advances its milestone | M | H if repair ran last | The batch repair is the first write of Phase 2, before any archive move. |
| The abandon gate-in refuses a held constituent | M | Certain (read from `command-gate-in.sh`'s hold arm) | Unhold and abandon in the same Bash call for 671, 672, 674, 686. On any failure after the unhold, re-hold at once with the original reason. |
| A sibling writes `specs/state.json` between two writes | L | H | Every write goes through `state-write.sh`, which re-reads under the mutex. Filters select by `project_number` and never assign `.active_projects` wholesale. |
| 53 abandon iterations exceed one foreground call | M | M | Chunks of at most 6 per Bash call, no backgrounding. |
| A sibling's implement lock refuses the abandon gate-in on a `file_scope` overlap | M | Certain while 900 implements (measured: all six remaining refused) | Lock-gated step in Phase 2: check each id first, archive only the clean ones, stop partial on the rest (Decisions 7, 8). |
| The backstop hook blocks a command | L | M | It refuses any Bash command that writes a `state.json`-shaped path while mentioning `active_projects` [CARRIED-UNVERIFIED: research report, "Three mechanical limits"]. Read state with `jq`; write only through the sanctioned scripts. |
| Rewrites run long and the median target is missed | M | M | Lengths are checked in the drafts file, where shortening is free. |
| Held records now lead M22's roster | L | Certain | Directed by rule 2 of the task description. Stated in the summary so the operator sees it. |

## Decisions

1. **Milestone repair before archive, not after.** The report rehearsed archive, hold, repair. The repair filter takes the archived ids and the survivor map as arguments and reads nothing the archive step changes, so the two orders reach the same final state. Repair-first removes the window in which a regenerated roadmap counts an archived constituent as a finished batch member [CARRIED-UNVERIFIED: research report, "How the roadmap reads an archived member"]. At plan time the filter's expected result was checked by hand against live batches for M22 and M7 and matches the report's table.
2. **Unhold the four held constituents immediately before archiving them.** `task-abandon-mode.md` opens with `command-gate-in.sh`, which aborts on a held task. The task description directs both that these records become one held record and that constituents go through the abandon path. Survivor 670 carries the hold throughout; `unhold` also deletes the three hold fields, which removes the archive warnings the report planned to avoid by hand.
3. **Drafts go to a file first.** 34 rewrites from about 500,000 characters of source will not fit one context. `drafts/survivors.json` makes the work resumable, lets lengths and carried-member mentions be checked before any state write, and turns the apply step into a loop.
4. **The as-executed table is `reports/01_verdict-table-as-executed.md`.** It shares round 01 with the research report and its map, so `next_artifact_number` does not move.
5. **808 keeps its description.** It is partial with a live plan written against that text. Only its dead edges are dropped; it is listed among the records over 2,500 characters with that reason.
6. **No topic changes.** See Non-Goals.
7. **Wait for the sibling lock; no workaround.** The six are archived only once `task-lock.sh check N` prints no "acquire would ABORT" note for them. Rejected: clearing or narrowing a constituent's `file_scope` to slip past the overlap check (it rewrites the record that goes to the archive and loses its scope); skipping `command-gate-in.sh` (the abandon mode's own contract); passing the orchestrate session id into the abandon path to obtain the same-session bypass (impersonates another dispatch's lock ownership); `task-lock.sh` override or reap of a fresh foreign lock. Each trades a recoverable wait for a lock-safety breach.
8. **A still-locked constituent ends the dispatch, not the pass.** If the precondition fails for any of the six, archive the ones that pass, leave the rest untouched, and return `partial` with a blocker naming task 900's implement lock and the failing ids. The orchestrator re-dispatches after 900's postflight. 686 is never unheld unless its own check is clean, so no unhold and re-hold is spent on a refusal.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

Phases within the same wave can execute in parallel.

Survivor table, from the map (an empty Absorbs cell means shortened only):

| Survivor | Absorbs | Route | Edge to | Hold |
|---|---|---|---|---|
| 552 | 561, 454, 641, 642 | light_plan | | |
| 840 | 754, 755, 851 | phased_plan | | |
| 845 | 867 | | 840 | |
| 862 | 857, 863, 864, 865, 882 | | | new |
| 880 | 866, 655 | | 862 | new |
| 858 | 859, 899 | | | new |
| 888 | 889, 890 | light_plan | | |
| 891 | 892, 893, 894, 895 | phased_plan | 888 | |
| 593 | 594, 595, 596, 824, 566 | light_plan | | |
| 533 | 544, 550 | phased_plan | | |
| 540 | 576 | implement_direct | 533 | |
| 883 | 874, 844, 822 | phased_plan | 887 | |
| 670 | 671, 672, 674, 686 | | | reason replaced |
| 342 | 384 | | | reason replaced |
| 530 | 728, 729 | | | new |
| 718 | 719, 720, 721, 722, 801 | | | |
| 877 | 875, 876, 849 | light_plan | | |
| 815 | 817 | | | |
| 898 | 842 | | 900 | |
| 896 | 897 | | | |
| 529 | | | | new |
| 437, 813, 833 | | light_plan | | |
| 546, 640, 679, 775, 798, 808, 818, 830, 887 | | | | |
| 498 | | | | unchanged |

### Phase 1: Baseline, survivor drafts, survivor writes and holds [COMPLETED]

**Goal**: All 34 surviving records carry their final text, scope, edges, route and hold while every constituent is still live.

**Tasks**:
- [x] Re-measure the baseline: open ids, meta count, median, longest, count over 2,500, total characters, edge count, held ids. Open means `.active_projects[] | select(.status == "completed" | not)`. Save the id list and the figures as the "Before" block of `reports/01_verdict-table-as-executed.md`. *(completed: 92 open, 81 meta, median 4,394, 136 edges, 7 held; all equal the plan-time figures)*
- [x] Reconcile against the map. An open id the map does not name was created after it: add it to the table as "left alone, created after the map" and do not write it. A map id no longer open is dropped from the pass and noted. Confirm 868, 900, 902, 903 appear only under `left_alone`. *(completed: no id missing, extra or duplicated)*
- [x] Save the 34 survivors' current `title`, `description`, `file_scope`, `dependencies` and `dependency_rationale` to `drafts/pre-pass-survivors.json`. *(completed)*
- [x] Draft the survivors into `drafts/survivors.json`, one group at a time, appending after each group. Each entry: `survivor`, `title`, `description`, `file_scope`, `dependencies`, `dependency_rationale`, `route_verdict` (or null), `hold_reason` (or null). Read each constituent's full acceptance block with the report's Appendix recipe and check the report's condensed line against it before carrying it. *(deviation: altered — all seven of 655's superseded-scope entries dropped from 880, per 655's own text; otherwise completed, 34 drafts)*
  - Description shape: what and why in two or three sentences; edit targets; a "Carries" line or two per archived constituent, naming its number and its acceptance condition; measured facts that cannot be re-derived, keeping each `CARRIED-UNVERIFIED` flag and its source; done-when.
  - Leave out: the source-store paragraph, the two deliverable rules, origin and migration narrative, backlog-audit results, territory notes.
  - Aim under 2,500 characters. A survivor that cannot fit is kept as short as its carried conditions allow and listed in the table with the reason.
  - `file_scope`: the group's union, deduplicated; drop an entry only where the report's premises table refutes it (655's superseded commit scripts).
  - `dependencies`: exactly the map's `edges`. `dependency_rationale`: one key per kept edge, `{kind: "semantic", consumes: "..."}`, nothing else.
  - `route_verdict`: `{verdict, rationale, evidence[]}` where the map gives a route. 640 and 808 keep the verdict they have.
  - 679 and 808 keep their description; 498 is shortened but its hold is not touched.
- [x] Gate the drafts file before any state write: it parses; it has 34 entries whose survivor set equals the map's; every member number of each group appears in that survivor's description; `dependencies` equals the map's `edges`; rationale keys equal `dependencies`; print every description length and the projected median over the post-pass open set. *(completed: gate PASS, projected median 2,491; output in drafts/gate-output.txt)*
- [x] Apply: one `state-write.sh` call per survivor, values read from the drafts file, using the report's Appendix "Survivor rewrite" filter. Add the two route assignments and `--route-verdict-creation=<json>` only where `route_verdict` is non-null. Put `--regen-todo` on the last call only. *(completed: 34 calls, all exit 0)*
- [x] Hold 862, 880, 858, 530, 529 with `update-task-status.sh preflight N hold "$SID" --hold-reason="..."`, reasons from the map's `hold_reason`. For 670 and 342, run the same call with `--dry-run` first, then for real, to replace the reason. *(completed: re-hold replaced the reason and kept prior_status, as read from the script)*
- [x] Read back from live state: for each survivor, description length, `dependencies`, `route_verdict.verdict`, `status`; for 670 and 342, that `prior_status` is still `not_started`. *(completed: 34 of 34 match their drafts)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: 92 open ids, 34 survivors, 12 creation verdicts (1 `implement_direct`, 7 `light_plan`, 4 `phased_plan`), 5 new holds and 2 replaced reasons. Confirm by the baseline query and the map-coverage set difference in the first two tasks; the plan-time run of both matched. That a re-hold replaces `hold_reason` and keeps `prior_status` was read from the script, not run [CARRIED-UNVERIFIED: research report, write-surfaces table]: the `--dry-run` confirms it, and if it does not hold, leave the old reason in place and say so in the table.

**Tier Justification**: `bash .claude/scripts/validate-state.sh --deep specs/state.json` (exit 0, `Failed: 0`) is the check that reads the edited records; the suite selector, run once over this phase's paths, returns only script suites that run against fixtures, and this phase edits no script, so no suite is claimed.

**Files to modify**:
- `specs/state.json` - 34 survivor records rewritten, 7 holds set
- `specs/TODO.md` - regenerated
- `specs/ROADMAP.md` - regenerated
- `specs/901_consolidate_open_backlog_one_pass/drafts/pre-pass-survivors.json` - new, the 34 originals
- `specs/901_consolidate_open_backlog_one_pass/drafts/survivors.json` - new, the 34 drafts
- `specs/901_consolidate_open_backlog_one_pass/reports/01_verdict-table-as-executed.md` - new, "Before" block

**Verification**:
- `validate-state.sh --deep specs/state.json` exits 0 with `Failed: 0` and at most 19 warnings (plan-time baseline below).
- The drafts gate passes and its output is kept in the phase notes.
- Live read-back: all 34 survivors match their draft; held set is {342, 498, 529, 530, 670, 858, 862, 880} plus the four constituents still held (671, 672, 674, 686).
- Open count is unchanged from the baseline: nothing is archived yet.
- 868, 900, 902 and 903: `title`, `description`, `dependencies` and `file_scope` equal their baseline values.

---

### Phase 2: Milestone batch repair, then archive the 53 constituents [COMPLETED]

**Goal**: No batch names a record about to be archived, and the 52 merged constituents and 769 are in the archive with a reason.

**Tasks**:
- [x] Repair the batches in one `state-write.sh` call with the report's Appendix "Milestone repair" filter (`$gone` is the 53 ids, `$surv` maps each merged id to its survivor; 769 maps to nothing). A second small filter, keyed on milestone id and the batch's first task id, sets the batch descriptions from the report's table and deletes `rationale` on each changed batch. `--regen-todo` on the second. *(completed)*
- [x] Compare the result with the expected table: M22 {749, 879, 862, 881, 880} {840} {858}; M17 {552}; M4 {833}; M27 {812, 883}; M7 {533, 540, 529} {593}; M18 {745, 559, 480, 640, 757}; M14 {530, 342}; M13 {718}. No other milestone changes. *(completed: all eight milestones equal the expected table)*
- [x] Before moving a directory with a tracked file (544, 655, 754, 769, 859), search tracked files for its directory name. A hit outside `specs/state.json`, `specs/TODO.md` and the directory itself is listed in the table as a follow-up and not edited here. *(completed: one outside hit, six files under specs/archive/772_* citing the 769 directory; listed as a follow-up)*
- [x] Canary: archive one directory-less constituent alone (561) by `task-abandon-mode.md`, exactly: source `command-gate-in.sh N abandon`; read the task JSON and set `abandon_reason` on it ("Merged into 552: ..."); archive write through `--state-file specs/archive/state.json`; live delete with `--regen-todo`; directory move. Then release what gate-in took: `task-lock.sh release N "$SESSION_ID"` and `task-lock.sh session-release "$SESSION_ID"`, both non-fatal. Inspect: the archive entry has `status: "abandoned"`, `abandoned`, `abandon_reason`; the id is gone from `active_projects`; no `specs/561_*` directory remains; time the iteration. *(deviation: altered — canary ran on 454; 561 is refused at gate-in by task 900's lock)*
- [x] Archive the remaining 47 non-held constituents and 769 the same way, at most 6 per foreground Bash call. `abandon_reason` is "Merged into N: <the table's ground>" or, for 769, the gate-20 measurement from the map's `abandon_on_premise`. *(partial: 44 archived; 561, 769, 895, 876, 842 refused at gate-in by sibling locks and moved to the lock-gated step below)*
- [x] Archive 671, 672, 674, 686: for each, `update-task-status.sh preflight N unhold "$SID"` and then the abandon steps in the same Bash call. Confirm the JSON being archived carries none of `hold_reason`, `held_at`, `prior_status`; delete any that remains before the archive write. If a step fails after the unhold, re-hold that record at once with its original reason and stop. *(partial: 671, 672, 674 archived; 686 refused at gate-in after its unhold and re-held with its original reason, moved to the lock-gated step below)*
- [x] **Lock-gated: archive the six remaining constituents (561, 769, 895, 876, 842, 686).** *(deviation: altered — dispatch 17 archived 876 and 842 at once, then waited 16 minutes in two bounded foreground calls for task 868's implement lock, which had replaced task 900's as the blocker, and archived 561, 769, 895 and 686 once every check was clean)*
  - Precondition, per id: `bash .claude/scripts/task-lock.sh check N` prints no "acquire would ABORT" note. At revision time every one of the six fails it on task 900's implement lock; 868's lock is already released. Also confirm each id is still open and that 686 is still held.
  - For each of 561, 769, 895, 876, 842 whose check is clean: `bash specs/901_consolidate_open_backlog_one_pass/drafts/tools/abandon.sh N`. It runs `task-abandon-mode.md` exactly (gate-in, `abandon_reason` from the map, archive write, live delete with `--regen-todo`, directory move, lock and session release) and prints `OK N -> archive` or `FAIL N: <step>`. About 14 s each; all six fit one foreground call.
  - Last, only if its check is clean: `bash specs/901_consolidate_open_backlog_one_pass/drafts/tools/abandon.sh 686 --unhold`. The script unholds, archives without the hold fields, and re-holds with the original reason on any later failure.
  - Any id whose check is not clean, or that prints `FAIL`: leave it, do not retry inside the dispatch, and apply Decision 8 (return `partial`, blocker names task 900's implement lock and the ids). Never use the workarounds Decision 7 rejects.
  - 769's directory holds a tracked `.return-meta.json`: put its old path `specs/769_gate20_eager_load_budget_over_baseline/.return-meta.json` and new path under `specs/archive/` in the phase commit's `files_touched`.
- [x] Read back all 53: none is in `active_projects`; all 53 are in the archive's `completed_projects` as abandoned with a non-empty `abandon_reason` and no `hold_reason`, `held_at` or `prior_status`; no top-level `specs/<NNN>_*` directory remains for any of them; the five tracked files exist at their archive paths. *(completed: all 53 pass, 2026-12-18T10:32Z)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: 53 archive moves, 47 done at the stop and 6 left behind task 900's lock; 18 constituent directories exist, 13 empty and 5 with one tracked file each (measured at plan time); 8 milestones change. Each iteration takes about 12 to 15 s [CARRIED-UNVERIFIED: research report measured about 12 s per `--regen-todo`; gate-in adds a lock acquire and a freshness check]: the canary's timing sets the chunk size, never above 6. Gate-in creates a `.lock/` under the task directory and one session-registry entry per call (read from `command-gate-in.sh`): the canary confirms both are released.

**Tier Justification**: `bash .claude/scripts/validate-state.sh --deep specs/state.json` and `bash .claude/scripts/validate-state.sh --archive specs/archive/state.json` (each exit 0, `Failed: 0`) read both edited files; the suite selector, run once over this phase's paths, returns only script suites that run against fixtures, and this phase edits no script, so no suite is claimed.

**Files to modify**:
- `specs/state.json` - batches repaired, 53 records removed
- `specs/archive/state.json` - 53 abandoned entries added
- `specs/TODO.md` - regenerated
- `specs/ROADMAP.md` - regenerated
- `specs/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md` - moved out
- `specs/archive/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md` - moved in
- `specs/859_promote_command_for_goals_milestones_and_tasks/reports/00_seed-promote-design.md` - moved out
- `specs/archive/859_promote_command_for_goals_milestones_and_tasks/reports/00_seed-promote-design.md` - moved in
- `specs/655_branch_aware_orchestration_and_squash_landing/.return-meta.json` - moved out
- `specs/archive/655_branch_aware_orchestration_and_squash_landing/.return-meta.json` - moved in
- `specs/754_please_grant_merge_and_remote_write_operations/.return-meta.json` - moved out
- `specs/archive/754_please_grant_merge_and_remote_write_operations/.return-meta.json` - moved in
- `specs/769_gate20_eager_load_budget_over_baseline/.return-meta.json` - moved out
- `specs/archive/769_gate20_eager_load_budget_over_baseline/.return-meta.json` - moved in

**Verification**:
- `validate-state.sh --deep specs/state.json` exits 0 with `Failed: 0`; Check 13 reports no abandoned member, no empty batch and no id in two batches.
- `validate-state.sh --archive specs/archive/state.json` exits 0 with `Failed: 0`, and no Check A5 warning names `hold_reason`, `held_at` or `prior_status`.
- The read-back task passes for all 53 ids.
- No open task is held that was not held after Phase 1, and none of 671, 672, 674, 686 is open.

---

### Phase 3: Validate, measure and write the verdict table [COMPLETED]

**Goal**: The pass is shown complete against the task's done-when, with before and after figures and a disposition for every task open at the start.

**Tasks**:
- [x] Regenerate the table from live state: `python3 specs/901_consolidate_open_backlog_one_pass/drafts/tools/build-table.py`. Expect "rows: 92 equals baseline set: True", 39 open, median 2,491, 8 held, 9 edges, no pending rows. Then delete the "Refused at gate-in" notes for the six in `drafts/tools/row-notes.json` (keys under `rows`, and `_pending`), re-run the script, and correct the tense of the gate-collision follow-up bullet. *(completed: rows 92, equal to the baseline set; 37 open, median 2,491, 8 held, 9 edges, no pending rows. 37 and not 39 because 868 and 900 completed on their own during the pass)*
- [x] Run `validate-state.sh`, `validate-state.sh --deep` and `validate-state.sh --archive`; record exit status, failures and warnings for each beside the plan-time baseline. *(completed: all three exit 0 with 0 failed; 11, 11 and 14 warnings)*
- [x] Check for dangling edges: every `dependencies` entry on an open task names a task that is open. List the edges; the expected set is 845 to 840, 880 to 862, 891 to 888, 540 to 533, 883 to 887, 898 to 900, 902 to 868, 903 to 902, 868 to 852 (the last is on a task left alone and is not this pass's to change). *(deviation: altered — nine edges, but 868 to 852 left the set when 868 completed and 901 to 900 was added by the orchestration; 898 to 900, 901 to 900 and 902 to 868 name completed, unarchived tasks and are discharged, so no write was made)*
- [x] Measure the "After" figures with the same query as the baseline: open count, meta count, median, longest, the list of records over 2,500 with a reason each, total characters, edge count, held ids. *(completed)*
- [x] Write `reports/01_verdict-table-as-executed.md`: Before and After blocks; one row per task open at the start with its disposition (kept, merged into N, held, abandoned, left alone) and a one-line ground, as executed and not as proposed; any deviation from the map; the follow-ups below. *(completed)*
- [x] Check the table's completeness against the saved baseline id list, not against the map: the set of ids in the table's first column equals the baseline set. *(completed)*
- [x] Confirm `specs/TODO.md` has no entry for an archived id and `specs/ROADMAP.md` names none in a batch. *(completed)*
- [x] Record the follow-ups in the summary: the `/roadmap` pass for the four gate clauses; held records now lead M22; `solver-extension` has no open task; any tracked reference to a moved directory found in Phase 2; any survivor over 2,500 characters. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: Entered only after Phase 2's read-back passes for all 53. 39 open with 901 still counted, 8 held, 9 edges, 11 `--deep` warnings [CARRIED-UNVERIFIED: research report, rehearsal on sandbox copies]. These are expectations, not criteria: report what is measured, and explain any difference from them in the table.

**Files to modify**:
- `specs/901_consolidate_open_backlog_one_pass/reports/01_verdict-table-as-executed.md` - completed
- `specs/state.json` - only if a validation finding needs a corrective write
- `specs/TODO.md` - regenerated if state is written
- `specs/ROADMAP.md` - regenerated if state is written

**Verification**:
- `validate-state.sh` and `validate-state.sh --deep` on `specs/state.json` exit 0 with `Failed: 0` and no more than 19 warnings; `validate-state.sh --archive` exits 0 with `Failed: 0`.
- The table's id set equals the Phase 1 baseline id set.
- Open count and median description length are stated before and after. The median is under 2,500, or the table names the records that prevent it.
- `test-specs-artifact-corpus.sh` passes (it reads the live `specs/` tree and passed at plan time).
- Under `/orchestrate`, discharge with `bash .claude/scripts/verify-touched.sh --task-dir specs/901_consolidate_open_backlog_one_pass specs/state.json specs/archive/state.json specs/TODO.md specs/ROADMAP.md` together with the checks below. This phase's own obligation is the scoped touched-path check: the three `validate-state.sh` runs above over the touched state files, plus whatever narrowing invocation the dispatch's Batch Gate Deferral section names. The complete gate set is deferred to the orchestration close and is not run here. In a standalone run with no orchestration close, run `bash .claude/scripts/verify-deploy.sh` directly; `test-batch-admission-lib.sh` was red at plan time (140 passed, 1 failed) and is held at that baseline, and any other red suite is a finding.

## Testing & Validation

Plan-time baseline, measured on the live working tree with HEAD at `7a9934e59` (`specs/state.json` carried uncommitted sibling status writes at the time):

| Check | Exit | Passed | Warnings | Failed |
|---|---|---|---|---|
| `validate-state.sh specs/state.json` | 0 | 14 | 19 | 0 |
| `validate-state.sh --deep specs/state.json` | 0 | 23 | 19 | 0 |
| `validate-state.sh --archive specs/archive/state.json` | 0 | 5 | 14 | 0 |
| `run-all.sh --only test-specs-artifact-corpus.sh` | pass | | | |
| `run-all.sh --only test-batch-admission-lib.sh` | fail | 140 | | 1 |

The report gives 20 warnings for live state; 19 is the plan-time figure and the one the criteria use. The gate is green, so the pass/fail criteria are absolute (exit 0, `Failed: 0`); the warning ceiling is the baseline. A warning on a record this pass did not write (a sibling's status write, for instance) does not count against the ceiling; name it and move on.

- [x] `validate-state.sh`, `--deep` and `--archive` exit 0 with `Failed: 0` after each phase that writes the file they read. *(completed)*
- [x] Every one of the 53 archived records is recoverable: present in the archive as abandoned, with its full original description and an `abandon_reason`. *(completed)*
- [x] Every archived constituent's number appears in its survivor's description. *(completed)*
- [x] The verdict table's id set equals the baseline id set. *(completed)*
- [x] 868, 900, 902, 903 are unchanged in `title`, `description`, `dependencies` and `file_scope`. *(deviation: altered — `title` and `description` are unchanged on all four; `file_scope` on 868 and 900 and `dependencies` on 868 changed by those tasks' own dispatches and the orchestration, not by this pass)*
- [x] Before and after: open count, median description length. *(completed: 92 to 37 open, 4,394 to 2,491 median)*

## Artifacts & Outputs

- `specs/state.json`, `specs/TODO.md`, `specs/ROADMAP.md`, `specs/archive/state.json`
- `specs/901_consolidate_open_backlog_one_pass/reports/01_verdict-table-as-executed.md`
- `specs/901_consolidate_open_backlog_one_pass/drafts/survivors.json`
- `specs/901_consolidate_open_backlog_one_pass/drafts/pre-pass-survivors.json`
- `specs/901_consolidate_open_backlog_one_pass/summaries/01_consolidate-open-backlog-summary.md`
- Five tracked files moved under `specs/archive/`

## Rollback/Contingency

Every step is reversible through the same surfaces, without touching git history.

- **A survivor rewrite is wrong**: write the record back from `drafts/pre-pass-survivors.json` with the same `state-write.sh` object-merge. A creation verdict set in error is cleared in that call.
- **A hold is wrong**: `update-task-status.sh preflight N unhold "$SID"` restores `prior_status`. For 670 and 342, re-hold with the original reason, which the baseline read-back recorded.
- **An archive move is wrong**: `/task --recover N` restores the record from the archive; move its directory back from `specs/archive/`. The survivor's "Carries" line for it is then removed.
- **The batch repair is wrong**: the pre-repair `roadmap_milestones` value is in the last commit before Phase 2; write it back with one `state-write.sh` filter.
- **A phase stops part-way**: Phase 1 resumes from `drafts/survivors.json` (drafted groups are not redrafted; applied survivors are detected by read-back). Phase 2 resumes from the read-back, which lists the ids still open. No step needs a working-tree revert, so no snapshot is called for.
