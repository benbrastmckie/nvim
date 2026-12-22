# Research Report: Task #901

**Task**: 901 - Consolidate the open backlog in one pass: merge clusters, hold dormant work, shorten every record
**Started**: 2026-12-18T07:34:00Z
**Completed**: 2026-12-18T07:53:45Z
**Effort**: 3-4 hours to implement (34 description rewrites dominate; the state mechanics are rehearsed)
**Dependencies**: None. Runs alongside 868, 900, 902 and 903, which it must not touch.
**Sources/Inputs**: - `specs/state.json`, `specs/archive/state.json`, `scripts/state-write.sh`, `scripts/update-task-status.sh`, `scripts/validate-state.sh`, `scripts/roadmap-integration.sh`, `context/patterns/task-abandon-mode.md`, `context/contracts/route-verdict.md`, `skills/skill-reviser/SKILL.md`, the source store under `agent-system/extensions/`
**Artifacts**: - `specs/901_consolidate_open_backlog_one_pass/reports/01_consolidate-open-backlog.md` (this report); `specs/901_consolidate_open_backlog_one_pass/reports/01_consolidation-map.json` (the same proposal, machine-readable)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The proposal takes 92 open tasks to 38: 26 kept live, 8 held, 4 left alone. 52 records merge into a survivor and 1 (769) is abandoned on a measurement. Against the 25-to-30 target that is 30 dispatchable records plus 8 held ones; reaching 30 in total would mean merging records that share neither files nor a reason.
- Every write the pass needs was rehearsed against a sandbox copy of state and archive. `validate-state.sh --deep` on the result reports 0 failures and 11 warnings about the data (plus 3 that only say the sandbox has no sibling `TODO.md` and no git history), against 20 on live state today.
- Dependency edges on open tasks fall from 136 to 9. Six are in scope; each is kept because the successor cannot be verified before the predecessor lands.
- Twelve survivors get a creation-set route verdict: 1 `implement_direct`, 7 `light_plan`, 4 `phased_plan`. Task 640 already carries `implement_direct`.
- Three premises in the task description are stale and are corrected below: the bounded-wait bullet is in 25 agent contracts, not 23; task 655 is not two-root work; one of the two suites task 877 calls red now passes.
- The median description length after the pass is a projection, not a measurement: it depends on the 34 rewrites. If each lands under 2,500 characters the median is under 2,500.
- Recommended route: `phased_plan`. The steps have a hard order on shared state.

## Context & Scope

Researched: the disposition of every task open in `specs/state.json` at 2026-12-18T07:34Z, and whether the sanctioned write surfaces can carry the pass. Not researched: the wording of the 34 surviving descriptions, which the implementer writes from each constituent's full text.

Constraints applied, from the task description: nothing lost silently; hold, never abandon, where worth is the operator's call; no hand edit of `specs/state.json` or `specs/TODO.md`; tasks 868, 900, 902 and 903 untouched.

### Baseline, measured this session

| Measure | Task description | Live at 07:34Z |
|---|---|---|
| Open tasks | 88 | 92 |
| Of which meta | 77 | 81 |
| Median description length | 4.4k | 4,394 (4,380 and 4,408 are the middle pair) |
| Longest description | 20k | 20,415 (task 561) |
| Descriptions over 2,500 characters | not stated | 84 of 92 |
| Total description text | not stated | 506,699 characters |
| Dependency edges on open tasks | 134 | 136 |
| Edges to a task absent from `active_projects` | 59 | 59 |
| Edges to a completed task still in `active_projects` | not stated | 22 |
| Edges between two open tasks | not stated | 55 |

The differences are tasks 900 to 903, created after the description was measured: four meta tasks and two edges.

Enumeration check for "92 open": pattern `.active_projects[] | select(.status == "completed" | not)`. Cross-checked against the status histogram of the whole array (hold 7, not_started 79, partial 1, researched 2, researching 3 = 92; completed 50; no abandoned or expanded entry present). The map file accounts for all 92 with no id missing, extra or duplicated, checked by set difference in jq.

What the descriptions restate: 66 of 92 carry the source-store edit-target paragraph, 56 the no-task-reference rule, 12 a migration-provenance block, 22 an origin or backlog-audit narrative.

## Findings

### Codebase Patterns

**The write surfaces exist and compose.** Each was exercised against a sandbox (`state-write.sh --state-file` on copies of state and archive), never against live state.

| Need | Surface | Rehearsal result |
|---|---|---|
| Rewrite a survivor's title, description, `file_scope`, edges and rationale | `state-write.sh` object-merge, the form `skill-reviser/SKILL.md` Stage 7 names as the sanctioned route for another task's description | exit 0 |
| Set a creation-set route verdict on an existing record | `state-write.sh --route-verdict-creation=<json>` in the same call | exit 0; the recording assertion accepts a `dispatch_seq: 0` entry on a pre-existing record |
| Archive a constituent | `task-abandon-mode.md`, two writes plus a directory move | exit 0 for four tasks |
| Record why a constituent was archived | `abandon_reason` on the archive entry, set on the task JSON before the abandon path's first write. One of the 18 abandoned entries in the archive carries it today, so the precedent is thin | `validate-state.sh --archive` on the sandbox archive with 53 such entries: 0 failures, 3 new warnings, all from hold fields on the four held constituents (see Risks) |
| Hold | `update-task-status.sh preflight N hold SID --hold-reason=...` | `--dry-run` clean on 862. Re-holding an already-held task updates the reason and keeps `prior_status`: read from the script's hold-field block, not run |
| Repair milestone batches | one `state-write.sh` filter over `.roadmap_milestones` | exit 0; Check 13 passes |
| Regenerate `TODO.md` and `ROADMAP.md` | `--regen-todo` on the last write of each step | `generate-todo.sh` takes about 10 s here at load 2.5 |

