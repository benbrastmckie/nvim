# Verdict Table, As Executed: Task #901

Companion to `reports/01_consolidate-open-backlog.md` (the proposal) and `reports/01_consolidation-map.json`. This file records what the pass did, not what was proposed.

## Before

Measured 2026-12-18T08:07:24Z on live `specs/state.json`, before the first write. Open means `.active_projects[] | select(.status == "completed" | not)`.

| Measure | Value |
|---|---|
| Open tasks | 92 |
| Of which meta | 81 |
| Median description length | 4,394 characters |
| Longest description | 20,415 characters |
| Descriptions over 2,500 characters | 84 |
| Total description text | 506,699 characters |
| Dependency edges on open tasks | 136 |
| Held | 342, 498, 670, 671, 672, 674, 686 |

Status histogram: hold 7, not_started 79, implementing 1 (this task), partial 1, planned 1, planning 1, researched 2.

Baseline id list (92), also saved as `drafts/baseline.json`:

342, 384, 437, 454, 498, 529, 530, 533, 540, 544, 546, 550, 552, 561, 566, 576, 593, 594, 595, 596, 640, 641, 642, 655, 670, 671, 672, 674, 679, 686, 718, 719, 720, 721, 722, 728, 729, 754, 755, 769, 775, 798, 801, 808, 813, 815, 817, 818, 822, 824, 830, 833, 840, 842, 844, 845, 849, 851, 857, 858, 859, 862, 863, 864, 865, 866, 867, 868, 874, 875, 876, 877, 880, 882, 883, 887, 888, 889, 890, 891, 892, 893, 894, 895, 896, 897, 898, 899, 900, 901, 902, 903

Map reconciliation: the map names all 92 ids; none missing, none extra, none duplicated. No task was created or closed between the map and this baseline. 868, 900, 902 and 903 appear only under `left_alone`.

## After

Measured 2026-12-18T08:37:44Z on live `specs/state.json`, with the same query as the Before block.

| Measure | Before | After |
|---|---|---|
| Open tasks | 92 | 45 |
| Of which meta | 81 | 39 |
| Median description length | 4,394 | 2,854 |
| Longest description | 20,415 | 20,415 |
| Descriptions over 2,500 characters | 84 | 24 |
| Total description text | 506,699 | 146,674 |
| Dependency edges on open tasks | 136 | 16 |
| Held | 7 | 9: 342, 498, 529, 530, 670, 686, 858, 862, 880 |

Edges on open tasks: 540 to 533; 561 to 552; 561 to 737; 686 to 669; 686 to 789; 686 to 809; 769 to 755; 845 to 840; 868 to 852; 880 to 862; 883 to 887; 891 to 888; 895 to 894; 898 to 900; 902 to 868; 903 to 902.
Edges to a task that is not open: 561 to 737; 686 to 669; 686 to 789; 686 to 809; 769 to 755; 868 to 852; 895 to 894.

**Not yet archived (6): 561, 686, 769, 842, 876, 895.** The abandon path opens with `command-gate-in.sh`, which takes a task lock under a session id of its own, and the lock is refused while the task's `file_scope` overlaps a task locked by another session. Tasks 868 and 900 were implementing alongside this pass and held their locks throughout, and these records overlap one or both (561 at `batch-gate-stage.md` and `core/index-entries.json`; 769 and 895 at `__WHOLE_TREE__` and `.claude-extensions.json`; 876 at `run-all.sh`; 842 at `suite-cost-hints.txt`; 686 at `core/manifest.json`). They are still open with their original text; their survivors already carry their conditions, and no milestone batch names them. 686 was unheld, refused, and re-held at once with its original reason. Finish with `bash specs/901_consolidate_open_backlog_one_pass/drafts/tools/abandon.sh N` for 561, 769, 895, 876 and 842, and the same with `--unhold` for 686, once neither 868 nor 900 holds a lock; then re-run `drafts/tools/build-table.py`.

### Records over 2,500 characters