**No edge-removal flag exists.** `update-task-status.sh` has `--depends-on-add` only. Dropping an edge is a `state-write.sh` filter that sets `dependencies` and prunes `dependency_rationale` to the same keys; a leftover rationale key raises a Check 14 warning.

**Three mechanical limits the implementer will meet.**

1. The `state-write` backstop hook blocks any Bash command that writes a path shaped like `state.json` while mentioning `active_projects`, sandbox copies included. Rehearse through `state-write.sh --state-file`.
2. A binding over about 128 KB cannot be passed as `--argjson NAME "$(cat file)"`: the shell refuses the exec. Use `--argjson-file NAME PATH`. One task entry per call, as the abandon path does it, stays far below the limit.
3. Each `--regen-todo` costs about 12 s. The abandon path regenerates once per task, so 53 abandons are about 12 minutes. Run them in foreground chunks of 8 or fewer per Bash call; a longer chunk risks the harness foreground cap.

**How the roadmap reads an archived member.** The member done-ness rule counts a task as done when it is absent from `active_projects` and present in the archive. An abandoned constituent left in a batch would therefore advance its milestone. Check 13 also warns on an abandoned member, on an empty batch, and on an id in two batches. The repair filter maps each archived id to its survivor, removes duplicates across all milestones with first occurrence winning, and drops batches left empty.

**Premises checked against the source store.**

| Claim | Result |
|---|---|
| The bounded-wait bullet is copied into 23 agent contracts (task description) | Stale. 25 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter`, and 25 carry the literal `pid=$!` bullet. |
| 655 belongs with the two-root records (task description) | Refuted by 655's own text: every branch-topology element moved out, and what remains wires a generated-path declaration into `slice-series.sh`, where `not_landing_generated` exists (1 hit). Its `file_scope` still lists the superseded commit scripts. |
| 655, 670, 671, 672, 674, 686 are "all on hold" | 655 is `not_started`. The other five are held. |
| 769: gate 20 fails, 75,013 B over a 72,700 B baseline | Refuted. `measure-eager-context.sh --check` reports 80,521 B; the baseline in `orchestrator-context-budget.json` is 80,700 B. The gate passes. |
| 877: two core suites are red | Half stale. `run-all.sh --only` on the two reports `test-verify-deploy-context-budget.sh` passing and `test-batch-admission-lib.sh` failing. |
| 866 needs new `/please` work | No. `--force-with-lease` is already grantable (12 hits in `please-grant.sh`). The remaining work is in `slice-series.sh`. |
| 849: `implement.md`, `plan.md`, `research.md` are unowned | Confirmed. No extension `commands/` directory holds them, this repository's deployed tree lacks them, and at least ten consumer repositories still carry them. |
| 384: books manifest has no top-level `hooks` block | Confirmed. |
| 529: `formal:logic` implement routing resolves to `general-implementation-agent` | Confirmed. |
| Loaded extensions | approvals, core, email, git, lean, literature, nix, nvim, sapience, solver. Books, cslib and formal are not loaded. |
| 566, 822, 824, 833, 896, 640, 754 not already built | Confirmed by grep: none of their named additions exists yet. |

### The proposal

34 surviving records. The survivor keeps its number, slug and directory; only its title, description, `file_scope`, edges and route change. Survivor choice: the head of the group's existing chain, else the member with artifacts, else the lowest number.

Acceptance lines below are condensed from each constituent's `DONE WHEN`, `ACCEPTANCE` or `VERIFICATION` block. Confirm each against the full block when writing the survivor (recipe in the Appendix). Figures quoted from a constituent are marked where this session did not re-measure them.

**Bounded wait: 552, absorbing 561, 454, 641, 642.** Kept, `light_plan`, no edges.
- 641: no number in either pattern file that is not measured or flagged as a margin. Its prescription of chained bounded segments is replaced by this task's ruling: build on the harness's background-plus-notification path.
- 561: a bound is sized from the writer's worst case under concurrent load; output is captured by file redirect, never a `tail` pipe.
- 454: the result-needed-this-turn criterion is stated; the arrived-but-unconsumed notification is named as its own failure shape.
- 642: no carrying contract holds a divergent copy, achieved by replacing the copy with a pointer; `lint-agent-contracts.sh` passes with Checks H, K and M reconciled.
- 552: the lint extension is not built. It reopens only if a violation recurs.
- Facts to carry: foreground calls auto-background at about 180 s despite `timeout: 600000` [CARRIED-UNVERIFIED: task 641 description, citing iss_1794369582063_zvzSyC in BimodalLogic]; a 540 s run piped through `tail` gave no output when killed and finished at 900 s [CARRIED-UNVERIFIED: task 561 description]; one dispatched subagent resumed on the harness notification on 2026-12-17 [CARRIED-UNVERIFIED: task 901 description]; 25 carrying contracts (measured); the two files are 39,157 and 13,464 bytes (measured).

**/please, git commands: 840, absorbing 754, 755, 851.** Kept, `phased_plan`, no edges.
- 840: the open class mints and consumes an argv-bound grant; the echo equals the executed argv; the never-list and both tamper guards hold. Owner ruling: fully open.
- 754: a merge grant bound to pull-request number, head SHA and merge method; `--admin` only when the sole unmet requirement is an approval the author cannot supply.
- 755: `pr-prohibition.md` names merging among its prohibited operations, describing what was built.
- 851: `pg_grant_dir()` resolves the grant store from one root, so mint and consume agree from a nested package repository.

**/please, privileged operations: 845, absorbing 867.** Kept, research first. Edge to 840: the privileged class reuses the open class's argv-bound grant and echo.
- 845: a hatch inventory naming what each gate protects; a grant reaches a task-status write no other route could.
- 867: every grant records an approver identity; a quorum table is declared data defaulting to any-one; a ladder amendment needs every roster member.

**Milestone to slice: 862, absorbing 857, 863, 864, 865, 882.** Held.
- 862: a milestone id resolves to a verdict naming each defect class with its paths, against the live difference.
- 863: the verdict reaches the conclusion line, the next session's briefing and a Sapience note; a stale one is labelled.
- 864: one question with four routes; declining leaves state byte-identical.
- 865: one prep task per defect class, filed and never dispatched.
- 857: `pr-repair` is a routable task type offered from a red tracker.
- 882: a warning over a limit of started, unfinished milestones.

**Slice cut modes: 880, absorbing 866, 655.** Held. Edge to 862: it consumes the recorded completion commit and the verdict.
- 880: commit-cut slices on a tree no path partition divides.
- 866: a pushed slice missing one declared deletion is repaired in place with its request open; exits 29 and 33 unchanged for existing callers.
- 655: declared generated paths collapse in review and leave the slice line count; nothing is committed differently.

**Ordering and promotion: 858, absorbing 859, 899.** Held.
- 858: a task created with an empty scope validates cleanly and gains its scope from research and plan; default Task Order output is byte-identical.
- 859: `/promote` places a target with a reason for each task left ahead of it. Seed design: `specs/archive/859_promote_command_for_goals_milestones_and_tasks/reports/00_seed-promote-design.md` after the move.
- 899: `/review` places each task it creates in a milestone or records `none`.

**Translation, files: 888, absorbing 889, 890.** Kept, `light_plan`.
- 888: five root files; the compound task type is shown to resolve; `EXTENSION.md` at most 60 lines.
- 889: seven idiom-mapping files, each indexed with a matching line count.
- 890: five pipeline and seam files; `module-map-schema.md` states the import-direction invariant precisely enough to lint.

**Translation, executables and load: 891, absorbing 892, 893, 894, 895.** Kept, `phased_plan`. Edge to 888: its files register in the manifest and index 888 creates.
- 891: case-list contract and validator; the suite passes with both negative controls.
- 892: layering lint; names the exact upward import.
- 893: two agents and two skills; the agent-contract lint passes with a ruling per curated array.
- 894: `port-phase-sizing.md`; the verify hook invokes the base `typescript-verify.sh` first.
- 895: load, redeploy, every check recorded with its observed result.

**Plan format: 593, absorbing 594, 595, 596, 824, 566.** Kept, `light_plan`.
- 593: a pinned Challenge signature is compiled sorry-free at plan time, or marked unpinned.
- 594: a symmetric pair is sized per direction; an iteration obligation is its own task item.
- 595: decision-gate plans get a `conditional` polarity or a sanctioned workaround; one is chosen.
- 596: generator-written files are a category distinct from hand-edited read-only ones.
- 824: the light-tier size target admits an enumerated per-site edit list.
- 566: guidance says the cycle check needs `--deep` wherever a plan cites it.

**Lean scripts: 533, absorbing 544, 550.** Kept, `phased_plan`.
- 533: a failing-first test: rewrite FILE at the same path, and the second run without `--no-share` reports the new outcome.
- 544: the fixture-dependent failure is reproduced and one design option implemented. Report: `specs/archive/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md` after the move.
- 550: a degraded LSP index is measured at dispatch start and reaches the planner in machine-readable form.

**Lean facts: 540, absorbing 576.** Kept, `implement_direct`. Edge to 533: 576's third condition documents the replay window 533 changes.
- 540: five measured facts, each with its working form.
- 576: three checklist conditions, each with a trigger checkable before a criterion is written.

**Offload: 887 alone; 883, absorbing 874, 844, 822; 808 alone.** 887 kept, research first. 883 kept, `phased_plan`, edge to 887: image retention presupposes the rebuilt image. 808 kept as is: partial, with a plan, already routed.
- 883: a partial batch list whose modules all replay closes as succeeded.
- 874: a superseded image is deleted, a matching one kept, a protected one left.
- 844: a non-Lake target behind the adapter seam with a result-return gate; the manifest widening lands last.
- 822: a plan's per-phase solving site is declared and enforced.

**Held, deferred by direction: 670, absorbing 671, 672, 674, 686.** Carry each record's owned verification line: no script commits from the wrong root (commit half 670, hook half 671); every project-root consumer classified (672); worktree gone after a landed batch and kept after a partial one (674); one worktree and one batch branch per batch, nothing with isolation off (686).

**Held, extension not loaded: 342 absorbing 384; 530 absorbing 728, 729; 529.**
- 342: the review table covers all 21 corpus files; 384: a written ruling on the hook, built only on yes.
- 530: three context additions landed or declined with a reason; 728: four lint files live under the lean extension with cslib's copies gone; 729: a repo-agnostic standards gate in core.
- 529: the routing ruling.

**Email port: 718, absorbing 719, 720, 721, 722, 801.** Kept, research first; the audit is the research phase. Carry all six done-when lines: a preserve-or-drop verdict per module; the adapter answers the whole enumerated surface; no residual Himalaya call site; one email group in which-key; retained tests pass and the himalaya tree is gone; the docs state the current design.

**Core battery: 877, absorbing 875, 876, 849.** Kept, `light_plan`.
- 877: `test-batch-admission-lib.sh` passes, with the library-versus-assertion verdict recorded. The second suite passes today; isolate its fixture from the live deployed tree anyway.
- 875: `specs_tree_is_gitignored()` returns 0 for the mixed posture.
- 876: a suite can declare source-store-only applicability and reports SKIPPED in a consumer.
- 849: `deploy-headless.sh` prunes deployed files no extension owns. Retire-or-keep is settled: the three commands are retired, because `/orchestrate` is the only lifecycle entry point.

**Other merges.** 815 absorbing 817, kept, research first: a local build refuses under a memory threshold; a halted dispatch is never resumed by pattern. 898 absorbing 842, kept, research first, edge to 900: gates become load-aware, and the cost artifacts are re-measured after 900 moves suites between tiers. 896 absorbing 897, kept, research first: a subtractive `file_scope` correction, and collision admission that knows a plan-phase dispatch writes only under `specs/`.

**Kept alone, shortened only.** 437 (`light_plan`), 546, 498 (already held), 640 (already `implement_direct`), 679 (already 1,536 characters; edges dropped only), 775, 798, 813 (`light_plan`), 818, 830, 833 (`light_plan`).

**Abandoned.** 769, on the gate-20 measurement above.

### Verdict table

Every task open at 07:34Z. This is the proposal; the implementer rewrites it as executed.

| Task | Status | Length | Disposition | Ground |
|---|---|---|---|---|
| 342 | hold | 7198 | held; absorbs 384 | Books extension is not loaded here; already held. |
| 384 | not_started | 3193 | merged into 342 (held) | Books extension, not loaded here; its premise still holds (manifest has no top-level hooks block), so held, not abandoned. |
| 437 | not_started | 5005 | kept; route light_plan | Three measured defects in the Zotero export scripts; no other record touches them. |
| 454 | not_started | 11482 | merged into 552 | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 498 | hold | 4605 | held | Already held by the operator (email is not going into Sapience yet); shortened only. |
| 529 | not_started | 3858 | held | Formal extension is not loaded here; premise still holds (formal:logic routes to general-implementation-agent), so held. |
| 530 | not_started | 7671 | held; absorbs 728, 729 | Cslib extension is not loaded here; held as the one cslib record. |
| 533 | not_started | 10657 | kept; absorbs 544, 550; route phased_plan | Measured stale-replay defect in lake-build-guard.sh; carries the two other Lean script repairs. |
| 540 | not_started | 19834 | kept; absorbs 576; route implement_direct | Prose-only Lean context additions; carries the gate-collisions checklist record. |
| 544 | not_started | 12073 | merged into 533 | Lean challenge-snapshot script repair with its own suite; one Lean-scripts record instead of three cycles. |
| 546 | not_started | 18691 | kept | Owes a diagnosis before any edit; different scripts from the Zotero record. |
| 550 | not_started | 10119 | merged into 533 | Lean MCP preflight probe; same extension scripts directory and reader. |
| 552 | not_started | 6328 | kept; absorbs 561, 454, 641, 642; route light_plan | Head of the bounded-wait chain; all five records rewrite the same two pattern files for one measured cap. |
| 561 | not_started | 20415 | merged into 552 | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 566 | not_started | 6536 | merged into 593 | A one-sentence plan-format.md / planner-agent.md addition; same file and reader as the survivor. |
| 576 | not_started | 9387 | merged into 540 | Prose-only addition to the lean extension's context, indexed in the same index-entries.json. |
| 593 | not_started | 7845 | kept; absorbs 594, 595, 596, 824, 566; route light_plan | Head of five records that all amend plan-format.md. |
| 594 | not_started | 7983 | merged into 593 | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 595 | not_started | 7715 | merged into 593 | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 596 | not_started | 8710 | merged into 593 | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 640 | researched | 4408 | kept | Researched, already routed implement_direct, one file; shortened only. |
| 641 | not_started | 14051 | merged into 552 | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 642 | not_started | 8941 | merged into 552 | Edits bounded-build-waiter.md / external-process-wait.md (and the 25 carrying agent contracts) for the same measured wait behaviour. |
| 655 | not_started | 6693 | merged into 880 (held) | Its own text moved every branch-topology element out; what remains wires a generated-path declaration into slice-series.sh's existing not_landing_generated place. |
| 670 | hold | 3970 | held; absorbs 671, 672, 674, 686 | Already held; one record for the deferred two-root and worktree work. |
| 671 | hold | 3418 | merged into 670 (held) | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 672 | hold | 3547 | merged into 670 (held) | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 674 | hold | 3161 | merged into 670 (held) | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 679 | researched | 1536 | kept | Researched and already 1,536 characters; only its five discharged edges are dropped. |
| 686 | hold | 3324 | merged into 670 (held) | Already held under the same deferral; builds the same ruling (batch-worktree-isolation-and-task-squash-landing.md). |
| 718 | not_started | 4286 | kept; absorbs 719, 720, 721, 722, 801 | A strict six-record chain on one plugin tree; the audit is the research phase of one task. |
| 719 | not_started | 3758 | merged into 718 | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 720 | not_started | 3665 | merged into 718 | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 721 | not_started | 3468 | merged into 718 | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 722 | not_started | 3904 | merged into 718 | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 728 | not_started | 8483 | merged into 530 (held) | Promotion out of the unloaded cslib extension; chained behind the survivor. |
| 729 | not_started | 5983 | merged into 530 (held) | Promotion out of the unloaded cslib extension; chained behind the survivor. |
| 754 | not_started | 6536 | merged into 840 | Same four grant files as the survivor; a merge grant is one more class of the open grammar. |
| 755 | not_started | 2626 | merged into 840 | One rule-text edit that must describe the grant forms the survivor builds. |
| 769 | not_started | 5851 | abandoned | Abandoned on a measurement, not on judgment: gate 20 passes today (80,521 B against an 80,700 B baseline). |
| 775 | not_started | 3181 | kept | Operator's own presentation request; edit targets sit in two other repositories, which the shortened record says first. |
| 798 | not_started | 4603 | kept | Self-contained schema feature with a measured live instance; no overlap with another record. |
| 801 | not_started | 1990 | merged into 718 | A later stage of the same himalaya-to-notmuch port on the same plugin tree. |
| 808 | partial | 3561 | kept | Partial with a plan and a report; a measurement campaign, not a code change, so it merges with nothing. |
| 813 | not_started | 5108 | kept; route light_plan | Small nix-extension change with named sites. |
| 815 | not_started | 4274 | kept; absorbs 817 | Measured OOM hazard on local builds; carries its twin from the same run. |
| 817 | not_started | 4380 | merged into 815 | Same run, same three files (skill-orchestrate SKILL.md, task-lock.md, lake-build-guard.sh), same hazard. |
| 818 | not_started | 9132 | kept | Evaluation with an acceptable no-integration outcome; no overlap. |
| 822 | not_started | 2469 | merged into 883 | Edits the solver offload scripts and cloud-offload.md for how a run is declared, gated or cleaned up. |
| 824 | not_started | 3522 | merged into 593 | Amends plan-format.md (and its checkers) with one more plan-authoring rule. |
| 830 | not_started | 3894 | kept | New extension tree; no overlap. |
| 833 | not_started | 4031 | kept; route light_plan | Measured defect in git-commit-phase.sh with named sites; kept alone once the generated-path record moved to the slice record. |
| 840 | not_started | 7079 | kept; absorbs 754, 755, 851; route phased_plan | Owner ruling for a fully open git grant class; carries the three records that extend the same grant files. |
| 842 | not_started | 3042 | merged into 898 | Its only precondition is an idle host this machine never offers; load-aware measurement is the same problem. |
| 844 | not_started | 3257 | merged into 883 | Edits the solver offload scripts and cloud-offload.md for how a run is declared, gated or cleaned up. |
| 845 | not_started | 12283 | kept; absorbs 867 | Second owner ruling on /please (privileged operations); kept apart from the git-command class because it owes a hatch inventory first. |
| 849 | not_started | 1212 | merged into 877 | Its symptom is the standing test-common-lib.sh red in consumer repositories; retire-or-keep is settled by the /orchestrate-only goal. |
| 851 | not_started | 4835 | merged into 840 | Same grant library and wrapper as the survivor; root resolution is a defect in the code being rewritten. |
| 857 | not_started | 4009 | merged into 862 (held) | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 858 | not_started | 3202 | held; absorbs 859, 899 | Operator-direction features with no measured defect; consolidated and held. |
| 859 | not_started | 2754 | merged into 858 (held) | /promote consumes the ordering the survivor defines; same reason, sequential on the same surfaces. |
| 862 | not_started | 8022 | held; absorbs 857, 863, 864, 865, 882 | Candidacy cluster head; worth is the operator's call, so consolidated and held. |
| 863 | not_started | 5720 | merged into 862 (held) | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 864 | not_started | 4344 | merged into 862 (held) | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 865 | not_started | 4609 | merged into 862 (held) | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 866 | not_started | 4449 | merged into 880 (held) | Same three files as the survivor (slice-series.sh, slice.md, its suite); force-with-lease is already grantable, so no /please work remains. |
| 867 | not_started | 5236 | merged into 845 | Same grant object and library as the survivor: approver identity and quorum are fields on the privileged grant. |
| 868 | planning | 4620 | left alone | Runs alongside this task. |
| 874 | not_started | 2805 | merged into 883 | Edits the solver offload scripts and cloud-offload.md for how a run is declared, gated or cleaned up. |
| 875 | not_started | 5276 | merged into 877 | Filed from the same Sapience app run as the survivor; a small core fix whose symptom is a false red or a false skip. |
| 876 | not_started | 4426 | merged into 877 | Filed from the same Sapience app run as the survivor; a small core fix whose symptom is a false red or a false skip. |
| 877 | not_started | 4140 | kept; absorbs 875, 876, 849; route light_plan | One suite is still red here; carries the three other consumer-mode battery defects. |
| 880 | not_started | 5102 | held; absorbs 866, 655 | slice-series.sh additions; held with the candidacy work it depends on. |
| 882 | not_started | 2784 | merged into 862 (held) | A stage of the same milestone-to-slice pipeline (verdict, notice, picker, prep/repair tasks, WIP warning) on shared scripts. |
| 883 | not_started | 2068 | kept; absorbs 874, 844, 822; route phased_plan | Smallest live offload defect; carries the three other solver-transport records. |
| 887 | not_started | 3552 | kept | Kept alone as the task directs: no offload build can start until the warm image is rebuilt. |
| 888 | not_started | 6359 | kept; absorbs 889, 890; route light_plan | Head of the translation build chain; the design is settled in the closed design record. |
| 889 | not_started | 4741 | merged into 888 | Context prose for the same extension tree, registered in the same index-entries.json. |
| 890 | not_started | 4805 | merged into 888 | Context prose for the same extension tree, registered in the same index-entries.json. |
| 891 | not_started | 4065 | kept; absorbs 892, 893, 894, 895; route phased_plan | Carries every executable part of the translation extension and its load-and-verify close. |
| 892 | not_started | 3170 | merged into 891 | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 893 | not_started | 4431 | merged into 891 | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 894 | not_started | 4791 | merged into 891 | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 895 | not_started | 3302 | merged into 891 | Same extension tree, same manifest registration; serialized only because each was filed as its own record. |
| 896 | not_started | 2822 | kept; absorbs 897 | Core-only admission finding from the port study; carries its sibling. |
| 897 | not_started | 2521 | merged into 896 | Core-only admission finding from the same study, in the same admission library the survivor's consumers read. |
| 898 | not_started | 2630 | kept; absorbs 842 | Design record for load-aware gates; carries the idle-host re-measurement. |
| 899 | not_started | 2284 | merged into 858 (held) | Milestone placement at task creation, the same ordering concern on /review's creation path. |
| 900 | researching | 2454 | left alone | Runs alongside this task. |
| 901 | researching | 3635 | this task | This task. |
| 902 | not_started | 2617 | left alone | Runs alongside this task. |
| 903 | not_started | 2187 | left alone | Runs alongside this task. |

### External Resources

None used. Every question was answerable from the repository.

### Generated/Derived Companion Surfaces

- `specs/TODO.md`: generated in full by `generate-todo.sh` from `specs/state.json`. No hand-authored region.
- `specs/ROADMAP.md`: generated in full by `roadmap-integration.sh --regenerate`; its first line is the generated sentinel. No hand-authored region. What the file says is decided by `roadmap_milestones` and `primary_goals` in state, which this pass edits only at `batches[].task_ids`, `batches[].description` and `batches[].rationale`.
- `next_project_number` in both files' source: a cache `state-write.sh` regenerates. The pass allocates no number, so it does not move.
- `.claude-extensions.json` declares no `coupled_generated_surfaces`.

Both views regenerate through `state-write.sh --regen-todo`. Nothing else is derived from the records this pass changes.

## Decisions

1. **Survivors keep an existing number.** No new task is created, so the audit-evidence gate never fires and directories, slugs and artifact links stay valid.
2. **655 joins the slice record 880, not the two-root record.** Its own text and its real edit site say so. It ends up held either way, which is what the task description intended for it.
3. **866 joins 880, not a /please record.** Three of its four files are 880's files and its grant already exists.
4. **769 is abandoned, on a measurement.** Gate 20 passes. Its "trim before any baseline move" discipline is already written into the budget file's own notes.
5. **842 joins 898, not the solver cluster.** Its files are the core cost artifacts, and its blocker is machine load, which is 898's subject.
6. **566 joins the plan-format record.** It edits `plan-format.md` and `planner-agent.md` for the same reader.
7. **The email port becomes one record.** Six records in a strict chain on one plugin tree, whose first member is an audit: that is one task's research, plan and phases.
8. **Translation becomes two records, split at prose versus executables.** The load-and-verify step closes the second.
9. **Edges to completed tasks are dropped along with edges to archived ones.** A landed predecessor gates nothing. This removes 80 edges (59 to archived tasks, 21 to completed ones; 868's edge to 852 is left alone). Of the 53 in-scope edges between two open tasks, 48 are absorbed by a merge or dropped as ordering-only, and 5 survive on their group's survivor.
10. **One new edge: 898 to 900.** The cost artifacts 842 re-measures describe the battery 900 is about to re-tier.
11. **No route verdict on a record that owes a diagnosis, a ruling, a measurement or an inventory** (845, 887, 546, 718, 775, 798, 815, 818, 830, 896, 898), nor on a held record. Absence means research first, which is what those need.
12. **849's open question is closed here.** The three orphaned commands are retired; the work left is the prune step.
13. **Holds are set as the task description directs.** No user decision is requested: rule 2 names the clusters.

## Recommendations

**Route: `phased_plan`.** Order matters and the state is shared with four running tasks.

1. **Re-measure the baseline and re-read the map.** Confirm the 92 ids and that 868, 900, 902 and 903 are untouched by the map. If a task was created or completed since, add it to the table before writing anything.
2. **Rewrite the 34 survivors, one `state-write.sh` call each, before archiving anything.** The constituents must still be live so their text and `file_scope` can be read. Each call sets `title`, `description`, `file_scope` (union of the group, deduplicated), `dependencies`, `dependency_rationale` (pruned to the kept edges, each `{kind: "semantic", consumes: ...}`), `last_updated`, and where the map gives a route, the two `--route-verdict-creation` bindings. Check each description's length after writing. The filter is in the Appendix.
3. **Archive the 52 constituents and 769 through the abandon path**, adding `abandon_reason` ("Merged into N: ..." or the gate-20 measurement) to the task JSON first. For 671, 672, 674 and 686, delete `hold_reason`, `held_at` and `prior_status` from the JSON being archived; the survivor carries the hold. Chunks of 8 per Bash call.
4. **Set the holds**: 862, 880, 858, 530, 529 newly; 670 and 342 re-held to replace their reason. 498 is untouched. Reasons are in the map file.
5. **Repair the milestone batches in one write**, with `--regen-todo`. Expected result, from the rehearsal:

   | Milestone | Batches after | Proposed batch description |
   |---|---|---|
   | M22 | {749, 879, 862, 881, 880} {840} {858} | "Candidacy pipeline, then the slice cut modes; both open members held" / "The open grant grammar with merge, remote-write, root resolution and the prohibition text" / "Task ordering, /promote and review-time milestone assignment; held" |
   | M17 | {552} | "One record: both wait patterns rewritten on the measured cap, the copied bullet made a pointer" |
   | M4 | {833} | unchanged; the {655} batch is removed |
   | M27 | {812, 883} | "Warm queue landed; offload run mechanics carry the plan-time solving-site declaration" |
   | M7 | {533, 540, 529} {593} | "Lean guard repairs, then the recorded Lean facts; the formal routing ruling is held" / "Six plan-format amendments in one record, the Challenge measurement rule first" |
   | M18 | {745, 559, 480, 640, 757} | "Self-description defects; the census bug class is the one open member" |
   | M14 | {530, 342} | "Two held records: cslib promotion, and the books refactor with its hook ruling" |
   | M13 | {718} | "The himalaya-to-notmuch port as one record: audit through deletion" |

   Delete the `rationale` key on each changed batch; every one names an archived task. M2, M12, M20, M21, M29, M31 and the closed milestones do not change.
6. **Validate and report.** `validate-state.sh --deep` must pass. Report open count and median description length before and after, and rewrite the verdict table as executed.
7. **Commit with an explicit file list**: `specs/state.json`, `specs/TODO.md`, `specs/ROADMAP.md`, `specs/archive/state.json`, this task's directory, and the five tracked files that move (listed in the Appendix), at both their old and new paths.

**Shape for each surviving description**, aiming under 2,500 characters: what and why in two or three sentences; edit targets; "Carries" with one or two lines per archived constituent, naming its number; measured facts that cannot be re-derived; done-when. Leave out the source-store paragraph, the two deliverable rules, origin and migration narrative, backlog-audit results and territory notes: the first three load on their own and the rest is history.

**After the pass, outside its scope**: run `/roadmap`. Four gate clauses now sit in a different milestone from the record that carries them (see Risks).

## Risks & Mitigations

| Risk | Mitigation |
|---|---|
| A sibling writes `specs/state.json` between two of this pass's writes. | Every write goes through `state-write.sh`, which re-reads under the mutex. Filters select by `project_number` and never assign `.active_projects` wholesale. |
| A constituent's acceptance condition is dropped in a rewrite. | Step 2 runs before step 3, so the text is live while the survivor is written. The archive entry keeps the full original description and `abandon_reason` names the survivor. `/task --recover N` restores any of them. |
| The pass holds the two records M22's note says lead the roster. | Rule 2 of the task description names the candidacy cluster. A held task costs one acceptance to admit. Flag it in the summary so the operator sees it. |
| Gate clauses now carried in another milestone: M4's generated-path clause (880, in M22), M18's `--deep` clause (593, in M7), M27's solving-site clause (883), M22's eager-load clause (met; 769 abandoned). A milestone could read complete with its clause open. | Not repairable by batch ids alone, since an id may sit in one batch only. Named here for the `/roadmap` pass; milestone closure is a judged step with gate evidence, not automatic. |
| Archiving held constituents adds three unknown-field warnings to `validate-state.sh --archive`. | Delete the three hold fields from those four entries before the archive write (step 3). |
| 53 abandon iterations exceed a foreground call. | Chunks of 8, each about 100 s at the measured 12 s per regeneration. No backgrounding. |
| A survivor's union `file_scope` is wide (552: 32 entries, 670: 34, 530: 24). | The rehearsal passed Checks 8 and 9 with these unions. The plan phase narrows each when the task runs. |
| A creation verdict lands on a record that already consumed one. | None of the twelve has `route_verdict_usage`. 640 and 808 keep their existing verdicts and get none. |
| The median target is missed because rewrites run long. | Measure after step 2 and before archiving; a long description is cheap to shorten while its constituents are still readable in place. |
| `test-batch-admission-lib.sh` is red today. | Pre-existing and owned by 877. Do not read it as this pass's regression. |

## Context Extension Recommendations

None. This is a meta task.

## Appendix

**Machine-readable proposal**: `specs/901_consolidate_open_backlog_one_pass/reports/01_consolidation-map.json`. Keys: `groups[]` (`survivor`, `members`, `hold`, `hold_reason`, `route`, `edges`, `title`), `abandon_on_premise`, `left_alone`, `grounds`.

**Read one constituent's acceptance block**:

```bash
jq -r --argjson n 561 '.active_projects[] | select(.project_number == $n) | .description as $d
  | (["DONE WHEN","ACCEPTANCE","VERIFICATION","CHANGE REQUEST","DELIVERABLE"]
     | map(. as $m | ($d | index($m)) | select(. != null)) | .[0]) as $i
  | if $i then $d[$i:$i+1500] else $d end' specs/state.json