| Task | Length | Why |
|---|---|---|
| 342 | 3,041 | Carries the five corpus deliverables, the four protected files and the hook ruling of 384. |
| 437 | 2,867 | Three measured defects, each with the counts and the query that reproduce it. |
| 498 | 2,856 | Four vault dependencies, a two-way ruling and five fixture conditions; no constituent, shortened from 4,605. |
| 540 | 2,993 | Eight facts, each needing its working form or trigger stated to be checkable. |
| 546 | 3,197 | A three-way diagnosis, a two-way field ruling and six done-when conditions; shortened from 18,691. |
| 561 | 20,415 | Still to be archived; its original text is unchanged. |
| 593 | 2,974 | Six amendments, each with its own change request. |
| 686 | 3,324 | Still to be archived; its original text is unchanged. |
| 718 | 3,187 | Six stages of the email port, each with its done-when. |
| 769 | 5,851 | Still to be archived; its original text is unchanged. |
| 798 | 2,854 | A deliberate non-goal, four work items and five done-when conditions; shortened from 4,603. |
| 808 | 3,561 | Kept as written: partial, with a live plan authored against this text (plan Decision 5). |
| 818 | 3,193 | Verified API facts that are not to be re-derived, two candidate sites and the degrade-never-block constraints; shortened from 9,132. |
| 830 | 3,284 | The rule catalogue and seven owner decisions of a new extension; shortened from 3,894. |
| 840 | 2,865 | Four builds on the grant files, each with its acceptance. |
| 842 | 3,042 | Still to be archived; its original text is unchanged. |
| 862 | 2,905 | Six pipeline stages, each with its acceptance. |
| 868 | 4,620 | Left alone. |
| 876 | 4,426 | Still to be archived; its original text is unchanged. |
| 877 | 3,292 | Four fixes, with the measured failing case and the consumer-repository conditions. |
| 883 | 3,058 | Four offload changes, with the measured run and the price figures. |
| 895 | 3,302 | Still to be archived; its original text is unchanged. |
| 901 | 3,635 | This task. |
| 902 | 2,617 | Left alone. |

## Disposition of every task open at the start

| Task | Status at start | Length before | Disposition, as executed | Length after | Ground |
|---|---|---|---|---|---|
| 342 | hold | 7,198 | held; absorbs 384 | 3,041 | Books extension is not loaded here; already held. Hold reason replaced; `prior_status` kept; `held_at` moved to 2026-12-18. |
| 384 | not_started | 3,193 | merged into 342 (held) | archived | Books extension, not loaded here; its premise still holds (manifest has no top-level hooks block), so held, not abandoned. |
| 437 | not_started | 5,005 | kept; route light_plan | 2,867 | Three measured defects in the Zotero export scripts; no other record touches them. |
| 454 | not_started | 11,482 | merged into 552 | archived | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 498 | hold | 4,605 | held | 2,856 | Already held by the operator (email is not going into Sapience yet); shortened only. |
| 529 | not_started | 3,858 | held | 2,100 | Formal extension is not loaded here; premise still holds (formal:logic routes to general-implementation-agent), so held. |
| 530 | not_started | 7,671 | held; absorbs 728, 729 | 2,460 | Cslib extension is not loaded here; held as the one cslib record. |
| 533 | not_started | 10,657 | kept; absorbs 544, 550; route phased_plan | 2,493 | Measured stale-replay defect in lake-build-guard.sh; carries the two other Lean script repairs. |
| 540 | not_started | 19,834 | kept; absorbs 576; route implement_direct; edge to 533 | 2,993 | Prose-only Lean context additions; carries the gate-collisions checklist record. |
| 544 | not_started | 12,073 | merged into 533 | archived | Lean challenge-snapshot script repair with its own suite; one Lean-scripts record instead of three cycles. |
| 546 | not_started | 18,691 | kept | 3,197 | Owes a diagnosis before any edit; different scripts from the Zotero record. |
| 550 | not_started | 10,119 | merged into 533 | archived | Lean MCP preflight probe; same extension scripts directory and reader. |
| 552 | not_started | 6,328 | kept; absorbs 561, 454, 641, 642; route light_plan | 2,461 | Head of the bounded-wait chain; all five records rewrite the same two pattern files for one measured cap. |
| 561 | not_started | 20,415 | merge into 552 PENDING: still open | 20,415 | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. Refused at gate-in (overlaps 868 and 900). |
| 566 | not_started | 6,536 | merged into 593 | archived | A one-sentence plan-format.md / planner-agent.md addition; same file and reader as the survivor. |
| 576 | not_started | 9,387 | merged into 540 | archived | Prose-only addition to the lean extension's context, indexed in the same index-entries.json. |
| 593 | not_started | 7,845 | kept; absorbs 594, 595, 596, 824, 566; route light_plan | 2,974 | Head of five records that all amend plan-format.md. |
| 594 | not_started | 7,983 | merged into 593 | archived | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 595 | not_started | 7,715 | merged into 593 | archived | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 596 | not_started | 8,710 | merged into 593 | archived | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 640 | researched | 4,408 | kept | 2,118 | Researched, already routed implement_direct, one file; shortened only. |
| 641 | not_started | 14,051 | merged into 552 | archived | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 642 | not_started | 8,941 | merged into 552 | archived | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 655 | not_started | 6,693 | merged into 880 (held) | archived | Its own text moved every branch-topology element out; what remains wires a generated-path declaration into slice-series.sh's existing not_landing_generated place. |
| 670 | hold | 3,970 | held; absorbs 671, 672, 674, 686 | 2,476 | Already held; one record for the deferred two-root and worktree work. Hold reason replaced; `prior_status` kept; `held_at` moved to 2026-12-18. The resume question from the old reason is carried in the description. |
| 671 | hold | 3,418 | merged into 670 (held) | archived | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 672 | hold | 3,547 | merged into 670 (held) | archived | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 674 | hold | 3,161 | merged into 670 (held) | archived | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 679 | researched | 1,536 | kept | 1,536 | Researched and already 1,536 characters; only its five discharged edges are dropped. Description unchanged; five discharged edges dropped. |
| 686 | hold | 3,324 | merge into 670 PENDING: still open | 3,324 | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). Unheld, refused at gate-in, re-held at once with its original reason. |
| 718 | not_started | 4,286 | kept; absorbs 719, 720, 721, 722, 801 | 3,187 | A strict six-record chain on one plugin tree; the audit is the research phase of one task. |
| 719 | not_started | 3,758 | merged into 718 | archived | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 720 | not_started | 3,665 | merged into 718 | archived | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 721 | not_started | 3,468 | merged into 718 | archived | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 722 | not_started | 3,904 | merged into 718 | archived | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 728 | not_started | 8,483 | merged into 530 (held) | archived | Promotion out of the unloaded cslib extension; chained behind the survivor. |
| 729 | not_started | 5,983 | merged into 530 (held) | archived | Promotion out of the unloaded cslib extension; chained behind the survivor. |
| 754 | not_started | 6,536 | merged into 840 | archived | Same four grant files as the survivor; a merge grant is one more class of the open grammar. |
| 755 | not_started | 2,626 | merged into 840 | archived | One rule-text edit that must describe the grant forms the survivor builds. |
| 769 | not_started | 5,851 | abandon PENDING: still open | 5,851 | Abandoned on a measurement, not on judgment: gate 20 passes today (80,521 B against an 80,700 B baseline). Refused at gate-in (overlaps 868 and 900). |
| 775 | not_started | 3,181 | kept | 2,445 | Operator's own presentation request; edit targets sit in two other repositories, which the shortened record says first. |
| 798 | not_started | 4,603 | kept | 2,854 | Self-contained schema feature with a measured live instance; no overlap with another record. |
| 801 | not_started | 1,990 | merged into 718 | archived | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 808 | partial | 3,561 | kept | 3,561 | Partial with a plan and a report; a measurement campaign, not a code change, so it merges with nothing. Description unchanged; its edge to 807 dropped. |
| 813 | not_started | 5,108 | kept; route light_plan | 2,481 | Small nix-extension change with named sites. |
| 815 | not_started | 4,274 | kept; absorbs 817 | 2,483 | Measured OOM hazard on local builds; carries its twin from the same run. |
| 817 | not_started | 4,380 | merged into 815 | archived | Same run, same three files (skill-orchestrate SKILL.md, task-lock.md, lake-build-guard.sh), same hazard. |
| 818 | not_started | 9,132 | kept | 3,193 | Evaluation with an acceptable no-integration outcome; no overlap. |
| 822 | not_started | 2,469 | merged into 883 | archived | Edits the solver offload scripts and cloud-offload.md for how a run is declared, gated or cleaned up. |
| 824 | not_started | 3,522 | merged into 593 | archived | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 830 | not_started | 3,894 | kept | 3,284 | New extension tree; no overlap. |
| 833 | not_started | 4,031 | kept; route light_plan | 2,489 | Measured defect in git-commit-phase.sh with named sites; kept alone once the generated-path record moved to the slice record. |
| 840 | not_started | 7,079 | kept; absorbs 754, 755, 851; route phased_plan | 2,865 | Owner ruling for a fully open git grant class; carries the three records that extend the same grant files. |
| 842 | not_started | 3,042 | merge into 898 PENDING: still open | 3,042 | Its only precondition is an idle host this machine never offers; load-aware measurement is the same problem. Refused at gate-in (overlaps 900). |
| 844 | not_started | 3,257 | merged into 883 | archived | Edits the solver offload scripts and cloud-offload.md for how a run is declared, gated or cleaned up. |
| 845 | not_started | 12,283 | kept; absorbs 867; edge to 840 | 2,188 | Second owner ruling on /please (privileged operations); kept apart from the git-command class because it owes a hatch inventory first. |
| 849 | not_started | 1,212 | merged into 877 | archived | Its symptom is the standing test-common-lib.sh red in consumer repositories; retire-or-keep is settled by the /orchestrate-only goal. |
| 851 | not_started | 4,835 | merged into 840 | archived | Same grant library and wrapper as the survivor; root resolution is a defect in the code being rewritten. |
| 857 | not_started | 4,009 | merged into 862 (held) | archived | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 858 | not_started | 3,202 | held; absorbs 859, 899 | 2,488 | Operator-direction features with no measured defect; consolidated and held. |
| 859 | not_started | 2,754 | merged into 858 (held) | archived | /promote consumes the ordering the survivor defines; same reason, sequential on the same surfaces. |
| 862 | not_started | 8,022 | held; absorbs 857, 863, 864, 865, 882 | 2,905 | Candidacy cluster head; worth is the operator's call, so consolidated and held. |
| 863 | not_started | 5,720 | merged into 862 (held) | archived | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 864 | not_started | 4,344 | merged into 862 (held) | archived | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 865 | not_started | 4,609 | merged into 862 (held) | archived | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 866 | not_started | 4,449 | merged into 880 (held) | archived | Same three files as the survivor (slice-series.sh, slice.md, its suite); force-with-lease is already grantable, so no /please work remains. |
| 867 | not_started | 5,236 | merged into 845 | archived | Same grant object and library as the survivor: approver identity and quorum are fields on the privileged grant. |
| 868 | planned | 4,620 | left alone | 4,620 | Runs alongside this task. |
| 874 | not_started | 2,805 | merged into 883 | archived | Edits the solver offload scripts and cloud-offload.md for how a run is declared, gated or cleaned up. |
| 875 | not_started | 5,276 | merged into 877 | archived | Filed from the same Sapience app run as the survivor; a small core fix whose symptom is a false red or a false skip. |
| 876 | not_started | 4,426 | merge into 877 PENDING: still open | 4,426 | Filed from the same Sapience app run as the survivor; a small core fix whose symptom is a false red or a false skip. Refused at gate-in (overlaps 900). |
| 877 | not_started | 4,140 | kept; absorbs 875, 876, 849; route light_plan | 3,292 | One suite is still red here; carries the three other consumer-mode battery defects. |
| 880 | not_started | 5,102 | held; absorbs 866, 655; edge to 862 | 2,483 | slice-series.sh additions; held with the candidacy work it depends on. All seven of 655's `file_scope` entries were dropped from the union: 655's own text names them as the superseded scope. |
| 882 | not_started | 2,784 | merged into 862 (held) | archived | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 883 | not_started | 2,068 | kept; absorbs 874, 844, 822; route phased_plan; edge to 887 | 3,058 | Smallest live offload defect; carries the three other solver-transport records. |
| 887 | not_started | 3,552 | kept | 2,236 | Kept alone as the task directs: no offload build can start until the warm image is rebuilt. |
| 888 | not_started | 6,359 | kept; absorbs 889, 890; route light_plan | 2,448 | Head of the translation build chain; the design is settled in the closed design record. |
| 889 | not_started | 4,741 | merged into 888 | archived | Context prose for the same extension tree, registered in the same index-entries.json. |
| 890 | not_started | 4,805 | merged into 888 | archived | Context prose for the same extension tree, registered in the same index-entries.json. |
| 891 | not_started | 4,065 | kept; absorbs 892, 893, 894, 895; route phased_plan; edge to 888 | 2,478 | Carries every executable part of the translation extension and its load-and-verify close. Its `file_scope` union carries 895's `__WHOLE_TREE__` and `.claude-extensions.json`. |
| 892 | not_started | 3,170 | merged into 891 | archived | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 893 | not_started | 4,431 | merged into 891 | archived | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 894 | not_started | 4,791 | merged into 891 | archived | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 895 | not_started | 3,302 | merge into 891 PENDING: still open | 3,302 | Same extension tree, same manifest registration; serialized only because each was filed as its own record. Refused at gate-in (overlaps 868 and 900). |
| 896 | not_started | 2,822 | kept; absorbs 897 | 2,320 | Core-only admission finding from the port study; carries its sibling. |
| 897 | not_started | 2,521 | merged into 896 | archived | Core-only admission finding from the same study, in the same admission library the survivor's consumers read. |
| 898 | not_started | 2,630 | kept; absorbs 842; edge to 900 | 2,491 | Design record for load-aware gates; carries the idle-host re-measurement. |
| 899 | not_started | 2,284 | merged into 858 (held) | archived | Milestone placement at task creation, the same ordering concern on /review's creation path. |
| 900 | planning | 2,454 | left alone | 2,454 | Runs alongside this task. Its `file_scope` grew from 16 to 22 entries during the pass, written by its own dispatch; this pass wrote nothing on it. |
| 901 | implementing | 3,635 | this task | 3,635 | This task. |
| 902 | not_started | 2,617 | left alone | 2,617 | Runs alongside this task. |
| 903 | not_started | 2,187 | left alone | 2,187 | Runs alongside this task. |