```

**Survivor rewrite** (rehearsed; drop the last two assignments and the flag where the map gives no route):

```bash
bash .claude/scripts/state-write.sh '
  (.active_projects[] | select(.project_number == $num)) |= (
    . + {title: $title, description: $desc, file_scope: $scope, dependencies: $deps, last_updated: $ts}
    | .dependency_rationale = $rationale
    | .route_verdict = $route_verdict
    | .route_verdict_history = (((.route_verdict_history // []) + [$route_verdict_history_entry]) | .[-10:]))' \
  --session-id "$SID" --argjson num 552 --arg title "$TITLE" --arg desc "$DESC" \
  --argjson scope "$SCOPE" --argjson deps '[]' --argjson rationale '{}' \
  --arg ts "$(date -u +%Y-%m-%dT%H:%M:%SZ)" \
  --route-verdict-creation='{"verdict":"light_plan","rationale":"...","evidence":["..."]}'
```

**Milestone repair** (rehearsed; `$gone` is the 53 archived ids, `$surv` maps each merged id to its survivor):

```bash
bash .claude/scripts/state-write.sh '
  .roadmap_milestones |= (
    reduce range(0; length) as $i ({ms: ., seen: []};
      reduce range(0; (.ms[$i].batches | length)) as $j (.;
        (.ms[$i].batches[$j].task_ids
          | map(. as $id | if ($gone | index($id)) then ($surv[$id | tostring] // null) else $id end)
          | map(select(. != null))) as $mapped
        | .seen as $seen
        | ($mapped | reduce .[] as $x ([]; if index($x) or ($seen | index($x)) then . else . + [$x] end)) as $ded
        | .ms[$i].batches[$j].task_ids = $ded
        | .seen += $ded)
      | .ms[$i].batches |= map(select((.task_ids | length) > 0)))
    | .ms)' \
  --session-id "$SID" --argjson gone "$GONE" --argjson surv "$SURV" --regen-todo
```

Batch descriptions and the `rationale` deletions are a second small filter keyed on milestone id and the batch's first task id.

**Tracked files that move to `specs/archive/`**: `specs/544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md`; `specs/859_promote_command_for_goals_milestones_and_tasks/reports/00_seed-promote-design.md`; and `.return-meta.json` under `specs/655_branch_aware_orchestration_and_squash_landing/`, `specs/754_please_grant_merge_and_remote_write_operations/` and `specs/769_gate20_eager_load_budget_over_baseline/`. Thirteen other constituent directories exist and are empty; the rest have none.

**Rehearsal result** (sandbox copies, final map): 39 open with 901 still counted, 8 held, 9 edges, Checks 8, 9 and 13 pass, no dangling reference, no cycle, 0 failures.

**Edges after the pass**: 845 to 840, 880 to 862, 891 to 888, 540 to 533, 883 to 887, 898 to 900; and on tasks left alone, 902 to 868, 903 to 902, 868 to 852.