## Deviations from the map and the plan

- The canary ran on 454, not 561: 561 was refused at gate-in.
- Milestone repair ran before the archive moves (plan Decision 1). All eight changed milestones equal the expected table: M22 {749, 879, 862, 881, 880} {840} {858}; M17 {552}; M4 {833}; M27 {812, 883}; M7 {533, 540, 529} {593}; M18 {745, 559, 480, 640, 757}; M14 {530, 342}; M13 {718}.
- Survivor 880's `file_scope` drops all seven of 655's entries, not only the commit scripts.
- `abandon_reason` on each archive entry reads "Merged into N: <ground>" with the ground from the map; hold fields were removed from 671, 672 and 674 before the archive write.
- Twelve drafts were tightened after the first gate run to bring the projected median under 2,500.

## Follow-ups, not done here

- `/roadmap`: four gate clauses are now carried by a record in a different milestone (M4's generated-path clause on 880, M18's `--deep` clause on 593, M27's solving-site clause on 883, M22's eager-load clause met with 769 abandoned).
- Two held records, 862 and 880, now lead M22's first batch.
- `solver-extension` has no open task; archived records still carry the topic, so it is not orphaned.
- Six files under `specs/archive/772_lint_agent_contracts_suite_parallel_flake/` cite the directory `specs/769_gate20_eager_load_budget_over_baseline/`, which moves to `specs/archive/` when 769 is archived. Not edited.
- Survivor 891 inherits `__WHOLE_TREE__` from 895, so admission will serialize it against every locked task; its plan phase should narrow the scope.
- The abandon path cannot archive a task whose `file_scope` overlaps a task locked by another session. For an archive move that edits none of those files, the refusal buys nothing; a gate-in arm for `abandon` that skips the overlap test would have let this pass finish in one dispatch.

