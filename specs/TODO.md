---
next_project_number: 904
---

# TODO

## Task Order

*Updated 2026-12-18. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 342,384,437,498,529,530,533,540,544,546,550,552,566,593,640,670,671,674,679,686,718,775,808,813,818,822,830,833,840,842,844,849,857,858,862,868,875,876,877,883,887,888,896,897,898,899,900,901 | -- | extensions, literature, neovim, ... |
| 2 | 561,576,594,655,672,719,728,754,798,801,815,824,859,863,866,874,880,889,902 | 530,533,552,566,593,670,718,833,840,858,862,868,887,888 | extensions, neovim, orchestrator, ... |
| 3 | 454,595,720,729,755,817,845,851,864,867,882,890,903 | 561,594,719,728,754,815,863,880,889,902 | extensions, neovim, orchestrator, ... |
| 4 | 596,641,721,769,865,891 | 454,595,720,755,857,864,890 | neovim, agent-system, agent-system-git-surface, ... |
| 5 | 642,722,892 | 641,721,891 | neovim, agent-system, core-agent-system |
| 6 | 893 | 892 | core-agent-system |
| 7 | 894 | 893 | core-agent-system |
| 8 | 895 | 894 | core-agent-system |

**Grouped by Topic** (indented = depends on parent):

### Extensions

342 [HOLD] — Refactor the books extension's context corpus against the...
384 [NOT STARTED] — Adjudicate whether a books reconciliation postflight...
498 [HOLD] — Replace the email preference harvest tally substrate
830 [NOT STARTED] — Create a logos extension on top of typst: house rules,...
728 [NOT STARTED] — Promote the Mathlib lint/CI toolchain cluster from cslib into...
  └─ 729 [NOT STARTED] — Generalize cslib's /vet into a repo-agnostic...

### Literature

437 [NOT STARTED] — Repair the Zotero sqlite-reconstruction export path: lost CSL...

### Neovim

718 [NOT STARTED] — Audit the himalaya UI tree and settle the notmuch.nvim...
  └─ 719 [NOT STARTED] — Install notmuch.nvim and build the notmuch data-layer adapter
    └─ 720 [NOT STARTED] — Port the preserved email UI layer onto the notmuch adapter
      └─ 721 [NOT STARTED] — Rewire the leader-m email keymaps and which-key surface
        └─ 722 [NOT STARTED] — Port retained tests, verify, and retire the himalaya tree
  └─ 801 [NOT STARTED] — Consolidate the himalaya plugin docs tree so each document...

### File Scope Lifecycle

858 [NOT STARTED] — Let tasks be ordered by dependency or priority, and make...

### Orchestrator

670 [HOLD] — Build the two-root contract in the dispatch composer and the...
  └─ 672 [HOLD] — Classify every remaining project-root consumer as code-root,...
671 [HOLD] — Make the write-time and git-guard hooks two-root aware
674 [HOLD] — Build batch worktree cleanup, retention on partial batches,...
686 [HOLD] — Create the per-batch worktree and batch branch when isolation...
655 [NOT STARTED] — Declare generated paths so they collapse in review
798 [NOT STARTED] — A task can name a prerequisite in another repository,...
815 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
  └─ 817 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
863 [NOT STARTED] — Carry an achieved milestone and its qualifying slices to the...
  └─ 882 [NOT STARTED] — Warn when too many milestones are started and unfinished, and...

### Agent System

529 [NOT STARTED] — Evaluate whether formal:logic implement routing should...
530 [NOT STARTED] — Land the three agent-system context extensions recorded by...
533 [NOT STARTED] — lake-build-guard replays stale result for env lean FILE
  └─ 576 [NOT STARTED] — Record the Lean verification-tier gate-naming rule, the...
540 [NOT STARTED] — Record five measured lean4 facts: the decide-synthesis...
544 [NOT STARTED] — Make a fixture-dependent Lean gate statement expressible and...
546 [NOT STARTED] — Diagnose the zero-result literature retrieval and settle the...
550 [NOT STARTED] — Probe the Lean LSP index state at dispatch start and...
552 [NOT STARTED] — Extend the bounded-waiter lint beyond Rule 2 to the...
  └─ 561 [NOT STARTED] — Record the load-sized bound and the diagnostic-preserving...
    └─ 454 [NOT STARTED] — State the result-needed-this-turn criterion for choosing the...
      └─ 641 [NOT STARTED] — Re-ground the documented foreground-wait cap and make the...
        └─ 642 [NOT STARTED] — Re-propagate the amended bounded-wait contract bullets to the...
566 [NOT STARTED] — Document that the validate-state.sh cycle check requires...
593 [NOT STARTED] — Require pinned Lean Challenge signatures to be measured at...
  └─ 594 [NOT STARTED] — Size symmetric-pair phases and iteration obligations separately
    └─ 595 [NOT STARTED] — Define Goal Polarity semantics for decision-gate plans
      └─ 596 [NOT STARTED] — Separate generator-written files from hand-edited read-only...
  └─ 824 [NOT STARTED] — Reconcile the light-tier plan size target with the one plan...
640 [RESEARCHED] — Add a derived-percentage bug class to the census methodology...
818 [NOT STARTED] — Evaluate and narrowly integrate the Jev decision model into...
833 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET:...
842 [NOT STARTED] — Re-measure the two suite/gate cost artifacts under a...
849 [NOT STARTED] — Teach the deploy to prune orphaned command files that no...
868 [IMPLEMENTING] — Give every delivery clash a cause: aggregate the ledger per...
  └─ 902 [NOT STARTED] — Make the self-improvement loop act on recurring causes and...
    └─ 903 [NOT STARTED] — Revise /meta to amend before it creates, state what each...
875 [NOT STARTED] — Fix specs\_tree\_is\_gitignored so a mixed specs posture is...
876 [NOT STARTED] — Give run-all.sh a consumer-mode skip channel so...
877 [NOT STARTED] — Fix the two genuinely red core test suites in the source...
899 [NOT STARTED] — Wire milestone assignment into /review's task-creation path
900 [IMPLEMENTING] — Move the slowest core suites to an on-demand tier so the...
901 [IMPLEMENTING] — Consolidate the open backlog in one pass: merge clusters,...
769 [NOT STARTED] — Bring the orchestrator eager-load budget back under baseline,...
859 [NOT STARTED] — Add /promote: raise tasks, and the goals and milestones that...

### Sapience

679 [RESEARCHED] — Give a collaborator who does not use this extension picker a...
775 [NOT STARTED] — Quiet sf1-dev presentation: remove the tab-title text, SF-1...

### Agent System Git Surface

857 [NOT STARTED] — Add the pr-repair task type and propose one from a red CI tracker
  └─ 865 [NOT STARTED] — Propose one prep task per named candidacy defect class, with...
862 [NOT STARTED] — Derive a slice-candidacy verdict against the live difference...
  └─ 880 [NOT STARTED] — Cut a slice at a milestone's completion commit, for trees...
    └─ 864 [NOT STARTED] — One approval picker that turns a candidacy verdict into...
      └─ 865 [NOT STARTED] — Propose one prep task per named candidacy defect class, with... (see above)
754 [NOT STARTED] — Extend the /please grant mechanism to authorize pull-request...
  └─ 755 [NOT STARTED] — State merging explicitly in pr-prohibition.md instead of...
  └─ 851 [NOT STARTED] — Resolve the push-grant store from one root and let the...
  └─ 867 [NOT STARTED] — Give a grant an approver identity and a quorum class, with...
866 [NOT STARTED] — Let a pushed or open slice be re-cut in place, so repairing...

### Solver Extension

822 [NOT STARTED] — Add declaration-side enforcement for a plan phase's solving...

### Git

840 [NOT STARTED] — Replace /please's closed grant grammar with an open...
845 [NOT STARTED] — Give /please a privileged-operation grant class so any...

### Cloud Offload

808 [PARTIAL] — Account for the rented machine solving one control nearly...
844 [NOT STARTED] — Add a non-Lake offload target shape to the solver transport...
883 [NOT STARTED] — Make the offload replay gate follow the batch list
887 [NOT STARTED] — SOURCE STORE IS THE EDIT TARGET for any script or doc change:...
  └─ 874 [NOT STARTED] — Keep exactly the warm images that a repository still uses,...

### Nix Extension

813 [NOT STARTED] — Recommend a clean git tree before a NixOS rebuild in the nix...

### Core Agent System

888 [NOT STARTED] — Create the translation extension skeleton, its manifest and...
  └─ 889 [NOT STARTED] — Write the shell-to-typed idiom mapping context files for the...
    └─ 890 [NOT STARTED] — Write the port-pipeline, shell/native seam,...
      └─ 891 [NOT STARTED] — Write the port equivalence case-list contract and its...
        └─ 892 [NOT STARTED] — Write the module-layering import-direction lint and its test...
          └─ 893 [NOT STARTED] — Write the port research and implementation agents and their...
            └─ 894 [NOT STARTED] — Write the port phase-sizing plan-authoring context file and...
              └─ 895 [NOT STARTED] — Load the translation extension, redeploy, and verify routing,...
896 [NOT STARTED] — Add a reviewed subtractive path for correcting a wrong...
897 [NOT STARTED] — Pass the dispatch phase into batch collision admission so a...
898 [NOT STARTED] — Make gate verdicts load-aware so fixed timeouts and benchmark...

## Tasks

### 903. Revise /meta to amend before it creates, state what each change removes, and shrink the builder
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #902 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 902

**Description**: Revise the /meta command, its skill and the meta-builder agent so that system-building work leans toward a smaller, simpler system, and the builder itself is small.

WHY. `agents/meta-builder-agent.md` is 1,227 lines, `skills/skill-meta/SKILL.md` 355, `commands/meta.md` 284, and the creation standard they apply (`docs/reference/standards/multi-task-creation-standard.md`) 813. The tasks this path writes have a 4.4k-character median description and reach 20k, most of it restated rules and provenance. Task-Count Reasoning already defaults to consolidation within one creation call; nothing applies the same test against what the open backlog already intends, and nothing asks what a proposed change removes.

WHAT TO BUILD (source store under agent-system/extensions/core/, redeploy after), citing the simplicity standard that task 902 creates and restating none of it:
1. Amend before create. When a proposal's cause or edit target is already covered by an open task, /meta revises that task. A new task needs a stated reason the open one cannot carry it.
2. Every proposed task states what it removes or simplifies and its expected net size. A task that only adds says why no removal or simplification answers the same need.
3. A description budget: what and why, the edit targets, the done-when, and measured facts that cannot be re-derived. Rules that auto-load are not restated. Propose the character ceiling from the existing corpus.
4. A creation-set route verdict on every task /meta files whose edit sites are named, so small changes skip phases they do not need.
5. Shrink the builder: cut `meta-builder-agent.md`, `skills/skill-meta/SKILL.md` and `commands/meta.md` to what a dispatch needs at its point of use, moving nothing into a new file that could simply be deleted.

OUT OF SCOPE: the single-create path in `commands/task.md` beyond what /meta delegates to; the backlog itself (task 901).

DONE WHEN: a dry run of /meta over three recent channel (b) proposals from specs/events.jsonl is reported, showing which would now amend, which create, and each description's length; the three builder files total materially fewer lines, with before and after figures reported.

---

### 902. Make the self-improvement loop act on recurring causes and prefer removal to a new guard
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #868 (implementing)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 868

**Description**: Revise the mechanisms that turn a run's friction into agent-system work, so the system keeps learning from every run but answers what it learns with the smallest change that works, and often with a deletion.

WHY. 102 /orchestrate runs since 2026-11 recorded 913 channel (b) agent-system proposals and 289 channel (c) follow-ups in specs/events.jsonl, about twelve per run. Over the same months the source store grew from 1,075 to 1,902 files and its lint scripts from 16 to 106, while implement-phase median wall-clock went from 13.5 to 50 minutes. An incident tends to be answered with a new guard, lint or paragraph; nothing in the loop weighs the standing cost of that answer or asks whether removing the cause is cheaper. `context/contracts/conclusion-stage.md` is itself 711 lines.

THE DOCTRINE, stated once in one short standard under agent-system/extensions/core/context/standards/ that every surface below cites by path and none restates:
1. Learn from everything, act on causes. Every finding is still recorded. A minor finding becomes agent-system work only when its cause recurs or its severity is major. Propose the recurrence threshold from the ledger; three is the starting guess.
2. One standing record per cause. A new instance of a cause that already has an open task attaches to that task as evidence. It never becomes a sibling task.
3. Removal first. A proposed response answers, in order: can the thing that failed be deleted, can it be simplified, can the harness's own mechanism replace it, and only then what would be added. The first workable rung wins.
4. A response states its standing cost (lines, suites, per-run seconds, context loaded) beside its benefit, and names what it removes.
5. Measured harness behaviour is probed where it is needed, not transcribed into prose as constants.

SURFACES TO REVISE (source store, redeploy after): the conclusion stage's classification and its channel (b)/(c) recording in `context/contracts/conclusion-stage.md`; /fix (`commands/fix.md`, `skills/skill-fix/SKILL.md`); /telemetry --meta (`commands/telemetry.md`, `skills/skill-telemetry/SKILL.md`). Apply the doctrine to these files themselves: each should come out shorter.

RELATED: task 868 builds the read-only per-cause aggregation this doctrine reads from. Build on its cause taxonomy and do not duplicate it.

DONE WHEN: a replay of the last ten recorded conclusion stages under the revised rules is reported, with proposals before and after; the standard exists and is cited, never copied; the total line count across the revised surfaces is lower than before, with both figures reported.

---

### 901. Consolidate the open backlog in one pass: merge clusters, hold dormant work, shorten every record
- **Status**: [IMPLEMENTING]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [901_consolidate_open_backlog_one_pass/reports/01_consolidate-open-backlog.md]
- **Plan**: [901_consolidate_open_backlog_one_pass/plans/01_consolidate-open-backlog.md]

**Description**: Revise every open task in specs/state.json in one pass, so the backlog is smaller, each record is short, and no two records edit the same files for the same reason.

WHY. 88 tasks are open and 77 of them are meta (2026-12-17). Open descriptions have a 4.4k-character median and a 20k maximum, much of it restating rules that auto-load (the source-store edit target, the two deliverable rules). 59 of 134 dependency edges on open tasks point at archived tasks. Whole clusters serialize on one file pair and would each pay a full research, plan and implement cycle.

THE CLUSTERS. A starting proposal: re-derive membership from file_scope and the descriptions, and record a verdict for every open task.
- Bounded wait: 552, 561, 454, 641, 642 -> ONE task, content settled. Rewrite `external-process-wait.md` and `bounded-build-waiter.md` around the measured 180 s foreground cap and the harness's own background-plus-notification path (a dispatched subagent was observed resuming on that notification, 2026-12-17, one trial), shrinking both. Replace the bullet copied verbatim into 23 agent contracts with a pointer, so re-propagation stops existing. Add a lint only if a violation recurs afterwards.
- /please grant ladder: 754, 755, 840, 845, 851, 866, 867 -> 2.
- Milestone and slice candidacy: 857, 858, 859, 862-865, 880, 882, 899 -> at most 3.
- Translation extension: 888-895 -> 2 or 3.
- Lean plan and challenge guards: 533, 540, 544, 550, 576, 593-596, 824 -> 2 or 3.
- Solver offload: 808, 822, 842, 844, 874, 883, 887 -> 887 alone, the rest 1 or 2.
- Two-root and worktree, all on hold: 655, 670, 671, 672, 674, 686 -> one held record.
- Extensions not loaded in this repository (books, cslib, formal): 342, 384, 529, 530, 728, 729 -> one held record per extension, or abandon where the description's own premise no longer holds.
Target: roughly 25 to 30 open tasks.

RULES OF THE PASS
1. Nothing is lost silently. A merged task's surviving record carries each constituent's acceptance condition in a line or two and names the archived constituents. Constituents are archived through the sanctioned abandon path, which stays recoverable.
2. Where a cluster's worth is the operator's call (candidacy, two-root, unloaded extensions), consolidate and HOLD. Never abandon on judgment alone.
3. Each surviving description holds: what and why, the edit targets, the done-when, and measured facts that cannot be re-derived. No restated rules, no provenance narrative, no migration history. Aim under 2,500 characters.
4. Drop dependency edges to archived tasks. Keep an edge only where one task cannot be verified before the other lands.
5. Set a creation-set route verdict (`implement_direct` or `light_plan`) on every record that is prose-only or names its edit sites, so small work stops paying three phases.
6. Leave alone: completed tasks, and tasks 868, 900, 902 and 903, which run alongside this one.

HOW. Every write goes through the existing surfaces (`state-write.sh`, the abandon mode in `context/patterns/task-abandon-mode.md`, `manage-topics.sh`, roadmap regeneration). No hand edit of specs/state.json or specs/TODO.md. A milestone batch that names an archived task is repaired in the same pass.

LANDING TARGET: specs/state.json and specs/TODO.md, plus a verdict table under this task's own reports/ directory listing every task open at the start with its disposition (kept, merged into N, held, abandoned) and a one-line ground.

DONE WHEN: validate-state.sh passes; the verdict table accounts for every task that was open at the start; the open count and the median description length are reported before and after.

---

### 900. Move the slowest core suites to an on-demand tier so the default battery fits one foreground call
- **Status**: [IMPLEMENTING]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [900_slow_suites_on_demand_tier_default_battery/reports/01_slow-suites-on-demand-tier.md]
- **Plan**: [900_slow_suites_on_demand_tier_default_battery/plans/01_slow-suites-on-demand-tier.md]

**Description**: Move the slowest core test suites out of the default battery into an on-demand tier, so a routine gate-8 run finishes inside one foreground Bash call.

WHY. Implement-phase median wall-clock in this repository rose from 13.5 minutes (2026-07) to 50 minutes (2026-12) while core suites grew from 12 to 337 (specs/events.jsonl; git history of agent-system/). The harness moves a foreground Bash call to the background at 180 s whatever its `timeout` parameter says: probed 2026-12-17 in a dispatched subagent, `sleep 240` with timeout 600000 returned "moved to the background after running for 180s". Gate 8 was last measured at 662 s (`scripts/gate-cost-model.csv`, 2026-10-19), so every full battery run crosses that cap; that is where the stranded-waiter incidents behind the bounded-wait tasks come from. One suite sets the floor: `test-gate-cache-equivalence.sh` at 543 s. Nine suites over 30 s account for 1,078 of 1,409 serial seconds in `scripts/tests/suite-cost-hints.txt` (2026-11-30).

WHAT TO BUILD, in the source store under agent-system/extensions/core/ (redeploy after):
1. One tier declaration that `scripts/tests/run-all.sh` reads, naming the on-demand suites. Start from the nine over 30 s, re-derived from the hints file rather than trusted from this note.
2. The default run-all.sh and gate-8 invocations skip that tier and say so in one line (how many skipped, which flag includes them). An explicit flag runs everything.
3. An on-demand suite still runs when the touched-path map selects it for a path the edit touched. The tier changes the default, never the narrowed selection.
4. Reuse `--skip-slow` if it can carry this. Do not add a second mechanism beside it.

PREFER REMOVAL. For each demoted suite the plan states whether it should instead be deleted or shrunk. `specs/decisions/suite-cost-delete-keep-verdict.md` returned 0 DELETE of 14 under a criterion that cannot return DELETE for a suite with any unique property; a suite costing 543 s per run needs a stronger ground than uniqueness.

DONE WHEN: a default battery run on this host completes under 180 s wall-clock, measured and recorded with the load at the time; the on-demand tier runs green under its flag; the change's net line count is reported and is not positive unless the plan says why.

RELATED OPEN RECORDS in the same territory, not part of this one: 842 (re-measure cost artifacts), 876 (run-all consumer-mode skip channel), 898 (load-aware gate verdicts).

---

### 899. Wire milestone assignment into /review's task-creation path
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 881

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key.

THE GAP. /review creates tasks and is the one creation surface that does not place them in a milestone. The Multi-Task Creation Standard's Component 9 (Milestone Assignment) records it as the sole `No (out of scope; see follow-up)` cell in the Current Compliance Status table, beside /task, /meta, /fix, /fix-it and /spawn, which all place a new task or record `none` through context/patterns/milestone-assignment-pattern.md. /review is already the least Component-compliant surface in that table's own account: it satisfies neither Task-Count Reasoning (0), nor Footprint Overlap (4a), nor the Landing Target Gate, and its Backlog Reconciliation is a per-task question rather than the shared filter.

WHAT TO BUILD. Wire Component 9 into /review's own task-creation path, by reference to the shared pattern and with no restated copy of its ranking rules, following the precedent /fix-it sets: derive the assignment where the backlog audit verdicts already land, render the result into the confirmation /review already shows rather than adding a question, and fuse the membership write into the same state-write.sh call that creates the task so task_ids never names a not-yet-existing task. Record `none` as a deliberate disposition on the none branch. Probe roadmap_entries_shape first and skip the whole step silently in a store with no milestone layer.

DONE WHEN
  - /review places each task it creates in a milestone or records `none`, through the one shared pattern.
  - The proposal names the evidence it rests on.
  - /review asks no more questions than it does today.
  - The Component 9 compliance cell for /review stops reading `No (out of scope; see follow-up)` and names the real landed location.
  - verify-deploy.sh passes after the redeploy.

LEFT OUT: /review's three other open Component gaps (0, 4a, Landing Target Gate), which are separate wiring tasks; placing the tasks /review has already created, which is a /roadmap pass.

---

### 898. Make gate verdicts load-aware so fixed timeouts and benchmark bands stop acting as load detectors
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Gates whose pass criteria are FIXED -- a fixed timeout, a fixed spawn bound, a fixed benchmark band -- stop being correctness checks under concurrency and become LOAD DETECTORS. The same change passes on an idle machine and fails with four sibling dispatches running, and the red says nothing about the change. Worse, the failure is indistinguishable from a real regression, so it either trains readers to discount gate output or costs a cycle to re-run.

THIS IS A CORE-ONLY FINDING, AND NAMING IT AS SUCH IS THE FINDING -- NOT A DEFERRAL. The surfaces are `agent-system/extensions/core/scripts/verify-deploy.sh` and `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`, neither of which an extension may reach. It is filed as its own record precisely because folding it into an extension's build chain would make an extension record edit core.

== GROUNDS ==

This was the strongest-evidenced of the agent-system failures surfaced while driving a real Bash-to-TypeScript port, and it reproduced in this repository under a multi-dispatch batch. The design record filed under the slug port_pipeline_and_translation_extension_design carries the full account.

== THE TWO ADMISSIBLE SHAPES ==

Either give a gate the load it is running under, so its band can scale with concurrency; or have it DECLINE TO CHARGE a load-induced red at all, reporting the measurement as indeterminate rather than as a failure. What is NOT admissible is widening every band until nothing fails, which removes the detector along with the false positive. Choose one shape, per gate, with the choice recorded and justified against that gate's own purpose.

== SCOPE ==

Research which gates carry fixed timing or spawn-count criteria before proposing a shape; a census is part of this record's own research phase, not an assumption carried into it.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 897. Pass the dispatch phase into batch collision admission so a plan-phase dispatch is not deferred behind a sibling implementation
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Batch collision admission is PHASE-BLIND: it defers a dispatch whose declared file_scope overlaps a concurrently admitted sibling's, without regard to which lifecycle phase the deferred dispatch is in. A PLAN-phase dispatch writes only under `specs/` -- it writes no file in the territory it is being deferred over -- yet it is held behind a sibling IMPLEMENTATION that does. The deferral buys nothing and costs a dispatch slot.

THIS IS A CORE-ONLY FINDING, AND NAMING IT AS SUCH IS THE FINDING -- NOT A DEFERRAL. The surfaces are `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` and `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh`, neither of which an extension may reach. It is filed as its own record precisely because folding it into an extension's build chain would make an extension record edit core.

== GROUNDS ==

Observed while driving a real Bash-to-TypeScript port through this agent system: missing sibling ordering edges were discovered only at admission time, and phase-blind admission compounded the cost by deferring planners behind implementers. The design record filed under the slug port_pipeline_and_translation_extension_design carries the full account.

== WHAT THE REMEDY MUST ESTABLISH BEFORE CHANGING ANYTHING ==

That a plan-phase dispatch genuinely writes nothing outside `specs/` -- MEASURED against the planner's actual write surface, not assumed from its job description. If any plan-phase write path reaches outside `specs/`, the exemption must be narrowed to the paths that are actually safe, or declined with that measurement as its grounds. A wrong exemption here produces a real concurrent-write collision, which is strictly worse than the deferral it removes.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 896. Add a reviewed subtractive path for correcting a wrong declared file_scope entry
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: A task's declared `file_scope` can name the wrong path -- most commonly a module directory name guessed before research could know it. The feedback mechanism that corrects a declared scope UNIONS the corrected entry alongside the wrong one rather than replacing it, so a corrected scope keeps the wrong entry forever and every downstream consumer of that scope (admission collision detection, commit containment, staging derivation) keeps honouring a path the task never touches.

THIS IS A CORE-ONLY FINDING, AND NAMING IT AS SUCH IS THE FINDING -- NOT A DEFERRAL. The surface is `agent-system/extensions/core/scripts/update-task-status.sh`, which no extension may reach. It is filed as its own record precisely because folding it into an extension's build chain would make an extension record edit core.

== GROUNDS ==

Observed repeatedly in a real Bash-to-TypeScript port driven through this agent system: declared file_scope named the wrong module directory names, so every research round had to emit a corrected scope, and the union semantics meant each correction added rather than replaced. The design record filed under the slug port_pipeline_and_translation_extension_design carries the full account in its research report.

== THE CONSTRAINT THE REMEDY MUST PRESERVE ==

The additive-only design exists to guarantee NO FALSE NEGATIVES: a path a task actually touches can never be silently dropped from its declared scope, because nothing subtracts. A naive subtractive flag reverses that guarantee outright. The remedy must therefore be a REVIEWED subtractive path -- a removal that is recorded, attributable, and visible on the entry itself, in the same spirit as the audit-evidence gate's recorded-override escape hatch -- not an unreviewed `--file-scope-remove`. Design that review surface; do not simply invert the existing flag.

== SCOPE ==

Research the existing union-merge call sites and their consumers before proposing a shape. This record owns the remedy's design and implementation; it owns no extension file.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 895. Load the translation extension, redeploy, and verify routing, docs and hook resolution end to end
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #894 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 894

**Description**: Load the completed `translation` extension into this repository, redeploy, and verify the whole add-on end to end against the live deployed tree rather than against the source store.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== WHAT THIS RECORD OWNS ==

1. Load the extension via the sanctioned path (the extension picker, or `bash .claude/scripts/deploy-headless.sh`), confirming that its declared dependency on the base typescript extension AUTO-LOADS that extension silently, and recording whether it did.
2. Redeploy, using the bounded-wait idiom -- never an unbounded foreground wait.
3. Verify end to end, each result recorded as observed:
   - `check-extension-docs.sh` clean for `translation`.
   - EXTENSION.md at or under the 60-line Rule U ceiling AFTER merge.
   - Every index entry's `line_count` matches the deployed file on disk.
   - The claudemd merge landed under its declared `section_id` and the index merge landed every entry.
   - The opencode_json merge landed both agent keys.
   - A LIVE routing resolution for the extension's own task_type through all three phases, and a LIVE hook resolution selecting this extension's verification hook -- measured against the deployed tree, not predicted from the manifest.
4. Record whether the task_type form adopted by the skeleton record (compound, or the pre-authorized bare fallback) survived the live resolution, and name the measurement.

== SCOPE NOTE ==

This record's file_scope declares `__WHOLE_TREE__` because a redeploy regenerates the whole deployed `.claude/**` tree, plus `.claude-extensions.json`, which the load edits. It authors no new source-store file; every file it verifies was written by a predecessor record.

== VERIFICATION ==

- Every check above is recorded with its observed result, pass or fail -- a check not run is recorded as not run, never as passed.
- `bash .claude/scripts/verify-deploy.sh` discharges the deployed-vs-source drift gate at or after the redeploy, never before it.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 894. Write the port phase-sizing plan-authoring context file and the verification lifecycle hook that wraps the base verify script
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #893 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 893

**Description**: Write the plan-authoring context file that makes a port's phases survive a dropped dispatch, and the verification lifecycle hook that wraps the base typescript extension's own verify script.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== FILE 1: THE PHASE-SIZING CONTEXT ENTRY ==

`agent-system/extensions/translation/context/project/translation/patterns/port-phase-sizing.md`. The rules: one commit per phase; a green phase is committed BEFORE the next begins; no phase depends on an uncommitted predecessor; and the closing trio -- benchmark registration, docs plus the equivalence case list, and the gate -- is placed as SEPARATE phases, because those are both the longest-running and the likeliest to be cut short. This is the single transferable sizing rule a real port's record established: seventeen phases across eleven dispatches produced ten `partial` returns and lost nothing.

WHY THIS IS A CONTEXT FILE AND NOT A PLANNING SKILL OR AGENT. The planning obligation is discharged by the SHARED core planner-agent, which already queries the deployed context index for a `project/**` entry whose `load_when.task_types[]` contains the dispatch's own task_type AND whose `keywords[]` name `plan-authoring`, and reads every hit before decomposing phases. This file therefore carries `plan-authoring` in its `keywords` and the extension's own task_type in `load_when.task_types`, and its `load_when.agents[]` names ONLY this extension's two port agents. Adding core's planner-agent to that array is the REJECTED alternative and must not be done: the adaptive query ORs its dimensions, so it would load port-planning content into every other domain's plan dispatch. The lean extension's own plan-authoring entry is the live precedent for this shape -- read it before writing this entry.

== FILE 2: THE VERIFICATION HOOK ==

`agent-system/extensions/translation/scripts/translation-verify.sh`, declared as the `verification` lifecycle hook in the manifest's top-level `hooks` block. ITS FIRST ACTION MUST BE TO INVOKE THE BASE TYPESCRIPT EXTENSION'S `typescript-verify.sh` EXPLICITLY. This is not defensive duplication: hook resolution selects exactly ONE extension by exact task_type string equality and runs exactly that one manifest's script, so hooks do NOT chain across a dependency edge and the base hook is otherwise unreachable. Declaring the dependency is necessary for the reused context and rule files; it is not sufficient for hooks. After that delegation, run both of the extension's own lints. Report per sub-check, and never report a pass when nothing was configured to check.

`agent-system/extensions/translation/scripts/tests/test-translation-verify.sh` -- its suite, which must include an explicit assertion that the delegation to the base verify script actually happened, not merely that the hook exited 0.

== SHARED REGISTRATION FILES ==

Appends to `agent-system/extensions/translation/index-entries.json` (the phase-sizing entry, with its `plan-authoring` keyword); touches `agent-system/extensions/translation/manifest.json` (the hooks block and provides.scripts) and `agent-system/extensions/translation/README.md`.

== VERIFICATION ==

- The hook's suite passes, including the delegation assertion.
- The phase-sizing entry's index record carries `plan-authoring` in keywords, the extension's task_type in load_when.task_types, and does NOT name core's planner-agent in load_when.agents.
- check-extension-docs.sh is clean for `translation`.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 893. Write the port research and implementation agents and their two lifecycle skills, and rule on the agent-contract lint arrays
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #892 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 892

**Description**: Write the translation extension's two agents and two skills, register them in routing and OpenCode, and apply the core agent-contract lint's four curated-array classification rules to the new implementation agent.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== FILES THIS RECORD OWNS (4 new, plus registrations) ==

1. `agent-system/extensions/translation/agents/port-research-agent.md` -- reads the REFERENCE REVISION (`git show <rev>:<path>`), never the live tree, because a port's reference behaviour is the behaviour at the revision the port forked from, not whatever the script says today. Emits the reference-case census as a first-class artifact SECTION with per-suite counts, never as prose.
2. `agent-system/extensions/translation/agents/port-implementation-agent.md` -- executes the nine-stage order the pipeline context file declares, commits once per phase, and REFUSES to close a module without both its equivalence case list and the removal of the shell-backed side in the same record. A module closed with its shell fallback still live is not ported; it is duplicated.
3. `agent-system/extensions/translation/skills/skill-port-research/SKILL.md` -- the research lifecycle wrapper: reference-revision resolution, the shell-suite case census, and the layering-map read.
4. `agent-system/extensions/translation/skills/skill-port-implementation/SKILL.md` -- the implementation lifecycle wrapper: stage-order enforcement, per-phase commit discipline, and both lints run as in-phase checks rather than as a closing afterthought.

Registrations: the `routing_agents` entries in `agent-system/extensions/translation/manifest.json` (research and implement name these two agents; plan names core's planner-agent and is NOT a new agent), the two `opencode-agents.json` keys with `mode` "subagent" and a prompt of `{file:.claude/agents/<agent>.md}` mirroring the base typescript extension's two entries, the EXTENSION.md skill-agent mapping rows (watch the 60-line ceiling), and the README per-asset table.

== THE CORE AGENT-CONTRACT LINT RULING ==

`agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` carries four curated arrays -- IN_SCOPE_RELATIVE_PATHS (30 members), OWNERSHIP_IN_SCOPE_RELATIVE_PATHS (14), BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS (14), MODIFIED_FILES_IN_SCOPE_RELATIVE_PATHS (11). The lint infers scope for NONE of them. Apply each array's own classification rule to `translation/agents/port-implementation-agent.md` and RECORD THE RULING PER ARRAY. A reasoned "out of scope" is as valid a result as an addition. Silence is not: an unclassified new implementation agent is the defect this step exists to prevent.

== VERIFICATION ==

- Both agents and both skills exist with the frontmatter their file classes require; check-extension-docs.sh is clean for `translation`.
- EXTENSION.md is still at or under 60 lines after the mapping rows are added.
- The agent-contract lint passes, and the summary records the ruling for each of the four arrays by name, including each reasoned exclusion.
- opencode-agents.json parses and its two keys mirror the base extension's shape.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 892. Write the module-layering import-direction lint and its test suite
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #891 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 891

**Description**: Write the lint that enforces the module-layering invariant a port's layering map declares, and its test suite.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== FILES THIS RECORD OWNS (2) ==

1. `agent-system/extensions/translation/scripts/port-layering-lint.sh` -- an import-direction check over a module map conforming to the schema the pipeline-and-seam record landed at `agent-system/extensions/translation/context/project/translation/standards/module-map-schema.md`. The invariant: a module may import any LOWER layer, and a SAME-layer module only when its own `imports` list names it. Any upward import is a violation. Reports every violation with the importing module, the imported module, and both layers; exits non-zero when any violation exists. Refuses, loudly and non-zero, a map that does not conform to the schema -- never treats an unparseable map as a clean result.
2. `agent-system/extensions/translation/scripts/tests/test-port-layering-lint.sh` -- its suite, with a negative control for each rule: an upward import must fail; a same-layer import NOT named in the importing module's own `imports` list must fail; a malformed map must fail distinguishably from a clean pass.

Read the schema file this record depends on before writing the lint; do not re-derive the invariant from the lint's own convenience.

== SHARED REGISTRATION FILES ==

Touches `agent-system/extensions/translation/manifest.json` (provides.scripts) and `agent-system/extensions/translation/README.md` (the per-asset table). This record adds NO context file and therefore does not touch index-entries.json.

== VERIFICATION ==

- The lint's suite passes, including all three negative controls.
- The lint run against a deliberately conforming map exits 0 and reports no violation; against a map with one upward import, it exits non-zero and names that exact edge.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 891. Write the port equivalence case-list contract and its validator script with a test suite
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #890 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 890

**Description**: Write the contract that governs how a port establishes and RECORDS equivalence with the script it replaces, plus the script that validates a case list against it.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== FILES THIS RECORD OWNS (3) ==

1. `agent-system/extensions/translation/context/contracts/port-equivalence-case-list.md` -- the case-list schema. Per suite: a case count, a carried count, a dropped count, and per-row parenthesised counts that MUST sum to the suite subtotal. A mandatory arithmetic self-check over those sums. A dropped reason drawn from a closed eight-kind enum: argument grammar, exit codes, message strings, unused flags, layer reassignment, no owner in this module, suite self-properties, dependency removed. For a CARRIED case, the test that now states it AND which module that test lives in -- a carried case with no named test is not carried, it is asserted.
2. `agent-system/extensions/translation/scripts/port-case-list-validate.sh` -- validates one case list against that contract: per-row counts sum to the subtotal, every dropped reason is in the enum, every carried row names both a test and a module. Exits non-zero on any violation, naming each. Never passes silently on an empty or unparseable list.
3. `agent-system/extensions/translation/scripts/tests/test-port-case-list-validate.sh` -- its suite, including a negative control: a case list with a deliberately wrong subtotal must FAIL the validator, and a list with a reason outside the enum must fail with that reason named.

Also: add the contract to the manifest's `hard_contracts` block under the extension's own task_type key.

== WHY THE ARITHMETIC SELF-CHECK IS MANDATORY ==

A real port's largest module case list ran to 193 cases across seven shell suites, classified 126 carried and 67 dropped. The figure is only trustworthy because every per-suite subtotal and every parenthesised per-row count reconciles against the total. A case list whose counts do not reconcile is not a weaker record; it is not a record at all. The validator exists to make that non-negotiable rather than aspirational.

== SHARED REGISTRATION FILES ==

Appends to `agent-system/extensions/translation/index-entries.json` (the contract's own entry, `domain` "core", path `contracts/port-equivalence-case-list.md`); touches `agent-system/extensions/translation/manifest.json` (hard_contracts and provides.scripts/provides.context) and `agent-system/extensions/translation/README.md`.

== VERIFICATION ==

- The validator's suite passes, including both negative controls.
- A hand-written conforming case list passes the validator; the same list with one subtotal altered fails it, with the offending suite named.
- check-extension-docs.sh is clean for `translation`.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 890. Write the port-pipeline, shell/native seam, known-failing-ledger, shared-registration and module-map context files
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #889 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 889

**Description**: Write the translation extension's pipeline and seam context -- the files that tell a port agent what ORDER to do the work in and how the two implementations coexist during cutover -- and register each in the extension's index-entries.json.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== FILES THIS RECORD OWNS (5) ==

- `agent-system/extensions/translation/context/project/translation/patterns/port-pipeline-stages.md` -- the nine stages, in order: a governing record; a machine-readable layering map; a reference-revision read; the pure core; read/decide/apply; end-to-end against a generated real-size fixture; native wiring plus composition; seam removal; then benchmark, docs and gate. Derive the stage descriptions from what a real port ACTUALLY DID, including what went wrong, not from what a clean methodology would prescribe.
- `agent-system/extensions/translation/context/project/translation/patterns/shell-native-seam.md` -- the derived-type seam that lets both implementations run side by side during cutover: an `as const` operation tuple from which the shell side's type is Pick-derived, last-part-wins composition, and the five-item checklist an operation must satisfy before its entry may leave the shell-operations list.
- `agent-system/extensions/translation/context/project/translation/patterns/known-failing-ledger.md` -- the comparison-only verdict discipline: own the comparison, re-derive nothing of the target repository's semantics, fail on a stale entry and on any guard note, and never let a ledger entry legitimize the debt it records. This ships as a pattern document and NOT as a script, because a ledger's corpus is the target repository's own gate output and its verdict script must re-derive nothing of that repository's semantics -- a generic script would either re-derive those semantics or be an empty shell.
- `agent-system/extensions/translation/context/project/translation/patterns/shared-registration-census.md` -- the CATEGORIES of file every module task must edit: composition site, barrel export, budget registry, benchmark-registration module, package and diagnostics READMEs, and any tracked file the gate itself writes. Instruct the reader to resolve each category against the target tree rather than carry a path from here; undeclared shared files are what serialize a batch to width one.
- `agent-system/extensions/translation/context/project/translation/standards/module-map-schema.md` -- the layering map's schema: ordered layer names, per-module `imports` and `import_layers`, and the invariant that a module may import any LOWER layer and a SAME-layer module only when its own imports list names it. This schema is what the layering lint consumes, so it must be precise enough to validate against.

== SHARED REGISTRATION FILES ==

Appends to `agent-system/extensions/translation/index-entries.json`; touches `agent-system/extensions/translation/manifest.json` and `agent-system/extensions/translation/README.md`. Same index-entry field discipline as the idiom-mapping record: accurate line_count, task_type-scoped load_when, and load_when.agents naming only this extension's own port agents.

== VERIFICATION ==

- All 5 files exist and are non-empty; index-entries.json parses with one accurate entry per file.
- module-map-schema.md states the import-direction invariant precisely enough that the layering lint record can implement a checker against it without further design.
- check-extension-docs.sh is clean for `translation`.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 889. Write the shell-to-typed idiom mapping context files for the translation extension and index them
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #888 (not_started)
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 888

**Description**: Write the translation extension's idiom-mapping context tree -- the files that tell a port agent how a shell construct becomes a typed one -- and register each in the extension's index-entries.json.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== FILES THIS RECORD OWNS (7) ==

- `agent-system/extensions/translation/context/project/translation/README.md` -- pointer index for the whole project/translation tree, the loading strategy, and the scope boundary against the base typescript context tree (this tree covers PORTING idioms; the base tree covers the language).
- `agent-system/extensions/translation/context/project/translation/domain/argument-parsing.md` -- a script's argv grammar becomes a typed parameter. The load-bearing point: argument-grammar cases are EXPECTED drops from an equivalence case list, so a research round does not waste effort trying to carry them.
- `agent-system/extensions/translation/context/project/translation/domain/exit-code-conventions.md` -- exit statuses become a result union. A member of the union is an outcome the caller decides on; a rejected promise is a programming error. The two must not be conflated.
- `agent-system/extensions/translation/context/project/translation/domain/jq-to-typed-data.md` -- a jq pipeline's replacement is a MODULE, not a library call: a schema layer, a model layer, and a store owning read-modify-write.
- `agent-system/extensions/translation/context/project/translation/domain/flock-to-typed-lock.md` -- flock becomes a typed lock module at a low layer, with real-process concurrency tests and a negative control that fails with the lease removed.
- `agent-system/extensions/translation/context/project/translation/domain/subprocess-policy.md` -- WHICH LAYER MAY START A PROCESS. A per-program, per-module table with conditions, enforced twice: by an import lint over the child-process module, and by a process census at cutover.
- `agent-system/extensions/translation/context/project/translation/patterns/test-strategy-translation.md` -- behaviour through the module's index.ts only; a GENERATED real-size fixture, never a copy of production data; no write inside the checkout under test; table-driven fault and kill-point matrices; a negative control wherever a wrong check would pass silently.

== SHARED REGISTRATION FILES ==

This record appends to `agent-system/extensions/translation/index-entries.json` (one entry per file above), and touches `agent-system/extensions/translation/manifest.json` (growing `provides.context`) and `agent-system/extensions/translation/README.md` (the per-asset table). Those three are the batch's shared registration surface and are declared in this record's file_scope explicitly so they are never discovered at admission time.

Each index entry carries `path` relative to the context root (`project/translation/...`), an ACCURATE `line_count`, `domain` "project", `subdomain` "translation", a summary, keywords, `load_when.task_types` of exactly the extension's own task_type, and `load_when.agents` naming ONLY this extension's two port agents -- never core's planner-agent, which would load this content into every other domain's plan dispatch because the adaptive query ORs its dimensions.

== VERIFICATION ==

- All 7 files exist and are non-empty; index-entries.json parses and has one entry per file with a line_count matching the file on disk.
- check-extension-docs.sh is clean for `translation`.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 888. Create the translation extension skeleton, its manifest and routing, and register its index-entries.json as engine-written
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Create the five root files of a new add-on extension named `translation` at agent-system/extensions/translation/, register its index-entries.json with the engine's written-state-path list, and PROVE by measurement that the compound task_type the design declares actually resolves.

THE DESIGN IS ALREADY SETTLED. The extension's manifest, its complete per-file inventory with real source-store paths, its routing-table and merge-target entries, and the reasoning behind each are carried in the closed design record filed under the slug port_pipeline_and_translation_extension_design, in its plan artifact's '## The Extension Design' section, and grounded in that record's research report. Read both before writing a file. No design decision is owed by this record; a disagreement with the design is a finding to record, not a licence to redesign in place.

== WHAT THIS RECORD OWNS ==

1. `agent-system/extensions/translation/manifest.json` -- exactly the declaration the design carries: name `translation`, version 1.0.0, `task_type` "typescript:port", `dependencies` ["core", "typescript"], `routing_agents` declaring all three phases explicitly (research -> port-research-agent, plan -> core's planner-agent, implement -> port-implementation-agent), `merge_targets` for claudemd / index / opencode_json mirroring the typescript extension's shape with `section_id` "extension_translation", `keyword_overrides` on the full compound key "typescript:port", `hard_contracts`, and a top-level `hooks` block naming scripts/translation-verify.sh for the `verification` stage. Every `provides` array starts EMPTY except as later records fill it; `provides.rules` and `provides.hooks` stay `[]` permanently and deliberately -- the first because the base extension's rule file is reused unchanged over the same `**/*.ts` glob, the second because it is the file-copy list and is distinct from the top-level `hooks` block.
2. `agent-system/extensions/translation/README.md` -- the extension index: what the add-on adds, what it reuses from the typescript extension, and the per-asset table.
3. `agent-system/extensions/translation/EXTENSION.md` -- the claudemd merge source. HARD CEILING 60 LINES, enforced by check-extension-docs.sh Rule U. Carries the language-routing row, the skill-agent mapping, the one-line note that the verification hook wraps the base extension's own verify script, and read-on-demand context pointers.
4. `agent-system/extensions/translation/index-entries.json` -- created with an EMPTY `entries` array; later records append to it.
5. `agent-system/extensions/translation/opencode-agents.json` -- created with the two agent keys absent; the agents record fills them.
6. `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` -- add `agent-system/extensions/translation/index-entries.json` as a new literal member of `engine_written_state_paths()`'s array. The array currently holds 27 members (specs/TODO.md, specs/state.json, specs/events.jsonl plus 24 per-extension index-entries.json literals), with no translation member. This edit is owed once per new extension by the extension-creation guide's own instruction; until it lands, this extension's index-entries.json reproduces the pre-widening drop. Keep the array's existing lexicographic ordering.

== THE ROUTING PROBE (THIS RECORD'S OWN CLOSING CRITERION) ==

The compound value "typescript:port" is recommended on a read of two resolution functions in scripts/lib/manifest-routing-lib.sh (step 1 matches a non-core manifest on exact task_type; step 2 falls back to the part before the colon), with NO compound-type extension loaded anywhere in this repository to confirm the behaviour end to end. This record must therefore MEASURE it, not assume it:

- Resolve the research, plan and implement agents for task_type "typescript:port" through the live routing ladder and record each observed value.
- Resolve the lifecycle hook for the same task_type through skill_get_extension_dir()/skill_run_extension_hook()'s exact-string-equality gate and record whether this manifest's own hook is the one selected.
- Record each observed result verbatim, pass or fail.

FALLBACK, PRE-AUTHORIZED SO NO NEW DESIGN ROUND IS NEEDED: if the compound value does not resolve through both rungs, change `task_type` to the bare value "port", keep all three `routing_agents` phases declared explicitly (they already are, which is why this fallback costs one string change), move `keyword_overrides` and `hard_contracts` onto the bare key, and re-run the probe. Record which form was adopted and the measurement that decided it. Do NOT invent a third form.

== A KNOWN LIMITATION TO STATE, NOT TO FIGHT ==

detect_task_type()'s strong-anchor step precedes its keyword_overrides scan, so a port description naming `.claude/`, `specs/`, `manifest.json` or a `*-agent` token resolves to `meta` BEFORE this extension's keywords are consulted. The keyword list therefore carries no meta strong-anchor literal, and this record asserts override behaviour only for descriptions free of a meta anchor. State the limitation in the README; do not try to defeat the anchor step.

== VERIFICATION ==

- check-extension-docs.sh is clean for `translation`, and EXTENSION.md is at or under 60 lines.
- manifest.json parses and carries every key named above with the stated values.
- engine_written_state_paths() returns 28 members and includes the translation literal.
- The routing probe's observed results are recorded in the summary, with the adopted task_type form named and justified by that measurement.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

---

### 887. Offload warm image stale blocks every build
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 886

**Description**: SOURCE STORE IS THE EDIT TARGET for any script or doc change: paths below are under agent-system/extensions/solver/ in this repository, never a deployed .claude/** tree (see rules/source-store-deploy-boundary.md). Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

Paid cloud offload against the consuming repository cannot start a build at all, and four real rentals were spent discovering it.

## The measurement

Four genuine rental attempts were made against the consuming repository (/home/benjamin/Projects/Sapience/sapience-hackathon), spending 1.7724 USD inside the standing ceiling. Every one destroyed its machine correctly and leaked no resource -- good evidence the disposal and destroy-retry path works under real failure. Every one was also blocked before any stage call, by the same cause each time.

The cause: the consuming repository warm image is stale, so Lake re-materializes every dependency from scratch, and the cvc5 native binary that scripts/check-pins.sh requires is never built for a target that does not itself invoke cvc5. check-pins.sh therefore refuses the build FOR ANY TARGET, not only a cvc5 one, until that image is rebuilt.

The consequence is wider than one lost confirmation. An end-to-end takeover confirmation -- kill a driver mid-build, finish via --attach, then via --fetch -- is recorded as an accepted exclusion because of this, so --attach, --fetch and the salvaging deadline are covered by their own suites but have never run against a real machine.

## Scope

1. Rebuild the image so a build can start. solver-offload-snapshot.sh --create is the named entry point. One rebuild bills about one hour, roughly 0.443 USD at the recorded rate -- confirm the current price before spending rather than trusting that figure.

2. Establish that check-pins.sh accepts a build on the rebuilt image for a target that does NOT invoke cvc5. That is the exact case that failed; a cvc5-invoking target passing proves less.

3. Make the failure legible before it costs a rental. The four attempts each paid for a machine before learning the image could not serve it. Decide where this is detected -- preflight naming the missing or stale image, or the first batch failing fast -- and record the choice with its reason.

4. Then run the takeover confirmation the exclusion owed: one real run per takeover entrance, driver killed on purpose, completed via --attach and via --fetch.

## Boundary with warm-image retention

A separate open task owns warm-image CONTENT and RETENTION by measurement -- what belongs in the image, what each item saves against what it costs to keep, when a pin change obliges a rebuild, and the pruning rule. Find it by project_name offload_warm_image_retention_and_content.

This task is the operational unblock, not that design. Do not redesign image content here; rebuild what is needed to make a build start, measure what item 1 actually costs, and leave the retention rule to its owner. The two share solver-offload-snapshot.sh and cloud-offload.md, so they are serialized by a dependency edge rather than run concurrently.

DONE WHEN a rented build starts and reaches its first module on the rebuilt image; check-pins.sh is shown accepting a non-cvc5 target there; the detection decided in scope item 3 is implemented; and the takeover confirmation in item 4 has run on a real machine, with its result recorded.

---

### 886. Offload sweep scoped remote stop
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: None
- **Research**: [886_offload_sweep_scoped_remote_stop/reports/01_sweep-scoped-remote-stop.md]
- **Plan**: [886_offload_sweep_scoped_remote_stop/plans/01_sweep-scoped-remote-stop.md]
- **Summary**: [886_offload_sweep_scoped_remote_stop/summaries/01_sweep-scoped-remote-stop-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/solver/ in this repository, never a deployed .claude/** tree (see rules/source-store-deploy-boundary.md). Resolve it via .claude-extensions.json .extensions.solver.source_dir. Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

The standing sweep stops a remote build by matching a command line, and the pattern it matches is wider than the thing it means to stop.

## The defect, verified in shipped code

solver-offload-sweep.sh runs, on the remote host, for a run judged over its ceiling:

    pkill -TERM -f lake build

The dispatched BUILD_CMD text itself contains that same substring, once per batch, so the pattern matches the remote-side wrapper driving the whole batch chain, not only the batch currently building. This is the mechanism behind the whole-chain death recorded in the offload evidence, and it was confirmed by reading the shipped script rather than inferred.

It is INERT TODAY: the call sits inside a destroy-enabled branch gated on the owner-only sweep_destroy_enabled policy field, which ships false. The branch prints a would-run line instead. So this is not live breakage -- it is the thing that must be fixed before that switch is ever turned on, and the switch is the documented way to make the sweep do its job at all.

## What already exists to build on

A sibling change established per-batch containment in the driver: a transient systemd-run unit when a capability probe confirms it works, else a setsid plus timeout process group, with stops routed through a batch_stop() helper that targets the unit or the process group and never matches a command line. cloud-offload.md already carries a standing caution against reusing the pkill idiom per-batch. The sweep was deliberately left untouched by that work.

The sweep is a harder case than the driver: it acts from outside, on a run it did not start, over ssh, and it has no handle on the unit or process group the driver created unless the run record carries one. Read the run record schema before designing.

## Scope

1. Give the sweep a targeted stop. State plainly what handle it uses and where that handle comes from -- if the run record must carry the unit name or process-group id, that is part of this work, written by the driver at dispatch time and read by the sweep.

2. Decide what the sweep does when no handle is available, which is every run started before this lands. Falling back to the current pattern kill is one answer and may be the right one, but it must be a stated decision with its blast radius named, never a silent default.

3. Do not weaken the sweep test suite. Its concurrency case gating the destroying path stays; extend it rather than relax it.

4. Do not widen into the unattended-cost gap. The owner accepted that gap: no remote self-destroy, no deletion-capable token on a rented machine. This task changes how a stop is aimed, never whether one can happen unattended.

DONE WHEN a sweep-initiated stop terminates only the batch it names, proven by a test that fails against the pattern-kill behaviour and passes after; the no-handle fallback is implemented as decided in scope item 2; and cloud-offload.md states what the sweep stops and what it leaves running.

---

### 885. Route verdict offset write and nonfatal refusal
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [885_route_verdict_offset_write_and_nonfatal_refusal/reports/01_route-verdict-offset-write.md]
- **Plan**: [885_route_verdict_offset_write_and_nonfatal_refusal/plans/01_route-verdict-write-time-validation.md]
- **Summary**: [885_route_verdict_offset_write_and_nonfatal_refusal/summaries/01_route-verdict-write-time-validation-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/core/ in this repository, never a deployed .claude/** tree (see rules/source-store-deploy-boundary.md). Resolve it via .claude-extensions.json. Redeploy with deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

An off-set route verdict reached the state-write layer, was correctly refused there, and the refusal silently cost a status transition.

## The measurement

A research dispatch wrote next.verdict="full_plan" into its own .return-meta.json. That value is not a member of the five-member research-round set route-verdict.md defines (needs_more_research, implement_direct, light_plan, phased_plan, divide). skill-base.sh read the field and forwarded it verbatim via --route-verdict; update-task-status.sh applied its wrong-set rule and refused. The refusal was correct.

What it cost: the report and .return-meta.json had already committed cleanly, but the researching -> researched transition never landed. The task sat in a status that read as mid-flight while its work was finished, and a later cycle would have re-dispatched research over completed work. The transition had to be repaired by hand.

A second, separate observation from the same evidence: the file later read "phased_plan", so the dispatched agent rewrote .return-meta.json AFTER postflight had already read and committed it. Whether a post-read rewrite is legitimate at all is its own question, and the answer bears on whether validation at write time is sufficient.

## Scope

1. Validate a route verdict against its own round set at WRITE time, where the agent writes it, not only at the state-write layer that currently catches it. State which surface owns that check -- the return-metadata contract, a validator the agent runs, or skill-base.sh before it forwards -- and why that surface and not another.

2. Decide what a refused route verdict does to the status transition travelling with it. Today a refusal takes the transition down with it. A verdict is advisory routing metadata; a status transition records that work finished. Weigh whether these belong in one call at all, and if they stay coupled, state what the caller is expected to do with a refusal.

3. Do not weaken the wrong-set rule. It did its job. Any change that makes an off-set value acceptable is out of scope.

DONE WHEN an off-set route verdict is refused at write time with the writing surface named; a refused verdict no longer silently costs a status transition that would otherwise have landed; and a test covers both, failing against the current behaviour before the fix.

---

### 884. Redesign the generated roadmap: goals and their milestones at the top, runnable batches in the body, nothing else
- **Effort**: 4 days
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 878
- **Research**: [884_redesign_generated_roadmap_goals_milestones_runnable_batches/reports/01_roadmap-goals-milestones-batches.md]
- **Plan**: [884_redesign_generated_roadmap_goals_milestones_runnable_batches/plans/01_roadmap-goals-milestones-batches.md]
- **Summary**: [884_redesign_generated_roadmap_goals_milestones_runnable_batches/summaries/01_roadmap-goals-milestones-batches-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target is a path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

Redesign the generated specs/ROADMAP.md so that it holds only what the operator reads: the goals ahead with the milestones under each, then each open milestone with its batches. Everything is derived from state, and nothing in it can pile up.

THE OPERATOR'S DIRECTION (2026-12-16): exclude all the noise they never read; no tables, which look terrible; at the top, just the goals ahead and which milestones fall under each; in the body, each milestone and the batches of tasks towards its completion; all generated, with no cruft that keeps stacking up; updated automatically when tasks complete; completed tasks do not appear in the body; a completed milestone appears only at the top, marked completed, so they know to slice a PR. And from the same conversation: a roadmap should promote the next milestones and the biggest batches of tasks that are actually available to be worked on.

MEASURED 2026-12-16 in /home/benjamin/Projects/Sapience/sf1-engine
- A maintenance pass told to remove all cruft still left 394 lines, 52 of them rules, conventions and repository-context items. roadmap_context is an authored, unbounded list that roadmap-agent adds to on each pass. Counts elsewhere: sapience-app 115 items and 37 milestones, BimodalLogic 44 items, this repository 34 items and 29 milestones.
- The first milestone rendered `/orchestrate 10` for a partial task whose latest handoff says not to dispatch its next phase before an operator decision. Held tasks 213, 64 and 239 rendered commands too. Cause: bsection in roadmap-integration.sh suppresses a command only when a member has an open predecessor outside the batch; a member's own hold, partial or blocked state is never tested.
- The derived "Dispatch order" list shows held tasks in its first wave.
- Only one SF-1 task was ready to run, and the file nowhere computed that. An authored line said it, and the first authored version of that line was wrong.
- The file is re-rendered by orchestrate-conclusion-roadmap.sh at the end of an /orchestrate run, by /todo, /review and /roadmap. update-task-status.sh regenerates TODO.md on every status change but never the roadmap, so a status change made any other way leaves it stale.

THE RENDERED FILE
(1) Top: each goal as a heading or bullet with one short statement, and under it one line per milestone: title, state, and tasks done of total. A goal's milestones come from its milestone_ids. Goals stored as plain strings (BimodalLogic, Verification, sapience-app, sf1-engine, .dotfiles) have no such link and must gain one; a milestone under no goal is shown under a plain "no goal" line, never dropped.
(2) A completed milestone appears only here, marked completed and ready to slice. It leaves the file once its review state is merged, so completed lines do not pile up either.
(3) Directly under the goals, "Available now": the runnable batches, computed at render time, ordered by milestone order and then by the number of runnable tasks, each with its /orchestrate line. When nothing is runnable it says so. In either case it names the blockers worth clearing (a hold, a decision owed), ranked by how many open tasks clearing each one would really free: a task behind a second hold is not counted as freed.
(4) Body: one section per open milestone, with its aim in one line and its batches. A batch shows its description and its open members. Completed tasks and finished batches do not appear. A command is printed only when the batch can really run; otherwise one line gives the reason.
(5) Nothing else. No tables. No rules, conventions, repository context, previous work, review line, gate paragraph, annotation paragraphs, or dispatch-order wave list. Open tasks in no batch are reduced to one line of numbers, so none is lost from view.
(6) Every authored string that still renders has a hard length bound the generator or validate-state.sh enforces, so the file cannot grow with prose.

READINESS
One predicate decides "can really run", shared with lib/task-readiness-lib.sh and the next-batch suggester and not written a second time. It must cover hold, blocked, in flight, roadmap_ext_blocked, an open predecessor outside the batch, and a partial task waiting on a decision. Research settles the last one: where a pending user decision is recorded durably enough to read (.return-meta.json user_decision, .decisions.json or a task field), since state.json carried nothing for task 10.

AUTOMATIC UPDATE
The roadmap is re-rendered whenever a task's status changes, at the same point that regenerates TODO.md, non-fatally, and without adding a second writer race. The existing callers stay correct or are removed as redundant. Research settles the cost per status change, and what happens where the file is tracked by git, since a render outside a run's commit leaves it modified.

COMPLETION
A milestone is completed when it has at least one member and every member is completed; abandoned and expanded members are ruled on in the plan. This is derived and never waits for an authored progress.status. A milestone whose gate evidence fails is still shown completed, with "gate not met" beside it. Reuse lib/milestone-maturity-lib.sh. Whether the branch can actually be sliced is the separate slice-candidacy verdict (milestone_slice_candidacy_verdict_at_completion), which later renders on this same line.

WHAT HAPPENS TO THE EXISTING CONTENT
roadmap_context overview, rules and conventions stop being rendered and stop being written by roadmap-agent; output_path stays. Before they are dropped from a store, their text is written once to that repository's specs/archive/ and the operator is told where, because specs/ is gitignored in some repositories and git cannot restore it. Rules still in force belong in the repository's own documents; moving them is each repository's call and is listed, not done, here. Check every reader first: general-research-agent and planner-agent read ROADMAP.md for context, lint-roadmap-batch-proposals.sh and validate-state.sh check these fields, and sf1-engine's kernel (sf1-v2/kernel/src/dashboard-export/derive.ts, src/check/roadmap.ts) reads the same state fields from another repository. roadmap-agent is cut back to goals, milestones, batches, order and edges, and orders batches by what can run.

DONE WHEN
A second render is byte-identical. Fixtures show: no table and no context section; a completed task, a finished batch and a completed milestone each absent from the body; the completed milestone at the top and gone once merged; a held, blocked, partial-with-decision and externally blocked task each printing no command; an empty "Available now" naming its ranked blockers, with a task behind two holds not counted; a status change re-rendering the file with no /orchestrate run. Each negative case fails when its check is removed. The full render for sf1-engine's state is shown to the operator before rollout, and every repository with a generated roadmap regenerates without error.

OPERATOR RULINGS AT CREATION (2026-12-16): a completed milestone leaves the top of the file once its pull request is merged, not when it is sliced; and this task runs before milestone_slice_candidacy_verdict_at_completion, which waits on it.

---

### 883. Make the offload replay gate follow the batch list
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 872

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/ in this repository, never a deployed .claude/** tree. No task-number references and no record-versioning language in any file landing under agent-system/**.

Make the replay gate of an offload run ask about what the run was asked to build.

WHAT HAPPENS. `solver-offload-run.sh`'s `verify` step asks `lake build --no-build` about the whole target. With `--batch-list` the run builds the modules named there and no others. Where the target is a glob (`ControlsGenerated` in /home/benjamin/Projects/Sapience/sapience-hackathon) and the list names part of it, the gate exits 3 on the modules the list left out, and the run closes as failed with everything it was asked for built, returned and replaying. Recorded for run `t28-ph13b-1797294383` in that repository's `docs/costs.md`, "The suite under the fork commit b871261": 112 modules home, refused on the six left out.

WHY IT MATTERS NOW. The owner's direction of 2026-12-16 puts every solve on the rented machine and groups small checks in one batch list, so a partial list is the ordinary case. A gate that refuses the ordinary case teaches its reader to ignore a refusal, which is the one thing a replay gate cannot afford.

WORK. (1) With a batch list, ask about exactly the modules of the list that the remote reported as built; without one, behaviour is unchanged. (2) A module of the list that does not replay fails the run and is named. A module the remote recorded as failed is reported as failed there and not as a replay fault. (3) Modules of the target outside the list are counted in one line and never fail the run. (4) Keep the negative control honest: `tests/test-solver-offload-replay-gate.sh` must show a listed module with a moved key refused, beside a partial list that passes. (5) Document it in `cloud-offload.md` where batch mode is described.

DONE WHEN a partial batch list whose modules all replay closes the run as succeeded, a listed module that does not replay fails it by name, and the suite shows both.

---

### 882. Warn when too many milestones are started and unfinished, and prefer finishing one
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #863 (not_started)
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 863

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): work progresses towards milestones by default, and when a milestone is complete the operator is encouraged to slice a pull request from it, submit it, and stack it as appropriate.

WHY NOW
The next-batch walk already puts the first open milestone's own batches first, so the default order is right. What it does not say is how many milestones are already part-done. /home/benjamin/Projects/Sapience/sapience-app carried 21 non-closed milestones on 2026-12-16. Interleaved milestones share files and finish together or not at all, which is what makes a branch hard to divide: a cut at one milestone's completion then carries parts of the others.

WHAT TO BUILD
  1. A COUNT WITH A DEFINITION. A milestone is STARTED when at least one member is past not_started, and UNFINISHED until every member is terminal. Report started-and-unfinished milestones by id with their done and total member counts. A milestone nobody has begun is not counted, and held members are shown as held.
  2. ONE ADVISORY LINE on the next-batch suggestion when the count is over the limit, naming the milestone closest to done and what is left in it. It never changes admission and never refuses a batch the operator names.
  3. PREFER FINISHING. When the authored order offers two admissible batches and only one belongs to a started milestone, suggest that one and say so. An explicit --goal always wins, and authored order still decides between two started milestones.
  4. THE LIMIT IS DECLARED. A flat top-level key in .claude-extensions.json, documented in context/standards/repo-level-declarations.md, with a default research chooses and justifies. Zero turns the line off.

LEFT OUT: closing, merging or reordering milestones, which is roadmap-agent's judgment; any hard gate.

DONE WHEN
  - A store over the limit prints one line naming the count, the milestone closest to done and its remaining tasks; a store at or under it prints nothing.
  - A milestone with no started member is not counted.
  - With a started and an unstarted milestone both admissible, the started one is suggested and the reason is printed.
  - An explicit --goal, the admission verdicts and a store with no milestone layer behave exactly as they do today.
  - verify-deploy.sh passes after the redeploy.

---

### 881. Propose a milestone for every new task, with none as an explicit choice
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 559
- **Research**: [881_propose_milestone_for_every_new_task/reports/01_milestone-assignment-at-creation.md]
- **Plan**: [881_propose_milestone_for_every_new_task/plans/01_milestone-assignment-at-creation.md]
- **Summary**: [881_propose_milestone_for_every_new_task/summaries/01_milestone-assignment-at-creation-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): work progresses towards milestones by default, and when a milestone is complete the operator is encouraged to slice a pull request from it, submit it, and stack it as appropriate.

THE DEFECT, MEASURED 2026-12-16
No task-creation surface mentions a milestone. Batch membership is written only by roadmap-agent, in a separate /roadmap pass, so a new task sits outside every milestone until someone runs one. 38 of 79 open tasks in this repository are in no milestone, and 22 of 55 in /home/benjamin/Projects/Sapience/sf1-engine. An unplaced task counts towards no milestone's completion, is reached by the next-batch walk only through its mechanical fallback, and belongs to no slice: when the difference is cut, its paths are the ones no milestone claims.

WHAT TO BUILD
One shared pattern, context/patterns/milestone-assignment-pattern.md, that every creation surface follows, in the manner of the topic-assignment pattern beside it.

  1. PROPOSE ONE. Rank the non-closed milestones for the new task by evidence that can be shown: a dependency on a member, file_scope shared with members, then the same topic. Name the evidence with the proposal. A milestone is never proposed on wording alone.
  2. NONE IS AN ANSWER, AND IT IS RECORDED. The choices are the proposed milestone, another open one, and none. None is written to the task as a deliberate disposition, so later counts can tell "decided" from "never asked".
  3. NO EXTRA QUESTION WHERE ONE IS ALREADY ASKED. A surface that already renders a confirmation adds the milestone to it. /task asks only when the evidence is ambiguous; on a single clear candidate it states the assignment in its output with the way to change it.
  4. A TASK SPAWNED OR FILED FROM A MEMBER INHERITS that member's milestone, because the milestone cannot close without it.
  5. THE WRITE. Membership goes through state-write.sh in the creation call, joining an existing batch or forming a new one under the entry-shape bounds in context/formats/roadmap-entry-template.md. roadmap-agent keeps the judgment over order, batch shape and descriptions, and may move the task later. Creating or reordering a milestone stays with it.
  6. NON-INTERACTIVE CALLERS never block: they take the clear candidate, or record the task as unplaced.

A repository with no milestone layer behaves exactly as it does today.

LEFT OUT: placing the tasks that already exist, which is a /roadmap pass; any gate that refuses a task for having no milestone.

DONE WHEN
  - /task, /meta, /fix, /fix-it and /spawn each place a new task in a milestone or record none, through the one shared pattern and with no restated copy of it.
  - The proposal names the evidence it rests on, and a task with no evidence for any milestone is offered none first.
  - A spawned task carries its parent's milestone.
  - No surface asks more questions than it does today, except /task on an ambiguous candidate.
  - A non-interactive creation completes without a prompt, and a store with no milestones is unchanged.
  - verify-deploy.sh passes after the redeploy.

---

### 880. Cut a slice at a milestone's completion commit, for trees that path sets cannot divide
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #862 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 879, Task 862, Task 749

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): work progresses towards milestones by default, and when a milestone is complete the operator is encouraged to slice a pull request from it, submit it, and stack it as appropriate.

THE DEFECT, MEASURED 2026-12-16 IN /home/benjamin/Projects/Sapience/sapience-app
A slice is a path set taken from the work-ref tip. Some trees have no partition whose parts stand alone. There, brain_server.py imports every new module, so its eleven thousand added lines cannot land without nearly all the rest, and several committed goldens enumerate the whole repository, so no partial tree can carry a correct copy. A dependency-closed slice of 543 paths still failed the staleness gate, and closing it further led towards the whole 1,296-path difference.

Cutting the same difference at four commits on the branch's first-parent history gave four stacked requests of 130, 950, 262 and 224 files, with no merge conflict between them. Three of those four trees had been within two to seven failing tests of green in CI, because each was a state the whole repository had actually been in. Each layer still needed a small commit of its own, carrying fixes and regenerated baselines.

Path cutting also flattens ancestry. Each slice is a fresh commit on the target, so a live line merged into the work branch is not an ancestor of the result. In that repository, merging the live line into a release line built from slices conflicted in 127 files; a trial merge of a later live tip into a branch that kept the ancestry conflicted in five.

WHAT TO BUILD
A second cut grain for a slice, chosen per series and recorded in its document.

  1. THE GRAIN. `paths` is today's behaviour and the default. `commit` names one commit on the work ref's first-parent history, by default the milestone's recorded completion commit. The slice's tree is that commit's tree, less the standing not-landing set.
  2. ANCESTRY IS KEPT. The slice commit has two parents, the named commit and the slice below it (or the target), so its request shows only the difference from the layer below and the merged result contains the history. Plumbing only, as in the existing build: no checkout, no working-tree merge, and a compare-and-swap ref move.
  3. WHAT IT CANNOT DO IS SAID AT THE PROMPT. A commit cut contains everything on the branch up to that commit, so work belonging to a milestone that was unfinished then comes with it. The proposal lists those milestones and their path counts before approval. A commit that is not on the work ref's first-parent history, or not a descendant of the cut below it, is refused by name.
  4. THE LAYER'S OWN FIXES HAVE A PLACE. A layer may need a fix or a regenerated baseline that exists only later on the branch. The document records an optional fix commit per slice, which is built on top of the cut; the operator or an ordinary task authors it, and the build step never invents content.
  5. NOT-LANDING PATHS DO NOT COME BACK AS DELETIONS. A tree without specs/** that is later merged back into the work branch would delete those files there. State the merge-back the work branch needs, and print it at the point where it is due.
  6. WHEN IT IS OFFERED. When the candidacy verdict says no path partition qualifies and a completion commit is recorded, and whenever the operator asks for it. It is never chosen silently.

THE DECISION RECORD IS AMENDED, NOT CONTRADICTED. specs/decisions/slice-command-one-path-to-review.md carries "a slice is a path set cut from the work-ref tip" as design and rejects recovering units by inference from history. A recorded completion commit is not inference: it is declared when the milestone completes. Add a dated amendment note stating the second grain and the evidence above.

LEFT OUT: hunk-level cutting; any change to the path grain's checks or refusal codes; any push or forge write.

DONE WHEN
  - On a fixture whose shared file defeats every path partition, a two-milestone series builds two commit-cut slices, each tree equal to the named commit's tree less the not-landing set and each request's difference limited to its own layer.
  - A branch merged into the work ref before the cut is an ancestor of the built slice.
  - A cut that carries another milestone's unfinished work names that milestone before approval.
  - An off-history or out-of-order commit is refused by name.
  - Merging the landed result back into the work branch by the printed route leaves specs/** intact.
  - Every existing path-grain case passes unchanged, and the amendment note is in the decision record.
  - verify-deploy.sh passes after the redeploy.

---

### 879. Append a finished milestone to a slice series whose requests are still in review
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None
- **Research**: [879_slice_append_milestone_to_series_in_review/reports/01_append-milestone-to-series.md]
- **Plan**: [879_slice_append_milestone_to_series_in_review/plans/01_append-milestone-to-series.md]
- **Summary**: [879_slice_append_milestone_to_series_in_review/summaries/01_append-milestone-to-series-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): work progresses towards milestones by default, and when a milestone is complete the operator is encouraged to slice a pull request from it, submit it, and stack it as appropriate.

THE DEFECT
A milestone that completes while an earlier one is in review cannot be stacked on it. commands/slice.md's STEP 5 refuses whenever specs/.orchestration/slices/<series_id>.json exists for the same work ref and target, and the escape it prints is to close the open request by hand, run `abandon`, and re-cut. The continue path does not help: when `next` answers `declared=no` for the new milestone it stops and says a fresh STEP 4 draft is needed, and that draft then meets STEP 5's refusal. So the ordinary case of a stack, one request in review and the next milestone ready to go on top, costs the request that is in review.

The refusal is broader than the property it protects. Decision D9 freezes the declared `paths` of a pushed, open or merged slice. Adding a slice changes none of them, and ss_check_locked_slice_paths already admits a candidate that keeps every locked slice unchanged and declares one more.

WHAT TO BUILD
An APPEND path: the existing series gains one slice and nothing already in it changes.

  1. REACHED FROM BOTH PLACES THE OPERATOR MEETS THE WALL: the continue step, when `next` reports a milestone with no matching slice, and STEP 5, when a fresh draft resolves to a series id that already exists. Each offers append in place of the refusal when the draft leaves every locked slice byte-identical. When it does not, today's refusal stands unchanged.
  2. THE CANDIDATE IS THE DURABLE DOCUMENT PLUS ONE SLICE. The new slice's `paths` are the new milestone's derived territory less every path a pushed or open slice already claims. A path both claim is a named finding, because its later content reaches review through the earlier slice's own rebuild and not through the new one; research states how that is disclosed to the operator.
  3. THE WORK REF MOVES. The recorded work-ref commit advances to the tip the new slice is cut from. A locked slice whose own paths have drifted since its build is reported through the existing `own_path_drift` field and is never rebuilt as a side effect of appending.
  4. IT STACKS. `depends_on` names the series' last unmerged slice, so the request opens against that slice's branch through the base resolution that already exists, and the existing retarget step moves it to the target once its predecessor merges.
  5. ONE APPROVAL, the proposal prompt that already exists, showing the locked slices as context and the new slice as the only change.

LEFT OUT: changing a locked slice's declared paths, which is the superseding-cut record's subject; reordering; inserting below an open slice; any push or forge write, which rules/pr-prohibition.md reserves to the user.

DONE WHEN
  - With one slice open and a second milestone complete, approving the proposal yields a series with both, the first slice's recorded fields byte-identical and the second based on the first's branch.
  - A draft that would change or drop a pushed or open slice is refused with exit 29 exactly as it is today.
  - A path claimed by both the open slice and the new milestone is named to the operator before approval.
  - A drifted locked slice is reported and not rebuilt.
  - Exit 29 and exit 33 keep their meanings for every existing caller, asserted by the existing suite; new cases in scripts/tests/test-slice-series.sh cover append, refusal and drift.
  - verify-deploy.sh passes after the redeploy.

---

### 878. Validate state glob scope check terminal tasks
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [878_validate_state_glob_scope_check_terminal_tasks/reports/01_glob-scope-check-terminal-tasks.md]
- **Plan**: [878_validate_state_glob_scope_check_terminal_tasks/plans/01_glob-scope-check-terminal-tasks.md]
- **Summary**: [878_validate_state_glob_scope_check_terminal_tasks/summaries/01_glob-scope-check-terminal-tasks-summary.md]

**Description**: Extend validate-state.sh's glob-shaped file_scope check so terminal tasks are not structurally invisible to it

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change) of an /orchestrate invocation over the Sapience app repository.

THE DEFECT. validate-state.sh's Check 11 (glob-shaped file_scope entries containing `*`, `?`, or `[`; WARN-only in base mode, exit-blocking under --strict) scans NON-TERMINAL tasks only. A task that has reached a terminal status keeps whatever file_scope it carried, and that scope is still read by downstream consumers -- but Check 11 can no longer see it. The check is declared at scripts/validate-state.sh:1155, with its summary at :173 and the --strict interaction at :1101.

MEASURED CONSEQUENCE, a silent wrong answer rather than a missed warning. In the Sapience app repository, a completed task carried 306 file_scope entries each ending in a literal trailing asterisk -- an `ls -F` executable-marker artifact, not a glob. Check 11 reported PASS both before and after those 306 entries were corrected, because the task's terminal status put every one of them outside its scan. The cost was not hypothetical: those malformed entries defeated slice-series.sh's rename-resolution helper, which never matched them against its rename map and so never rewrote them to their post-rename names, and that is what refused a milestone slice candidate outright. A check whose whole purpose is to catch malformed scope entries returned PASS over 306 of them.

THE GENERAL SHAPE. This is the verification hazard where a gate consults a narrower population than the one that can actually carry the fault, and reports PASS over the gap rather than reporting that it did not look. The scan-scope narrowing is presumably a deliberate cost or noise decision, so do not simply widen it blindly.

WHAT A FIX MUST DECIDE AND RECORD. Either (a) widen Check 11 to terminal tasks, and state what that costs on a large state.json and whether it stays WARN-only there, or (b) keep the narrowing and make the check REPORT its own scope explicitly, so a PASS can never be read as "no glob-shaped entries exist" when it means "none among non-terminal tasks". Option (b) is acceptable only if the reported scope is surfaced wherever Check 11's verdict is surfaced, not merely in a comment. Whichever is chosen, a PASS must stop being silently ambiguous about which population it covered.

DONE WHEN: Check 11 either covers terminal tasks or states its own population wherever its verdict is surfaced; a regression fixture carries a TERMINAL task with a trailing-asterisk file_scope entry and asserts the chosen behaviour (a finding under (a), an explicit scope statement under (b)); the decision between (a) and (b) is recorded with the cost evidence it rests on; the --strict interaction documented at scripts/validate-state.sh:1101 is re-stated correctly for whichever option lands; and the change is redeployed via deploy-headless.sh with the deployed copy confirmed byte-identical to the source store.

---

### 877. Fix two red core suites subprocess and fixture
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Fix the two genuinely red core test suites in the source store: batch-admission-lib subprocess count and verify-deploy-context-budget fixture contamination

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage of an /orchestrate invocation over the Sapience app repository, which surfaced eight NEW-tagged red suites; re-measurement in this source-store repository isolated exactly two as genuine. The other six pass here and are a SEPARATE consumer-mode skip-channel task -- do not touch them here.

BOTH FAILURES MEASURED AT AUTHORING TIME, in this repository, against a tree whose only uncommitted changes were under specs/.

FAILURE ONE -- test-batch-admission-lib.sh: 140 passed, 1 failed.
  [FAIL] (21e) layer 3 issues exactly one git subprocess, regardless of dirty-path count (1 vs 10)
A single assertion that layer 3 collapses its dirty-path inspection into one git invocation; the measured count scales with the number of dirty paths (10 paths -> 10 subprocesses) instead of staying at 1. Establish first whether the regression is in the library (a batched call was unbatched) or in the assertion (it asserts a batching guarantee the library never actually made), and fix whichever is wrong -- do not "fix" this by relaxing the assertion without first confirming the library's intended contract from its own header and call sites.

FAILURE TWO -- test-verify-deploy-context-budget.sh: 14 passed, 1 failed.
  [FAIL] baseline fixture is not clean (rc=1, gate20 finding lines=0) -- fixture setup is broken; later cases are unreliable
The suite's own message says later cases are unreliable once this fires, so the single failure understates the blast radius. The cause is visible in the same output and is environmental, not a budget regression:
  FINDING gate3 [core] FAIL: deployed script content drift (deployed != extension source): scripts/lib/task-reference-patterns.sh
Confirmed independently: `diff -q .claude/scripts/lib/task-reference-patterns.sh agent-system/extensions/core/scripts/lib/task-reference-patterns.sh` reports the files differ. So this repository's own deployed tree carries drift in that one file, the fixture's "baseline is clean" precondition consults the live deployed tree, and unrelated deploy staleness therefore reds a context-budget suite. Two things are wrong and both want a verdict: the drift itself (redeploy or reconcile that file, and determine why it drifted rather than only clearing it), and the fixture's dependence on live deployed-tree cleanliness, which makes this suite red for any contributor whose deployed tree is momentarily stale. Prefer isolating the fixture from the live deployed tree over merely clearing today's drift; clearing alone leaves the same trap armed.

This pairing is deliberate: two small, independent, concretely-measured suite failures in one source-store tree, each landable on its own, neither large enough to warrant its own task.

DONE WHEN: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-verify-deploy-context-budget.sh` reports 2 passed / 0 failed in this repository; for failure one, the library-versus-assertion verdict is recorded with the evidence it rests on; for failure two, the gate3 drift on scripts/lib/task-reference-patterns.sh is resolved AND the fixture no longer depends on live deployed-tree cleanliness, verified by the suite passing against a deliberately drifted deployed tree; neither fix is achieved by deleting or weakening an assertion without a recorded rationale; and any source-store change is redeployed via deploy-headless.sh.

---

### 876. Run all consumer mode skip channel
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Give run-all.sh a consumer-mode skip channel so source-store-only suites are not counted as failures in a deploy consumer

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel c, follow-up) of an /orchestrate invocation over the Sapience app repository, where a whole-tree redeploy surfaced eight NEW-tagged failing suites.

THE MEASUREMENT THAT DEFINES THIS TASK. Eight suites were reported NEW-tagged red by verify-touched.sh in the Sapience app consumer repository. Re-running the SAME eight in this source-store repository separates them cleanly:
  bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh,test-deploy-propagation.sh,test-git-commit-scoped.sh,test-routing-resolution.sh,test-source-store-path-lib.sh,test-validate-artifact.sh,test-verify-deploy-context-budget.sh,test-verify-deploy-gate-selection.sh
  -> 6 passed, 2 failed (0 expected, 2 NEW), 0 skipped, 8 total
The SIX that pass here and failed there are: test-deploy-propagation.sh, test-git-commit-scoped.sh, test-routing-resolution.sh, test-source-store-path-lib.sh, test-validate-artifact.sh, test-verify-deploy-gate-selection.sh. They are green against the source store and red only in a consumer, so they are not defects -- they are structurally unrunnable outside the repository that owns the source store. (The remaining two are genuine source-store failures and are a SEPARATE task; do not fix them here.)

THIS CLASS IS ALREADY NAMED, JUST NOT MECHANIZED. scripts/tests/known-failures.txt's test-gate-cache-equivalence.sh row documents exactly this failure mode for that one suite: in a consumer repository its `git worktree add --detach HEAD` fixture drives only paths under agent-system/extensions/core, "which a consumer's committed HEAD does not carry", and the row states plainly that this "is not slowness and not a gate defect -- the suite is simply not runnable outside the repository owning the source store, and it stays a failure rather than a zero exit because run-all.sh has no in-suite skip channel and would count a zero as a PASS." That missing skip channel is this task's subject. The roster can annotate EXPECTED vs NEW but cannot express "inapplicable here", so every consumer repository reports these suites as NEW red forever.

THE COST. A consumer repository's deploy verification is permanently red for a condition that is correct behaviour, which trains an operator to read red as normal and buries real regressions. This compounds with the separate, already-filed specs-ignore posture defect that makes Check C fail permanently in the same consumer.

WHAT A FIX MUST PROVIDE. A first-class skip channel run-all.sh understands, so a suite can declare "not applicable in this repository role" and be counted as SKIPPED rather than FAILED, without a zero exit being silently miscounted as a PASS (the roster's own stated hazard). Decide and record whether the declaration lives in the suite itself (a preamble probe plus a reserved exit code) or in a manifest alongside known-failures.txt, and make verify-touched.sh honour the same channel, since that is the surface that reported these eight. Keep the existing advisory posture of known-failures.txt: a missing or partial manifest must never change WHICH suites run.

DONE WHEN: a suite can declare source-store-only applicability through a documented channel run-all.sh honours; all six suites named above report SKIPPED rather than FAILED when run in a deploy consumer repository, verified by an actual run in the Sapience app repository; a zero exit from a skipped suite is never counted as a PASS, verified by a regression case; verify-touched.sh honours the same channel; test-gate-cache-equivalence.sh's known-failures.txt row is updated to point at the new channel rather than describing the gap as unmechanizable; and the change is redeployed via deploy-headless.sh.

---

### 875. Specs tree ignored predicate mixed posture
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Fix specs_tree_is_gitignored so a mixed specs posture is detected as whole-tree-ignored

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: conclusion stage (channel b, agent-system change) of an /orchestrate invocation over the Sapience app repository.

THE DEFECT. scripts/lib/specs-ignore-lib.sh's specs_tree_is_gitignored() runs `git -C "$repo_root" check-ignore -q -- specs` and reports "ignored" only on rc 0. `git check-ignore` is index-aware by default: when ANY file under specs/ is tracked, the bare directory pathspec `specs` returns rc 1 even though the tree is genuinely excluded. The predicate therefore reports "not ignored" for a repository whose specs tree IS ignored, whenever that repository also carries tracked files beneath it.

MEASURED, in the Sapience app repository (/home/benjamin/Projects/Sapience/sapience-app), whose .git/info/exclude line 20 is the bare pattern `/specs/`:
  git check-ignore -v -- specs                      -> rc 1, no output
  git check-ignore -v -- specs/                     -> rc 1, no output
  git check-ignore -v -- specs/zzz_untracked_probe  -> rc 0, ".git/info/exclude:20:/specs/"
  git check-ignore --no-index -v -- specs           -> rc 0, ".git/info/exclude:20:/specs/"
  git ls-files specs | wc -l                        -> 14
So the posture IS whole-tree-ignored for every untracked path, and --no-index names the very exclude line responsible; only the index-aware default, against 14 tracked files, makes the tree-level predicate answer wrongly.

THE CONSEQUENCE, also measured. scripts/check-runtime-file-tracking.sh sources this library correctly and gates its Check C ("durable provenance .orchestrator-handoff.json / .return-meta.json is NOT ignored") behind a posture-aware SKIP arm that calls specs_tree_is_gitignored. Because the predicate answers "not ignored", the SKIP arm never fires, and Check C FAILS on two synthetic probe paths:
  FAIL specs/000_probe/.orchestrator-handoff.json is ignored (must be tracked): .git/info/exclude:20:/specs/
  FAIL specs/000_probe/.return-meta.json is ignored (must be tracked): .git/info/exclude:20:/specs/
Check C's own remediation text then advises "remove the offending .gitignore line", which is wrong for this repository: the exclude line is a deliberate, documented posture choice, carrying its own in-file comment explaining that the task-management tree is local to the working copy and tracked on no branch. The downstream effect is that deploy-headless.sh's bundled verify-deploy.sh reports RESULT=landed_verify_red on EVERY deploy into such a repository, permanently, for a condition the posture split was explicitly written to exempt. A permanently red verify result trains an operator to read red as normal, which is the real cost.

SCOPE CONSTRAINT, load-bearing. Index-awareness is DELIBERATE and tested for the sibling per-path predicate path_is_gitignored(), which git-commit-scoped.sh's V13 gate consults: that gate must never classify a TRACKED path as ignored, and specs-ignore-lib.sh's own header states this as a structural guarantee. A fix MUST change only the tree-level predicate's answer for the mixed posture and MUST leave path_is_gitignored()'s index-aware behaviour exactly as it is. Do not "simplify" by routing both through one shared implementation.

A PRIOR TASK IS ADJACENT BUT DOES NOT COVER THIS. The closed task that authored this library (archived as specs/archive/658_ignored_specs_predicate_and_commit_path/) tested the index-awareness property deliberately, and its summary reasons about repositories as a binary -- a tracked-specs repository versus an ignored-specs repository -- concluding a tracked-specs repository "is unaffected ... by construction (index-awareness)". The MIXED posture (tree excluded, some files beneath it tracked) is the case that reasoning does not cover, and is the case in evidence here. Treat that summary as context, not as a decision to preserve.

DONE WHEN: specs_tree_is_gitignored() returns 0 for a repository in the mixed posture above (tree matched by an exclude or ignore rule, tracked files present beneath it), verified by a new regression fixture covering BOTH the mixed posture and the already-covered pure postures; AND path_is_gitignored() still returns 1 for a tracked-but-ignore-matching path, verified by the existing V13 baseline cases still passing unchanged; AND check-runtime-file-tracking.sh reports "Check C SKIPPED (whole-tree-ignored posture)" rather than FAILED when run in the Sapience app repository; AND Check C's remediation text no longer advises removing an exclude line in a posture where that advice is wrong; AND the fix is redeployed via deploy-headless.sh with the deployed copy confirmed byte-identical to the source store.

---

### 874. Keep exactly the warm images that a repository still uses, and make each hold what saves billed time
- **Effort**: 2 days
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #887 (not_started)
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 860, Task 887

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/ in this repository, never a deployed .claude/** tree. Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

Make the warm image look after itself. `solver-offload-snapshot.sh --prune` prints advice and deletes nothing, so a superseded image stays until somebody notices it.

WHERE THINGS STAND (2026-12-16). Image 467988095, built for an earlier Veil pin, was deleted by hand at the owner's request. It carried delete protection set by an earlier session, so the deletion needed the protection lifted first. One image is left, 469253918 (2.52 GB), and it matches /home/benjamin/Projects/Sapience/sapience-hackathon. Storage costs 0.0199 USD per GB-month, about 5 cents a month for an image, so retention is a matter of order and not of money. The money is in billed time: rebuilding an image takes about 36 minutes and bills one hour, $0.4431.

WORK

(1) RETENTION. `--prune` deletes every image of this extension whose fingerprint matches none of the repositories named to it, says which and why, and lifts a protection only on an explicit flag. It never deletes the newest image matching a named repository, and it refuses when no repository is named. `--create` offers the same for the images its own success supersedes. An image is superseded only after its replacement is confirmed available.

(2) CONTENT, by measurement first. From the recorded runs, state how the time between provisioning and the first module's build is spent. Each run was seen to clone every dependency from GitHub again although the image was built with them, because the sync step removes the old checkout: measure what that costs and keep the packages if it is worth it. Consider likewise the toolchain, the Lake artifact cache, and the repository's own unseeded modules, which every control elaborates against. Add only what saves more billed time than it costs to keep, with both figures stated.

(3) SWAP comes from the run and not from the image: confirm that no image carries a swap file, so that a run's swap policy is the one it states.

(4) WHEN TO REBUILD. Each change of a dependency pin costs one image. Say so where a pin change is planned, and let preflight name the missing image and its price before a run is started.

DONE WHEN tests with a stub provider show a superseded image deleted, a matching one kept, a protected one left without the flag, and an unnamed repository refused; the time before the first module is tabulated from recorded runs; each item kept in the image has its measured saving; and cloud-offload.md states the retention rule.

---

### 873. Classify a dispatch that died on a usage limit, or is waiting on a long rented build, for what it is
- **Effort**: 3 days
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [873_quota_death_and_long_dispatch_classification/reports/01_quota-death-and-long-dispatch-classification.md]
- **Plan**: [873_quota_death_and_long_dispatch_classification/plans/01_quota-death-and-long-dispatch.md]
- **Summary**: [873_quota_death_and_long_dispatch_classification/summaries/01_quota-death-and-long-dispatch-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/ in this repository, never a deployed .claude/** tree. Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

Two misreadings by the orchestrator, both seen in one run that was driving rented machines.

EVIDENCE. Offload run `t28-ph9-1797356625`, 2026-12-15 to 2026-12-16, $7.0896 over 16 billed hours for one usable module of four. Its logs are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/remote/, and the observations and a first draft of the fixes are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/recovered/. Read both first. The draft is a proposal and not a ruling.

(1) THE USAGE-LIMIT ARM IS NOT REACHED WHEN A STALE HANDOFF EXISTS. In `orchestrate-cycle-postflight.sh` the arm for `--quota-exhausted true` sits inside `if [ ! -f "$handoff_file" ]`. A task dispatched many times always has an older handoff on disk. Observed: the handoff was of dispatch 31, the dead dispatch was 33, and the result was a failed verdict, a suspected stall and a recommended re-prompt, which would have dispatched again onto the same exhausted model. A death on a usage limit is a fact about the infrastructure whether or not a handoff exists: test it first, and treat a handoff of another dispatch as absent.

(2) THE WATCHDOG'S OUTER BOUND IS TOO SHORT FOR A RENTED BUILD. The default is 3000 s. It fired `outer_bound_reached` during a healthy build of 2 h 21 min, and postflight took that for a stall. Let a dispatch that has an open run record in the offload ledger, owned by its session, extend the bound while the record shows progress. Core must not depend on the solver extension being loaded: read the record if it is there, and behave as today if not.

(3) WHAT IS LEFT RUNNING. When a dispatch dies with an open offload run, the conclusion names the run, what it costs an hour, and the command that takes it over. Today nothing says a machine is still up.

ALSO CHECK whether the implementing agent's first `.return-meta.json` write carried its dispatch number. In this run the probe reported it missing, so freshness could not be decided. If the cause is in an agent file or the shared metadata contract, widen the scope to it and say so.

DONE WHEN tests show a usage-limit death with a stale handoff classified as infrastructure, with no failure charged and no re-prompt; a dispatch with a progressing open run passes the old bound with no alert; one with no run record alerts as before; and an open run appears in the conclusion.

---

### 872. Stop a batch that cannot finish: memory, swap and time limits per batch, with the measured peak recorded
- **Effort**: 4 days
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 870, Task 871
- **Research**: [872_offload_batch_memory_and_time_limits/reports/01_offload_batch_limits.md]
- **Plan**: [872_offload_batch_memory_and_time_limits/plans/01_offload-batch-limits.md]
- **Summary**: [872_offload_batch_memory_and_time_limits/summaries/01_offload-batch-limits-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/ in this repository, never a deployed .claude/** tree. Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

Fail fast and cheaply when a module does not fit the machine, and bring home the measurement that says by how much.

EVIDENCE. Offload run `t28-ph9-1797356625`, 2026-12-15 to 2026-12-16, $7.0896 over 16 billed hours for one usable module of four. Its logs are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/remote/, and the observations and a first draft of the fixes are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/recovered/. Read both first. The draft is a proposal and not a ruling.

WHAT HAPPENED. Two modules were killed by the kernel with one process at 60.2 GiB resident, after about 20 minutes each. A third ran three checkers at once, filled 61 GiB of memory and most of 32 GiB of swap, and spent six hours at a load of about 2 on 16 cores before the last of them was killed. Nothing in the transport could stop it. The peaks were read by hand from the kernel log.

THE SWAP QUESTION IS NOT SETTLED BY THIS RUN. The draft proposes removing swap. The run before it (`t28-ph8-1797346976`) completed seven targets with no failure, and three of them used 12 to 16 GiB of swap, so without swap they would have been lost. The fault is thrashing and not swap: decide from progress, not from the amount in use.

WORK

(1) A LIMIT PER BATCH, optional in the batch list: wall time and memory. A batch over its limit is stopped, recorded by name with the reason, and the chain goes on to the next. Absent limits leave behaviour as it is.

(2) A THRASHING TEST: memory exhausted, swap in heavy use and CPU low for a stated time. Derive the threshold from the two runs' memory logs so that it stops the third module above early and stops none of the seven targets that finished.

(3) KILL THE WORK AND NOT THE CHAIN. Put each batch in its own process group or cgroup. A kill by name pattern has already taken down the whole chain once, because the parent shell's command line held the pattern.

(4) RECORD, for each batch, its wall time, peak memory, peak swap and how it ended (built, failed, stopped at a limit, killed by the kernel), and bring that home in the run record in a form the consuming repository can read into its cost table.

OUT OF SCOPE: how the consuming repository partitions its batches or sizes its models. This task carries limits that are given to it and measures what happens.

DONE WHEN a test with a synthetic memory hog shows the batch stopped at its limit and the next batch built; the recorded peaks match a known allocation; the thrashing test is checked against both recorded memory logs; and cloud-offload.md says what a stopped batch means and what it does not.

---

### 871. Never bill for an idle or ownerless rented machine: a standing sweep that fetches and destroys, and a cost limit that holds during a run
- **Effort**: 4 days
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 870
- **Research**: [871_offload_no_unattended_billing/reports/01_standing-sweep-and-run-ceiling.md]
- **Plan**: [871_offload_no_unattended_billing/plans/01_standing-sweep-and-run-ceiling.md]
- **Summary**: [871_offload_no_unattended_billing/summaries/01_standing-sweep-and-run-ceiling-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/ in this repository, never a deployed .claude/** tree. Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

Bound what a rental can cost when nobody is watching it.

EVIDENCE. Offload run `t28-ph9-1797356625`, 2026-12-15 to 2026-12-16, $7.0896 over 16 billed hours for one usable module of four. Its logs are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/remote/, and the observations and a first draft of the fixes are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/recovered/. Read both first. The draft is a proposal and not a ruling.

WHAT HAPPENED. The machine billed for five and a half hours after its build had ended, and the run passed the $5.00 ceiling without anything noticing. The ceiling is checked only before a rental and never during one. The open ledger row was found by chance.

WORK

(1) A STANDING SWEEP on the operator's machine, as a systemd user timer (`agent-system/extensions/core/scripts/install-systemd-timer.sh` is the precedent), which reads every open run record and asks the provider and the machine what state it is in. Rule the action for each state. Proposed: build ended and no live driver means fetch, then destroy; over its ceiling means stop, fetch what is staged, then destroy; still building and under the ceiling means report and leave alone. The reaper's header is right that no age tells a dead run from a live one, so decide from the remote sentinel and the record and not from age.

(2) THE CEILING DURING A RUN. The driver and the sweep both compute the cost so far and act before the next billed hour starts, with the per-run ceiling of offload-policy.json and its per-invocation override.

(3) A LIMIT THAT DOES NOT NEED THIS MACHINE. The sweep cannot act if the laptop is off or offline. Establish from the provider's own documentation whether a server that is shut down is still billed. If it is, a shutdown timer on the remote saves nothing, and the choices are a narrowly scoped token on the machine or accepting the gap. Weigh them, recommend one, and put a token on a rented machine to the owner as a question.

(4) TELL THE OWNER. A desktop notification when a machine is destroyed by the sweep, when one is left up, and when a fetch fails.

(5) Candidate records are never open runs: the sweep and `reap --all` skip them without a warning.

DONE WHEN tests with a stub provider show each state taking its ruled action; a run over its ceiling is stopped before the next billed hour; a working build under its ceiling is never touched; and the timer's install, status and removal are documented. The destroying action is switched on only after the owner has confirmed it.

---

### 870. Let a rented run survive the death of the session driving it: stage per batch, attach, and fetch before destroying
- **Effort**: 1 week
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 860
- **Research**: [870_offload_run_outlives_its_driver/reports/01_offload-run-resumability.md]
- **Plan**: [870_offload_run_outlives_its_driver/plans/01_offload-run-resumability.md]
- **Summary**: [870_offload_run_outlives_its_driver/summaries/01_offload-run-resumability-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every path below is under agent-system/extensions/ in this repository, never a deployed .claude/** tree. Redeploy with deploy-headless.sh, and to /home/benjamin/Projects/Sapience/sapience-hackathon as well, which is the consumer. No task-number references and no record-versioning language in any file landing under agent-system/**.

Make each stage of a rented run resumable by another process. Today one foreground process provisions, polls, fetches and destroys, and everything after the build lives only inside it.

EVIDENCE. Offload run `t28-ph9-1797356625`, 2026-12-15 to 2026-12-16, $7.0896 over 16 billed hours for one usable module of four. Its logs are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/remote/, and the observations and a first draft of the fixes are in /home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/recovered/. Read both first. The draft is a proposal and not a ruling.

WHAT HAPPENED. The driving agent hit its model usage limit 45 minutes in. Nothing in the transport could take the run over, so two hand-written watcher scripts did the work of the missing commands. The first gave up at its own deadline without fetching or destroying. The next session was then lost to connection errors. The machine finished its build at 03:15 UTC and stood idle until 08:45, when the one good result was fetched by hand with the transport's own guard functions and the machine was destroyed.

WORK

(1) STAGE PER BATCH. `lake cache stage` runs once, after the last batch, so an interrupted run has nothing staged. Stage after each batch. `guard_check_staging_dir` reads package ownership from the remote cache: show that it accepts a partly filled staging directory.

(2) ATTACH. `--attach <run_id>` finds the host from the run record or the label query, skips provision and build, waits for the remote sentinel, and enters the existing stage, return, unstage and verify steps. It is a second entrance to the existing stage machine and not a copy of it.

(3) FETCH BEFORE DESTROY. The reaper has no transfer logic, so reaping an orphan throws its results away. `solver-offload-reap.sh --fetch <run_id>` brings home what is staged, with the logs, and then destroys. A failed fetch leaves the machine up and says so.

(4) THE DEADLINE. When `--build-deadline-seconds` expires, the run is failed and the machine destroyed with everything it built. Bring home what is staged first.

(5) NETWORK LOSS. One failed `ssh` or one failed name lookup is not a dead machine. Polls tolerate a stated number of failures in a row, and a destroy that fails is retried. The measured run's destroy failed on `lookup api.hetzner.cloud: no such host` and was never tried again.

(6) THE RECORD. The run record keeps the host address and whether the build has ended, so a later process and the sweep can tell an idle machine from a working one.

DONE WHEN the dry-run suite kills the driver at each stage and a second process completes the run by `--attach` and, separately, by `--fetch`; a fetch that fails destroys nothing; a deadline expiry brings home the batches that finished; a seeded single network failure changes no outcome; and cloud-offload.md states the takeover procedure. Confirm once on a real machine with a small target, driver killed on purpose, within the standing ceiling.

---

### 869. Cut a validated slice plan without the milestone verdict it does not depend on
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 856, Task 861
- **Research**: [869_slice_plan_sourced_admission_carve_out/reports/01_plan-sourced-admission-carve-out.md]
- **Plan**: [869_slice_plan_sourced_admission_carve_out/plans/01_plan-sourced-admission-carve-out.md]
- **Summary**: [869_slice_plan_sourced_admission_carve_out/summaries/01_plan-sourced-admission-carve-out-summary.md]

**Description**: Let a validated hand-authored slice plan be cut without a milestone-maturity verdict it does not depend on.

SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve the directory via .claude-extensions.json's .extensions.git.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE DEFECT, MEASURED LIVE (2026-12-16, /home/benjamin/Projects/Sapience/sf1-engine, branch integration/work at 4ca09362, measured AFTER a redeploy so the source store's current shape is what was observed)

A hand-authored slice plan that `slice-series.sh check` validates clean cannot be cut while the milestone whose id the series is derived from has a non-terminal member. The admission verdict that refuses it is a statement about milestone territory; the plan does not read milestone territory at all.

EVIDENCE CHAIN, read directly rather than inferred:
  - .slice-plans/integration-work-by-folder.json declares 13 slices. `bash .claude/scripts/slice-series.sh check` on it exits 0 and reports: diff_total=931 assigned=874 unassigned=0 in_two_slices=0 not_landing=57, not_landing_standing=specs/** hits=0, every SLICE row over=no. No path is unassigned, no path is in two slices, and no deletion or rename is unclaimed. By the command's own validator this is a cuttable division.
  - commands/slice.md STEP 1's milestone branch resolves `candidate` through milestone_maturity_candidate(), evaluates it, and on refuse records admission_verdict="refuse" with the headline, per-member report and route line as admission_message.
  - commands/slice.md STEP 2 item 1, the paragraph beginning "Immediately after this detection": when admission_verdict == "refuse" and no in-flight series was found for this work ref, the admission_message is printed and the command STOPs -- no candidate set, no question.
  - commands/slice.md STEP 4's FIRST instruction is the plan lookup: list <plan_dir>/*.json and select the document whose work_ref resolves to the current work ref and whose target matches. That branch reads each slice's `paths` verbatim from the document and explicitly does NOT re-derive from roadmap_milestones. It is two steps downstream of the STOP above and is therefore never reached on a fresh cut.
  - Measured consequence: milestone O6's members (two tasks, both `implementing`) make milestone_maturity_evaluate return refuse with clause member_not_done. Neither member can be finished to clear it -- one member's own declared work IS adopting this plan, and the other's stated blocker was an operator closing a forge request that is already CLOSED, so the milestone's progress note is itself stale. Thirteen reviewable slices, validated, with their body files already written under specs/.orchestration/slices/integration-work-by-folder/, are unreachable.

WHY THIS IS A CATEGORY ERROR RATHER THAN A TUNING QUESTION

The maturity gate is a genuine precondition for STEP 4's MILESTONE DRAFTER: that branch derives each slice's `paths` from milestone_maturity_member_file_scope, the union of member tasks' recorded file_scope, so a member still being implemented means a file_scope still being written and therefore an unreliable path set. That reasoning does not transfer to a plan-sourced proposal, whose `paths` were authored by the operator and validated by `check` against the live difference. commands/slice.md's own "Hand-authored and declared plans" section already states that a hand-authored plan whose slices are not one-per-milestone is admissible whenever `check` passes. The gate is being applied to a drafting source that structurally does not depend on what the gate protects.

RELATION TO THE RECORDS AROUND IT, stated so no planner re-derives or re-litigates it

  - The record named `scope_milestone_gate_to_fresh_cut_path` is the DECLARED DEPENDENCY and shares commands/slice.md with this one. It separated the continue path from the fresh-cut path and introduced the admission_verdict/admission_message deferral this record's evidence chain cites. Its own DONE WHEN asserts that an immature milestone STILL refuses a fresh cut with its message, per-member report and route line unchanged. This record is therefore its COMPLEMENT, not a re-opening of it: that record keeps every fresh cut refusing, and this one carves out exactly the plan-sourced fresh cut. Read its artifacts and build on them; do not restate or revise its ruling.
  - The record named `milestone_slice_candidacy_verdict_at_completion` computes slice-ability for a NAMED MILESTONE against the live difference, building a throwaway candidate document from milestone territory. It never reads the declared slice_plan_dir, and `member_not_terminal` is one of its own defect classes. It is adjacent, not overlapping, and nothing here changes its contract or its milestone-id argument.
  - The record named `slice_candidacy_approval_picker` addresses an UNRELATED milestone blocking a cut by virtue of being first in roadmap_milestones array order. The case here is the INTENDED milestone being immature while a validated plan that does not depend on it exists. Different cause, different remedy.

SCOPE

  1. MAKE THE ADMISSION VERDICT NON-BINDING ON THE PLAN-SOURCED PATH. Choose ONE of two shapes and state the choice with its reason in the plan; do not implement both. Either move STEP 4's plan lookup ahead of STEP 2's bind, or leave step order alone and make the bind conditional on no plan matching the work-ref/target pair. Weigh them on their own merits: the first changes step order in a command whose steps are cited by number throughout its own text and by the gate-forecast script's contract; the second keeps order but moves a plan-directory read into STEP 2, ahead of where plan_dir's consumer is otherwise reached.

  2. THE CARVE-OUT IS CONDITIONAL ON BOTH FACTS, never on a plan's mere existence: exactly one plan document matches the current work ref (by the live `git rev-parse` comparison the existing lookup already specifies) and the resolved target, AND `check` passes on that document. A matching plan that FAILS `check` is not a carve-out: the existing staleness handling must still fire (print the refusal verbatim, name the `--plan` re-run as the remedy, stop), and must not become reachable as a route around admission. More than one match still refuses by name, naming every matching path, as it does today.

  3. THE MILESTONE-DERIVED PATH IS UNCHANGED, demonstrated rather than asserted. A fresh cut with no matching plan must refuse with the same headline, the same per-member report, and the same route line per clause as it does now.

  4. THE GOAL-GRAIN DISPOSITION IS DECIDED, NOT INHERITED. goal_maturity_evaluate's refuse branch records the same admission_verdict and reaches the same bind. State explicitly whether a free-text token that resolves to a goal id, combined with a matching validated plan, is carved out or refused, and why. A goal token is an explicit operator request for a goal-grain cut, which is an argument for refusing rather than silently cutting the plan instead.

  5. NO NEW BYPASS ANYWHERE ELSE. The integration-branch admission half, the remote resolution, the fetch attempt and the printed resolution block all keep running unchanged and in the same order on every path. A non-ancestor target, an absent remote, and the pushed/open/merged locked-paths rule all still refuse. This narrows exactly one gate's reach over exactly one drafting source and adds no escape from any other gate, grant or refusal. No push, no forge call, and no change to slice-series.sh's matcher or refusal codes.

  6. NO SILENT PATH SELECTION. When the maturity verdict would have refused but a validated plan carries the cut, the operator must see BOTH facts: the refusal that no longer stops them, and the plan that is being cut instead. Never suppress the refusal text merely because it is no longer binding. This mirrors the same non-silence obligation the dependency record already established for its own continue path.

  7. STATE THE RESIDUAL WHERE A READER WILL MEET IT. Carving out the plan-sourced path means a plan can be cut while its milestone's members are still open, so the milestone layer and the branch can disagree about what has landed. That is the intended consequence of the operator's ruling, not a defect, and it belongs in commands/slice.md's own text rather than being discovered later.

  8. TESTS. Extend scripts/tests/test-slice-series.sh or add a sibling asserting both halves of the new boundary: a matching, check-passing plan reaches the proposal despite a refusing verdict, and a work ref with no matching plan still refuses. Assert the ordering or conditionality property statically where the existing suite's style allows, not only behaviourally.

EXPLICITLY NOT IN SCOPE: the size-bar coherence criterion, which another open record owns; any change to milestone_maturity_evaluate, goal_maturity_evaluate or milestone-maturity-lib.sh, whose verdicts are correct and are merely being consulted by the wrong caller; the candidacy script, its defect vocabulary and its milestone-id contract; and any new refusal, grant, dispatch or forge call.

A SEPARATE FINDING, recorded because it was measured while this record was created and belongs to no open record: that consumer repository's deployed .claude/ tree was STALE against the source store -- its commands/slice.md carried zero occurrences of admission_verdict against the source store's six, so the deferral the dependency record introduced was absent there entirely. It was redeployed 2026-12-16 and now matches byte-for-byte. This is a redeploy, not a defect in either copy, but it means the refusal first observed was the pre-deferral shape; the defect above was re-measured against the CURRENT source store and survives the redeploy. Separately and unrelatedly, that repository's verify-deploy.sh reports one red fast gate -- the task-reference lint, with all 28 findings inside a single tracked fixture that is itself a copy of a state.json, whose task-number references are legitimate content sitting outside the specs/** exemption. That red predates and is independent of this work; it is named here only so a planner does not mistake it for this task's own.

DONE WHEN
  - A work ref carrying exactly one matching, check-passing plan reaches the proposal and can be approved into a series while the resolved milestone's members are still non-terminal.
  - A work ref with no matching plan refuses with today's headline, per-member report and route line unchanged, shown rather than asserted.
  - A matching plan that fails `check` still produces the staleness refusal and its named remedy, with no carve-out.
  - The goal-grain disposition from scope item 4 is implemented as recorded, with its reason.
  - The chosen shape from scope item 1 is recorded with its reason, and only one of the two is implemented.
  - Both facts from scope item 6 are printed when the carve-out fires.
  - The residual from scope item 7 is stated in commands/slice.md itself.
  - A non-ancestor target, an absent remote, and the locked-paths rule all still refuse.
  - The test suite asserts both halves of the new boundary.
  - verify-deploy.sh passes in the source store after the redeploy.

---

### 868. Give every delivery clash a cause: aggregate the ledger per cause and show each cause disposed or as the gap
- **Status**: [IMPLEMENTING]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 852
- **Research**: [868_delivery_friction_causal_ledger/reports/01_delivery-cause-ledger-research.md]
- **Plan**: [868_delivery_friction_causal_ledger/plans/01_delivery-cause-ledger.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): every clash counts as friction to be reduced -- a negative signal, and one to be explained causally. The ledger already records the clashes; nothing turns them into causes, and nothing closes the loop from a cause to a fix.

THE GROUND, MEASURED 2026-12-16 over specs/central-errors.jsonl (7,964 entries, 686 of them naming a slice, request, push, lock, worktree, contention or scope collision)
  scope excursion                      2,163 entries, the single largest class
  repository configuration               219
  infrastructure/transport unavailable   107
  design-record defect or ambiguity       92
  gate collision                          49
Across the whole ledger, 6,633 of 7,964 entries carry a null `resolution`, 424 are explicitly `open`, 470 `fixed_inline` and 437 `worked_around`. The delivery-shaped subset splits by month: entries naming a slice or request run 113 in November and 93 in December; lock-shaped entries 90 and 83; concurrency-shaped 222 and 166. The volume is not falling, and almost nothing records what caused it or what was done about it.

THE DEFECT
`class` is a free-text field, so one cause appears under many names -- `scope excursion`, `scope-deviation`, `scope-gap`, `scope-widening`, `scope_divergence` and `cross-task ownership/territory` are six spellings on this ledger of what is substantially one story. Aggregation by class therefore measures vocabulary, not causes. And because `resolution` is usually null, an entry's own record cannot say whether the cause was ever addressed. The ledger is an excellent detector and a non-existent feedback loop.

WHAT TO BUILD, on top of issue class normalisation rather than beside it

  1. A DELIVERY CAUSE TAXONOMY, closed and named, over the normalised classes: declaration-vs-difference drift (a declaration authored at creation that no longer matches the difference it is cut over), authority mismatch (a local verdict standing in for the forge's), immutability deadlock (a repair that costs a closed request), gate ordering (a refusal reached before the detection that would have made it irrelevant), territory contention (two runs claiming one path), and transport. Each cause is defined by what would have to be true for it to be false -- a falsifiable statement, not a label.

  2. AGGREGATION PER CAUSE, NOT PER CLASS, reading the normalised class as its input. Per cause: the count, the window, the repositories it occurred in, and the entries that evidence it.

  3. EACH CAUSE IS DISPOSED. A cause is either answered by a task -- named, with its number, so the loop is closed and visible -- or it carries a stated ground for why it is accepted as it stands. A cause with neither is itself reported as the gap. This is the closing half the ledger has never had.

  4. THE REPORT IS READ-ONLY AND FILES NOTHING BY ITSELF. It renders; a human or an existing creation surface files. The /telemetry command's own read-only inquiry posture is the precedent to extend, not to redesign.

  5. HONESTY ABOUT WHAT A COUNT MEANS. An entry is self-reported by the agent that hit the friction, and a null resolution means unknown, never resolved. Every rendered figure says which it is. A cause whose evidence is entirely null-resolution entries is reported as undisposed with that stated, never as fixed.

LEFT OUT: changing issue-record.sh's write-time schema beyond what the normalisation record already settles; any retroactive relabelling of the 7,964 existing entries beyond what normalisation computes at read time; and any gate, refusal or exit status driven by a cause count. Friction is a signal to explain, not a thing to block on.

DONE WHEN
  - The six causes are defined falsifiably and every normalised delivery-shaped class maps to exactly one of them or to a named residue.
  - The report renders, per cause, its count, window, repositories and evidencing entries, over the live ledger.
  - Each cause shows either the task that answers it or the ground on which it stands, and a cause with neither is reported as the gap.
  - Every figure states whether it rests on a recorded resolution or on silence.
  - The report writes nothing and files nothing.
  - verify-deploy.sh passes after the redeploy.

---

### 867. Give a grant an approver identity and a quorum class, with unanimity reserved for changing the ladder itself
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #840 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 840, Task 754

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ and agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): orchestration is gated only on user approvals; it takes ONE user to approve, interactively; users are relied on to wait for consensus by convention rather than by mechanism. Unanimous sign-off is reserved for ONE class and one only: a change to the approval ladder itself -- who may approve what. Force pushes, pushes to a default branch, merges and milestone closures each remain at one-user approval and are NOT promoted to unanimity.

THE INSIGHT THIS RECORD BUILDS ON
The push grant already IS the approval object. It is single-use, it expires, at most one is live, and it is bound to its class, remote, ref and head. Its mint path is tamper-resistant in exactly the way an approval needs: please-grant.sh is a UserPromptSubmit hook, and Phase 1 of its own construction verified empirically that a dispatched subagent never triggers it at all, and that a relayed inter-agent message arrives wrapped in tags that its anchored startswith match can never satisfy. So "a user approved this" is already mechanically true of every grant, and no agent can forge one.

What the object lacks is WHO. With several people running orchestrator sessions against one task store -- the frame agreed on 2026-12-04, one task store in the hosted Sapience with identity equal to the Sapience account -- a grant that records no approver cannot answer the only two questions a multi-user ladder needs to ask: who approved this act, and is the set of approvers sufficient for its class.

WHAT TO BUILD

  1. AN APPROVER IDENTITY ON EVERY GRANT. Minted grants carry the identity of the account that typed the prompt. Research decides the source of that identity and states it with the reason: the Sapience account per the joint task-store design, a declared value in repository configuration, or the git committer identity. It must NOT be the session id, which identifies a process and not a person. An identity that cannot be resolved degrades to a named unknown-approver value that the ladder treats as insufficient for any class requiring a named approver -- never to silence.

  2. A QUORUM CLASS ON EVERY ACT. Two values only, and the default is the permissive one:
       any-one   -- one named approver suffices. The default for every act class that exists today.
       unanimous -- every registered member must have a live, matching approval. Reserved for ladder self-amendment, below.
     No third rung. A class the ladder does not name is any-one, so adding a new act class never silently escalates it.

  3. THE LADDER IS DATA, AND AMENDING IT IS THE UNANIMOUS CLASS. The mapping from act class to quorum class is a declared table, not logic scattered through the hooks. A change to that table is itself an act, of class ladder-amendment, whose quorum is unanimous -- so no single member can widen their own authority. This is the self-amendment rule and it is the whole reason the second rung exists.

  4. THE REGISTERED MEMBERS ARE DECLARED. Unanimity is meaningless without a roster. The roster is declared per repository, and a roster that is absent, empty or unreadable makes every unanimous-class act REFUSE -- fail closed, never fall back to any-one. A one-member roster makes unanimity equal any-one, which is correct and must be stated rather than special-cased.

  5. CONSENSUS STAYS A CONVENTION, STATED WHERE IT IS RELIED ON. The mechanism does not wait for other members and must not pretend to. rules/pr-prohibition.md and the grant contract both gain one plain sentence: one approver is sufficient for the mechanism, and waiting for the team is the approver's own judgment. A reader must not be able to mistake "it let me" for "they agreed".

  6. WHAT STAYS EXACTLY AS IT IS. The anchored startswith prefix match, the never-exit-non-zero posture, the single-use consumption, the expiry, the at-most-one-live rule, and the categorical exclusions. This record adds two fields and one table; it loosens nothing. In particular it does not make any currently-refused act grantable.

DONE WHEN
  - A minted grant records its approver identity, and an unresolvable identity is recorded as a named unknown rather than omitted.
  - The act-class-to-quorum table is declared data, and every act class absent from it resolves to any-one.
  - A ladder-amendment act is refused without a live matching approval from every member of the declared roster, and refused outright when the roster is absent or empty.
  - A one-member roster satisfies unanimity, and the contract says so in words.
  - The one-approver-suffices-consensus-is-convention sentence lands in both the prohibition rule and the grant contract.
  - Every existing grant class behaves identically, asserted by the existing suite, and no previously-refused act becomes grantable.
  - verify-deploy.sh passes after the redeploy.

---

### 866. Let a pushed or open slice be re-cut in place, so repairing one declaration does not cost a closed request
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #840 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 840, Task 856

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve the directory via .claude-extensions.json's .extensions.git.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE DEFECT, MEASURED LIVE
A slice's declared `paths` freeze when it reaches `pushed`. Editing them refuses with exit 29 locked_slice_paths and `abandon` refuses with exit 33 while a request is open. So the only route from a slice that shipped with an incomplete declaration back to a correct one runs through a human closing the pull request on the forge, which no agent may do, followed by abandon, re-cut and rebuild.

That route was actually taken in /home/benjamin/Projects/Sapience/sf1-engine. Slice k4 was built, pushed and opened as request #88; its declaration omitted a deleted file; two ratchets regressed on the request while being green on the work ref; the request was closed by hand on 2026-12-15 having merged nothing, and the whole series was re-cut. One missing path cost a closed request, a re-cut series, and a task that could not complete until a human performed a forge action.

The freeze is sound as a property -- a reviewer must not have the ground move under them silently -- but it is enforced as an absolute, and the absolute is what makes a one-path repair cost a request.

WHAT TO BUILD
A SUPERSEDING CUT: a repair path that keeps the request and replaces its head, disclosed rather than silent.

  1. A NEW SUBCOMMAND, not a loosening of the existing refusal. slice-series.sh's header reserves its subcommand set and its test suite asserts the unknown-subcommand refusal; exit 29 and exit 33 keep their current meanings for every existing caller and are not weakened. The new path is a distinct, explicitly-invoked operation.
  2. WHAT IT MAY CHANGE. Exactly the declaration defects a candidacy verdict can name: an undeclared deletion or rename pair inside the slice's own territory, and a path the difference assigns to this slice and the declaration omits. It may NOT move a path between slices, may not change a slice's dependencies, and may not retarget it -- those are a fresh cut, not a repair.
  3. WHAT IT RECORDS. The superseded commit, the new commit, the paths added, the reason, the timestamp, and the request it belongs to. A reviewer reading the request must be able to see that its head was replaced and why; research decides whether that is a comment the operator posts or a line in the series document the operator quotes, and states the choice. No agent writes to the forge either way.
  4. THE PUSH REMAINS THE USER'S. The new head reaches the remote only through a user-typed grant, under --force-with-lease, never a bare force and never from an agent. The grant class for replacing a pushed slice's head is named explicitly rather than borrowed from the ordinary push class, so that what is being authorised is legible at the moment of authorisation.
  5. THE CI TRACKER IS THE AUTHORITY AFTERWARD. A superseding cut invalidates the tracker's recorded head sha by construction; the tracker must report the old verdict as stale rather than as a verdict about the new commit, which is the staleness discipline that record already establishes and the declared dependency here.
  6. GREENNESS BEFORE, NOT AFTER. A superseding cut is refused unless the gate forecast is taken on the new tree first. The bar that was never run on k4's first cut is the bar here.

DONE WHEN
  - A pushed slice missing one declared deletion is repaired in place, its request still open, its head replaced under a user-typed grant with --force-with-lease.
  - The repair is refused when it would move a path between slices, change dependencies, or retarget.
  - exit 29 and exit 33 behave exactly as they do today for every existing caller, asserted by the existing suite.
  - The CI tracker reports the pre-repair verdict as stale, never as a verdict about the new head.
  - The supersession is recorded with both commits, the paths added and the reason, and no agent writes to the forge.
  - scripts/tests/test-slice-series.sh asserts the no-forge-write and no-bare-force properties statically.
  - verify-deploy.sh passes after the redeploy.

---

### 865. Propose one prep task per named candidacy defect class, with its evidence, filed and never dispatched
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #864 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 864, Task 857

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ and agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

WHY NOW
A candidacy verdict that reports a blocking defect names real work, and that work needs somewhere to go or the verdict is just a printed complaint. The measured history says this is the dominant friction class, not an edge case. In /home/benjamin/Projects/Sapience/sf1-engine: 962 of 1,018 difference paths were attributable to no milestone, ten paths were claimed by two to four milestones, eighteen declared globs matched nothing, and a deletion nobody declared shipped a red request. Each of those is a defect class with a known repair shape, and each repair was discovered by a human re-running a command rather than handed to them as work.

WHAT TO BUILD
A creation arm on the candidacy approval picker, offered ONLY when the verdict reports at least one blocking defect, filing ONE task per defect CLASS -- never one per path.

  1. ONE TASK PER CLASS, NOT PER PATH. A per-path verdict over hundreds of paths is not the unit of work; this was settled by the completed record `Disposition the difference paths that no review-ready milestone claims`, which classified kinds first and handled individually only the residue no kind covered. Follow that: path_unassigned over 900 paths is one task carrying the classification, not 900 tasks.

  2. THE EVIDENCE TRAVELS WITH THE TASK. A reader must be able to act without re-running the candidacy script. Each filed task carries: the milestone id, the defect class, the target and work-ref commits the verdict was measured at, the paths or globs that produced it (enumerated where few, classified with counts where many), and the repair shape the class implies.

  3. THE REPAIR SHAPES ARE STATED, not invented per filing. path_unassigned -> classify the paths by kind and disposition the kinds. path_in_two_slices -> narrow the colliding declarations, never widen them, since mechanically appending a subtree glob to a shared umbrella directory manufactures exactly this collision class at larger scale. glob_empty -> narrow to what the task actually touched. unclaimed_deletion_or_rename -> declare the deletion or the rename pair, and verify the declaration does not itself spike an unrelated gate, which it did once when declaring one deleted file raised a type check from 53 errors to 548 across 301 files. no_declared_territory -> the milestone carries no landable content of its own, which is a finding to record on the board rather than a repair. forecast_red -> the gate the forecast names, read at the slice's own tree.

  4. FOLLOW THE EXISTING ARM STRUCTURALLY. commands/slice.md's STEP 4b already implements a create-prep-task arm; reuse its shape and do not invent a second: scripts/audit-task-proposals.sh runs FIRST with --id set to the slug the write will use, its output is passed to scripts/state-write.sh --allocate-into as --audit-verdict, the topic is resolved per context/patterns/topic-assignment-pattern.md with the Mode A picker as the fallback, and scripts/manage-topics.sh set is called AFTER the write.

  5. NEVER DISPATCH. The arm creates tasks and stops. It runs no lifecycle phase, and it does not re-run candidacy afterward.

  6. ONE QUESTION ONLY. The arm is one entry on the approval picker's existing question, never a separate AskUserQuestion call.

  7. CONSOLIDATION IS TESTED, NOT ASSUMED. Before filing, apply the task-count test in docs/reference/standards/multi-task-creation-standard.md's Component 0: two defect classes whose repairs edit the same declarations are ONE task, because filed separately each would declare overlapping file_scope and the in-batch overlap check would serialize them anyway.

DONE WHEN
  - A verdict with three distinct blocking defect classes offers one arm that files three tasks, each carrying its class, its evidence and its repair shape, readable without re-running anything.
  - A verdict with one class spanning 900 paths files ONE task carrying the classification, not 900.
  - Two classes whose repairs share an edit target are consolidated into one task under the named divide test.
  - A qualifying verdict with no blocking defect does not offer the arm.
  - Nothing is dispatched, and declining writes nothing.
  - verify-deploy.sh passes after the redeploy.

---

### 864. One approval picker that turns a candidacy verdict into slicing, deferral, or prep tasks
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #862 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 861, Task 862, Task 863, Task 880

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ and agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): task orchestration is to be fully automated, gated only on user approvals, where it takes only ONE user to approve, through an interactive approval. Users are relied on to wait for consensus by convention; unanimity is reserved for changing the approval ladder itself and is not required here.

WHY NOW
With a candidacy verdict computed and notified, the remaining gap is the hop from "this milestone qualifies" to "these slices exist". Today that hop is a sentence the operator retypes from a cold start, which is also the moment every unmeasured defect surfaces at once. The hop should cost exactly one interactive acceptance and nothing else.

WHAT TO BUILD
ONE approval picker, rendered where a candidacy verdict is in hand, offering a closed set of routes and writing nothing until one is chosen. Writing nothing must always remain an available choice.

  - APPROVE: the verdict is recorded as approved, by whom and when, and the picker prints the exact /slice line that continues from it. The agent does not run /slice: rules/pr-prohibition.md reserves it to the user, and the please-grant.sh mint path only recognises a user-typed prompt, which is the mechanism that makes "one user approves" meaningful rather than nominal. The approval is therefore a RECORD plus a printed route, and the record is what a later invocation reads so the operator is not asked twice.
  - DEFER: the verdict is marked deferred with a timestamp, on the orthogonal operator-intent axis slice-series.sh's own `defer` subcommand already established for a slice. A deferred verdict stops surfacing on the notification surfaces until the work ref moves.
  - FILE PREP TASKS: routes to the prep-task arm that is the record ordered after this one.
  - DECLINE: nothing is written at all, and state.json is byte-identical.

  THE PICKER IS ONE QUESTION. It is rendered as one AskUserQuestion with these routes as entries, never as a sequence of questions and never as a second question appended to an existing one. Where a candidacy verdict is surfaced inside a step that already asks a question, the routes join that existing question rather than adding a new call -- the shape commands/slice.md's own continue step already uses.

  THE IMMATURE-NEIGHBOUR DEFECT MUST BE CLOSED FIRST. Until the milestone and goal maturity gate is scoped to the fresh-cut path, an approval route that hands off to /slice can be refused at STEP 1 by a wholly unrelated milestone that happens to be first in roadmap_milestones array order -- which is exactly how an already-built, already-pushed slice became unreachable in /home/benjamin/Projects/Sapience/sf1-engine. That is the declared dependency, not an aside.

CONSTRAINTS
  - ONE approver suffices and the record names them. No quorum is computed here; the identity and quorum fields the approval record carries are the separate approval-ladder record's subject, and this record writes whatever that one defines without defining it itself. Where the ladder record has not yet landed, the approval records the operator's own session identity and says so.
  - No forge write, no push, no ref write, no dispatch. The picker files and prints.
  - Additive: a repository with no candidacy verdict renders no picker and behaves exactly as it does today.

DONE WHEN
  - A qualifying milestone's verdict renders one question with the four routes, and declining leaves specs/state.json byte-identical.
  - Approving records the approval with its approver and timestamp and prints a /slice line that, typed by the user, reaches the intended milestone's cut without being refused by an unrelated immature milestone.
  - A deferred verdict stops surfacing until the work ref moves, then surfaces again.
  - No route runs /slice, pushes, or writes to the forge.
  - verify-deploy.sh passes after the redeploy.

---

### 863. Carry an achieved milestone and its qualifying slices to the conclusion line, the next session's briefing, and the shared project
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #862 (not_started)
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 862

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OPERATOR'S DIRECTION (2026-12-16): as work accumulates, the orchestrators notify users when milestones have been achieved and when pull requests are thereby ready to slice into natural chunks. Three surfaces were chosen and a fourth declined: the conclusion line of the run that achieved it, the next session's start briefing, and the shared Sapience project. Spoken notification was declined.

WHY NOW
A candidacy verdict that only exists in a runtime file nobody reads is the same pull problem in a new place. The conclusion stage already ends by printing a `/slice` line, but that line dies with the terminal it was printed in: a run that finishes overnight leaves no standing statement, and a second member of the team has no way to learn that a milestone landed at all.

WHAT TO BUILD, three surfaces reading ONE verdict

  1. THE CONCLUSION LINE. orchestrate-conclusion-roadmap.sh renders, for each milestone the handoff step reports PREPARED, one block naming the milestone, its qualifying slice count, and each blocking defect class with its count. A milestone that is complete but not slice-able says so and names why; a milestone that qualifies prints the route the operator takes next. This replaces nothing in the existing handoff output -- it reads the verdict the candidacy record produces and adds the reading.

  2. THE NEXT SESSION'S BRIEFING. A standing, durable statement, so a milestone achieved in a run that has already ended still surfaces. Carry it where the session's own start context is assembled, degrading to silence rather than to an error when no verdict exists, and marking a verdict whose recorded work-ref commit is no longer the tip as stale rather than reporting it as current. A verdict already acted on (its slices opened or merged) must stop surfacing; research decides whether that is read from the series document's own slice states or from a disposition field on the verdict, and states the choice.

  3. THE SHARED SAPIENCE PROJECT. One tagged note per achieved milestone, written through the sapience extension's own scripts/sapience-remember.sh at the postflight that completes the milestone's last member, so other members learn the milestone landed and what it makes available. This is a bounded, mechanically anchored write of exactly the shape domain/per-repo-scoping.md's Tagged-Write Call Site already rules: the note is emitted as data and the existing postflight pass performs the call. Do NOT add a proactive mid-run sapience_remember call; domain/review-gate-boundary.md's Write-Tool Disposition section forbids it and the postflight anchor is the remedy it names.

  4. THE ROOM IS AN EXTERNAL PREREQUISITE, NOT A TARGET HERE. Posting into the oliver-ben room is reached by the sf1-room terminal client's contribute subcommand, which lives in /home/benjamin/Projects/Sapience/sf1-engine and is an open record there, not in this source store. Name it as an external prerequisite in the honest, non-gating form the record `A task can name a prerequisite in another repository, surfaced but never gating` designs; do not read, write or gate on that repository here.

CONSTRAINTS
  - Additive only. No existing conclusion-stage commit, exit status or STDOUT CONTRACT changes; the handoff script's own `PREPARED:` lines are parsed, not altered.
  - Never claim a verdict that was not measured. A missing, unreadable or stale verdict degrades to one named line.
  - No push, request, forge write or /slice invocation: rules/pr-prohibition.md reserves each to the user.

DONE WHEN
  - A run that completes a milestone's last member prints the milestone, its qualifying slice count and each blocking defect with its count.
  - A session started after that run surfaces the same fact, and stops surfacing it once the milestone's slices have been opened.
  - A stale verdict is labelled stale on every surface that renders it.
  - One tagged Sapience note per achieved milestone is written by the existing postflight pass, with no mid-run write added.
  - The room surface is declared as an external prerequisite and nothing in this store reads or writes that repository.
  - verify-deploy.sh passes after the redeploy.

REVISED 2026-12-16. One surface is added; where it differs from the text above, this governs.

  5. THE NEXT-BATCH SUGGESTION LEADS WITH WORK THAT IS DONE AND NOT SUBMITTED. Both /next and the suggestion printed at the end of a run propose more tasks without mentioning that a finished milestone is waiting, which is the moment the operator decides what to do next. Before the suggested batch, print one block listing each complete milestone with no slice yet pushed, opened or merged: its id and title, whether it qualifies, and the /slice line or the blocking defect classes. The suggested batch still follows. This is encouragement, never a gate: it changes no ranking and no admission verdict, and it prints nothing when no milestone is waiting. A deferred verdict stays quiet here as on the other surfaces.

DONE WHEN, additionally:
  - With one complete and unsubmitted milestone, /next and the end-of-run suggestion each name it before the suggested batch; once its slice is pushed, neither does.
  - With none waiting, both outputs are byte-identical to today's.

---

### 862. Derive a slice-candidacy verdict against the live difference when a milestone's last member completes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 884

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each directory via .claude-extensions.json's .extensions.<name>.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

WHY NOW
Slicing is a pull operation today. milestone-review-handoff.sh already derives b_done/b, moves review.state none -> prepared once, and prints one `/slice` line -- but only inside the conclusion stage of the run that happened to complete the last member, and nothing carries that fact any further. A milestone can be complete for days with no standing statement of whether its work is actually slice-able. The operator discovers it by running /slice from a cold start, which is also the moment every unmeasured defect surfaces at once.

The deeper defect is that nothing computes slice-ABILITY at all. review.state = prepared is a review bookkeeping state derived from member task status; it says nothing about whether the milestone's territory partitions the difference it would be cut over. Measured in the consumer repository /home/benjamin/Projects/Sapience/sf1-engine: a probe draft of the nine review-ready milestones assigned 56 of 1,018 difference paths against origin/main, ten paths were claimed by two to four milestones, and eighteen declared globs matched nothing. Every one of those milestones was `prepared`. Prepared and slice-able are different predicates and the system has only the first.

WHAT TO BUILD
A new script, scripts/milestone-slice-candidacy.sh, that answers one question for one milestone: if this milestone were cut today, what would happen? It emits a structured verdict, never a prompt, and writes no refs.

  1. CANDIDACY IS MEASURED AGAINST THE LIVE DIFFERENCE, not against declarations. Derive the milestone's territory through milestone_maturity_member_file_scope (as the completed record `A goal-grain entry point for /slice, with the member file_scope union ruled on` settled it), then reconcile that territory against the live `git diff --find-renames --name-status <target>...<work_ref>`, following the derivation the completed record `Capture deletions and rename pairs when a milestone's member file_scope is derived and validated` put in place. A deletion or rename inside the territory that the declaration does not follow is a named defect of the verdict, not a silent omission.

  2. THE VERDICT NAMES THE MILESTONE IT IS ABOUT. milestone_maturity_candidate()'s `head -1` over non-closed roadmap_milestones is the wrong selector here and must not be reused: this script takes a milestone id as an argument and evaluates exactly that one. Its own refusal to guess is part of the contract.

  3. THE DEFECT CLASSES ARE CLOSED AND NAMED, each carrying its evidence (the paths, the globs, the counts) so a reader can act without re-running anything: path_unassigned, path_in_two_slices, glob_empty, unclaimed_deletion_or_rename, member_not_terminal, no_declared_territory, forecast_red. The first four are measured by running `slice-series.sh check` read-only against a THROWAWAY candidate document built for the purpose -- the script's own header already documents that call shape and this script must use it rather than reimplementing the matcher. forecast_red comes from scripts/slice-gate-forecast.sh, which is cheap and takes no worktree capture.

  4. NO LOCAL GREENNESS CAPTURE. The completed record demoting /slice's local greenness check settled that CI is the authority and that a default path never pays a worktree capture. This script inherits that posture: it never calls slice-greenness.sh and never claims a verdict about greenness it did not read from the forge. Silence is reported as not-measured, never as green.

  5. DURABLE, AND DATED. The verdict is recorded under the gitignored specs/.orchestration/ runtime tree beside the slice runtime files, carrying the milestone id, the target and work-ref commits it was measured at, and the timestamp. A verdict whose recorded work-ref commit is no longer the tip is STALE and must be reported as stale rather than as a verdict about the current tip -- the same staleness discipline the CI-tracker record applies to a head sha.

  6. THE CALL SITE. orchestrate-conclusion-roadmap.sh already parses milestone-review-handoff.sh's `PREPARED:` stdout lines and fires its own scoped commit. Evaluate candidacy for exactly the milestones that line names, at that same point, so a milestone that just became complete is measured in the run that completed it. The handoff script's own none -> prepared transition and its STDOUT CONTRACT are unchanged.

LEFT OUT, deliberately: the notification surfaces, the approval picker and the prep-task arm, which are the three records ordered after this one; any push, request or forge write, which rules/pr-prohibition.md reserves to the user; and any change to slice-series.sh's own matcher or refusal codes.

DONE WHEN
  - A milestone id resolves to a verdict naming every defect class that applies, each with the paths or globs that produced it, measured against the live difference at a named pair of commits.
  - A milestone whose territory contains an undeclared deletion or rename is reported with unclaimed_deletion_or_rename before any slice is built from it, reproducing the case that shipped a red request in the consumer repository.
  - A verdict measured at a commit that is no longer the tip reports stale.
  - A milestone with a clean partition and a green forecast reports qualifying, with the slice count it would produce.
  - No invocation takes a worktree capture, and no invocation writes a ref, pushes, or writes to the forge.
  - The conclusion stage records a verdict for each milestone its handoff step reports PREPARED.
  - A new scripts/tests/test-milestone-slice-candidacy.sh asserts the closed defect vocabulary and the no-capture property statically.
  - The script is registered in core's manifest.json provides.scripts, and verify-deploy.sh passes after the redeploy.

REVISED 2026-12-16, after four stacked requests were cut by hand in /home/benjamin/Projects/Sapience/sapience-app. Two additions to WHAT TO BUILD; where they differ from the text above, these govern.

  7. THE WORK REF'S OWN CI IS A DEFECT CLASS. Add work_ref_ci_red to the closed list in item 3. Every slice cut from a red tip is red, and in that repository every CI run of the work branch since 2026-12-04 had ended red while nothing said so at the point of slicing. Read the latest completed run for the work ref's head from the forge, read-only, following slice-ci-tracker.sh's own call shape and its degradation: an absent CLI, a failed read, or a run for a different head is reported as not-measured, never as green and never as red. The evidence is the failing check names, the run URL and the head sha.

  8. THE COMPLETION COMMIT IS RECORDED. When the conclusion stage sees a milestone complete, record the work ref's commit at that moment as the milestone's completion commit, together with the ids of the other milestones that are part-done there. It must outlive specs/.orchestration/, so it is recorded with the milestone in state rather than in the runtime tree; research names the field and carries the state validator and roadmap renderer with it. It is written once. A milestone that gains a member later is incomplete again, and its record is replaced when it next completes. This is what lets a later slice be cut at that commit.

DONE WHEN, additionally:
  - A milestone whose work ref's latest completed CI run is red reports work_ref_ci_red with the check names, run URL and sha; an unreadable or older run reports not-measured.
  - A completing milestone carries its completion commit in state, and that commit is the work-ref tip at the moment the last member completed.

---

### 861. Scope the milestone and goal maturity gate to the fresh-cut path so an in-flight series stays continuable
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None
- **Research**: [861_scope_milestone_gate_to_fresh_cut_path/reports/01_scope-milestone-gate-fresh-cut.md]
- **Plan**: [861_scope_milestone_gate_to_fresh_cut_path/plans/01_scope-milestone-gate-fresh-cut.md]
- **Summary**: [861_scope_milestone_gate_to_fresh_cut_path/summaries/01_scope-milestone-gate-fresh-cut-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve the directory via .claude-extensions.json's .extensions.git.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE DEFECT, MEASURED LIVE
/slice's STEP 1 milestone-maturity gate refuses before STEP 2's in-flight-series detection is ever reached, so a series that is ALREADY CUT cannot be pushed, opened, marked merged, or retargeted whenever the first non-closed roadmap_milestone happens to be immature. The continue step needs no milestone candidate at all -- it operates on already-built refs using the series document's own recorded target -- so gating it on milestone maturity is a step-ordering defect, not a safety property.

EVIDENCE CHAIN (read directly, not inferred)
  - commands/slice.md, STEP 1's milestone refuse branch: "Still STOP -- no partial proposal, no continuation to STEP 2." The STOP is unconditional on this branch.
  - commands/slice.md, STEP 2 item 1: the in-flight-series detection that offers "continue <series_id>" and routes to STEP 6 lives INSIDE STEP 2, strictly downstream of that STOP.
  - scripts/lib/milestone-maturity-lib.sh, milestone_maturity_candidate(): the body is
      jq -r '(.roadmap_milestones // [])[] | select((.progress.status // "") != "closed") | (.id | tostring)' "$state_file" | head -1
    The `head -1` means the gate is whichever milestone is FIRST IN ARRAY ORDER among the non-closed ones -- never the milestone the operator intends to cut, and with no fall-through to a later mature milestone.

OBSERVED IN A CONSUMER REPOSITORY
In /home/benjamin/Projects/Sapience/sf1-engine on branch integration/work: milestone O6 is first in roadmap_milestones with progress.status active, and its member task is partial, so milestone_maturity_evaluate returns refuse with clause member_partial_or_blocked. That refusal blocked every /slice path, including the continue step for series integration-work-to-main-k4 -- whose single slice k4 was already built, already pushed to origin at its recorded commit, carried an empty request_url, and had an empty close-battery findings set. Nothing about that slice needed a milestone verdict; the operator could not reach the step that would open it.

A second consequence of the same head -1: closing the obstructing milestone does not reliably clear the gate, it only moves it to whichever milestone is next in array order, which then has to pass its own maturity check.

SCOPE
  1. SEPARATE THE TWO PATHS. The milestone-maturity gate governs drafting a NEW division (the fresh-cut path that reaches STEP 2.5 -> STEP 3 -> STEP 4 -> STEP 5). It must not govern continuing an EXISTING series (the path that reaches STEP 6). Implement by either moving the in-flight-series detection ahead of the milestone gate, or scoping the gate to STEP 2's "Otherwise" branch only. Pick one and state the choice in the plan; do not implement both.

  2. PRESERVE EVERY OTHER ADMISSION HALF. The integration-branch half of STEP 1 (declared integration_branch vs current branch, including its undeclared fail-open advisory), the remote resolution, the fetch attempt, and the printed resolution block all keep running on BOTH paths, unchanged and in the same order. Only the milestone/goal maturity verdict changes which path it binds.

  3. THE GOAL BRANCH TOO. STEP 1's goal-grain branch (goal_maturity_evaluate, reached when a free-text token resolves to a primary_goals id) is the same class of gate as the milestone branch and must be scoped the same way -- a goal refusal must not block the continue step either.

  4. NO NEW BYPASS. Continuing an existing series must still refuse on everything that genuinely protects it: a target that is no longer an ancestor of the work ref, a missing or unresolvable remote, and the locked-paths rule for a pushed/open/merged slice. The change narrows exactly one gate's reach; it adds no new escape from any other.

  5. NO SILENT PATH SELECTION. When the milestone gate would have refused but a continue path is available, the operator must see BOTH facts: the refusal that no longer stops them, and the series they are continuing. Never suppress the refusal text just because it is no longer blocking.

  6. TESTS. Extend scripts/tests/test-slice-series.sh, or add a sibling test, asserting that an immature first milestone does NOT prevent reaching the continue step, and that it DOES still prevent a fresh cut. Assert the ordering property statically where the existing suite's style allows it, not only behaviourally.

DONE WHEN
  - An immature first non-closed milestone no longer prevents pushing, opening, marking merged, or retargeting a slice in an already-cut series.
  - The same immature milestone still refuses a fresh cut, with its existing message, per-member report, and route line all unchanged.
  - A goal-grain refusal is scoped identically to a milestone-grain refusal.
  - The integration-branch admission half, remote resolution, and the printed resolution block behave identically on both paths.
  - A non-ancestor target, an absent remote, and the pushed/open/merged locked-paths rule all still refuse on the continue path.
  - The test suite asserts both halves of the new boundary.
  - verify-deploy.sh passes after the redeploy.

---

### 860. Offload first batch spend gate
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [860_offload_first_batch_spend_gate/reports/01_first-batch-spend-gate.md]
- **Plan**: [860_offload_first_batch_spend_gate/plans/01_first-batch-spend-gate.md]
- **Summary**: [860_offload_first_batch_spend_gate/summaries/01_first-batch-spend-gate-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/solver/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve it via .claude-extensions.json's .extensions.solver.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

Make the confirm-before-paying gate on a rented solve mechanical, so it fires whether or not a plan's prose remembers to ask for it.

## The measurement this rests on

Two rented runs of the same control suite, on the same machine shape, four hours apart, in ~/Projects/Sapience/sapience-hackathon.

The FIRST ran under a pinned dependency carrying a defect that broke every satisfiable trace: the prover's tactic sequence ended with veil_smt inside a `try`, and a satisfiable query reports its model BY THROWING, so `try` swallowed exactly the error that carries the result. Every variant printed its satisfying trace and then failed with `unsolved goals`. Twelve of twelve variants failed. The run was stopped at batch 12 of 31, having spent $1.3293 across 3 billed hours plus $0.4431 for a warm image, with NOTHING staged. The defect was discoverable from the first batch's own build log; it was found roughly two hours in.

The SECOND ran under the repaired pin WITH a confirm gate the plan's own phase text named: read the first batch's verify step over ssh and confirm that at least one variant AND one refutation build with no error line before paying for the remaining batches. It fired at 25 minutes, confirmed the repair, and the suite then completed clean -- 112 modules, no error line, no OOM.

So the gate is not speculative: it is measured as working, once, in the one dispatch whose plan prose happened to carry it.

## The defect

The gate lives in a plan's phase task list, as prose. It therefore fires only when a plan author thought to write it AND the dispatched agent read and honoured it. Nothing in the transport enforces it. The run that lacked it spent an hour of billed time and most of a rental discovering what its own first batch had already printed.

Compare the gates in this system that always fire: git-commit-scoped.sh's file_scope check, solver-offload-preflight.sh's own campaign-ceiling admission, check-pins.sh's pin comparison. Each is mechanical, each refuses rather than advises, and none depends on a plan remembering it. A spend gate on a paid external resource belongs in that class, not in prose.

## Scope

1. Give solver-offload-run.sh a declared success predicate evaluated after the first batch (or first N, declared) and before further billed hours are provisioned. The predicate is DECLARED BY THE CALLER, never inferred by the transport: the transport cannot know what a given target's success looks like, and a transport that guesses is worse than one that does not check. A run that declares no predicate must behave exactly as it does today -- no new refusal, no silent new default.

2. Decide and record what the refusal does with the machine already running. Destroying it loses a paid hour that is already bought; holding it idle spends more. State which, and why, with the billing model named.

3. Decide where the predicate is declared. offload-policy.json, a run-invocation argument, and a per-target field are all plausible; weigh them on their own merits and record the choice with its reason. Note that offload-authorization.md already carries a standing-policy-plus-per-invocation-override shape for the cost ceiling, which is a precedent worth reading before inventing a second shape.

4. State the limit honestly in cloud-offload.md. This gate catches a target that is uniformly broken in a way the first batch reveals. It does NOT catch a target that fails only late, nor one whose first batch is unrepresentative, and it must not be documented as though it bounds the cost of every failure mode.

## What is explicitly NOT in scope

Do not widen into batch partitioning, machine-shape selection, or concurrent batch execution. Those are the consuming repository's own calibration concern and are filed there.

DONE WHEN: a run declaring a predicate stops before provisioning further billed hours when that predicate is unmet on the first batch, with the stop recorded in the ledger as a distinct outcome from both a completed run and a transport failure; a run declaring none is byte-identical in behaviour to today; the disposition of the already-running machine is implemented as recorded in scope item 2; and cloud-offload.md states both what the gate catches and what it does not.

## Read the completed non-fatal-module work before planning

A completed task in this repository's own backlog already changed solver-offload-run.sh so that a failed module is NON-FATAL to a run: the run stages what built and names what did not (its scope was the same solver-offload-run.sh, cloud-offload.md, README.md, index-entries.json and the dry-run test). Find it by project_name `offload_failed_module_non_fatal_stage_what_built` in specs/state.json or under specs/archive/.

That behaviour and this gate meet, and the meeting point must be decided rather than discovered. A first-batch refusal stops the run EARLY, by design, while that work's whole purpose is that an incomplete run still brings its built artifacts home. So state explicitly: does a predicate-refused run stage what batch 1 built before stopping, or does it stage nothing? Both are defensible -- staging preserves a paid hour's output, staging nothing avoids importing artifacts from a target just judged broken -- and the run observed in the measurement above staged NOTHING when stopped at batch 12, which is evidence about what happens today, not a ruling about what should.

---

### 859. Promote command for goals milestones and tasks
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #858 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 858

**Description**: Add /promote: raise tasks, and the goals and milestones that hold them, to the level they merit, with reasons for what stays ahead

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**. Redeploy with deploy-headless.sh.

USAGE: `/promote 42`, `/promote 42,45-47`, `/promote "voice input in every chat"`, or numbers and a description together. The description says what matters and may match a goal, a milestone or tasks not named by number.

BEHAVIOUR. (1) Resolve the target: the named tasks, the batches and milestones that hold them, and the goals those serve. A description that matches nothing says so and lists the nearest entries; it never creates one. (2) Decide the appropriate level, which is NOT NECESSARILY FIRST. (3) Name the candidates that should still come before it, each with its reason: an unmet dependency, work already under way, a higher declared priority, or a gate that everything else waits on. (4) Show the proposal (the order now, the order proposed, what moves, what stays ahead and why) and write only after one approval, in which the operator can overrule any candidate. (5) Write the new order of goals, milestones and batches and the tasks' `priority`, then regenerate the roadmap.

RULES. A promotion never reorders against a dependency; it promotes the unmet predecessors too, and says so. It never changes a status, lifts a hold or adds work: a held task can be promoted, and the proposal says it is still held. It never demotes anything silently. If the target already sits where it belongs, it says that and writes nothing.

BUILD ON WHAT EXISTS. Array order is already priority for goals, milestones and batches, and `roadmap-agent` already owns that judgment and its write path. `/promote` should be a scoped mode of that agent with the approval step it lacks, not a second agent. `/roadmap "<instruction>"` remains the general maintenance pass.

LANDING TARGET: `commands/promote.md`, `agents/roadmap-agent.md`, the roadmap skill, and the command table in `merge-sources/claudemd.md`.

DONE WHEN: on a fixture with a blocking predecessor, a task under way and a more urgent milestone, the target lands below them with a reason for each; overruling one candidate changes only its place; a declined proposal leaves state byte-identical; a target held by no milestone is handled and explained; and verify-deploy.sh passes.

file_scope is empty on purpose: research proposes it (`proposed_file_scope`), the plan's `Files to modify` completes it, and a revision may change it.

SEED: read specs/859_promote_command_for_goals_milestones_and_tasks/reports/00_seed-promote-design.md before research; its measurements were taken on 2026-12-14 in a tree with a release-line merge in progress, so re-measure them.

---

### 858. Optional task ordering and file scope lifecycle
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: file-scope-lifecycle
- **Dependencies**: None

**Description**: Let tasks be ordered by dependency or priority, and make file_scope start empty, fill in from research and planning, and change on revision

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**. Redeploy with deploy-headless.sh.

THE OPERATOR'S RULE: every task can optionally be ordered by dependency and by priority, and carries a file scope that always starts empty. An empty scope must never cause a problem. Research and planning supply it when `/orchestrate` runs them, and a task revision may revise it.

PART ONE, ORDER. `priority` is in the schema (critical, high, medium, low; absent means unranked) and almost nothing uses it: `/review` calls `/task` with a `--priority` flag that `/task` never parses, no script sets it after creation, and `generate-task-order.sh` does not read it. (a) Parse `--priority` in `/task`, optional, never prompted for. (b) Add one sanctioned way to set or clear it on an existing task. (c) Let the Task Order section be rendered by dependency (the default, unchanged) or by priority. Priority never overrides a dependency.

PART TWO, FILE SCOPE. Research (`proposed_file_scope`) and planning (`plan-file-scope-harvest.sh`) already fill it in, but only ever by adding. (a) Every creation surface (`/task`, `/meta`, `/review`, `/fix-it`, `/spawn`) writes an empty scope. Those that derive paths today keep using them for the backlog audit and for overlap edges, as `/task` already does for its audit, without storing them. (b) Show that an empty scope never blocks, fails or warns before implementation. Keep the guard that stops two tasks with unknown scopes being implemented side by side in one tree: it costs a cycle, not a failure, and it answers a recorded incident. (c) Let a revision replace a scope and not only widen it, refused while the task is being implemented. Cover the description-only revision path, which updates no scope today.

RECONCILE, do not duplicate: `next_batch_command_and_priority_ranking` ranks candidates by priority inside the batch suggester and stays its own task; `fix_file_scope_deletion_rename_derivation` may choose an authoring-side fix, which this rule constrains.

LANDING TARGET: `commands/task.md`, `scripts/generate-task-order.sh`, `scripts/update-task-status.sh`, `skills/skill-reviser/SKILL.md`, and the two standards that say otherwise today (`multi-task-creation-standard.md` Component 4a, `rules/state-management.md`).

DONE WHEN: a task created on each surface has an empty scope and passes `validate-state.sh` without a new warning; the same task run through research and plan gains its scope untouched by hand; a revision that drops a file narrows it; the default Task Order output is byte-identical; a priority order is shown on a fixture where priority and dependency disagree; and verify-deploy.sh passes.

file_scope is empty on purpose: research proposes it (`proposed_file_scope`), the plan's `Files to modify` completes it, and a revision may change it.

SEED: read specs/858_optional_task_ordering_and_file_scope_lifecycle/reports/00_seed-task-order-and-scope.md before research; its measurements were taken on 2026-12-14 in a tree with a release-line merge in progress, so re-measure them.

---

### 857. Add the pr-repair task type and propose one from a red CI tracker
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 856

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve the directory via .claude-extensions.json's .extensions.git.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

WHY NOW
Once /slice reconciles an opened slice's CI conclusion and can report it red, the workflow needs somewhere for that red verdict to go. A red conclusion names real work -- repairing a pull request that is already open -- and that work needs a routable task type of its own so it dispatches to research, plan and implement rather than sitting as a printed line nobody acts on.

SCOPE
  1. REGISTER THE TASK TYPE. Make `pr-repair` a routable task type in manifest.json. This converts the git extension from a pure capability extension into a HYBRID. Today that manifest carries routing_exempt: true and has no task_type, no routing_agents and no keyword_overrides keys at all. The solver extension is the precedent to follow: task_type set, a routing_agents block with research/plan/implement sub-keys, and keyword_overrides. Decide AT PLAN TIME whether the existing core agents (general-research-agent, planner-agent, general-implementation-agent) suffice or whether a dedicated implementation agent is warranted, and STATE THE REASON either way; do not leave the choice implicit.

  2. ADD THE CREATION ARM. Add a task-creation arm to commands/slice.md's continue step (STEP 6), offered ONLY when the CI reconciliation reports a RED tracker. A green, still-running or stale tracker must not offer it. The arm files ONE task carrying the red CI evidence verbatim:
       - the failing check name(s),
       - the run URL,
       - the slice id,
       - the series id,
       - the pull-request URL,
       - the head sha the verdict was read against.
     A reader of the created task must be able to act on it without re-running /slice.

  3. FOLLOW THE EXISTING ARM STRUCTURALLY. commands/slice.md's STEP 4b already implements a "create prep task" arm. Reuse its shape; do not invent a second one:
       - scripts/audit-task-proposals.sh runs FIRST, with --id set to the slug the write will use;
       - its output is passed to scripts/state-write.sh --allocate-into as --audit-verdict;
       - the topic is resolved per context/patterns/topic-assignment-pattern.md, with the Mode A picker as the fallback;
       - scripts/manage-topics.sh set is called AFTER the write -- it exits 4 against a task not yet present in active_projects.

  4. NEVER DISPATCH. The arm creates the task and stops. It does not dispatch it, and it does not run any lifecycle phase on it.

  5. ONE QUESTION ONLY. The arm is offered as one more entry on the continue step's EXISTING question, never as a separate AskUserQuestion call. Writing nothing must always remain available as a choice.

  6. DOCUMENT IT. Document the new task type in EXTENSION.md and README.md. This extension has no merge-sources/ directory -- its CLAUDE.md section content lives in those two files, so that is where the documentation goes.

READ-ONLY AGAINST THE FORGE
Per rules/pr-prohibition.md, no agent may push or open a pull request. Reading a CI conclusion and filing a local task are both permitted; nothing in this arm writes to the forge.

DONE WHEN
  - A task carrying task_type pr-repair routes to a research agent, a plan agent and an implementation agent, with the agent choice justified in the plan.
  - A red tracker offers the creation arm; a green, still-running or stale tracker does not.
  - The created task carries every evidence field listed above, and is readable without re-running /slice.
  - Nothing is dispatched by the arm.
  - EXTENSION.md and README.md both document the new task type.
  - verify-deploy.sh passes after the redeploy.

---

### 856. Record a CI tracker when a slice opens and reconcile its conclusion at the continue step
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 855, Task 861
- **Research**: [856_slice_ci_tracker_record_and_reconcile/reports/01_slice-ci-tracker-record-reconcile.md]
- **Plan**: [856_slice_ci_tracker_record_and_reconcile/plans/01_slice-ci-tracker-record-reconcile.md]
- **Summary**: [856_slice_ci_tracker_record_and_reconcile/summaries/01_slice-ci-tracker-record-reconcile-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve the directory via .claude-extensions.json's .extensions.git.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

WHY NOW
Once /slice stops taking a local greenness verdict by default, nothing in the slice workflow learns whether an opened slice actually passed CI. The settled shape is RECORD NOW, RECONCILE LATER: /slice records what it opened and reads the conclusion back on a LATER invocation. There is no blocking wait anywhere in this design. `gh event listen --resource <pr-url> --event ...` exists as a blocking waiter and is explicitly NOT wanted.

The authority gap this closes was measured in the consumer repository /home/benjamin/Projects/Sapience/sf1-engine: its verification_scope.closing_gate is `bash integration/tools/close-battery.sh`, which does not run sf1-v2/diagnose.sh, so scripts/slice-greenness.sh reported slice k4 clean (baseline=0 new=0 undeclared=0) while that slice's pull request #88 was red on the `diagnose` GitHub Actions check. The forge is the authority; this task is how the workflow reads it.

SCOPE
  1. NEW SCRIPT, not a subcommand. Build scripts/slice-ci-tracker.sh as a repo-agnostic sibling of scripts/slice-series.sh and scripts/slice-greenness.sh. It must NOT become a subcommand of either: slice-series.sh's own header reserves exactly five subcommands and scripts/tests/test-slice-series.sh asserts its unknown-subcommand refusal.

  2. RECORD. When STEP 7's open action succeeds for a slice, record a tracker carrying that slice's id, its request_url, and the EXACT head sha that was opened. The head sha is load-bearing: a tracker whose recorded sha no longer matches the slice's current built commit is STALE, and must be reported as stale rather than as a verdict about the current commit.

  3. RECONCILE. STEP 6's continue step reads each tracker's current CI conclusion read-only via the forge CLI (`gh pr checks <n>`, and `gh run view <id> --log-failed` for the failing detail) and prints ONE line per tracked slice, in one of four dispositions: green, red (naming the failing check(s)), still running, or stale.

  4. PLATFORM DETECTION. Detect the platform exactly as STEP 2's candidate-set step already does: remote URL host, falling back to `gh auth status` / `glab auth status`. Do not invent a second detection path.

  5. NO WAITING. No blocking wait, no polling loop, no background process, no `gh event listen`. The operator's next /slice invocation is the ONLY reconciliation trigger.

  6. FAIL OPEN, ABSOLUTELY. A forge CLI that is absent, unauthenticated, rate-limited, or returns unparseable output degrades to ONE named line, never blocks the continue step, and never reports a conclusion it did not actually read. An unread conclusion is reported as unread, never as green.

  7. READ-ONLY AGAINST THE FORGE. No push, no pull-request write, no review submission, per rules/pr-prohibition.md. Only the operator's own user-typed /slice invocation reaches STEP 7's forge calls.

  8. SITING. Store the tracker under the existing gitignored specs/.orchestration/slices/<series_id>/ runtime tree, following the greenness cache's own siting precedent. Do not add a new runtime-file-pattern class.

  9. MANIFEST. Add the new script to manifest.json's provides.scripts (which today lists slice-series.sh, slice-greenness.sh, slice-gate-forecast.sh and four tests/ entries) and the new contract to provides.context (which today lists only contracts/slice-greenness-check.md). A file absent from these arrays is not deployed.

DONE WHEN
  - Opening a slice records a tracker carrying slice id, request_url and head sha.
  - A later /slice invocation reports that slice's real CI conclusion, read from the forge.
  - A tracker whose recorded sha no longer matches the current built commit is reported as stale, not as a verdict.
  - Every forge-unavailable path (absent CLI, unauthenticated, rate-limited, unparseable) degrades to one named line and does not block the continue step.
  - scripts/tests/test-slice-ci-tracker.sh asserts the no-blocking-wait and read-only properties STATICALLY, not only behaviourally.
  - verify-deploy.sh passes after the redeploy.

---

### 855. Demote /slice's local greenness check from default to opt-in
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 847, Task 852
- **Research**: [855_slice_local_greenness_opt_in/reports/01_slice-local-greenness-opt-in.md]
- **Plan**: [855_slice_local_greenness_opt_in/plans/01_slice-local-greenness-opt-in.md]
- **Summary**: [855_slice_local_greenness_opt_in/summaries/01_slice-local-greenness-opt-in-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve the directory via .claude-extensions.json's .extensions.git.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

WHY NOW
/slice currently pays for a local greenness verdict on every invocation, and that verdict is both slow and not authoritative for what the forge actually gates on.

  Slow: scripts/slice-greenness.sh materializes each distinct commit via `git worktree add --detach` and runs the repository-declared verification_scope.closing_gate command inside it, bounded by SLICE_GREENNESS_CAPTURE_TIMEOUT_SEC (default 900s). A multi-slice series pays that capture once per distinct commit.

  Not authoritative: in the consumer repository /home/benjamin/Projects/Sapience/sf1-engine, closing_gate is `bash integration/tools/close-battery.sh`, which does not run sf1-v2/diagnose.sh. slice-greenness.sh reported slice k4 clean (baseline=0 new=0 undeclared=0) while that slice's pull request #88 was red on the `diagnose` GitHub Actions check. A clean local verdict therefore does not mean the forge will accept the slice.

The resolution settled with the operator is DEMOTION, not removal: greenness should be discovered from CI rather than required locally, and the local facility stays available behind an explicit opt-in for anyone who wants it.

SCOPE
  1. Remove scripts/slice-greenness.sh from /slice's DEFAULT path at both call sites in commands/slice.md:
       - STEP 5 item 4, which runs `bash .claude/scripts/slice-greenness.sh check --only <id> ...` after each `build --only` and before the `/please push` line;
       - STEP 6's per-slice greenness bullet, which runs one `slice-greenness.sh check` over the whole series.
     Put both behind one explicit opt-in flag. A default invocation must never pay a worktree capture.
  2. The flag must compose with the existing --plan and --skip-review flags and follow the argument-parsing convention already stated in commands/slice.md's "Argument parsing (before STEP 1)" section. Do not introduce a second parsing shape.
  3. STEP 3's greenness-verifiability line must keep telling the truth under the new default. With the check not run, that line must state explicitly that NO local verdict was taken and that CI is the authority. Silence must never read as green. The existing exit-20 skipped-no-command reporting must stay equally honest: a repository that declares no closing_gate command still reports that fact rather than passing.
  4. STEP 4's predicted-gate forecast block (scripts/slice-gate-forecast.sh) stays EXACTLY as it is. It is cheap, it runs no worktree capture, and it is not part of this demotion.

ADJACENT RECORD TO READ FIRST
The completed record archived at specs/archive/756_slice_greenness_anticipated_at_proposal/ added STEP 3's greenness-verifiability line and STEP 4's per-slice predicted-gate forecast block. It did NOT demote the post-build check and did NOT touch CI. Read it before editing either STEP 3 or STEP 4, and do not break the forecast it added.

DONE WHEN
  - A default /slice run performs no `git worktree add` originating from the greenness facility, and prints an explicit not-measured statement rather than nothing.
  - The opt-in flag reproduces today's behaviour exactly, including exit-20 skipped-no-command reporting.
  - scripts/tests/test-slice-greenness.sh asserts both: the default path takes no capture, and the opt-in path behaves as before.
  - verify-deploy.sh passes after the redeploy.

---

### 854. Stop verify-touched.sh passing silently when it selects no suites
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [854_verify_touched_zero_suite_gate_map/reports/01_zero_suite_gate_map_research.md]
- **Plan**: [854_verify_touched_zero_suite_gate_map/plans/01_zero-suite-gate-map-wiring.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve it via .claude-extensions.json's .extensions.core.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MEASURED during one /orchestrate run (four cycles, ~12 h wall) in ~/Projects/Sapience/sapience-hackathon under session sess_1797268398_482e41. Recorded there as a channel (b) conclusion proposal in specs/events.jsonl, with citations into specs/028_row_settlement_verdict_charge_freshness_questions/issues.jsonl.

MEASURED: one dispatch had verify-touched.sh select 0 suites and record all 5 touched paths as OWED-NOT-PAID (no map row, no class row), because the covering checks were that project's own gate scripts, which no suite map references. A zero-suite selection therefore reads as a pass.

A separate entry records its OWED fallback set returning an unstable failing set across repeated runs over the same paths.

DELIVERABLE: either a declared per-project gate map, or make a zero-suite selection a loud refusal rather than a silent pass.

Evidence: iss_1797170088160_WEoMN3 (gate-coverage), iss_1797023351757_BDJ3eO (concurrency).

BATCH WITH THE NIX SUITE-MAPPING TASK, DO NOT RUN ALONE. That task and this one are the SAME defect in verify-touched.sh from opposite directions: there a .nix path matches no suite-map entry and falls through to the __FULL_SWEEP__ sentinel (90 suites to verify three files, so the signal is noise and operators hand-name a covering check instead); here a project's own gate scripts match no entry and the selection comes back EMPTY, which reads as a pass. One root cause -- the suite map does not cover these path classes -- and one shared edit target, scripts/verify-touched.sh, so the two contend if dispatched separately. Fixing either alone also risks a map change that masks the other's symptom rather than resolving it. Per context/patterns/batch-orchestration-guardrails.md's "Batching Is the Default", shared file territory is a reason to batch and never to separate.

---

### 853. State what durability the conclusion stage offers where specs is gitignored
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [853_conclusion_stage_durability_in_gitignored_specs/reports/01_conclusion-stage-gitignored-durability.md]
- **Plan**: [853_conclusion_stage_durability_in_gitignored_specs/plans/01_conclusion-stage-durability-honesty.md]
- **Summary**: [853_conclusion_stage_durability_in_gitignored_specs/summaries/01_conclusion-stage-durability-honesty-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve it via .claude-extensions.json's .extensions.core.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MEASURED during one /orchestrate run (four cycles, ~12 h wall) in ~/Projects/Sapience/sapience-hackathon under session sess_1797268398_482e41. Recorded there as a channel (b) conclusion proposal in specs/events.jsonl, with citations into specs/028_row_settlement_verdict_charge_freshness_questions/issues.jsonl.

Every git-commit-scoped.sh call in conclusion-stage Steps 4b and 4c is a reported no-op in a repository that gitignores its specs tree ("not committing -- every positive pathspec was gitignored", Verified Finding V13).

Nothing is broken and the scripts report the condition honestly, but the durable evidence trail the stage exists to produce -- events.jsonl, .decisions.json, state.json -- is never committed in such a repository, while the contract reads as though the commit steps persist something and names /telemetry --meta as the later consumer of exactly that trail.

DELIVERABLE: this is a contract-honesty change, NOT a behaviour change. State what the conclusion stage actually guarantees in a configuration where specs is gitignored.

---

### 852. Normalise issue-log class values so the conclusion stage's cross-task grouping is not split by spelling
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 846
- **Research**: [852_issue_class_normalisation_for_grouping/reports/01_issue-class-normalisation-grouping.md]
- **Plan**: [852_issue_class_normalisation_for_grouping/plans/01_record-normalisation-site-decision.md]
- **Summary**: [852_issue_class_normalisation_for_grouping/summaries/01_record-normalisation-site-decision-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve it via .claude-extensions.json's .extensions.core.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MEASURED during one /orchestrate run (four cycles, ~12 h wall) in ~/Projects/Sapience/sapience-hackathon under session sess_1797268398_482e41. Recorded there as a channel (b) conclusion proposal in specs/events.jsonl, with citations into specs/028_row_settlement_verdict_charge_freshness_questions/issues.jsonl.

orchestrate-conclusion-aggregate.sh groups by class, so separator and case variants of one concept split a recurring class into two proposals and silently defeat the Cross-Task Grouping Rule, which conclusion-stage.md names as the central reason the derivation step is worth doing.

MEASURED in ONE task's issue log: 34 classes outside the 18-class seed enum, including "plan deviation"/"plan-deviation" (12 occurrences) and "scope drift"/"scope-drift" (3).

DELIVERABLE: decide and record whether normalisation belongs at write time in issue-record.sh, at group time in the aggregator, or both.

CONSTRAINT: the class field is deliberately open per issue-log.md's Extensibility Rule, so normalisation must not become a closed enum by the back door.

---

### 851. Resolve the push-grant store from one root and let the wrapper target a nested package repo
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #754 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 754, Task 840

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/git/ and agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve each per-extension via .claude-extensions.json's .extensions.git.source_dir and .extensions.core.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MEASURED during one /orchestrate run (four cycles, ~12 h wall) in ~/Projects/Sapience/sapience-hackathon under session sess_1797268398_482e41. Recorded there as a channel (b) conclusion proposal in specs/events.jsonl, with citations into specs/028_row_settlement_verdict_charge_freshness_questions/issues.jsonl. That measurement found two mechanical defects in the sanctioned push path. The PUSH TARGETING half has since been resolved and is carried below as context only; the ROOT RESOLUTION half is still live, re-verified by reading the scripts, and is this task's whole deliverable.

THE DEFECT TO FIX: ROOT RESOLUTION. pg_grant_dir() in scripts/lib/push-grant-lib.sh returns the RELATIVE path specs/.push-grant, per that library's deliberate CWD-relative path contract (stated in its own header, so fixture-driven hook tests operate on a throwaway repository's specs/ tree). hooks/please-grant.sh never anchors its cwd to a repository root before calling pg_grant_mint, so the MINT path resolves the grant store from whatever cwd the user's prompt was submitted in. The CONSUME path, scripts/git-push-granted.sh, instead resolves PROJECT_ROOT from SCRIPT_DIR (common_repo_root "$SCRIPT_DIR" 2) and cds there unconditionally before any grant lookup. With cwd inside .lake/packages/veil, the grant was therefore minted into .lake/packages/veil/specs/.push-grant while the wrapper read the main repository's store, and the wrapper failed closed with "no matching, fresh, verifying grant". The mint/consume asymmetry is unchanged.

NET EFFECT: root resolution alone is still sufficient to make the sanctioned path unusable whenever the prompt is submitted from inside a nested checkout -- the failure that cost an operator intervention, with the owner running git push by hand.

RESOLUTION SHAPE: anchor the MINT side to the same root the consume side already uses, rather than relocating the store. hooks/please-grant.sh already resolves HOOK_DIR from BASH_SOURCE, so a root equivalent to the wrapper's PROJECT_ROOT is reachable there without new machinery. Two constraints the fix must respect: (1) push-grant-lib.sh's CWD-relative path contract and its PUSH_GRANT_DIR test-isolation override must both keep working, so the anchoring belongs at the call site and never as a hardcoded absolute path inside pg_grant_dir(); (2) whichever root the mint side adopts, the consume side must agree with it, and git-push-granted.sh's own store-siting comment block above its unconditional cd "$PROJECT_ROOT" must stay truthful about the resulting convention.

ALREADY-RESOLVED CONTEXT, NOT WORK: PUSH TARGETING. The measured run also found that the wrapper could only ever push main-repo refs, while the branch that needed pushing existed only in .lake/packages/veil. That is fixed. git-push-granted.sh now accepts --repo-dir <path>, resolves and containment-checks it (pg_target_repo_resolve, pg_repo_contained), and prefixes every repository-scoped git call -- the push, the show-ref probe, the upstream read, the branch --set-upstream-to -- with git -C "$target_repo" via its GIT_T array; grants carry a TARGET_REPO field that mint and consume must match exactly, with a (same-repo) sentinel for the default path. It retains cd "$PROJECT_ROOT" solely so the grant LOOKUP stays in the invocation repository's own store, and carries an explicit warning against "simplifying" that into a conditional cd "$target_repo". The GIT_T / git -C mechanism in git-push-granted.sh is the durable anchor for this; do not re-derive, re-litigate, or re-implement it.

SCOPE BOUNDARIES. This is NOT a duplicate of the open grant-scope task, which concerns how wide a privileged-operation grant class should reach; this one is about root resolution. It is related but distinct from the open worktree/batch-branch two-root task -- cross-reference that task, do not fold this into it.

ALSO RECORD, as a documentation line rather than as its own deliverable: Lake clones packages over HTTPS while an SSH-configured account pushes, so a package-repo push hits an askpass dialog. The remedy is a push-only SSH URL (`git remote set-url --push`), never a change to the lakefile's declared URL, which a rented build machine fetches anonymously.

Evidence: iss_1797007569283_iLgXGg (operator intervention, costly).

---

### 850. Give a human-discharged blocker a route back to dispatch that is not a forcing flag
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrate-triage
- **Dependencies**: None
- **Research**: [850_blocker_discharge_external_condition/reports/01_blocker_discharge_external_condition.md]
- **Plan**: [850_blocker_discharge_external_condition/plans/01_blocker-discharge-external-condition.md]
- **Summary**: [850_blocker_discharge_external_condition/summaries/01_blocker-discharge-external-condition-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/core/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. Resolve it via .claude-extensions.json's .extensions.core.source_dir, never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MEASURED during one /orchestrate run (four cycles, ~12 h wall) in ~/Projects/Sapience/sapience-hackathon under session sess_1797268398_482e41. Recorded there as a channel (b) conclusion proposal in specs/events.jsonl, with citations into specs/028_row_settlement_verdict_charge_freshness_questions/issues.jsonl.

scripts/lib/transient-blocker-lib.sh's clears_when vocabulary is exactly two predicate kinds (task_status_is, path_absent), neither of which can state an external-world condition such as "a remote ref now points at sha X".

MEASURED: after the owner pushed a dependency fix to a fork, orchestrate-triage-classify.sh still read the handoff's non-empty blockers[] as needs_human; one whole cycle produced only an aux blocker-research row for a blocker that was already discharged. The only route through was --force-phases implement, which carries a second, separable defect: it also terminates the task for the rest of the run ("forced round complete"), so the next phase could not follow in the same invocation.

TWO DELIVERABLES, to be treated as separable:
1. A third clears_when predicate kind capable of stating an external-world condition -- or, as an alternative to be weighed against it, a sanctioned blocker-discharge writer by which a human records a blocker as discharged.
2. Decoupling forced admission from run-termination, so that --force-phases admits a phase for dispatch without also ending that task's participation in the remainder of the run.

Evidence: iss_1797223906791_QXzeEu (dependency-defect, blocking).

---

### 849. Prune orphaned deployed commands
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Teach the deploy to prune orphaned command files that no extension owns, and decide whether implement.md, plan.md and research.md should still exist at all. In a consuming repository, .claude/commands/implement.md, plan.md and research.md are dated 2026-07-27 and appear in no extension commands/ directory in the source store; deploy-headless.sh adds and overwrites but never removes a deployed file that has stopped being owned, so they survive every redeploy. They are the sole cause of the standing test-common-lib.sh single-source failure (inline sess_$(date generation outside lib/common.sh), which reds every scoped verification sweep in that repository and is routinely dismissed as a known unrelated failure. A redeploy does not clear it, because the files have no source to redeploy from. Research first whether anything still invokes these three commands -- the documented lifecycle now runs through /orchestrate -- then propose retire-or-keep with evidence. Landing target: either their removal plus a prune step in deploy-headless.sh for unowned deployed files, or, if they are to be kept, their reinstatement in the core extension source store with session-id generation sourced from lib/common.sh.

---

### 848. Verify touched nix suite mapping
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 854
- **Research**: [848_verify_touched_nix_suite_mapping/reports/01_nix-project-gates-mapping.md]
- **Plan**: [848_verify_touched_nix_suite_mapping/plans/01_gate8-project-gate-alignment.md]
- **Summary**: [848_verify_touched_nix_suite_mapping/summaries/01_gate8-project-gate-alignment-summary.md]

**Description**: Add a verify-touched.sh suite mapping for .nix paths so a Nix edit resolves a scoped suite set instead of falling through to the __FULL_SWEEP__ sentinel. Measured on two separate consuming repositories: every Nix-only phase (three home-manager module files in one case, flake.nix plus three hosts/ files in another) returned __FULL_SWEEP__ because no entry in the suite map matches a .nix path, firing a 90-suite battery to verify three module files. Each sweep then surfaces the same pre-existing unrelated failure, so the signal is noise and phases fall back to a hand-named covering check (verify-deploy.sh --only-gate 4) instead. Landing target: suite-map entries covering .nix paths in the verify-touched.sh suite-selection source, plus a stated rule for what a Nix-only edit should actually verify.

---

### 847. Capture deletions and rename pairs when a milestone's member file_scope is derived and validated
- **Effort**: 3 hours
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None
- **Research**: [847_fix_file_scope_deletion_rename_derivation/reports/01_deletion-rename-derivation.md]
- **Plan**: [847_fix_file_scope_deletion_rename_derivation/plans/01_deletion-rename-derivation.md]
- **Summary**: [847_fix_file_scope_deletion_rename_derivation/summaries/01_deletion-rename-derivation-summary.md]

**Description**: Fix how a milestone's member file_scope is derived and validated so that deletions and rename
pairs are captured, instead of repairing the resulting stale declarations instance by instance.

WHERE THINGS ARE
The code is in this source store: agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh
and agent-system/extensions/git/scripts/slice-series.sh. Every sighting below was made in the consumer
repository /home/benjamin/Projects/Sapience/sf1-engine: its milestones K4, A1 and SS1, its task
records, and its paths under sf1-v2/ and vision/. Read it for evidence only; after the fix is
redeployed there, re-check the sightings with its deployed copy.

WHY NOW -- THREE SIGHTINGS OF ONE CAUSE
  1. The record `correct-k4-member-file-scope-staleness` corrected 19 stale file_scope entries
     across milestone K4's three member tasks, all of them paths matching zero difference paths.
     It closed on "check passes with no glob_empty refusal" and did not close the cause.
  2. Milestone K4's slice was then built from the repaired declarations and still shipped red:
     sf1-v2/kernel/test/kit/index.ts is DELETED between origin/main and the work ref but was
     absent from the slice's declared paths, so the deletion never landed, the file survived
     from origin/main on the slice ref, and the k2-testimports lint produced 36 findings against
     a baseline of 0. The deliberate design decision behind those direct imports is recorded in
     `kernel_test_kit_direct_imports_and_slice_by_layer` ("Tests import the kit file they use,
     not test/kit/index.ts"), so the deletion is intended -- only its DECLARATION is missing.
  3. Milestones A1 and SS1 declare vision/decisions/adaptive-tasks.md and
     vision/decisions/shared-sessions.md, both of which git reports as RENAMES to
     vision/design/... (R095 and R091). Only the new path appears in the difference, so the
     declared old path matches nothing and the new path is claimed by no milestone. A separate
     open task already declares the post-rename path, so two records disagree about one file.

THE DEFECT
`milestone_maturity_member_file_scope` returns the deduplicated union of member tasks' recorded
file_scope. That declaration is authored against a path's state at task-creation time and is
never reconciled against the difference it will later be cut over. Three consequences:
  - a path whose change is a pure DELETION is never declared, so the deletion does not land and
    the slice ships content inconsistent with the work ref;
  - a path that has since been RENAMED is declared at its old location, which matches nothing,
    while its new location goes unassigned;
  - a path already landed by an earlier merged series stays declared, which is spent.
`slice-series.sh check` catches only the second and third of these, and only as glob_empty --
it cannot see a deletion that nobody declared, which is why a red slice passed check cleanly.

SCOPE
Decide and implement where the correction belongs. Candidates, to be weighed rather than assumed:
  - derivation: have the member-file-scope union follow renames and include deletions found in
    `git diff --find-renames --name-status <target> <work_ref>` over the member's territory;
  - validation: add a check that refuses a candidate whose declared territory contains a
    deletion or rename pair that the slice does not declare, so the k4 failure becomes a refusal
    rather than a red pull request;
  - authoring: change what is recorded as file_scope at task creation.
A validation-side fix is the one that would have CAUGHT the k4 failure; a derivation-side fix is
the one that would have PREVENTED it. Both may be warranted; neither is presumed here.

OUT OF SCOPE
Repairing the nine ready milestones' existing declarations, and dispositioning the 962
unassigned difference paths, are each their own separate task in the consumer repository. This task
changes the mechanism.

DONE WHEN
  - Deletions and rename pairs within a slice's declared territory are either captured by the
    derivation or refused by validation, with the chosen seam stated and justified.
  - A regression test reproduces the k4 case: a territory containing a deletion that the
    candidate does not declare must not pass silently.
  - The three sightings above are re-checked against the fix, and the rename disagreement
    between milestone A1's declaration and the open task claiming the post-rename path is
    resolved by the mechanism rather than by hand.
  - `check`'s own exit-code contract is updated if a new refusal class is added, including its
    documented code and message.
  - verify-deploy.sh passes after the redeploy.

PRIOR RULING TO READ FIRST
The completed record `A goal-grain entry point for /slice, with the member file_scope union ruled on`
settled that a milestone's territory is the union of its members' declarations. Extend that ruling or
amend it explicitly; do not contradict it silently.

---

### 846. Create a /fix command and skill that fixes what a run left open and files a task for what needs research
- **Effort**: 3 hours
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [846_fix_command_and_skill/reports/01_fix_command_and_skill_research.md]
- **Plan**: [846_fix_command_and_skill/plans/01_fix-command-and-skill.md]
- **Summary**: [846_fix_command_and_skill/summaries/01_fix-command-and-skill-summary.md]

**Description**: Create a `/fix` command and the `skill-fix` skill it runs, for use at the end of a run: fix directly everything the run left open that can be fixed directly, and create a task for anything that needs research first. The user's own words for it: "fix anything you can directly creating a task if further research is needed". GROUND: the `/orchestrate` conclusion stage already classifies a run's issue-log entries into direct fixes (a), agent-system changes (b) and follow-up tasks (c), but by contract (agent-system/extensions/core/context/contracts/conclusion-stage.md, Overview) only (a) executes, and (b) and (c) are appended to specs/events.jsonl for a later /telemetry --meta. So the operator reads a `### Needs Attention` list and then types the same instruction by hand each time. This command is that instruction. WORKED EXAMPLE (2026-12-14, after a two-task batch in a consumer repository), which the skill should be able to reproduce: it re-ran a skipped knowledge-note write; fixed a status-script bug in this source store with a regression case shown failing first; redeployed; found that the redeploy's one red gate was a false positive from a check scanning test fixtures, and fixed the check rather than applying its suggested `git rm --cached`, which would have broken the fixtures; caught and repaired a lint failure its own edit had introduced; found that one gap was already covered by an open task and filed nothing for it; left another live session's uncommitted files alone; and created a task only for measurements that had not been made. WORK: (1) agent-system/extensions/core/commands/fix.md, a thin command that delegates to the skill, taking an optional free-text argument that narrows what to fix. (2) agent-system/extensions/core/skills/skill-fix/SKILL.md, whose procedure is: GATHER the open items from what the current conversation reported and from durable state (the run's per-task issues.jsonl through scripts/orchestrate-conclusion-aggregate.sh --aggregate, its .return-meta-multi file, its conclusion_proposal_recorded events), so that it also works from a fresh session; SORT each item into fix now, task, already covered by an open task, or needs no action, with one stated reason; FIX, VERIFY and COMMIT each direct fix by explicit path; CREATE tasks for the rest through the `/task` creation path, with its backlog audit and landing-target gate; REPORT what was fixed with its evidence, what was filed, and what was left and why. (3) Registration in agent-system/extensions/core/manifest.json, the command and skill tables of agent-system/extensions/core/merge-sources/claudemd.md, and whichever index and README rows the command conventions require. RULES THE SKILL MUST CARRY: an item is fixed now only when its cause is established and the remedy is local and verifiable, and otherwise it becomes a task; a check is never weakened merely to make it pass, so a change to a gate needs a case showing that it still catches the real defect; an edit to the agent system lands in the source store and is then redeployed, never hand-written under .claude/; a task is created in the repository that holds its edit target; files another session has modified are neither edited nor committed; nothing is pushed and no pull request is opened; anything destructive or outward-facing is still confirmed first. RESEARCH MUST SETTLE: (i) how the name coexists with the existing `/fix-it`, which scans source comments for FIX:/NOTE:/TODO:/QUESTION: tags and is one token away (keep both with each naming the other, or rename one, and whether prefix completion makes the pair error-prone); (ii) whether `### Needs Attention` needs a durable carrier, since it is rendered on screen only and a fresh session cannot read it; (iii) how `/fix` relates to the conclusion stage's channel (a), which asks for approval before it executes: typing `/fix` is itself the approval for direct fixes, so state whether channel (a) should defer to it, and keep /telemetry --meta from re-proposing items `/fix` has already disposed of; (iv) whether the skill executes directly or dispatches general-implementation-agent for larger fixes, and the size at which a direct fix becomes a task. LEFT OUT: running `/fix` automatically at the end of `/orchestrate`, and any change to what the conclusion stage records. DONE WHEN: `/fix` run after a batch that left at least one directly fixable item and one needing research fixes and commits the first with its verification shown and creates the second as a task; an item an open task already covers produces no duplicate; a run with nothing open says so and changes nothing; and verify-deploy.sh passes after the redeploy

---

### 845. Give /please a privileged-operation grant class so any agent-system operation behind an agent-prohibited hatch or a doorless gate -- task-status writes first -- is reachable after one approval
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #754 (not_started)
- **Task Type**: meta
- **Topic**: git
- **Dependencies**: Task 754, Task 840

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. The targets span TWO extensions -- git and core -- so resolve each via .claude-extensions.json's source_dir, per-extension at .extensions.<name>.source_dir and never as a top-level key. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

THE OWNER'S RULING, recorded as a decision rather than a premise to re-derive. Asked how wide a privileged-operation grant class should reach -- any privileged agent-system operation, task-status writes alone, or status writes plus the gates that block them -- the owner chose ANY PRIVILEGED AGENT-SYSTEM OPERATION. The owner's words: "I want, in general, you to be able to change the status of any task when I give official override. That is, you should just have to ask me to approve before continuing. I do not want any in-principle blocks that constrains the abilities of the agent system in this way. Though it is important to require approval for a great many number of actions. Git operations are another example which I want to use a consistent approval method." Read that as two obligations, not one: no capability is withheld from an agent IN PRINCIPLE, and approval is required for a great many actions. The second is not a concession to the first -- it is the mechanism by which the first is safe.

THE MEASURED CASE, not hypothetical. In the consumer repository holding this machine's NixOS and Home Manager configuration, a task whose work landed in July and has run in production for four and a half months could not be recorded as completed. Its state: all 8 plan phases closed (the phase-check itself reports 8/8), its summary validating clean, its handoff carrying status=implemented, its deliverables measured live and working. update-task-status.sh refused the finalizing write at PHASE 0.6 -- task-landing-verify.sh exit 12, V4 blob equality -- because 16 unrelated later commits had legitimately edited all three of the task's paths. The gate's own named remedy ("reconcile the named commit(s) with the task's work in a new commit under the task's subject convention") is unexecutable: the files are already clean, nothing conflicts, and a commit under the task's subject touching only specs/ never becomes the end commit by that script's own design. No sanctioned route existed, the operator hatch does not reach PHASE 0.6, and the agent correctly stopped rather than forcing it. RE-DERIVE this from the scripts and the history rather than trusting this note.

THE INVENTORY TO TAKE FIRST, grounded in what was measured while this record was created. update-task-status.sh carries three unconditional gates and they are NOT uniform in what they leave open:
- PHASE 0.4, the lead-call gate on the finalizing postflight:implement write, exit 8. Has an operator escape hatch, UPDATE_TASK_STATUS_ALLOW_DIRECT=1, documented OPERATOR-ONLY with "an agent MUST NOT set it".
- PHASE 0.5, the completion-deploy gate, exit 6. NO override of any kind.
- PHASE 0.6, the landing gate, exit 7. NO override of any kind.
A refusal with no door is a stronger block than an operator-only door, and the owner's ruling bears on both. Beyond this script, GUARD_ALLOW_HISTORY_REWRITE=1 in hooks/guard-destructive-git.sh is the same shape and is explicitly cited by update-task-status.sh as the precedent its own hatch follows. ENUMERATE every such point across the source store before designing: each gate or guard an agent cannot pass, whether it has a door, who that door is restricted to, and what the refusal costs when the work behind it is correct. Report per point what the gate protects, so the design can grant the capability without discarding the protection -- a finding that a particular gate should NOT become grantable is an acceptable and useful outcome and must be reported with its reason rather than worked around.

WHAT THE TWO CLOSED SIBLING RECORDS ALREADY SETTLED, so this task builds on them instead of reopening them. The record named task_status_model_redesign_and_derived_blocked asked this exact question for one slice and closed it: a planless, never-dispatched task reaching completed is served by --allow-planless-direct, a narrowly-scoped self-checking flag, chosen deliberately over weakening the cooperative lead-call gate. That flag is valid only with operation=postflight and target_status=implement and verifies its own preconditions; it does NOT reach a task that has a plan and was dispatched, which is the measured case above. The record named landing_verify_gitignored_specs_exemption rebuilt V4 to report satisfied-by-exemption when the task's own added content is verified intact at the tip -- precisely the measured case's shape. Read both records' artifacts and build on their rulings. In particular, establish whether the measured case is already answered by the V4 exemption once deployed, because if it is, the scope here narrows to the gates that exemption does not cover; say so if that is what the evidence shows.

A SEPARATE FINDING, recorded here because it was measured while this record was created and belongs to no open record: the consumer repository's deployed .claude/ tree is STALE against the source store. Its task-landing-verify.sh contains zero occurrences of the exemption the closed record above added (the source store's copy has three), and its update-task-status.sh has no --allow-planless-direct at all. The deployed tree is a disposable artifact regenerated from source, so this is a redeploy, not a defect in either script -- but it means the measured case above may be a stale-deploy symptom layered on top of a real design gap, and the two must be separated before either is treated as evidence. Establish which of the measured refusal's causes survive a redeploy BEFORE designing against them.

SCOPE.

1. A privileged-operation grant class in hooks/please-grant.sh, minted single-use and HMAC-signed exactly as the existing grants are, bound to the specific operation it authorizes. For a status write the binding is at least (task number, target status, and the gate or gates the grant answers); for any other operation it is whatever identifies that operation uniquely. Binding is what keeps "any privileged operation" from meaning "unbounded": a grant minted for one operation must not be consumable by another, including a near neighbour differing in one field. State the binding per operation class rather than assuming one shape fits all.

2. A sanctioned consume path that the gates themselves consult. DECIDE AND RECORD, with the reasoning, whether each gate learns of a grant by (a) a prefix assignment the gate reads, (b) an argument threaded through update-task-status.sh, or (c) a library call the gate makes into the grant store. Option (a) is how the existing cooperative signal works and is the cheapest; it is also the one an agent can forge by assignment, which is the defect the lead-call gate exists to prevent -- so if (a) is chosen, say what makes the grant unforgeable where the bare cooperative signal is not. This is the central mechanical question of the task and must be answered before anything is coded.

3. The mandatory verbatim echo plus confirmation, in the shape the owner already ruled for the open git grammar: the user sees the exact operation that will execute -- task number, current status, target status, which gate is being answered and why it refused -- not a paraphrase or a reconstruction. Where the echoed text comes from must be proven to be the same value the execution path acts on.

4. The never-list enforced BEFORE mint, as it is for the git grants: credential or secret access, deletion outside the repository, .git internals, and any write to hooks, hook settings, or the grant store or key path. Settle explicitly whether a status write of a task in ANOTHER repository is inside or outside this list, since the measured case crossed exactly that boundary -- an agent working in one repository recording a status in the repository it was invoked from.

5. WRITE DOWN the resulting authorizable-operation list as a list a reader can check against: which privileged operations the owner can authorize after this change and which remain refused, with the refusal reason for each in the second group. A design whose reach cannot be stated is a design whose reach cannot be reviewed.

6. SETTLE, rather than inherit, what happens to the two existing operator-only hatches once a grant class exists. Candidates, none of them presupposed: both stay as a non-agent operator convenience; both are retired in favour of the grant; or UPDATE_TASK_STATUS_ALLOW_DIRECT stays and GUARD_ALLOW_HISTORY_REWRITE does not, on the ground that the latter protects ANOTHER live writer's work rather than the user's own and a user grant does not obviously speak for it. Decide per hatch with the reason recorded.

CONSTRAINTS, all hard.

- The protection each gate provides survives. PHASE 0.4's cooperative gate exists against a measured failure -- an implementer widening file_scope mid-dispatch flipped its own task to completed with 4 of 20 phases still open, and a later implementer of the same task repeated the call, leaving the lead's postflight to find the task already complete and its landing verification a silent no-op. A grant class that readmits that failure is worse than the friction it removes. Show the mid-dispatch protection still in force afterward against its own measured case, never by assertion.
- A grant authorizes ONE operation ONCE. Nothing here creates a mode, a session-wide permission, or a standing capability.
- Both tamper guards stay in force, unweakened and without exception: guard-git-push.sh's tamper guard, and the PreToolUse hook blocking any Bash command referencing the grant store directory or the key path. Testable without an agent ever reading the store, via the PUSH_GRANT_DIR and PUSH_GRANT_KEY_PATH overrides.
- rules/pr-prohibition.md is untouched. Widening what a USER may authorize must not widen what an agent may do unasked. The mint path stays reachable only from a literal, human-typed prompt submission -- never an expanded command body, never an inter-agent message.
- No new prompt prefix. The capability is a grant form INSIDE /please. please-grant.sh's header states it recognises exactly three literal prompt prefixes; if that count changes, change it honestly, but do not add a fourth prefix.
- The raw-text evasion surface is known and verified: the PreToolUse guard for pushes matches on the RAW TEXT of the Bash tool's command string, not on resolved state, which produces false negatives on aliases and variable indirection AND false positives on prose describing a command. Anything built here the same way inherits both directions. Design against it rather than around it.

SCOPE BOUNDARY against an open sibling, decided at creation time: the record named please_open_git_command_grammar owns the GIT half -- an open any-git-command class under the same owner ruling. This task does not absorb, rename or re-decide it; it owns the NON-GIT half and the shared mint, echo, confirm and never-list machinery both rest on. The two overlap on four files (the mint path, the command document, push-grant-lib.sh and guard-destructive-git.sh), which is why this task is sequenced after it by a dependencies[] edge rather than run beside it.

DONE WHEN the hatch inventory is recorded with each gate's protection named; the stale-deploy and design-gap causes of the measured refusal are separated with evidence; a grant mints and is consumed for a task-status write that no previous route could reach, including a planned, dispatched task refused by the landing gate; the verbatim echo is shown to be the same value the execution path acts on; the authorizable-operation list is written down with refusal reasons; the disposition of both existing operator-only hatches is recorded with reasons; the PHASE 0.4 mid-dispatch protection is demonstrated still in force against its own measured case; and the never-list plus both tamper guards are shown unweakened.

---

### 844. Non lake offload target and solver cloud gate
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: None

**Description**: Add a non-Lake offload target shape to the solver transport and widen the solver_cloud delivery gate, so computationally heavy work that is not a Lean build can run on the rented machine instead of the laptop. GROUND (measured 2026-12-14): offload-policy.json carries default_solve_site "cloud", ceiling_usd 5.00, campaign_ceiling_usd 10.00 and shape hetzner/ccx43/hel1, and the 2026-12-10 ruling names cloud the default solving site. Neither reaches a general-typed dispatch. Two independent gaps. DELIVERY: agent-system/extensions/solver/manifest.json declares solver_cloud as exactly {"solver": ["enabled"]}, so orchestrate-build-dispatch.sh Stage 3.5 resolves routing_lookup_flat "solver_cloud" for any other task_type to a miss and renders solver_cloud_context as the empty string; a task_type general implement dispatch is therefore byte-identical, in the text the agent receives, to one in a repository with no policy file at all, and the agent sites its work locally because nothing told it a choice existed. Observed live: a general-typed diagnostics battery ran a node and bash suite plus its negative control on this laptop at load average 14.3 for over an hour. CAPABILITY: agent-system/extensions/solver/scripts/solver-offload-run.sh requires --repo DIR --package ROOTPKG --target TARGET, assembles elan run $(cat lean-toolchain) lake build --package P on the remote, and gates replay on lake build --no-build inside the unstage lock, so every joint of the transport is Lake-shaped and a node, bash, pytest or tsc workload has no target to pass it. ORDERING IS LOAD-BEARING: widening delivery before capability exists is worse than silence, because it would tell a general-typed agent that solving belongs on a rented machine the transport cannot carry its work to; capability lands first and the manifest widening is the final step. LANDING TARGETS: a non-Lake target shape or sibling adapter at agent-system/extensions/solver/scripts/solver-offload-run.sh behind the adapter seam its own header documents, including a replay or result-return gate that plays the role lake build --no-build plays today and fails a run whose outputs did not come home; the solver_cloud block in agent-system/extensions/solver/manifest.json widened to the task types that carry heavy work; the adapter seam and the covered task types documented in agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md and agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md; and tests under agent-system/extensions/solver/scripts/tests/ covering both the new target shape and the widened gate. OUT OF SCOPE: raising either ceiling, changing default_shape, and any host-side nix work, which the dotfiles repository own records already carry.

ADDED 2026-12-16. `hooks/guard-local-solve.sh` now refuses a local Lean solve under a cloud policy, and lets a direct `z3` or `cvc5` call through, because this transport has nowhere to send one. When this task gives such a call a route, add it to `scripts/lib/local-solve-detect.py` with its refusing and passing cases in `scripts/tests/test-guard-local-solve.sh`, and update "The Guard" in `offload-authorization.md`. The order stands: the route first and the refusal after it.

---

### 843. Nvim keymap plays recap without claude code
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None
- **Research**: [843_nvim_keymap_plays_recap_without_claude_code/reports/01_recap-keymap-research.md]
- **Plan**: [843_nvim_keymap_plays_recap_without_claude_code/plans/01_recap-keymap-plan.md]
- **Summary**: [lua/neotex/util/tts.lua]

**Description**: Add a Neovim terminal-mode keymap that plays the latest orchestration recap on demand, with no involvement from the Claude Code session it is pressed inside.

GROUND (measured 2026-12-14 in this repository): the spoken recap already exists and works -- `agent-system/extensions/core/commands/recap.md`, `skills/skill-recap/SKILL.md` and `scripts/orchestrate-recap.sh` (11,065 B) -- but it is user-only and reachable ONLY by typing `/recap` at a Claude Code prompt, so the recap is playable only through the session itself, and never while that session is mid-dispatch. The script's default speak mode already resolves the newest recap through a three-branch ladder (newest `specs/.orchestration/.recap-*.json` by mtime, else newest `.return-meta-multi-*.json`, else one fixed generic sentence), always prints the resolved text to stdout FIRST, and exits 0 on every branch including every fallback. Verified live: `TTS_ENABLED=0 bash .claude/scripts/orchestrate-recap.sh` printed the current recap text and exited 0 with no audio, so the script is already usable as a pure text source with playback suppressed. The precedent the operator names is real and is the model to follow: `lua/neotex/config/keymaps.lua:352-353` maps `<C-t>` in BOTH `n` and `t` modes to `<cmd>ToggleTerm<CR>`, and the `t`-mode half is exactly what makes it fire inside a Claude Code terminal buffer -- nvim consumes the key and Claude Code never sees it. The config already carries the hook point for a Claude-scoped variant: `keymaps.lua:114-143`'s `M.classify_terminal()` returns `"claude"` for a buffer whose name matches `claude`/`ClaudeCode`, and `set_terminal_keymaps` (keymaps.lua:~180-258) already branches per label issuing `buf_map(0, "t", ...)` calls. The playback stack also already exists nvim-side: `lua/neotex/util/tts.lua` (252 lines) runs a `piper | play`/`pw-play` pipeline as ONE shell job, feeds text via `chansend` then `chanclose`, and carries `is_playing()`/`stop()`/`toggle()`/`health()` plus idempotent `VimLeavePre` cleanup -- but it derives its text from the CURRENT BUFFER at the cursor and has exactly one caller, `<leader>vl` at `lua/neotex/plugins/editor/which-key.lua:909`. Note one divergence research must not leave unremarked: `tts.lua` resolves `play` (sox) then `pw-play`, while `orchestrate-recap.sh` uses `paplay`.

WORK. (1) A Neovim keymap, in terminal mode (`t`) at minimum, that plays the latest recap. Research must CHOOSE the key from the config's own live terminal-mode mapping population rather than accept one asserted here, and must state which keys Claude Code itself binds that the choice would shadow; `<C-t>` is taken by ToggleTerm, and `<C-h>`/`<C-j>`/`<C-k>`/`<C-l>`, `<C-u>`/`<C-d>`, `<C-g>`, `<C-CR>` and the `<M-Left>`/`<M-Right>`/`<M-h>`/`<M-l>` resize pairs are already bound per label. Research must also settle whether the mapping is global across every terminal (as `<C-t>` is) or scoped to the `claude` label inside `set_terminal_keymaps` -- the stated need is "inside Claude Code", which the existing label branch already expresses -- and whether a matching `n`-mode and/or `<leader>` form is added alongside it. (2) TEXT SOURCE: shell out once to the resolved repository's deployed `.claude/scripts/orchestrate-recap.sh` with `TTS_ENABLED=0` and read its stdout, then speak that text through `tts.lua`. This keeps the three-branch resolution ladder single-sourced in the script, where it already lives, while keeping playback under nvim's own job control so `stop()`, the toggle and the `VimLeavePre` cleanup all apply. Research must cost the two alternatives this displaces and state why each loses: invoking the script in its ordinary speaking form (no nvim-side stop, no cleanup, a second player stack), and resolving the recap JSON in Lua (a duplicate ladder that will drift from the script's). (3) `tts.lua` needs an arbitrary-text entry point: it derives its text internally today, so expose a text seam that the existing buffer path also routes through, leaving one pipeline rather than two. (4) REPOSITORY RESOLUTION: the recap lives under the Claude Code session's own repository (`specs/.orchestration/`), which is not necessarily nvim's cwd. Research must settle how the keymap picks that repository -- the terminal buffer's own cwd, nvim's cwd, or the git root -- and what happens when the resolved directory holds no `.claude/scripts/orchestrate-recap.sh`: a named `vim.notify`, never silence. (5) `orchestrate-recap.sh`'s header carries a BINDING CONSTRAINT naming exactly two callers (the conclusion stage's `--write` call and the user-only `/recap` command's speak-mode call) and asserting that nothing on the orchestration path reaches the speak branch. A third, non-Claude-Code caller makes the first half of that header false while the orchestration-path clause stays true; amend it accordingly in the source store.

CONSTRAINTS. Strictly additive: no change to the script's resolution ladder, its exit codes or its `--write` mode; no change to `/recap`'s behaviour; `<leader>vl` keeps reading the buffer aloud unchanged. Nothing may require the Claude Code session to be running, idle or cooperative -- the whole point is that the key works while an orchestration is mid-flight, or with no session attached at all. No new TTS engine and no second player-resolution ladder. Register any leader form in `lua/neotex/plugins/editor/which-key.lua` and extend `lua/neotex/config/keymaps_spec.lua` rather than adding a new harness. Source-store boundary: the script header edit lands in `agent-system/extensions/core/scripts/orchestrate-recap.sh`, never the `.claude/scripts/` deploy mirror; the `lua/` edits are ordinary repository deliverables.

DONE WHEN: pressing the chosen key inside a Claude Code terminal buffer in nvim speaks the current recap with no Claude Code involvement, demonstrated while a Claude Code session is busy; pressing it again stops playback; a repository holding no recap file speaks the script's own generic fallback rather than failing; a directory holding no deployed script produces a named notify; `<leader>vl` still reads the buffer aloud; and the script header no longer names its callers exhaustively in a way the new caller falsifies.

---

### 842. Remeasure cost artifacts confirmed idle host
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Re-measure the two suite/gate cost artifacts under a confirmed-idle host. SINGLE PRECONDITION, and the reason this is its own record: all three /proc/loadavg windows at or below the 2.0 threshold, confirmed sustained by re-reading after a settle, with load sampled DURING the run and not only before it. The predecessor work closed its own re-measurement phase [COMPLETED WITH EXCLUSIONS] because this host carries persistent, un-quiesceable third-party load that no change inside this repository can clear; its one attempt read 1.49-1.77 beforehand and found 3.26-3.86 immediately after. WORK. (1) Regenerate the suite-level hints: `bash agent-system/extensions/core/scripts/measure-gate-costs.sh --regen-hints --skip-gate-measure`. (2) Regenerate the gate cost model: `bash agent-system/extensions/core/scripts/measure-gate-costs.sh`. For each, read the written file own `# ALL_VALID=` header to decide whether the sample is trustworthy, never stderr alone, per that script own header. (3) Re-time `test-gate-cache-equivalence.sh` cleanly, treating the earlier 576.6s reading as VOID rather than as a baseline: a delta computed against it is not a result. Its only trustworthy figure is the stale 543.0s hint row dated 2026-10-16. (4) Record the realized total saving: the regenerated hints file new sum against the 1,406,493 ms baseline, plus the per-suite delta against `test-verify-deploy-gate-selection-crash-net.sh` at 78.68s, which was measured clean and is citable as-is. (5) State in the commit message whether `gate-cost-model.csv` still covers only gate8 or now carries rows for the other registered gates; the current file is a 1-of-~26 model dated 2026-10-19. If the regeneration still produces one row, say so explicitly rather than leaving the reader to infer the model real coverage. NON-REMEDIES, none of which may be used to get past the gate: raising `--load-threshold` or setting `MEASURE_GATE_COSTS_LOAD_THRESHOLD` above 2.0; passing `--skip-gate-measure` to avoid the guard while still writing a cost artifact; hand-editing either artifact or hand-patching a single row in place of a measured run; killing, renicing or otherwise interfering with another session processes to lower the load. If the idleness gate fails, record the three observed figures and STOP for that dispatch -- do not block, poll, or sleep-wait, which burns budget without making the host quieter. A contaminated artifact is worse than a stale one, because `--max-cost` and `run-all.sh` own scheduler both act on these files; staying stale and openly recorded as stale costs nothing new. LANDING TARGET: both regenerated artifacts under `agent-system/extensions/core/scripts/` (the source store, never a deployed `.claude/**` copy), plus an appended realized-state paragraph in `specs/decisions/suite-cost-delete-keep-verdict.md`. DONE WHEN both artifacts carry `ALL_VALID=true` figures taken under confirmed-sustained idleness, the cache-equivalence suite has one clean timing, and the realized saving is stated against the 1,406,493 ms baseline.

---

### 841. Update task status no op branch silent write failure
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [841_update_task_status_no_op_branch_silent_write_failure/reports/01_no-op-branch-silent-write-failure.md]
- **Plan**: [841_update_task_status_no_op_branch_silent_write_failure/plans/01_no-op-branch-failure-propagation.md]
- **Summary**: [841_update_task_status_no_op_branch_silent_write_failure/summaries/01_no-op-branch-failure-propagation-summary.md]

**Description**: Make `update-task-status.sh`'s no-op branch report a failed state write as a failure instead of printing OK and exiting 0, and close the validator gap that let the malformed input through unreported.

OBSERVED, 2026-12-14, in a consuming repository: `update-task-status.sh preflight <N> edge_only <sid> --depends-on-add=[<M>]` printed

    Error: jq transform failed; .../specs/state.json left untouched.
    jq: error (at .../specs/state.json:8196): Cannot check whether string has a string key
    Warning: state-write.sh failed during no-op dependencies merge (non-fatal)
    OK: task <N> state.json already at 'not_started' (no-op); plan/phase updates re-applied

and exited 0. The requested edge was NOT added -- verified by reading `dependencies[]` afterwards. A caller that checks the exit status, or reads the last line, concludes the edge landed. The edge had to be applied through `state-write.sh` directly instead.

DEFECT 1, the subject of this task: in the no-op branch, each conditional write is invoked as `"$SCRIPT_DIR/state-write.sh" ... || { echo "Warning: ... (non-fatal)" >&2 }` and the branch then falls through to an unconditional `return 0`. The write failing is therefore indistinguishable from the write succeeding, in both the exit status and the final stdout line. There are SIX such sites in the no-op branch alone -- file_scope merge, research_questions/route_verdict write, hold-reason update, blocked_cause update, the dependencies merge, and the bare TODO.md regen -- and they share one shape, so a fix at one site that is not applied to all six leaves the same hazard at the other five. Two further `non-fatal` sites outside this branch (the plan-file update and the deploy_pending marker clear) are a DIFFERENT class and are explicitly out of scope: those are genuinely advisory side effects, not the caller's requested mutation. The discriminator to implement is exactly that -- a swallowed failure is acceptable only where the failed thing is not what the caller asked for.

Required behaviour: when a no-op-branch write that carries a caller-requested mutation fails, the script exits nonzero and its final line names the mutation that did not land. The existing `Warning:` line is kept or reworded, but it must not be followed by an `OK:` line or a zero exit. Preserve idempotence: a repeated call with an already-present value must stay a byte-for-byte no-op and keep exiting 0, which is what makes this primitive safe to replay.

DEFECT 2, in scope because it is why the bad input was invisible: the jq error was provoked by an `active_projects[]` entry whose `dependency_rationale` was a STRING, where the schema is an object keyed by predecessor task number (`{"<pred>": {"kind": "semantic"|"serialization", ...}}`). The no-op merge filter does `($base | has($k))` against that value, and `has` on a string is the reported error. Three such string-valued entries were present, and `validate-state.sh`'s Check 14 ("dependency_rationale key consistency") nevertheless reported PASS on that same file -- its filter binds `($entry.dependency_rationale // {}) as $dr`, which admits a string unchanged because a string is not null. Check 14 must additionally report a `dependency_rationale` whose type is not object (and must keep passing on an absent or null one, which remains legitimate). Determine the actual mechanism by which the string survived the existing filter before changing it; do not assume the `// {}` binding is the whole story.

ALSO REQUIRED: whatever writes `dependency_rationale` through this script should refuse a non-object value at argument-validation time, in the same malformed-value-is-a-hard-error shape the file already uses for `--depends-on-add`, `--file-scope-add`, `--research-questions` and `--route-verdict`. A hard error at the boundary is cheaper than a jq error from inside a transform, and it is the shape the surrounding code already establishes.

VERIFICATION: a test that drives the no-op branch with a deliberately failing state write and asserts a nonzero exit plus no `OK:` line, for each of the six in-scope sites; a test that Check 14 reports a string-valued `dependency_rationale` and still passes on absent/null; and a replay test proving idempotence is unbroken. `scripts/test-state-write-concurrency.sh` is the established neighbour for suites of this kind.

OUT OF SCOPE: `state-write.sh`'s own behaviour, which worked correctly throughout -- it refused the transform, said so, and left the file untouched. The fault is entirely in how the caller treats that refusal.

WHY THIS TASK EXISTS: the operator's direction, 2026-12-14, after the bug cost a real edge write that silently did not happen. A lifecycle helper that prints OK after skipping the mutation it was asked to perform will be trusted by every future caller, including an orchestrator that has no way to notice.

---

### 840. Replace /please's closed grant grammar with an open any-git-command class, gated by a verbatim-command echo and confirmation with the never-list enforced before mint
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: git
- **Dependencies**: Task 839

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. The targets span TWO extensions -- git and core -- so resolve each via .claude-extensions.json's source_dir. No task-number references and no record-versioning language in any file landing under agent-system/**.

THE OWNER'S RULING, recorded as a decision rather than a premise to re-derive. Asked to choose among a closed-but-wider grammar, a hybrid (open for local and read-shaped git commands, closed for anything writing to a remote or discarding work), and a fully open class, the owner chose FULLY OPEN: one grant class covering any git subcommand, gated by a mandatory verbatim-command echo plus confirmation, with the never-list enforced before mint. The owner's words were "fix /please so I can run any git command needed". The recommendation presented alongside was the hybrid; the owner overrode it. Build what was chosen.

WHAT THAT RULING COSTS, stated plainly so the implementation answers it rather than discovers it. commands/please.md's own Warning carries the load-bearing reason the grammar was closed: "Typing /please ... proves to the system that a human submitted THIS prompt -- it does not prove that the command this command then runs is the one the human meant. The grant is provenance, not intent-verification." A closed grammar makes a mistyped or misread command unauthorizable BY CONSTRUCTION -- no grant form matches it, so nothing mints. An open class removes that structural check and moves the entire burden onto two things: the confirmation step, and the fidelity of the rendering the user confirms against. The verbatim-command echo is therefore not a nicety in this design; it is the only remaining check, and it must show the exact argv that will execute, not a paraphrase, a reconstruction, or a summary.

SCOPE.

1. An open grant class in hooks/please-grant.sh covering any git subcommand, minted single-use and HMAC-signed exactly as the existing grants are, bound to the exact argv it authorizes. Argv binding is what keeps "open" from meaning "unbounded": a grant minted for one command must not be consumable by a different one, including a near neighbour differing only in a flag.

2. A sanctioned execution path in the shape of scripts/git-push-granted.sh, consuming that grant. Decide whether this is a new wrapper or a generalization of the existing one, and say which and why; the existing wrapper's push-specific argument surface (--remote, --ref, --force-with-lease, --tag) does not generalize to an arbitrary subcommand without a decision about how argv reaches it.

3. The mandatory verbatim-command echo plus confirmation, per the cost analysis above. Specify where the echoed text comes from and prove it is the same argv the execution path runs -- a rendering derived separately from what executes is the exact failure the echo exists to prevent.

4. The never-list enforced BEFORE mint, not merely before execution: credential or secret access, deletion outside the repository, .git internals, and any write to hooks, hook settings, or the grant store or key path. An open class makes this enforcement point materially more load-bearing than it was under a closed grammar, because the grammar is no longer doing any filtering of its own.

5. WRITE DOWN the resulting authorizable-command list as a list a reader can check against: which git commands the owner can authorize after this change and which remain refused, with the refusal reason for each in the second group. A design whose reach cannot be stated is a design whose reach cannot be reviewed.

6. SETTLE EXPLICITLY, rather than inheriting, how the open class interacts with guard-destructive-git.sh. That guard refuses a set of destructive forms on a dirty tree with a snapshot exemption, and refuses history rewrites while another writer is live with no exemption at all. State for each guarded form whether an open-class grant satisfies it, and whether the concurrency-gated history-rewrite predicate in particular is grantable at all -- that predicate protects another live writer's work, not the user's own, so a user grant does not obviously speak for it.

CONSTRAINTS, all hard.

- Both tamper guards stay in force, unweakened and without exception: guard-git-push.sh's tamper guard, and the PreToolUse hook blocking any Bash command that references the grant store directory or the key path. Testable without an agent ever reading the store, via the PUSH_GRANT_DIR and PUSH_GRANT_KEY_PATH overrides.
- rules/pr-prohibition.md is untouched. Widening what a USER may authorize must not widen what an agent may do unasked. The mint path must remain reachable only from a literal, human-typed prompt submission -- never an expanded command body, never an inter-agent message.
- No new prompt prefix. The capability is a grant form INSIDE /please. please-grant.sh's own header comment states it recognises exactly three literal prompt prefixes; if that count changes, change it honestly, but do not add a fourth prefix.
- A known evasion surface, recorded in this repository's own knowledge and verified: the PreToolUse guard for pushes matches on the RAW TEXT of the Bash tool's command string, not on resolved git state. Anything built here the same way inherits the same surface -- aliases, variable indirection, and spellings that never contain the matched token. An open class widens what that matcher must cover; design against it rather than around it.

DONE WHEN the open class mints and consumes an argv-bound grant for a git command no previous form could reach, the verbatim echo is shown to be the same argv that executes, the authorizable-command list is written down with refusal reasons, the guard-destructive-git.sh interaction is settled form by form, and the never-list plus both tamper guards are shown still in force.

SCOPE BOUNDARY against an open sibling, added after creation: the record named please_grant_privileged_agent_system_operations owns the NON-GIT half of the same owner ruling -- a privileged-operation grant class covering any agent-system operation sitting behind an agent-prohibited hatch or a doorless gate, task-status writes first among them. That record is sequenced AFTER this one by a dependencies[] edge, because this record builds the shared mint, verbatim-echo, confirm and never-list machinery both rest on and the two overlap on four files (hooks/please-grant.sh, commands/please.md, scripts/lib/push-grant-lib.sh, hooks/guard-destructive-git.sh). This record stays git-scoped: the owner chose to keep it as written and add the sibling rather than widen it, on the ground that its six scope items and its guard-destructive-git.sh and push-wrapper-argv constraints are git-specific and do not generalize. Build the mint, echo and confirm machinery here so it is GENERAL ENOUGH for the sibling to extend without rewriting it, but do not implement the sibling's operation classes here.

---

### 839. Thread a target-repository argument through both halves of the /please grant mechanism, so a grant can authorize an action in a repository other than the one it was minted from
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: git
- **Dependencies**: Task 841
- **Research**: [839_please_grant_cross_repository_scope/reports/01_please-grant-cross-repository-scope.md]
- **Plan**: [839_please_grant_cross_repository_scope/plans/01_please-grant-cross-repository-scope.md]
- **Summary**: [839_please_grant_cross_repository_scope/summaries/01_please-grant-cross-repository-scope-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. The targets span TWO extensions -- git (agent-system/extensions/git) and core (agent-system/extensions/core) -- so do not assume a single source_dir; resolve each via .claude-extensions.json's source_dir. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MEASURED FAILURE THAT MOTIVATES THIS, not hypothetical. A /please-authorized push was confirmed by the user through the command's own mandatory AskUserQuestion gate and then refused by the sanctioned wrapper with: "ERROR: no matching, fresh, verifying grant for push_branch origin veil-bmc-smt-goal-match (force=0). Run /please push origin veil-bmc-smt-goal-match first." The cause is not a malformed request and retyping /please cannot fix it. Two facts, each verified live: (a) scripts/lib/push-grant-lib.sh's pg_grant_dir() resolves the grant store directory CWD-relative, deliberately so per that file's own header comment near line 12; (b) scripts/git-push-granted.sh exposes no -C or --repo-dir flag at all -- its --help lists only --remote, --ref, --force-with-lease, --tag, --session, --revoke, --help. So grant lookup and push target are BOTH pinned to one working directory, and there is no argument by which they can differ.

THE CASE THAT BROKE IT. The branch needing the push (veil-bmc-smt-goal-match, commit c6f0e26, one commit ahead of the pinned cb291ad9, no force) lived in a vendored dependency checkout under .lake/packages/veil, whose own origin is a DIFFERENT GitHub repository from the parent project's. The grant was minted in the parent repository, where the user typed /please. Run the wrapper from the vendored checkout and it finds no grant store; run it from the parent repository root and the grant matches but the ref does not exist there to push. The mechanism is structurally single-repository and this push crossed two. No workaround was attempted and none should be: a bare git push is blocked unconditionally by guard-git-push.sh, correctly.

SCOPE.

1. Thread a target-repository argument through BOTH halves of the mechanism: the mint path (hooks/please-grant.sh, which parses the literal typed prompt and calls pg_grant_mint near line 259) and the consume path (scripts/git-push-granted.sh). One argument, both halves; a repository-aware consume path with a repository-blind mint path mints grants that cannot be consumed, which is the defect in reverse.

2. The grant must BIND the repository it authorizes, not merely carry it. Today a grant binds (action_class, remote, ref, force, head_sha). A grant minted for a push in a vendored checkout MUST NOT be consumable against the parent repository's identically-named ref, and vice versa. Identically-named branches across a parent project and its vendored dependency are the normal case, not a corner case, so this binding is load-bearing in exactly the way the existing ref binding is.

3. DECIDE AND RECORD, with the reasoning, where the grant store lives when the target repository differs from the invocation repository: the invocation repository's own store keyed by target repository, or the target repository's own store. Both are defensible and the choice has consequences -- a vendored checkout is frequently gitignored by its parent and may be wiped by a dependency update, which bears on durability; a parent-sited store keeps one audit trail but must then name a repository it does not contain. State which and why, not merely which.

4. commands/please.md's STEP 2 state-computation block assumes the invocation CWD is the target repository throughout (it runs git fetch, git rev-parse, git merge-base and the tracking probe with no repository argument) and must take the same argument as the two halves above. The Please Summary it renders must name the target repository explicitly whenever it differs from the invocation repository, because a confirmation that does not say which repository it is about cannot discharge the command's own stated caveat that the grant is provenance rather than intent-verification.

CONSTRAINTS, all hard.

- commands/please.md's never-list stays intact and enforced before STEP 1: credential or secret access, deletion outside the repository, .git internals, and any write to hooks, hook settings, or the grant store or key path. Note that "outside this repository" acquires a second reading once a target-repository argument exists, and that reading must be settled explicitly rather than inherited.
- The grant store and key path remain unreadable and unwritable to an agent. guard-git-push.sh's tamper guard and the PreToolUse hook that blocks any Bash command referencing the grant store directory or the key path both STAY IN FORCE. This task must not weaken, bypass, or carve an exception into either. A reference implementation must be testable without an agent ever reading the store: the PUSH_GRANT_DIR and PUSH_GRANT_KEY_PATH overrides exist for exactly that purpose, per push-grant-lib.sh near line 56.
- rules/pr-prohibition.md's agent-side prohibition is untouched. Widening the repositories a USER may authorize a push in must not widen what an agent may do unasked, and the mint path must remain reachable only from a literal human prompt submission -- never from an expanded command body and never from an inter-agent message.
- Name which file lands in which extension before editing: the mint path and commands/please.md are git-provided; push-grant-lib.sh, git-push-granted.sh and guard-git-push.sh are core-provided and the guard is always registered in every load state.

DONE WHEN the cross-repository case is demonstrated end to end by a real push authorized from a parent repository into a vendored checkout, a grant minted for one repository is shown refused against another repository's identically-named ref, the store-siting decision is recorded with its reasoning, and the never-list plus both tamper guards are shown still in force.

---

### 838. Discriminate context exhaustion from abandoned wait
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [838_discriminate_context_exhaustion_from_abandoned_wait/reports/01_discriminate-context-exhaustion.md]
- **Plan**: [838_discriminate_context_exhaustion_from_abandoned_wait/plans/01_discriminate-context-exhaustion.md]
- **Summary**: [838_discriminate_context_exhaustion_from_abandoned_wait/summaries/01_discriminate-context-exhaustion-summary.md]

**Description**: Discriminate a context-exhausted dispatch from an abandoned background wait, so the stall remedy and the attributed defect class match the actual cause

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: measured twice in one /orchestrate run in this repository, 2026-12-14, across two different tasks, with two different root causes reported identically.

SEVERITY: costly in misdirection, not in corruption. Both occurrences recovered, but one recovered because the emitted remedy happened to also work for a cause it was not written for, and both left a defect record attributed to the wrong source path.

## The defect

`orchestrate-cycle-postflight.sh`'s stall and missing-handoff path cannot tell a context-exhausted dispatch from one that ended its turn on an unresolved background wait. It emits the same `HANDOFF_STALE_OR_ABSENT` defect class, the same attributed source path, and the same abandoned-wrap-up remedy text for both.

MEASURED, two occurrences, different causes:

1. A planner dispatch wrote its early `.return-meta.json` (status `in_progress`) and then went quiet -- no file under its task directory touched for twelve minutes, no plan artifact, no handoff. `dispatch-return-meta-probe.sh` returned `not_terminal`. Postflight recorded `RECOVERY_DECLINED` against `agents/planner-agent.md`.

2. An implementation dispatch ran roughly four and a half hours, closed seven of eight plan phases with their own phase commits and progress files, and then returned with `failureReason: "Prompt is too long"` partway through the eighth. Postflight recovered 7/8 from the plan headings, recorded `HANDOFF_STALE_OR_ABSENT` against `skills/skill-orchestrate/SKILL.md`, and emitted the abandoned-wrap-up remedy: re-run verification in the FOREGROUND, derive the failure inventory from that re-run's own output, close every phase and write all three artifacts.

The second occurrence is the problem. Context exhaustion is not the detach-then-await-a-notification antipattern that `bounded-build-waiter.md` symptom 2 describes, and `skill-orchestrate/SKILL.md` is not the source of it. The emitted remedy told a context-exhausted agent to re-run its whole verification regime -- the single most context-expensive thing available -- when what it needed was a narrowed resume naming the one open phase. The re-prompt succeeded anyway, which is luck, not design: the re-prompt was issued with hand-written scope narrowing that the contract's own remedy text does not ask for.

WHAT ALREADY EXISTS, AND WHERE THE GAP ACTUALLY SITS. Context exhaustion is already a modeled, expected event on the AGENT side: `context/patterns/context-exhaustion-detection.md` carries four detection signals, handoff-trigger thresholds and a handoff-writing protocol, `context/patterns/checkpoint-before-overflow.md` states outright that exhaustion is an expected event rather than a failure, and `scripts/validate-return-meta.sh` already accepts a `context_exhaustion_handoff` partial-progress stage. None of that is missing and none of it should be rebuilt. The gap is that every one of those surfaces addresses the agent detecting its OWN approaching limit in time to write a checkpoint; `context-exhaustion-detection.md` mentions no lead-side or postflight-side behaviour at all. When an agent does not self-detect in time and simply dies mid-phase -- the measured case -- the lead is left with a non-terminal `.return-meta.json`, no handoff, and no way to distinguish that from an abandoned background wait.

WHY THE EXISTING DISCRIMINATION DOES NOT COVER THIS. `infra-failure-discrimination.md` already separates a transport/API failure from work-budget exhaustion, and the idle-notice rule already carries a quota branch keyed on a `failureReason` naming a usage/rate/quota limit. Context-window exhaustion falls through both: it is not a transport failure, and "Prompt is too long" is not a quota limit. The signal needed to tell these apart is already in hand at the relay site -- `failureReason` is read there today for the quota branch -- so this is a narrow discrimination at an existing branch point, not a new detection mechanism.

## What has to be decided, not just built

1. Whether context exhaustion gets its own defect class, or is recorded as a non-defect outcome. A dispatch that commits seven of eight phases green and then runs out of context has not malfunctioned; the checkpoint-before-overflow design is what made that recoverable. A defect record against any source path may be the wrong shape entirely.
2. What the context-exhaustion remedy text should say, given that the abandoned-wrap-up remedy's central instruction (re-run verification in the foreground) is actively counterproductive here. The resume needs to name the open phase and forbid redoing closed ones; state whether that narrowing is composed mechanically from the plan headings postflight already reads, or left to the lead.
3. Whether the stall conjunction itself should still fire. In the measured case the conjunction's artifact-quiescence and commit-quiescence terms were both satisfied for innocent reasons (the dispatch had just committed, then died), and `stall_suspected` was correctly false while the missing-handoff path fired instead. State which path owns this case so a later reader does not look for it in the wrong one.

NON-GOALS: do not weaken the existing stall conjunction, the abandoned-wrap-up remedy for genuine background-wait cases, or the quota branch. Do not add a re-prompt budget beyond the single sanctioned one. This is a discrimination and a remedy-text change, not a new recovery mechanism.

LANDING TARGET: `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` and whichever of `skills/skill-orchestrate/SKILL.md`, `context/patterns/infra-failure-discrimination.md`, `context/patterns/context-exhaustion-detection.md` and `docs/architecture/orchestrate-state-machine.md` the chosen design touches, plus a test fixture covering the context-exhaustion branch alongside the existing stall and quota fixtures.

DONE WHEN a context-exhausted dispatch and an abandoned-wrap-up dispatch produce distinguishable postflight output, the context-exhaustion remedy names the open phase rather than prescribing a full verification re-run, the attributed source path for each is defensible, and each of the three decisions above has a stated disposition with its reason.

---

### 837. Scratch write isolation relative path after cd
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 480, Task 605, Task 797
- **Research**: [837_scratch_write_isolation_relative_path_after_cd/reports/01_scratch-write-isolation-cwd-reset.md]
- **Plan**: [837_scratch_write_isolation_relative_path_after_cd/plans/01_scratch-write-isolation-remedy.md]
- **Summary**: [837_scratch_write_isolation_relative_path_after_cd/summaries/01_scratch-write-isolation-remedy-summary.md]

**Description**: Diagnose and contain relative-path writes that reach the primary repository's root after a mid-script cd into a scratch directory

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: measured during an /orchestrate run in this repository, 2026-12-14, in the implement dispatch of the plan-revision-rebrief work. Recorded at the time via issue-record.sh, class "tooling bug or gap", severity costly.

SEVERITY: costly. Committed repository content was silently destroyed and caught only by chance. The recipe that triggered it is in routine use whenever a dispatch demonstrates a mechanism end-to-end against a disjoint scratch repository.

## The defect

Relative-path writes issued after a mid-script `cd` into a scratch directory also land at the primary repository's root, in the same Bash call, with no error reported.

MEASURED. One multi-line Bash call did `cd "$DEMO"` (a disjoint scratch git repository under the session scratchpad) and then wrote several relative paths intended for that repository: `specs/TODO.md`, `specs/777_demo/.return-meta.json`, `src/a.txt`. An `ls -la "$DEMO"` immediately afterward showed the correct nested structure -- the scratch repository genuinely received the right content. The identical content ALSO landed in the primary repository's own root at the same timestamp, truncating `specs/TODO.md` from 4350 lines to a one-line `# TODO` stub and leaving `specs/777_demo/`, `specs/state_fixture.json` and `src/` as untracked debris at the repository root. The truncated `specs/TODO.md` was committed into that dispatch's own phase commit before anyone noticed, then recovered by regenerating it via generate-todo.sh and landing a scoped follow-up commit; the three debris paths were removed after confirming they carried only that dispatch's own fixture content.

WHY THIS IS NOT ONE AGENT'S MISTAKE. The explicit `cd` appeared to succeed, and the evidence that it succeeded was immediate and correct -- the scratch repository's own content was right. Nothing in the call's output indicated a second set of writes had occurred elsewhere. An agent following the scratch-repository recipe has no signal that this happened, and the damage lands on paths it never named.

ROOT CAUSE NOT DIAGNOSED. A sandboxing or path-resolution interaction with a mid-script `cd` across a Bash tool call is suspected but unconfirmed. Establishing what actually happened is this task's first obligation; do not write a rule against a mechanism that has not been reproduced.

## Scope

1. Reproduce the behaviour deliberately, in a throwaway location, and state what actually resolves the relative path. If it cannot be reproduced, say so plainly and treat the rest of this task as blocked rather than guessing -- an unreproduced mechanism is not a basis for a guard.
2. Choose among, and record the reason for choosing among: a documented recipe change (every write in a scratch-repository fixture uses an absolute, prefix-variable destination, never a bare relative path, even after a `cd`); a write-time guard hook that refuses a relative-path write in a Bash call that also contains a `cd`; or both. Weigh the hook's false-positive cost honestly -- `cd` followed by relative writes is an extremely common and usually correct shell idiom, so a guard needs a measured false-positive rate before it lands.
3. Whatever lands, state where an agent constructing a disjoint scratch repository will MEET the rule at the moment it is about to write, not only where the rule is recorded.

LANDING TARGET: a guard hook under agent-system/extensions/core/hooks/ with its own test under scripts/tests/, or a pattern file under agent-system/extensions/core/context/patterns/ referenced from the surfaces that instruct an agent to build a scratch repository, or both -- plus a record stating which of the three options in scope item 2 was chosen and why.

NON-GOALS: do not forbid scratch repositories or end-to-end demonstration against a deployed tree. The demonstration this incident came from was correct and valuable and caught two real defects. Do not land a guard that fires on ordinary `cd`-then-write shell usage without a measured false-positive rate.

DONE WHEN the mechanism is reproduced and named, or explicitly recorded as unreproducible with the evidence that was gathered; the chosen remedy is justified against the alternatives in scope item 2; and an agent about to construct a scratch repository meets the rule at its own point of use.

---

### 836. Stalled dispatch detection fresh lock and research
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [836_stalled_dispatch_detection_fresh_lock_and_research/reports/01_stalled-dispatch-detection-semantics.md]
- **Plan**: [836_stalled_dispatch_detection_fresh_lock_and_research/plans/01_stalled-dispatch-detection-fix.md]
- **Summary**: [836_stalled_dispatch_detection_fresh_lock_and_research/summaries/01_stalled-dispatch-detection-fix-summary.md]

**Description**: Close two measured gaps in orchestrate's stalled-dispatch detection: an idle dispatch holding a fresh lock is never flagged, and a healthy long research dispatch is flagged as stranded.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree -- see rules/source-store-deploy-boundary.md). Edit at the mirrored path, then REDEPLOY via deploy-headless.sh with the bounded-wait idiom. No task-number references and no record-versioning language under agent-system/**.

ORIGIN: one /orchestrate run of three tasks in a consumer repository (session sess_1797163440_b70578).

GAP A -- MISSED STALL. An implementation dispatch backgrounded a five-run verification, armed a Monitor, and ended its turn; its idle notification's own result text said it was waiting on that monitor. The verification finished and both completion notices were queued, but the dispatch did not act on them. MEASURED: idle for about 16 minutes with its final phase still in progress, no file written under its task directory for 19 minutes and no test process running, while dispatch-strand-probe.sh returned verdict `live`, lock_state `held-fresh`, evidence `heartbeat_fresh_or_no_lock`. The lead's idle-notice rule had recorded `idle_notice_observed` and proceeded, as written; nothing re-checked afterwards. Only an operator asking "is anything running?" surfaced it; a direct re-prompt of the same agent finished the task within minutes. The probe's three-signal conjunction cannot fire here by construction: the heartbeat term is false for as long as the lock is fresh, whatever the other two signals say. The Idle-Notice Variant in docs/architecture/orchestrate-state-machine.md takes that probe as its third trigger term, so the notice falls through and nothing re-arms a later check; the variant defers the work to that task's own Move 3, which an idle dispatch never reaches.

GAP B -- FALSE ALARM. The dispatch watchdog wrote `{"task":229,"dispatch_seq":2,"verdict":"stranded","heartbeat_age_min":38,"evidence":["heartbeat_stale","artifact_quiescent","commit_quiescent"]}` for a research dispatch that returned `researched` normally nine minutes later. That dispatch ran about 35 live measurement probes and wrote its report once, at the end. A research or plan dispatch writes no artifact and makes no commit until it finishes, so all three signals hold for healthy work; in a repository whose specs tree is gitignored the commit-quiescence term is vacuous for those phases as well.

WHAT THIS TASK OWES: research first -- the detection semantics are a design question, not a patch. (A) An idle notice for a dispatch whose return metadata for its own dispatch_seq is not yet written leads to a bounded re-check and, past a stated quiet interval, the existing stall re-prompt relay, independent of heartbeat age. (B) The stranded verdict for research and plan phases rests on a signal those phases actually emit while healthy, or its threshold is phase-aware, so a long quiet research round is not reported. Both changes keep the measured-conjunction principle the probe's header states: never bare staleness, never a process-name walk.

RELATED OPEN RECORDS, NOT DUPLICATED HERE: same_turn_gate_runs_foreground, bounded_waiter_lint_beyond_rule_two and reground_foreground_wait_cap_and_idiom address why a dispatch ends its turn on a background wait (the cause of Gap A); stranded_research_task_detector concerns a task resting at researched with no landing target, a different sense of "stranded". This task is the detection side only.

---

### 835. Fix orchestrate and task creation surface defects
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [835_fix_orchestrate_and_task_creation_surface_defects/reports/01_orchestrate-task-surface-defects.md]
- **Plan**: [835_fix_orchestrate_and_task_creation_surface_defects/plans/01_fix-orchestrate-task-surface-defects.md]
- **Summary**: [835_fix_orchestrate_and_task_creation_surface_defects/summaries/01_fix-orchestrate-task-surface-defects-summary.md]

**Description**: Fix four small, independently measured defects in the core extension's orchestrate and task-creation surfaces.

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh with the bounded-wait idiom. No task-number references and no record-versioning language in any file landing under agent-system/**. Line numbers below were read from the source store on 2026-12-13 and move; re-derive each.

ORIGIN: observed during one /orchestrate run of three tasks in a consumer repository (session sess_1797163440_b70578), each reproduced or read directly in the source store afterwards.

(1) skills/skill-orchestrate/SKILL.md carries literal `$1` and `$2+`, which the harness replaces with the skill invocation's own positional arguments when it renders the skill body. MEASURED: invoked with args beginning `task_numbers=[...] waves=[[228,229,230]] dependency_graph={...}`, the rendered Move 1 block read `timeout 540 bash -c 'while kill -0 "waves=[[228,229,230]]" 2>/dev/null; do sleep 10; done' _ "$pid"` (source line 93 has `"$1"`), and the Setup paragraph read "free-form `dependency_graph={...}+` text" (source line 32 has `$2+`). A lead that runs the rendered loop verbatim calls kill -0 on a non-pid, the loop exits at once, and the plan log is read before its writer finishes. OWED: neither token survives rendering as a substitution -- the wait loop takes its pid without a positional parameter (or otherwise in a form the renderer leaves alone) and the prose names the focus text without `$2+`; plus a check that no other skill or command body in the core extension carries a bare positional token inside an executable block.

(2) The same Move 1 block writes `echo $! > "$cycle_log.pid"` with no guard on `cycle_log`. Shell variables do not persist across separate Bash tool calls, so a lead that splits the block writes `./.pid` in the repository root. OBSERVED (cause inferred, not reproduced): a 7-byte untracked `.pid` holding a dead pid at a consumer repository's root, with no tracked writer of that name anywhere in that repository. OWED: the block fails loudly on an unset `cycle_log` (`: "${cycle_log:?}"` or equivalent) before any redirect.

(3) commands/task.md Step 5.5 extracts audit-only file_scope candidates with `[A-Za-z0-9_.-]+(/[A-Za-z0-9_.-]+)+` (source line 188), which cannot begin at a `/`. MEASURED: a description naming the absolute path /home/.../SapienceLogos.typ yielded the candidate `home/.../SapienceLogos.typ`, which does not exist relative to the repository root, so an existing named path never reached the mechanical audit pass. OWED: an absolute path named in a description is extracted with its leading slash and survives the exists-on-disk filter; a fixture covers it.

(4) scripts/orchestrate-cycle-postflight.sh prints `WARNING: commit failed for task N (non-blocking)` (source line 2672), preceded by git-commit-scoped.sh's `NOTE: Nothing to commit or git commit failed` (line 1576), when the implementing agent has already committed every phase and nothing remains to stage. MEASURED: printed for all three completed tasks of the run above, each of which had landed its phase commits. OWED: nothing-to-commit and a failed commit are distinguished at the source, and the clean case prints no warning.

(5) scripts/tests/test-lint-state-writer-boundary.sh sets `set -uo pipefail` (line 17) and asserts with `bash "$LINT_SCRIPT" --verbose ... 2>&1 | grep -q "..."` at three sites. grep -q exits at the first match, the writer takes SIGPIPE, and pipefail turns the pipeline's status non-zero. MEASURED: 1 failure in 3 consecutive runs at a one-minute load of about 16 (case "--verbose did not name the read-only-open EXEMPT reason for the explicit 'r' case"; 27 of 27 on the other two runs), and one failure inside a consumer repository's full-battery fallback run. OWED: each such assertion captures the lint output first and matches against the capture; a sweep of scripts/tests/ for the same pipefail-plus-`| grep -q` shape, with every hit fixed or named as safe.

---

### 834. Make a failed module non-fatal to an offload run
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Dependencies**: None
- **Research**: [834_offload_failed_module_non_fatal_stage_what_built/reports/01_keep-going-batch-chain.md]
- **Plan**: [834_offload_failed_module_non_fatal_stage_what_built/plans/01_keep-going-batch-chain.md]
- **Summary**: [834_offload_failed_module_non_fatal_stage_what_built/summaries/01_keep-going-batch-chain-summary.md]

**Description**: Make a failed module non-fatal to an offload run, so the run stages what built and names what did not.

ORIGIN (owner's ruling, recorded against the Sapience hackathon repository's control-artifact-replay task, 2026-12-13T10:48:14Z, quoted): "Close this task on the measured replay and hand the whole-suite solve to follow-up tasks: read start-ignores-pool's trace against the current model text (a task here), and make a failed module non-fatal to an offload run so it stages what built (a task in the solver extension's source store), before any further whole-suite rental."

This is the second of those two, and it is sited HERE because its edit target is agent-system/extensions/solver/scripts/solver-offload-run.sh in this repository's own source store -- .claude-extensions.json resolves extensions.solver.source_dir to /home/benjamin/.config/nvim/agent-system/extensions/solver. Under .claude/rules/source-store-deploy-boundary.md's Task Siting rule the task record itself must be created in the repository whose filesystem holds that source_dir, never in the consuming repository that only receives the regenerated .claude/** mirror. The first follow-up lands in that consuming repository and cannot be a dependency edge here.

ACCEPTANCE TEST (the owner's Obligation, verbatim): "That a whole-suite rented run returns the artifacts of every control that builds and names every control that does not, instead of returning nothing when one control fails -- checkable by a run whose remote build log shows a failing module and whose local gate still reports the other built modules Replayed."

## The mechanism, read live from the source store at 2026-12-13

- `solver-offload-run.sh:649` appends each batch to the remote command as `elan run $(...) lake build -o outputs-${BATCH_COUNT}.jsonl --package ${ROOT_PKG} ${_batch_modules_joined} && ` -- every batch segment joined by `&&`.
- `solver-offload-run.sh:660` places the staging step after the last of those: `... && elan run $(...) lake cache stage outputs.jsonl ${REMOTE_STAGING_DIR}`.

So `lake cache stage` runs ONCE, after the whole `&&`-chain. Any single module's error short-circuits the chain and the staging step never executes. Everything already built is discarded with the machine.

## Measured consequence

Run `t39-controlsgen-1797132358` (ccx43/hel1, $0.8862, 2 billed hours) built batches 1 through 8 -- 28 modules, `oom_kill 0` throughout -- and failed at batch 9 of 35 on a control's own verdict (`StartIgnoresPool.lean:872:0: No satisfying trace exists`, 994 s). **All 28 built modules were discarded unstaged**, and the run returned no payload at all. A separate 19-module subset run on the same shape ($0.4431) staged, returned and replayed cleanly, so the transport's return path itself is sound: the defect is specifically the all-or-nothing chaining.

This is why a relaunch excluding the one failing module is not a cheap retry. 89 generated modules still have no verdict at the current model text, and at one failure in 29 tried a run that merely drops the known-bad module is more likely than not to die at another and discard everything again.

## The repair's shape

A keep-going chain rather than an `&&`-chain: each batch's failure recorded and reported by module name, the chain continuing, and `lake cache stage` reached unconditionally so it carries home whatever built. The run's own verdict should still be a failure when any module failed -- the change is to what it RETURNS, not to whether it passes. Two constraints the current code makes explicit and the repair must preserve:

- `LAKE_ARTIFACT_CACHE` and `LAKE_RESTORE_ARTIFACTS` are exported at the head of the remote shell deliberately, not written as a `VAR=value elan run ...` prefix, precisely so the staging step after the `&&` sees them (comment at lines 564-570). A repair that restructures the chain must keep the staging step inside that exported environment.
- The pins check at line 660 is itself `&&`-joined ahead of staging and is existence-gated (`! [ -f scripts/check-pins.sh ] || ...`); it is a real gate and should keep gating, so the repair must distinguish "a module failed to build" from "the pin gate refused".

## Related, already-known defects in the same file, NOT bundled here

Recorded so they are not rediscovered, and deliberately left out of this task's scope: the cold-path elan bootstrap gap, solver-offload-snapshot.sh --create reaping its own product, and solver-offload-run.sh's remote `--dry-run` joined to the build with `;` rather than `&&` (so a remote assertion's exit status is discarded). Each is its own item.

## Backlog overlap, checked rather than assumed

audit-task-proposals.sh returns `subset-of-open` against task 812 (cross_task_warm_solving_queue, not_started, type meta, dependencies [810, 827]), on the strength of sharing this one file; semantic score 0.0896. Filed separately rather than folded in, for two reasons stated so the choice is checkable: 812's subject is draining a batch's solving through one warm machine -- a queue and lifecycle concern -- while this is failure tolerance in what a single run returns; and folding this in would couple a small, independently landable repair to 812's own two dependencies. The relationship runs the other way: 812's economics need this repair, since draining a batch through one warm machine buys nothing if one module's failure discards the batch. No edge was added to 812's record from here; its owner should read this as a candidate prerequisite.

---

### 833. Declared uncommittable path in phase commit
- **Status**: [NOT STARTED]
- **Task Type**: general
- **Topic**: agent-system
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/scripts/git-commit-phase.sh` in THIS repository (never a deployed `.claude/**` tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see `rules/source-store-deploy-boundary.md`). Re-derive the store rather than trusting this note: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in a consumer repo's `<project-root>/.claude-extensions.json`. Edit the source path, then REDEPLOY via `deploy-headless.sh`. No task-number references and no record-versioning language in any file landing under `agent-system/**`; both are permitted in this description.

ORIGIN: conclusion stage (channel b, agent-system changes) of an `/orchestrate` invocation over two tasks in `~/Projects/Sapience/sf1-engine`, session `sess_1797112019_2eba9b`, user-approved at the orchestrate-lead level. FILED HERE, NOT IN sf1-engine, because the edit target is this repository's source store. The identifiers 226 and 227 below are sf1-engine numbers and do NOT resolve in this repository.

THE DEFECT, MEASURED. `git-commit-phase.sh` derives its commit pathspec solely from the progress file's `objectives[].files_touched` arrays. A plan that declares a path generator-owned and uncommittable has NO WAY TO EXPRESS THAT: the path is truthfully touched -- every gate run rewrites it -- so it enters `files_touched` and is staged. Observed in sf1-engine commit `4cfd8b31` (a phase-2 commit), which staged `sf1-v2/diagnostics/result.json` and `sf1-v2/diagnostics/history.jsonl` after BOTH its dispatch's own Dirty Tree Warning AND its plan's own recorded decision forbade staging them. The Containment Self-Check did not drop them and no `proposed_file_scope` entry appeared, so nothing mechanical caught it. A sibling dispatch in the same batch then recorded that the two paths had gone clean under it, having been committed by the other task.

WHY THE EXISTING CLASSIFICATION DOES NOT COVER IT. The script already runs a REPOSITORY CLASSIFICATION ahead of the Containment Self-Check and removes `SOURCE_STORE` and `OUT_OF_REPO` entries from `files_touched`, leaving `IN_REPO` to proceed unchanged. The uncovered case is a fourth class: a path that IS in-repository, IS genuinely touched, and is nonetheless declared uncommittable by the plan or by the dispatch directive. The existing classification answers "which repository"; the Containment Self-Check answers "declared or not". Neither answers "declared, touched, and still not to be staged".

DO NOT READ THIS AS REVERSING THE REGENERATED-DERIVED-FILES RULING. This repository already owns a record (`stage_regenerated_derived_files_in_phase_commits`) whose deliverable is guidance that an implementing agent MUST re-run the generators and STAGE their output within the phase that desynchronizes them. That ruling is about checked-in derived surfaces whose staleness reddens a gate -- inventory blocks, pinned status counts -- and it stands. The shape here is different in kind: a run-output artifact whose content IS a measurement of the run that produced it, so staging it bakes one run's numbers into history and makes every concurrent writer a conflicting author of the same path. The remedy must distinguish the two rather than suppress the first.

WHAT THIS TASK OWES. A declared-uncommittable input the script can actually read, and a stated rule for where the declaration lives -- the plan's own progress file, a `.claude-extensions.json` key beside `derived_artifact_probes`, or the dispatch directive -- chosen on its merits. An entry it classifies must be removed from `files_touched` with wording textually distinct from both the "scope excursion" and the "source store excursion" messages, must NOT be deposited into `proposed_file_scope` (re-seeding `file_scope` with a path that must never be staged would guarantee the same drop forever), and must be recorded in the issue log under its own class. Fail-soft: an absent declaration leaves today's behaviour byte for byte.

---

### 830. Create a logos extension on top of typst: house rules, conventions and lints for Logos manuals
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

**Description**: Create a new `logos` extension at `agent-system/extensions/logos/` that depends on the `typst` extension and carries the house rules for Logos manuals written in Typst, so that every writing and reviewing agent working under a `typst/` directory looks back to one set of conventions. First consumer: the Manual constructing the Logos semantics and proof theory over Veil models at `/home/benjamin/Projects/Sapience/hackathon-frontend/typst/`. Deliverables: `manifest.json` (dependencies core and typst, routing to the existing typst research and implementation agents, no new agents), `EXTENSION.md`, `README.md`, `index-entries.json`; one rule file scoped by `paths:` to `typst/**/*.typ`, since a path-scoped rule is the only channel that reaches the typst agent without a discovery step; context files under `context/project/logos/` for writing style, statement environments, proofs in the appendix, ordering and references, tables and figures, manual structure, notation, terminology, Lean citation, the appendix-proof pattern, and chapter and appendix templates; a lint script with a test suite and, if the extension takes its own task type, a verification hook. The rules to encode, each with a rationale, a compliant and a non-compliant example, and its check: no semicolon unless it follows a colon in the same sentence, and then only where necessary; no large table where prose or displayed clauses serve; no technical term used before its one defining occurrence; no proof, proof sketch or lemma outside the appendix; no forward reference of any kind (a pointer to a later place, a term or symbol used before its definition, a promise, motivation by later use); an exact decision procedure for definition, notation, convention, axiom, theorem, proposition, corollary, lemma, example and remark, with what may appear inside each and what prose must precede and follow it; terminology reserved as the owner's review comments require ('interpretation', 'signature', 'first-order', 'refer', 'model'); sentence, paragraph, punctuation and economy rules; a seven-pass revision protocol; and the aim throughout of elegance and mathematical simplicity in abstraction, never at the cost of clarity and patient insight into each part, in as few words as needed. The extension states by rule number which standards of the `typst` extension it overrides: proofs placed after statements, informal previews, required chapter outlines, summaries and exercises. Research inputs, already written and to be read first: `/home/benjamin/Projects/Sapience/hackathon-frontend/specs/019_logos_veil_manual_foundations/reports/05_typst-assets-and-extension-survey.md` (the 85-rule catalogue of existing standards, the manifest sketch, the list of context files, the lint design probed on typst 0.14.2, recommendations R9 to R13) and `06_writing-style-specification.md` in the same directory (sixty rules with examples, the environment decision procedure, the revision protocol, the mechanical checks to build, conflicts with existing standards). Decisions the owner must settle during research, listed in those reports: the exact reading of the semicolon exception, the size at which a table counts as large, whether a result may be followed by up to two sentences saying why it holds, whether an introduction may describe later chapters, dashes and footnotes, whether `logos` takes its own task type or reuses `typst` routing, and whether to repair the `typst` extension's own inconsistencies (label separator, stale package versions, `proposition` and `axiom` missing from the lint inventory) here or only override them. Routing a task type to another domain extension's agents has no precedent, so research runs `lint-routing-wiring.sh` and `check-extension-docs.sh` against a draft manifest before planning. Landing target: the extension directory itself and its row in `agent-system/extensions/README.md`.

---

### 824. Reconcile light tier plan size target with per site edit lists
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #593 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593

**Description**: Reconcile the light-tier plan size target with the one plan shape that legitimately exceeds it: a plan whose body is an enumerated per-site edit list.

MEASURED INCIDENT: a light-tier plan for a mechanical, 8-site source-form edit landed at 12509 bytes against the tier's ~10240 byte target, raising a `validate-artifact.sh` WARN. The planner had already trimmed once, from 15090 bytes, and stopped rather than cut either the per-site edit list or two recorded hazard notes. Both of those are the parts an implementer actually consumes. The WARN was correct about the size and wrong about what to do.

THE TENSION TO RESOLVE: the size target exists to stop a light-tier plan from becoming an essay, and it mostly works. But a plan that enumerates N concrete edit sites grows linearly in N while its reasoning stays constant, so for large-N mechanical work the target penalises exactly the specificity that makes such a plan cheap to execute. A planner facing the WARN has two bad options -- cut the list and hand the implementer a re-derivation job, or ship the WARN and teach the next reader that the WARN is ignorable.

ESTABLISH THE RATE FIRST, do not design from one incident: survey this source store's existing plans for how often a light-tier plan exceeds the target and what the overage consists of. If the overage is usually prose rather than enumeration, the target is working and this incident is the exception -- say so, and the right remedy may be nothing more than a sentence in the format doc. A single observation does not establish a pattern.

THE OPTIONS, each argued with what it costs:
(a) Document an enumeration allowance in the light-tier guidance -- the target applies to a plan's reasoning, not to a bounded, mechanical per-site list. Costs: a judgment call moves into the planner's hands, and 'it's a list' is a cheap excuse for a long plan.
(b) Make `validate-artifact.sh` measure the target against the plan MINUS its enumerated regions, so the check matches the intent mechanically. Costs: the checker needs a reliable way to recognise an enumerated region, which is a new parsing surface and a new way to be wrong.
(c) Raise the light-tier target outright. Costs: the weakest option -- it relaxes the check for every plan to accommodate one shape, and gives back the essay-prevention the target was for.

DO NOT make the WARN disappear by raising the number until the observed size fits. If the conclusion is that 12.5 KB genuinely was too long and the plan should have been split into two phases' worth of detail, say that instead -- a finding that the target is correct and the plan was at fault is the preferred outcome, not a lesser one.

EDIT TARGETS (source store, never the deployed mirror): `agent-system/extensions/core/context/formats/plan-format.md` for guidance, and `agent-system/extensions/core/scripts/validate-artifact.sh` only if option (b) lands. Confirm where the ~10 KB figure actually lives before editing -- it may be in the script, the format doc, or both, and a change to one without the other leaves them disagreeing.

ACCEPTANCE: the survey's finding is stated with its numbers; the chosen posture is recorded with its reason and the two rejected options argued on their own merits; if the checker changed, a run demonstrates it passing the measured 12.5 KB enumerated plan AND still warning on a same-size plan that is prose, shown by runs rather than asserted; the checker's existing tests still pass; and the guidance and the implementation state the same figure.

---

### 823. Close keep index pathspec stash gap in destructive git guard
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-safety
- **Dependencies**: None
- **Research**: [823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/reports/01_keep-index-pathspec-stash-gap.md]
- **Plan**: [823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/plans/01_pathspec-stash-posture.md]
- **Summary**: [823_close_keep_index_pathspec_stash_gap_in_destructive_git_guard/summaries/01_pathspec-stash-posture-summary.md]

**Description**: Decide and implement a posture for `git stash push --keep-index -- <pathspec>`, which discards working-tree content for the named paths yet is currently permitted by both the rule text and the guard.

MEASURED INCIDENT: an implementation dispatch ran `git stash push --keep-index -- import_history.py` to diff a file's pre- and post-edit compiled output. The command reverted that file's working-tree content mid-phase. The agent noticed immediately and popped the stash, so nothing was lost -- but nothing in the system stopped it, warned about it, or would have caught it had the agent not noticed. The recovery was the agent's attentiveness, not a control.

WHY IT IS PERMITTED TODAY: `rules/git-workflow.md`'s "No Destructive Git on Uncommitted Work" section lists bare `git stash` / `git stash push` as forbidden on a dirty tree ("reverts the tree under concurrency"), then lists `git stash push -- <pathspec>` under an explicit **Not blocked** heading. The `--keep-index` pathspec form falls under that second line. The distinction the rule draws is whole-tree versus pathspec -- but the hazard it names (reverting content a concurrent writer may be mid-edit on) applies to a pathspec form just as well, only to fewer paths.

SETTLE THE QUESTION, do not assume the remedy: the pathspec carve-out may be load-bearing. Establish FIRST, by reading the guard and searching this source store, whether any sanctioned workflow actually relies on `git stash push -- <pathspec>`; a carve-out with no live consumer is a different decision from one with several. State which you found.

THE OPTIONS, each to be argued on its own merits with what it costs:
(a) Extend the dirty-tree predicate to the pathspec form (with or without `--keep-index`), making it snapshot-exemptible like its siblings. Costs: any genuine pathspec-stash workflow now needs a snapshot first.
(b) Block only `--keep-index`, on the reading that `--keep-index` is the flag that makes the working-tree revert surprising (it preserves the index, so `git status` looks less alarming than the tree actually is). Costs: a narrow, flag-shaped rule that a future reader may not be able to re-derive the reason for.
(c) Leave the guard alone and fix only the rule text, so the "Not blocked" line stops reading as an endorsement and names the revert explicitly. Costs: nothing mechanical changes; the next agent is informed but still unimpeded.

DO NOT widen the guard beyond the measured hazard. The goal is that a command which discards uncommitted working-tree content is either blocked or visibly flagged as doing so -- not that every stash form becomes unavailable.

EDIT TARGETS (source store, never the deployed mirror): `agent-system/extensions/core/hooks/guard-destructive-git.sh` for any predicate change and `agent-system/extensions/core/rules/git-workflow.md` for the rule text. Whichever option lands, the rule text must change: option (a) and (b) move the form out of "Not blocked", and option (c) is a text change by definition.

ACCEPTANCE: the chosen posture is recorded with its reason and the two rejected options argued on their own merits; if the guard changed, a test demonstrates the newly-blocked form exiting 2 on a dirty tree AND the still-permitted forms exiting 0, shown by runs rather than asserted; the snapshot exemption still releases the block where its siblings' does; the guard's existing tests still pass; and `rules/git-workflow.md`'s Not-blocked list no longer describes a content-discarding command as unblocked without saying so.

---

### 822. Plan phase solving site declaration enforcement
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: solver-extension
- **Dependencies**: Task 810

**Description**: Add declaration-side enforcement for a plan phase's solving site, so an over-ceiling local fallback is recorded rather than silently taken. The authorization ladder already names a plan's per-phase annotation as its fourth override surface and states that omission never wins, but nothing reads plan content to enforce it: the dispatch builder never reads a plan's body. Landing targets: a per-phase `**Solving Site**` field in the plan format (`agent-system/extensions/core/context/standards/plan-format.md`), modeled on the existing `**Verification Tier**` per-phase field with its advisory-WARN-then-`--strict` promotion as the rollout model; and a local-fallback recording subcommand on `agent-system/extensions/solver/scripts/solver-offload-ledger.sh`, which today carries only record-cost, record-load, record-candidate and view, with no local-fallback recording path. New plumbing plus new tests, which is why it is sited on its own rather than folded into the ladder amendment that surfaced it.

REVISED 2026-12-16 (where this differs from the text above, this governs). By the owner's direction every solve runs on the rented machine. The local-fallback arm of the authorization ladder is gone: an agent never sites a solve locally, a plan phase that says `local` has no effect under a cloud policy, and `hooks/guard-local-solve.sh` refuses the solve. So there is no local fallback to record, and the ledger subcommand named above is not built. What remains is to catch the bad plan when it is written and not when its phase runs. EVIDENCE: plan 03 of the first kernel extension in /home/benjamin/Projects/Sapience/sapience-hackathon wrote "nothing is rented until it has been measured here" into its own Solving Site section and sited three phases locally on "too cheap to move"; the dispatch text said cloud, and the plan won. WORK: (1) the `**Solving Site**` field in the plan format, one of `rented machine` or `nothing solves here`, with the batch list that a solving phase shares with others; (2) the plan validator refuses a phase that sites a solve locally where the repository's policy resolves to cloud, and a plan whose prose sets a measure-locally-first rule; (3) planner-agent and reviser-agent receive the policy's resolved site, which today only an implement dispatch is told; establish that first, and cite where it is decided. DONE WHEN a plan carrying the text quoted above is refused, and one that groups its solves in a rented batch passes.

---

### 820. Redesign the task-status model and derive BLOCKED for dependency-gated tasks
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 809, Task 816
- **Research**: [820_task_status_model_redesign_and_derived_blocked/reports/01_status-model-grounding-and-recommendations.md]
- **Plan**: [820_task_status_model_redesign_and_derived_blocked/plans/01_status-model-and-hold-liftability.md]
- **Summary**: [820_task_status_model_redesign_and_derived_blocked/summaries/01_status-model-and-hold-liftability-summary.md]

**Description**: Redesign the agent system's task-status model so the states are orthogonal, minimal, and durably legible, and make a dependency-gated task read BLOCKED. SECOND CO-EQUAL GOAL, added at revision time: make a held task resumable through at most one interactive acceptance, with no hand-run privileged script invocation (see NEW OPERATOR INTENT and the FOURTH QUESTION below). SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000).

DRIVING DEFECT, measured live, not assumed: a task whose dependencies[] names a non-terminal task stays at its own resting status and is surfaced only as a transient blocked[] row by orchestrate-cycle-plan.sh's per-cycle eligibility pass. On sf1-engine task 166 (dependencies [164, 60]; 164 completed and archived, 60 status hold carrying an external-block hold_reason), `orchestrate-cycle-plan.sh --dry-run 166` returns a blocked[] row reading "dependencies[] names non-terminal task(s) 60 that are not in this batch" while state.json still records 166 as not_started. Nothing durable says the task is waiting, and nothing in TODO.md shows it either.

DECIDED BY THE OPERATOR AT CREATION TIME, not open for re-litigation: BLOCKED for the dependency-gated case is DERIVED, never a stored status. state.json keeps the task's own resting status; TODO.md and /orchestrate render BLOCKED whenever dependencies[] names a non-terminal task. This is what preserves the property that makes the current split correct -- dependency gating is re-derived every cycle and never re-statuses a task, so a task becomes eligible the moment its predecessor completes, with no second manual unhold round-trip and no reconciler that can go stale against the real dependency graph. The design must state explicitly where the derivation is computed, which readers call it, and how TODO.md renders it without state.json carrying it.

SECOND QUESTION, a real design decision rather than a lookup: today BLOCKED and PARTIAL are both documented as non-terminal exception states any command may resume from, and a failed orchestration lands in failed_tasks with no distinct status at all. Determine whether the model needs to distinguish (a) blocked-on-a-dependency, (b) blocked-on-an-external-cause, (c) a genuine orchestration failure needing human intervention, and (d) merely exhausting the cycle budget with real progress banked. The operator's starting proposal is a distinct FAILED for (c) with PARTIAL reserved for (d), but the task is FREE TO COLLAPSE any state it cannot justify -- including folding FAILED into a blocked-with-a-cause-field shape -- and collapsing is preferred over preserving a state for symmetry. Subject each candidate state to one test and record the verdict per state: name the question it answers that no other state answers, what writes it, what clears it, and what reads it. A state that fails that test is recommended for collapse, with the reason written down.

REQUIRED GROUNDING, measured before any change is proposed: enumerate every current status value and every exception or derived signal across context/standards/status-markers.md, rules/state-management.md, docs/architecture/orchestrate-state-machine.md, update-task-status.sh's transition table, and orchestrate-cycle-plan.sh's own blocked/deferred/stop vocabulary. Report per value what writes it, what reads it, and what clears it. A finding that a proposed new state is already expressible in the current vocabulary is an acceptable and useful outcome, and should be reported rather than worked around.

CONSTRAINT, blast radius, AMENDED at revision time: the PROHIBITION is lifted and the OBLIGATION survives unchanged. Changing update-task-status.sh's hold-sticky guard and the dispatch-time hold refusal is now IN SCOPE and required (see the FOURTH QUESTION below); the full blast radius must still be stated BY NAME before any such change is made. hold carries hold_reason, held_at and prior_status, where prior_status is precisely what makes preflight:unhold reversible rather than a one-way pause; update-task-status.sh's hold-sticky guard makes every operation except preflight:hold/unhold a no-op on a held task's status; and /orchestrate's forcing flags, update-task-status.sh's preflight/postflight target-argument-vs-resting-state mapping, and every status consumer all depend on these. The machine-liftable hold_until_condition carve-out stays out of scope to WIDEN and remains in scope to describe; additionally, determine whether the new one-acceptance resume path should SET it.

DELIVERABLE, not a report alone: a design record plus the concrete status-model change it specifies -- the status enum, the transition table, the per-value writer/reader/clearer assignment, and the TODO.md and state.json rendering. ACCEPTANCE: every current status value and derived signal is inventoried with its writer, reader and clearer before any change is proposed; each candidate state carries an explicit keep-or-collapse verdict with its reason; a dependency-gated task renders BLOCKED through a derivation with no stored status and no reconciler; hold's reversibility semantics and the hold-sticky guard are either untouched or changed with the blast radius stated by name; and the deployed tree is regenerated from the source store afterward.

SCOPE BOUNDARY against an open sibling, decided at creation time: the record named external_prerequisite_declared_and_surfaced owns the CROSS-REPOSITORY external-prerequisite case -- a declared, explicitly non-gating advisory field naming a prerequisite in another store, surfaced at the batch-suggestion and pre-dispatch-review surfaces. This task does NOT design, rename, or absorb that field, and must not propose a status value that duplicates it. It overlaps that record on three files (scripts/update-task-status.sh, scripts/validate-state.sh, rules/state-management.md); this task is deliberately ordered FIRST so that the status enum is settled before that field is declared against it, and the overlap is recorded here rather than as a dependency edge. When case (b), blocked-on-an-external-cause, is evaluated, the correct finding may well be that the advisory-field design already answers it and no status value is warranted -- say so if that is what the inventory shows.

PRIOR ART to read before designing, cited as durable anchors rather than re-derived: the closed records named carry_reason_on_dependency_edges and decide_disposition_for_terminal_dependency_edges already settled dependency-edge semantics, including what a reason on an edge carries and how an edge pointing at a terminal task is disposed of. Read their artifacts and build on their rulings instead of reopening them; a derived BLOCKED label computed from dependencies[] rests directly on both.

RELATED OPEN RECORD, not a scope conflict: the record named blocked_task_reason_reaches_operator fixes the live routing defect by which a task whose STORED status is blocked with an empty dependencies[] array is silently skipped, converging the triage classifier's blocked row to needs_human. That record's account of which sites read a blocked status, and its measured classifier-versus-fallback disagreement, are a direct input to this task's writer/reader/clearer inventory. This task is ordered after it so the inventory is taken against the converged behaviour rather than the defective one.

THIRD QUESTION, added after the model was commissioned and measured live in a consumer repository: there is no legitimate transition by which a task completed DIRECTLY -- no plan artifact, no dispatch, nothing in flight -- reaches `completed`, so the only available door is an escape hatch whose own refusal message forbids an agent from using it. MEASURED: `update-task-status.sh postflight <N> implement <session> --dry-run --phase-check=warn` on a planless task in sf1-engine emits `[phase-check] no plan file resolved -- inconclusive, passing through`, then refuses with `[lead-call-gate] refusing postflight implement ...: the finalizing postflight:implement write is lead-owned ... and this invocation did not carry the lead-side signal`, and states that an operator `may set UPDATE_TASK_STATUS_ALLOW_DIRECT=1 -- this escape hatch is OPERATOR-ONLY; an agent MUST NOT set it`. `reconcile-task-status.sh` is a no-op for such a task (it reconciles from artifacts and there are none), so no sanctioned route exists. The operator is left forcing the write by hand for every small fix done inline.

WHY THE GATE IS RIGHT AND STILL LEAVES THIS OPEN, so the research does not mistake it for a simple defect to delete: the gate was introduced by the closed record named file_scope_widening_without_status_transition, against a measured failure in a consumer-repo batch -- `--file-scope-add` was accepted only on `postflight N research|plan|implement`, whose implement arm finalizes the task, so an implementer needing to widen scope mid-dispatch had no call that did not also complete the task; one implementer flipped its task to completed with 4 of 20 phases still open, and a later implementer of the same task ran the same call at the end of its dispatch, leaving the lead's own postflight to find the task already completed and its landing verification a silent no-op. That record closed its own hole correctly. The case left open is the opposite one: the lead session itself, with no dispatch running and no in-flight state to corrupt.

WHAT THE RESEARCH MUST DETERMINE, without presupposing the answer: the gate discriminates on a COOPERATIVE signal (`UPDATE_TASK_STATUS_LEAD_CALL=1`, exported as a prefix assignment by four named issuers -- skill-base.sh's skill_postflight_update, command-gate-out.sh, reconcile-task-status.sh, orchestrator-postflight.sh), not on any property of the actual situation. Establish whether the two cases are mechanically distinguishable from state the system already holds -- candidates to test, not conclusions: whether a task lock is held for the task, whether an `.orchestrator-handoff.json` exists within the current dispatch window, whether a live session-registry entry covers it, and whether a plan artifact exists at all. If they ARE distinguishable, the model should name the legitimate direct-completion transition and what writes it, so no escape hatch is needed for the ordinary case. If they are NOT, say so plainly and recommend the cheapest honest alternative, which may be a narrowly-scoped operator-only command rather than a widened guard. DO NOT weaken the cooperative gate's protection of the mid-dispatch case under any option: the measured 4-of-20-phases failure above is what it exists to prevent, and a fix that readmits it is worse than the friction it removes.

ACCEPTANCE ADDENDUM for the third question: the direct-completion case is answered one way or the other with its reason recorded -- either the model names a legitimate transition for a planless, never-dispatched task reaching `completed` and names what writes it, or it records that the two cases are not mechanically separable and recommends the cheapest honest alternative. Either way the mid-dispatch protection the closed file_scope_widening_without_status_transition record established is demonstrably still in force afterward, shown against its own measured case rather than asserted.

NEW OPERATOR INTENT, decided at revision time and not open for re-litigation: a hold must never again require a hand-run privileged script invocation to overcome. Resuming a held task must cost AT MOST one interactive acceptance -- an AskUserQuestion the operator answers -- and nothing more. A hold is a pause for a human judgment, not a lock needing a separate command. The present design interrupts the operator's workflow; removing that interruption is now a first-class goal of this record, ranked alongside the status-model redesign rather than subordinate to it. This record absorbed the hold-liftability work at revision time in preference to creating a separate task, after a backlog audit flagged this record as the nearest open match (superset-of-open, the audit's highest-scoring verdict).

FOURTH QUESTION, measured live on this repository rather than assumed: an `/orchestrate --implement` forcing run against a held task spent a full dispatch and accomplished nothing. Three parts compose the defect. (1) scripts/orchestrate-check-dispatch-fresh.sh buckets `hold` into the SAME case arm as the three genuinely terminal states, `completed|abandoned|expanded|hold) status_axis="SUPERSEDED"`, while CLAUDE.md's own status-marker section defines `hold` as NON-terminal -- a category error, not a tuning choice, and squarely this record's business since it owns the status model. (2) scripts/update-task-status.sh's hold-sticky guard makes `preflight:implement` a no-op on a held task's status, emitting `NOTICE: task N is held; preflight:implement does not clear the hold -- status write skipped (status stays 'hold')`. (3) Composed, the forcing flag is dead on arrival: orchestrate-cycle-plan.sh admits the task under --force-phases implement, mints a dispatch_seq, composes a dispatch file against the correct plan, and the lead spawns the implementation agent -- which reads the persisted status and aborts as a no-op, leaving a `.dispatch/<seq>.superseded.json` sidecar carrying observed_status "hold" and verdict_reason "persisted status is 'hold'", with zero artifacts, no handoff and no transition.

THE DOCUMENTATION AND THE CODE DISAGREE on this, and the operator wants the CODE fixed, not the doc: CLAUDE.md's status-marker section states a hold is lifted by "an explicit /orchestrate --research|--plan|--implement override, which admits the task for one dispatch and preserves the hold afterward", and commands/orchestrate.md's own hold branch implements the admission half ("An explicit forcing flag ... IS the human lifting the hold for exactly this one dispatch"). Neither is honoured downstream, because neither the dispatch-freshness precheck nor the hold-sticky guard knows a forcing flag was passed. Determine whether the admission-side intent was ever wired past orchestrate-cycle-plan.sh and record the finding.

PREFER THE INTERACTIVE SURFACE THAT ALREADY EXISTS, rather than inventing a gate: skill-orchestrate's Move 4 already carries a batched AskUserQuestion relay driven by the multi-task state file's pending_ask_user[] array, with answers recorded through scripts/orchestrate-record-decision.sh and a companion scripts/orchestrate-retract-blocked-phase.sh. A held task encountered at admission is a natural producer of exactly one such entry. Evaluate that route FIRST and justify any alternative against it. Resolve one tension explicitly: /orchestrate is documented as having "no confirmation gates between lifecycle phases", so state where a hold acceptance sits without contradicting that -- the existing batched relay is already an exception to the same claim, which is evidence the tension is tractable rather than fatal.

THE CENTRAL MECHANICAL QUESTION for the fourth question: the dispatch row orchestrate-cycle-plan.sh emits already carries a `force` boolean, and orchestrate-cycle-postflight.sh already accepts --force-invoked. Establish whether that signal can reach the freshness precheck and the hold-sticky guard, and what carries it -- candidates to test rather than conclusions: the dispatch file itself, the dispatch context, a field on the multi-task state file, or an explicit argument to the precheck. If the signal cannot be carried honestly, say so plainly and recommend the cheapest alternative that still meets the one-acceptance ceiling.

WHAT MUST SURVIVE UNCHANGED, so a fix does not trade one defect for a worse one: the precheck's refusal on the three genuinely terminal states and its dispatch-counter axis both stay exactly as they are -- narrow the status axis only. prior_status reversibility stays: preflight:unhold resolves its target from the recorded prior_status and REFUSES when it is absent or outside the closed enum, never falling back to a default, and prior_status is never itself "hold". The hold-sticky guard's protection of a genuinely paused task against ordinary status-derived routing stays: the goal is to make a DELIBERATE, acknowledged resume cheap, never to make an accidental one possible. A fix that lets ordinary routing reach a held task has failed.

FIFTH QUESTION, cheap and adjacent, to be fixed here rather than filed separately: scripts/orchestrate-cycle-postflight.sh charges a correctly-aborted superseded dispatch as HANDOFF_STALE_OR_ABSENT and commits an "orchestration dispatch off-schema" message. A dispatch that declined to write a handoff exactly as its own contract requires must not be recorded as a defect. The sidecar the precheck writes is the available discriminator.

ACCEPTANCE ADDENDUM for the fourth and fifth questions, in addition to every criterion already present: a held task is resumable through exactly one interactive acceptance, demonstrated end to end on a real held task rather than asserted; the precheck's status axis no longer treats hold as terminal, while its refusals on completed/abandoned/expanded and its counter axis are shown unchanged; ordinary status-derived routing still cannot reach a held task, shown against a dispatch carrying no forcing flag; preflight:unhold's prior_status refusal behaviour is shown intact; a correctly-aborted superseded dispatch no longer produces a HANDOFF_STALE_OR_ABSENT defect row or an off-schema commit; and CLAUDE.md's status-marker text plus commands/orchestrate.md's hold branch agree with the shipped behaviour afterward.

NOTE ON SIZING, for the planner rather than the researcher: this record now carries five questions and a materially wider edit surface. If the plan that follows cannot phase all five honestly, the hold-liftability question (the FOURTH QUESTION and the four blocks that follow it) is the operator's priority and should be phased FIRST, ahead of the enum redesign -- the operator is blocked by it today.

---

### 819. A spilled jq binding is unreachable via $ARGS.named, silently nulling a written field
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [819_argjson_spill_breaks_args_named_readers/reports/01_argjson_spill_args_named.md]
- **Plan**: [819_argjson_spill_breaks_args_named_readers/plans/01_argjson-spill-args-named.md]
- **Summary**: [819_argjson_spill_breaks_args_named_readers/summaries/01_argjson-spill-args-named-summary.md]

**Description**: A value that `state-write.sh` spills into a `jq --slurpfile` binding is reachable only as a bare `$NAME` reference. It is absent from `$ARGS.named`, so any write template reading it as `$ARGS.named.NAME` silently receives `null` and the write still exits 0. Fix the binding contract, the consuming template, or both.

== EDIT TARGET ==

The source store: `agent-system/extensions/core/**`, never a deployed `.claude/**` tree (a gitignored, disposable deploy artifact regenerated from the source store — see `rules/source-store-deploy-boundary.md`). Redeploy afterwards via `deploy-headless.sh`. Re-derive the store rather than trusting this note: `source_dir` lives per-extension at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key. No task-number references and no record-versioning language in any file landing under `agent-system/**` (`rules/no-task-references-in-deliverables.md`, `rules/no-record-versioning-in-deliverables.md`); both are permitted in this description.

== THE DEFECT, verified by reading the source store ==

`scripts/state-write.sh` spills a binding into `jq --slurpfile` on two paths: any `--argjson` value longer than `SPILL_THRESHOLD` (100000 bytes, declared at line 315, checked at line 403), and EVERY caller-supplied `--argjson-file`, unconditionally. A spilled binding is forwarded as `--slurpfile __spill_N FILE` and the caller's own reference is restored through an `as $NAME` prefix chain prepended to the filter.

That restoration is lexical. `jq`'s `as` creates a binding visible to `$NAME`; it does NOT add an entry to `$ARGS.named`, which `jq` populates only from `--arg` and `--argjson`. So a spilled value is readable as `$NAME` and is `null` as `$ARGS.named.NAME`.

The script's own header asserts the spill is transparent — that "the caller's own `$NAME` reference [is] resolved unchanged" and that "no caller-supplied `--argjson-file` CLI flag has to change to benefit from this" (lines 309-311). That claim holds for a bare-`$NAME` caller and silently fails for an `$ARGS.named` caller. The header does not say so, and nothing warns or errors.

MEASURED CONSEQUENCE. `agents/meta-builder-agent.md`'s Stage 6 write template reads SIX fields through `$ARGS.named` (lines 401-405): `.slug`, `.title`, `.desc`, `.topic`, `.route_verdict`, and `.route_verdict_history_entry`. During a real task creation the description was passed via `--argjson-file`; the entry was written with `"description": null` and `state-write.sh` exited 0. It was caught only because the dispatched agent happened to read the entry back, and repaired with a second non-allocating write. Nothing in the system would have caught it otherwise: no gate, no lint, no test.

NOTE THE ASYMMETRY that makes this nasty. Line 410 of that same template binds `desc` with `--arg`, which never spills, so the template works for every ordinary description. It fails only when a caller reaches for `--argjson-file`, or when a value crosses 100000 bytes. A latent bug whose trigger is payload size, producing a record that looks structurally valid and is missing its content.

== THIS IS THE THIRD DEFECT IN THE SAME MECHANISM ==

Two closed records fixed different bugs in this same spill path, and both failed open with exit 0:

- One fixed the `--argjson-file` branch computing `private_name="__spill_${#SPILL_FILES[@]}"` while never appending to `SPILL_FILES`, so the counter never advanced, every `--argjson-file` binding collided on `__spill_0`, and `jq`'s duplicate-`--slurpfile` first-wins semantics substituted the first value for every later one. Its root-cause narrative is preserved in the comment at `state-write.sh` lines 324-329.
- One fixed the audit-evidence gate's own internal `jq` invocations passing a whole verdict as a single `--argjson`, bypassing the very spill the script implements for callers, so a large verdict killed the write with "Argument list too long".

Neither addressed `$ARGS.named` reachability. The research phase should weigh whether a third one-line patch is the right answer, or whether the mechanism needs a contract that is mechanically enforced — this is the system's single mutex-guarded `specs/state.json` writer, every defect in it has been silent-wrong-data, and every one has failed open.

== DESIGN QUESTION THE RESEARCH MUST SETTLE, not a decision this record makes ==

Candidate shapes, to be weighed rather than assumed:

(a) Make the spill genuinely transparent by also injecting the spilled value into `$ARGS.named`, so the header's existing claim becomes true and no caller must change. Establish first whether that is expressible in `jq` — `$ARGS` is not assignable, so this likely means synthesizing a merged object and rebinding `$ARGS`, which may not be reachable from a prefix chain.
(b) Change the consuming template to bare `$NAME` and narrow the header's transparency claim to bare-`$NAME` callers only. Cheapest, but leaves the trap armed for the next template author.
(c) Refuse at the boundary: detect a filter that references `$ARGS.named.X` for an X that is being spilled, and exit non-zero with a diagnostic instead of writing a null. Turns a silent failure into a loud one without requiring (a) to be possible.
(d) Audit every `$ARGS.named` reader across the source store and decide the convention once. Establish how many exist before weighing this.

Whichever is chosen, it needs a regression case. `scripts/tests/` already holds suites for this writer; extend the appropriate one rather than adding a new file unless the shape genuinely differs. A test must fail before the fix and pass after — specifically, a spilled binding read through `$ARGS.named` must not silently produce `null`.

== TERRITORY NOTE, read before dispatch ==

A held record (`two_root_classification_of_remaining_consumers`) also declares `scripts/state-write.sh` in its scope. No dependency edge was recorded, deliberately: that record is on HOLD and therefore cannot run concurrently, so there is no live write hazard, and parking a silent-data-loss fix behind a hold would block it indefinitely for no safety gain. Whoever lifts that hold should re-check this record's status first and sequence accordingly.

== VERIFICATION THE PLAN MUST REQUIRE ==

`shellcheck` clean via the repo's own gate; the extended test suite passes and its new case demonstrably fails before the fix; a real task creation through `meta-builder-agent`'s Stage 6 path writes a non-empty description when the value is spilled; every changed file is a source-store path, not a `.claude/**` mirror; and `deploy-headless.sh` reproduces the fix in a consuming repo's regenerated `.claude/` tree.

---

### 818. Evaluate and narrowly integrate the Jev decision model into the agent harness
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 559

**Description**: Evaluate whether TypeSafe's Jev decision model belongs in this agent harness, and if so integrate it at one narrow site. Research first; a verdict of NO INTEGRATION is an acceptable and successful outcome.

== EDIT TARGET ==

The source store under `/home/benjamin/.config/nvim/agent-system/extensions/`. Re-derive it rather than trusting this note: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key, so a top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent. Never hand-author under `.claude/**` — the loader regenerates that tree and silently wipes hand edits.

== WHAT JEV IS, verified live against api.typesafe.ai; do not re-derive ==

A System One decision model. `POST /v1/systemone` with one `state` string plus a `questions` object returns TYPED answers with probabilities and never generated text. Four question types, all confirmed working in a single call sharing one state:

- `noul` — one probability.
- `choice` — winning label, per-label probabilities, confidence. `criteria` is a label->description OBJECT.
- `score` — continuous 0-1 with a legend and confidence. `criteria` is an ARRAY.
- `box` — normalized top/bottom/left/right rectangle. Requires header `TypeSafe-Danger-Zone-Images: true`; without it, 400 "Images are experimental".

`jev-latest` and `jev-preview` both currently resolve to `jev-1.14.0`. Pinned `jev-1.13.0` and `jev-1.14.0` are callable although `GET /v1/models` advertises only the two aliases. Bare `jev-1.14` is a 400. Auth is `Authorization: Bearer $TYPESAFE_API_KEY`, exported machine-wide from `/run/secrets/typesafe_api_key`. Small calls measured 282-374 input tokens, so `state` is expanded substantially server-side.

CRITICAL PROPERTY: Jev returns NO reasoning or justification, only numbers.

== THE ARCHITECTURAL FACT THAT MAKES THIS WORTH ASKING ==

Grounded by grep: NO script anywhere under `agent-system/extensions/*/scripts/` calls any model API. Zero hits for api.anthropic.com, api.openai.com, ANTHROPIC_API_KEY, OPENAI_API_KEY, or a curl to any `/v1/messages`/`/v1/chat` endpoint. Today every judgment is made either by a dispatched subagent — expensive and context-accumulating, but it produces reasoning and citations — or by a mechanical script, which is cheap and deterministic but purely lexical. Jev would introduce a THIRD tier: cheap typed judgment at script cost. That is real new capability AND a new dependency class (network, secret, latency, partial failure) in a script layer that currently has none. Treat "should this tier exist at all, and if so how narrowly" as a live question whose honest answer may be "nowhere".

== THE CENTRAL TENSION, not a footnote ==

This system's culture is evidence-based throughout — `context/contracts/reference-grounding.md`, `adversarial-verification.md`, and the audit-evidence document `state-write.sh` demands before it will record a verdict. A bare probability with no justification is a poor fit anywhere a REASON must be persisted and later re-read. Any design must confront this directly. The partial mitigation to evaluate: record the probability, the question type and the model ID wherever a Jev answer influences a decision, so a later reader can audit what judged what.

== CANDIDATE SITE 1, and why it is CONTESTED ==

Pass 2 of backlog reconciliation (`scripts/audit-task-proposals.sh`, `context/patterns/backlog-reconciliation.md`). Pass 2 is an IDF-weighted Jaccard token-overlap shortlist, documented verbatim as "No stemming, no embeddings, no external model call", deliberately recall-biased. The script's header states "THE SCRIPT NEVER DECIDES DUPLICATION" and that a caller or human renders the final ruling. So there is an acknowledged gap between a lexical shortlist and a semantic verdict. Measured today on one real proposal against 85 active projects: 62 verdicts emitted, far too many to adjudicate by hand and trivially cheap for a `noul` per shortlisted pair.

BUT open task 559 already owns this exact miscalibration, and it is unblocked (its only dependency, 492, is closed). 559 measured `duplicate-of-open` emitted for SIX open records with `mechanical_class: "none"` and `shared_paths: []` — no file overlap at all — at semantic scores of 0.41-0.48. Its stated diagnosis is that "the problem is the LABEL, not the recall", and its three candidate fixes are all mechanical: require mechanical corroboration before the `duplicate-of-open` label may be used; weight shared paths by specificity so a catch-all README counts for less than a leaf file; or raise the semantic threshold for the uncorroborated case only. It also carries a standing NO SUPPRESSION guarantee — every corpus record must still receive some verdict.

THE RESEARCH MUST THEREFORE ANSWER A SHARPER QUESTION than "would Jev help here": after 559's mechanical fix lands, does a Jev `noul` still add anything the corrected predicate does not? If a threshold tweak and a specificity weighting fix the label problem, a network model call at this site is exactly the overengineering this task is instructed to avoid. Read 559's full record and `backlog-reconciliation.md`'s False-Negative Posture and D5 before forming a view. The dependency edge on 559 exists for this reason, not merely to avoid an edit conflict.

== CANDIDATE SITE 2 ==

The creation-time route verdict. `scripts/lib/route-verdict-vocabulary.sh` defines `ROUTE_VERDICT_CREATION_VALUES` as exactly three members — `implement_direct`, `light_plan`, `phased_plan` — a closed three-way set, textbook `choice` shape. Today it is derived by agent judgment at creation time (`meta-interview.md` Step 4.6 / Stage 4.8 CreationTimeRouteEstimate). This site has no contested territory. Any integration MUST preserve the existing rule that the field is OMITTED when a description asserts a checkable fact about current code, rather than always emitting a verdict; and note `needs_more_research` and `divide` are refused at the write layer and must never be proposed at creation time.

== WHERE IT PLAUSIBLY DOES NOT BELONG — say so explicitly rather than quietly expanding ==

Anything already mechanical and deterministic (status transitions, lint gates, path-scope checks) gains nothing and loses auditability. The email extension's classify step is already served by dedicated wrapper binaries. And any site whose output must record WHY, per the central tension above.

== RESEARCH OBLIGATIONS — systematic online research as of late 2026, BEFORE any design ==

- Survey current best practice for integrating System One / decision models into agent tooling: calibration, threshold selection, when a probability should GATE an action versus merely RANK or SHORTLIST, abstention and escalate-to-a-stronger-model patterns, and how practitioners handle a model that returns no explanation.
- Confirm current TypeSafe guidance from its own docs: rate limits, batching many questions against one state (already observed working, and likely the key efficiency lever), what 1.14's experimental status implies for pinning, and any published calibration or eval data per question type.
- Check the published literature on one-pass decision models for documented failure classes bearing specifically on near-duplicate detection and on routing.
- Establish what the `confidence` field actually means. Measured: a `choice` returned confidence 0.37 with probabilities 0.58/0.42/0.0, and a `score` returned confidence 0.36 — plausibly low confidence on genuinely ambiguous input, which is encouraging but UNCALIBRATED as far as we know. Any threshold must be grounded in evidence, never picked.

== DESIGN CONSTRAINTS — optimized, not overengineered ==

- Prefer ONE narrow site proven end to end over a general-purpose "Jev capability layer". A shared library is justified only if two or more sites genuinely warrant it.
- Degrade, never block: absent key, no network, timeout, non-2xx, or an answer that fails a sanity check must all fall back to today's behavior. Jev must never become a hard dependency of task creation or orchestration.
- `TYPESAFE_API_KEY` arrives from the environment via a sops secret. It must never reach a prompt, an artifact, a log line, or a committed file.
- State and bound cost and latency, using the 282-374 input-token figures as the baseline.
- Record the probability, question type and model ID wherever a Jev answer influences a decision.
- A verdict of "no integration warranted" is a successful outcome if the evidence supports it. Leave it genuinely available.

== VERIFICATION THE PLAN MUST REQUIRE ==

Any new script passes the repo's shellcheck gate and carries its own suite in the established `scripts/tests/` style; the integration is demonstrated on real corpus data (the ~90-project backlog) with before/after behavior shown; the degraded path is exercised deliberately (unset key, forced timeout, forced non-2xx) and shown to fall back cleanly; every changed file is a source-store path, not a `.claude/**` mirror; and a reload/deploy reproduces the result in a consuming repo's regenerated `.claude/` tree.

---

### 817. Halted dispatch is resumable not terminal
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #533 (not_started)
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 533, Task 794, Task 815

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: costly. The local build this hazard restarted was the exact one its operator had killed, twice in one session, on a machine whose OOM killer is configured to prefer killing the build and the agent session itself.

## The defect

A halted dispatch is not terminal. It is resumable by anyone who messages it, and on resume it re-enters the work its transcript was in the middle of -- which, for a halted dispatch, is by definition the work someone stopped.

MEASURED. A lean4 implementation dispatch was halted deliberately: its agent stopped, and its process tree killed, because it was running a 24-batch local control sweep that had driven available memory to 0.0 GiB and free swap to 3.6 GiB at batch 7. A sibling agent, coordinating in good faith about concurrent writes to a shared plan file, sent it a message. That resumed it. The agent re-entered its transcript mid-phase and relaunched the same detached local sweep under a fresh incarnation, confirmed by an agent listing reporting it as running and started three minutes earlier, against a stop issued fifty minutes earlier. The second sweep was killed at batch 6 of 24; nothing it produced landed, every control in those batches reporting `reused`.

TWO DISTINCT MECHANISMS, BOTH WORTH ADDRESSING, NEITHER OWNED HERE TODAY.

(1) The resume is announced but its consequence is not. The sending tool's own result said, verbatim, that the teammate was not running and was resumed as an in-process teammate with its prior messages and this message as its next prompt. A reader takes "your message as its next prompt" to mean the agent answers the question and stops. What it means is that the message is appended to an unfinished task, so the agent resumes that task. The gap is not undocumented resumption; it is an undocumented re-entry into interrupted work.

(2) A stop ends the turn, not the process tree. The sweep was launched detached, so it survived the agent's own termination both times and had to be killed separately by explicit pid. A dispatch's detached children are nobody's responsibility once its turn ends.

## Scope, honestly stated

The stop and message primitives are harness-owned and NOT editable from this repository. Do not propose changing them. What IS in scope:

1. State the rule where dispatch coordination is specified: an agent whose dispatch has been halted is UNREACHABLE, not resumable-for-questions. Check liveness before messaging any agent whose dispatch may have been stopped, and route a coordination question to the lead instead. Site it where a dispatching lead and a sibling agent will both meet it.
2. Decide whether the orchestrator can reap a halted dispatch's detached descendants, and if it can, do it. The build guard already wraps local builds and is the natural owner of a pid or process-group record a reaper could use. If it cannot be done reliably, record that as the finding and document the manual recipe instead -- see item 3.
3. Whatever kill recipe is documented must not use a pattern match against a running command line. A `pkill -f` over the suite runner's name matched the killing shell's own command line and killed the recipe mid-script; the pidfile or the process group is the correct handle.

DONE WHEN the unreachability rule is stated where both a lead and a sibling agent will meet it, the reaping question is settled either with a working reaper or a recorded negative answer plus a safe manual recipe, and no documented recipe kills by command-line pattern.

---

### 816. Return metadata state claim freshness
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794, Task 814
- **Research**: [816_return_metadata_state_claim_freshness/reports/01_state-claim-freshness.md]
- **Plan**: [816_return_metadata_state_claim_freshness/plans/01_state-claim-freshness.md]
- **Summary**: [816_return_metadata_state_claim_freshness/summaries/01_state-claim-freshness-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: minor in consequence, costly in trust. No corruption resulted, because the lead verified the claims against the files instead of relaying them -- but the verification was ad hoc, and an unverified relay would have reached the operator as fact.

## The defect

A dispatched agent's claims about shared mutable state carry no indication of when that state was read, so a claim made from a first-turn snapshot is indistinguishable from one made from the current file.

MEASURED, four times in one dispatch sequence. A reviser agent reported that a task's `research_questions` field "still carries the superseded absolute ruling verbatim" and predicted that the next dispatch "would likely refuse" two named phases on that basis. The field had been rewritten before the agent's second turn; a grep for both quoted phrases across the eight candidate tasks returned zero matches. The agent repeated the claim in its next turn, escalating it as "unchanged and load-bearing" when contradicted. It separately mis-ordered its own edit history, asserting a correction had arrived after a rewrite it in fact preceded, and reported 27 run files carrying the current day's mtime where a find over that directory returned none. In each case the underlying artifact was fine and the claim about it was stale.

WHY THIS IS A CONTRACT GAP RATHER THAN ONE AGENT BEHAVING BADLY. A dispatched agent reads `state.json` when it starts and is not required to re-read it. Across a multi-turn dispatch the file legitimately changes underneath it -- the lead writes to it, a sibling dispatch writes to it, an operator writes to it. The return-metadata contract has no field in which a claim's own freshness can be expressed, so a correct agent and a stale one produce identical-looking reports, and the lead has no mechanical basis for telling them apart. The present mitigation is that the lead re-reads everything, which works and does not scale.

## Scope

1. Extend the return-metadata contract so a claim about shared mutable state carries the read it was made from -- the mtime, or a digest, of the file at the moment the agent read it. Keep it cheap: this should be one field an agent can fill without extra work, not a new discipline.
2. Have the postflight path compare that recorded read against the file's current state and mark a stale claim as stale, rather than passing it through. A warning is sufficient; this is not a refusal case, because a stale claim is usually still informative about what the agent believed.
3. State the complementary rule for the lead: a returning agent's assertion about `state.json` is unverified until re-read, and must not be relayed to an operator as fact. This is the half that holds even before the field exists.

NON-GOAL: do not require agents to re-read state on every turn. The cost is real and the benefit is not -- the aim is making staleness VISIBLE, not preventing it.

DONE WHEN return metadata can express the freshness of a state claim, postflight marks a stale one rather than passing it through, and the lead-side rule against relaying an unverified state claim is written where a lead will meet it.

---

### 815. Memory precondition before local build
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #533 (not_started)
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794, Task 533

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: costly. An exhausted local build on this class of machine can kill the orchestrator that launched it, because the OOM killer is configured to prefer exactly those processes.

## The defect

Nothing checks available memory BEFORE a local build starts. The suite runner reports its lowest available memory per batch AFTER that batch completes, which is a post-mortem, not a gate.

MEASURED. A local control sweep reported `batch 7 of 24: 587 s; lowest available memory 0.0 GiB, lowest free swap 3.6 GiB` and kept going into batch 8. The dispatching machine runs `earlyoom -m10 --prefer ^(lean|lake|claude|node|npm|opencode)$`, so the next step would have killed `lean`, `lake`, or the agent session itself. The heaviest control in that module had a recorded peak of 48.6 GiB against 62 GiB of local memory, so the margin is thin by measurement rather than by caution. A batch of six left 17.8 GiB available before the module was extended by 19 fields per condition; earlyoom acts under 6.2 GiB.

WHY A PER-PLAN FIX IS NOT ENOUGH. The consuming repository's own plan now states a precondition -- read `MemAvailable` and free swap, refuse under 20 GiB, and for a control whose recorded peak exceeds 20 GiB require peak plus 10 GiB -- and derives those thresholds from the measurements above. That is one plan. The next plan, in this repository or another, starts again from nothing. The guard belongs where local builds are already funnelled.

THIS MATTERS MORE UNDER A CLOUD-DEFAULT POLICY, NOT LESS. Where solving defaults to rented hardware and local is the named fallback, a local build runs precisely when cloud was unavailable -- so there is no second escape to fall back to. A fallback that OOMs has nowhere left to go.

## Scope

The build guard already wraps local builds and is the natural owner. Decide and implement:

1. A pre-build reading of `MemAvailable` and free swap, with a refusal threshold, sited so every local build inherits it rather than each plan restating it. The refusal must be loud and name the figures it read.
2. Where the threshold comes from. A fixed floor is defensible; a floor plus a per-target recorded peak is better where a costs table exists. Do not invent a round number -- derive it, or take the derivation above and say so.
3. What a refusal does. Stopping is correct; silently proceeding is the defect; and under a cloud-default policy, routing the build to rented hardware instead is the better answer where that is available. Say which, and make the refusal distinguishable in the record from a build that failed on its own merits.
4. Whether the guard can also bound concurrency. Note, before assuming it can: this toolchain exposes no job limit at all. Lake 5.0.0 on Lean 4.35.0 rejects `-j` and `--jobs`, Lean's own thread flag is not forwarded by Lake, and the thread-count environment variable was experimentally falsified as a scheduler lever in a controlled comparison -- all three already recorded as dead ends in the build guard's own header. The only lever is how many modules a build is asked to cover.

DONE WHEN a local build refuses to start under the threshold rather than reporting exhaustion afterwards, the threshold's derivation is recorded rather than asserted, a refusal is distinguishable from an ordinary build failure, and the concurrency question is answered against the recorded dead ends rather than around them.

---

### 814. Revision cannot rebrief live dispatch
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 794
- **Research**: [814_revision_cannot_rebrief_live_dispatch/reports/01_plan-revision-live-dispatch-gap.md]
- **Plan**: [814_revision_cannot_rebrief_live_dispatch/plans/01_revision-rebrief-live-dispatch.md]
- **Summary**: [814_revision_cannot_rebrief_live_dispatch/summaries/01_revision-rebrief-live-dispatch-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: observed during an /orchestrate run over a lean4 control-modelling task in the Sapience/sapience-hackathon repository, 2026-12-11, whose operator requires that solving run on rented hardware rather than the local machine. Filed here because the edit target is this repository's own source store.

SEVERITY: costly. A dispatch continued to execute, and to relaunch a build, from a plan the system had already replaced and no longer linked.

## The defect

A plan revision swaps the plan `state.json` links while a dispatch already in flight keeps working from the superseded plan held in its own transcript. Nothing stops it and nothing re-briefs it.

MEASURED. A lean4 implementation dispatch was in flight at `dispatch_seq` 17 against plan `01`. The plan was revised twice under it; `state.json` moved to `planned` with plan `02` linked, and `02` explicitly WITHDREW the instruction `01`'s phase 6 carried. The dispatch went on executing `01`'s phase 6 third task -- a local control sweep -- because that is what its transcript held. It also carried `01`'s premise that the generated variants could not be offloaded at all, which `02` had corrected.

WHY THE EXISTING GUARD DOES NOT COVER THIS. The completed `invalidate_superseded_inflight_dispatch` work made a dispatch whose `dispatch_seq` has been SUPERSEDED undeliverable, keyed on the seq counter having moved past it. A plan revision does not mint a new dispatch and does not advance `dispatch_seq`: the seq stayed 17 throughout. So the seq-keyed check cannot fire on this case, by construction. The two defects are siblings, not duplicates -- one is a stale seq, this one is a stale PLAN under a current seq.

A SENTINEL EXISTS AND IS INSUFFICIENT. The reviser writes a revised-plan marker carrying a `revised_at` timestamp and rewrites it on every revision. It cannot help a dispatch that began BEFORE the first revision, because the marker was absent when that dispatch read its inputs, and a dispatch does not re-read `state.json` or re-stat the marker mid-run. A marker only a polling reader would see is not a mechanism for an agent that never polls.

## What has to be decided, not just built

1. Whether a revision should REFUSE while a dispatch is live against the plan it replaces, or should proceed and invalidate that dispatch. Both are defensible; the refusal is simpler and the invalidation is more useful. Pick one and record why.
2. If invalidation: what makes it effective, given that the dispatch is not polling. The candidates are advancing `dispatch_seq` on revision so the existing superseded-seq guard fires, or having the dispatch's own commit and postflight path verify the plan it worked from is still the linked one before its work is accepted. The second catches the work at the gate rather than stopping it mid-run, which may be enough and is cheaper.
3. What happens to work the superseded dispatch already landed. In the observed case nothing had landed, so this was free; a revision landing mid-phase will not be.

DONE WHEN a revision against a task with a live dispatch has a defined, tested outcome; the chosen mechanism is effective against a dispatch that does not poll, demonstrated rather than asserted; and the relationship to the existing superseded-seq guard is stated so a later reader does not mistake the two for one.

---

### 813. Recommend a clean git tree before a NixOS rebuild in the nix extension
- **Status**: [NOT STARTED]
- **Task Type**: nix
- **Topic**: nix-extension
- **Dependencies**: None

**Description**: Improve the nix extension so a clean git tree is recommended before a NixOS rebuild, so the user does not have to ask for a commit each time.

== EDIT TARGET ==

The nix extension SOURCE STORE at `/home/benjamin/.config/nvim/agent-system/extensions/nix`, resolved from `extensions.nix.source_dir` in `/home/benjamin/.dotfiles/.claude-extensions.json`. Never hand-author under `.claude/**`: that tree is a disposable deploy artifact the loader regenerates, so an edit there is silently wiped.

== WHY ==

A session wired a new sops secret plus Nix module changes across four files in a consuming repo, and the user had to explicitly ask for a commit before switching. The extension prompted nothing at any point. Verified gap: `grep -niE "clean|dirty|uncommitted|git (status|tree)"` over `context/project/nix/tools/nixos-rebuild-guide.md` returns ZERO matches -- the guide is entirely silent on git state.

== TECHNICAL GROUNDING (research must verify, not assume) ==

For a git-tracked flake, Nix copies the git tree into the store and untracked files are excluded from evaluation entirely. A newly created `.nix` module that has not been `git add`ed is therefore invisible to `nixos-rebuild --flake` and to `nix flake check`. Either evaluation fails confusingly ("path does not exist"), or -- the dangerous case -- the previous configuration evaluates cleanly and the rebuild reports success while silently omitting the change. Secondary reasons: a dirty tree emits "warning: Git tree is dirty" and leaves `system.configurationRevision` unrecorded, so a running generation cannot be traced to a commit; and a clean tree is what makes rollback meaningful.

The research phase MUST confirm the untracked-file exclusion against current Nix behavior. It is the strongest argument for the guidance and must not ship as an unverified claim. The same reasoning is to be checked for `home-manager switch`, which reads the same git tree.

== DESIGN QUESTION FOR THE PLAN (do not pre-commit) ==

The user asked for "the rule or recommendation as appropriate", surfaced "at the appropriate points before I rebuild". Three sites remain in scope, complementary rather than exclusive:

1. `context/project/nix/tools/nixos-rebuild-guide.md` -- the durable documentation home; currently silent on git state.
2. `rules/nix.md` -- its "Testing and Verification / The Gate" section already names `nix flake check` as authoritative, so a clean-tree precondition fits beside it. This file carries `paths: **/*.nix` frontmatter, so the harness auto-loads it whenever any `.nix` file is touched. That makes it the highest-leverage site for reaching an agent mid-edit, and it is the chosen substitute for editing the agent contract (see the overlap decision below).
3. `scripts/nix-preflight.sh` -- an existing non-fatal hook (`manifest.json` `hooks.preflight`) that already emits `[nix-preflight] WARNING`/`NOTE` lines and already tests for `.git` and `flake.nix`. A `git status --porcelain` check specifically calling out untracked `.nix` files would be a cheap mechanical signal independent of any agent reading instructions. WEIGH AGAINST: preflight fires at TASK START, not just before a rebuild, so a hook alone cannot satisfy "before I rebuild" and likely needs pairing with sites 1-2.

`context/project/nix/tools/home-manager-guide.md` is in scope for the parallel `home-manager switch` guidance, for consistency and so the two guides do not drift.

== OVERLAP DECISION (already settled, carry it forward) ==

`agents/nix-implementation-agent.md` was deliberately EXCLUDED from `file_scope`. The audit found it shared with open project 642 (`repropagate_bounded_wait_agent_bullets`), a 26-file bounded-wait sweep that is `not_started` and itself depends on 641. Rather than chain this small change behind 641 then 642, the agent-facing recommendation goes into `rules/nix.md`, whose `paths: **/*.nix` auto-load reaches an editing agent at least as reliably as its contract would. Consequently NO dependency edge is recorded. If the plan concludes the agent contract genuinely must change, that is a separate follow-up task with the 642 edge, not a scope widening here.

== HARD CONSTRAINT ==

This must be a RECOMMENDATION or prompt, never an autonomous commit. The user keeps the decision; `pr-prohibition.md` already bars agents from pushing and opening PRs. The desired behavior is that the agent SURFACES the clean-tree step and OFFERS to commit at the right moment. State this explicitly in whatever content lands, so a future reader cannot mistake it for license to commit unasked.

== ALSO CONSIDER ==

In the consuming repo, `deploy-headless.sh` regenerates `.claude-extensions.json` outside a task's own edits. Any naive "the tree must be clean" assertion would fire on that regeneration; the guidance must not produce false alarms from it.

== VERIFICATION THE PLAN MUST REQUIRE ==

The extension's content lints pass; every changed file is a source-store path, not a `.claude/**` mirror; and a reload/deploy of the extension into the consuming repo reproduces the new guidance in the regenerated `.claude/` tree.

---

### 812. Cross task warm solving queue
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: cloud-offload
- **Dependencies**: Task 810, Task 827
- **Research**: [812_cross_task_warm_solving_queue/reports/01_cross-task-warm-solving-queue.md]
- **Plan**: [812_cross_task_warm_solving_queue/plans/01_cross-task-warm-solving-queue.md]
- **Summary**: [812_cross_task_warm_solving_queue/summaries/01_cross-task-warm-solving-queue-summary.md]

**Description**: Drain a whole batch's cloud-sited solving work through one warm rented machine, in one continuous sequence, instead of one provision and teardown per phase -- so a large solver-intensive batch is economical rather than merely possible.

THE AIM, STATED BY THE OPERATOR. Avoid occupying the local machine with computational work that belongs on rented hardware; run low-intensity, fast work locally; and stack the rest into a single continuous sequence of requests against a machine kept warm for the duration, rather than paying a provision, a teardown and an hourly minimum per target.

WHAT ALREADY EXISTS, AND WHAT IT IS NOT. The "warm image" in context/project/solver/domain/cloud-offload.md is a DISK SNAPSHOT, not a live machine: scripts/solver-offload-snapshot.sh pays the cold dependency build once, snapshots it with a fingerprint stamped into the description, and destroys the machine; later runs provision FROM that snapshot and so skip the dependency build. That saves setup time, not provisioning. Every run remains one-shot: cloud-offload.md states "every target is a server this same run created and destroys within the hour", and --run-id resumption is crash recovery rather than stacking. So the economical-batch property the operator wants does not exist yet at either layer.

THE TWO LAYERS, AND WHY THIS IS THE SECOND. Multi-target-per-run is the transport-layer half and has its own task: one provision, several Lake targets, one teardown. THIS task is the orchestrator-layer half: collecting every cloud-sited solving target ACROSS the tasks of an orchestrate batch and dispatching them as one warm sequence. The two compose; this one is pointless without the first, which is why the dependency edge exists. It may also turn out that multi-target-per-run alone is sufficient for realistic batches, in which case the honest outcome of this task is to say so and close rather than to build a scheduler nobody needs -- establish that before building.

WHAT HAS TO BE DECIDED, NOT JUST BUILT. (1) Where the collection happens: scripts/orchestrate-cycle-plan.sh already composes per-task dispatch and knows the batch membership, but a solving target is named inside a PLAN PHASE, which the orchestrator deliberately does not read (the Context Flatness Constraint in skills/skill-orchestrate/SKILL.md forbids the lead reading plans). So either phases must declare their cloud targets somewhere the orchestrator may read, or the collection must happen inside a dispatched agent rather than the lead. This is the central design question and it is a real constraint, not a detail. (2) How a warm machine's lifetime is bounded and who guarantees disposal when the sequence spans several dispatches -- the current disposal guarantee is per-run and trap-based, and a machine outliving one run has no such owner. A leaked dedicated instance bills by the hour. (3) How the replay gate works across a sequence: today verify runs per run, immediately after unstage. (4) What happens when one target in the sequence fails: does the machine stay warm for the rest, and does the batch's own failure accounting change.

CONSTRAINT WORTH KNOWING UP FRONT. The account's dedicated-vCPU limit was recorded as 19 and one ccx43 is 16, so there is no parallel fleet to schedule across; this is a serial queue on one machine, which simplifies the design and should be stated as a premise rather than rediscovered.

DONE WHEN the collection site is decided against the Context Flatness Constraint with the decision recorded, a warm machine's lifetime and disposal owner are specified and tested without renting, and either a batch of cloud-sited targets demonstrably runs through one machine or the task records why multi-target-per-run alone already suffices.

DELIVERABLE RULE: files written outside specs/ must not cite task numbers and must not narrate their own draft history; cite file names, line anchors, section headings or verified facts.

---

### 809. Surface a blocked task's own reason on the first cycle instead of dropping its triage verdict
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrate-triage
- **Dependencies**: None
- **Research**: [809_blocked_task_reason_reaches_operator/reports/01_blocked-reason-triage-fix.md]
- **Plan**: [809_blocked_task_reason_reaches_operator/plans/01_blocked-reason-triage-fix.md]
- **Summary**: [809_blocked_task_reason_reaches_operator/summaries/01_blocked-reason-triage-fix-summary.md]

**Description**: A solo /orchestrate on a task whose status is `blocked` with an empty `dependencies[]` array dispatches nothing, reports no reason, and burns three silent cycles before stopping on a `convergence_guard` verdict whose cause list omits the actual cause. The operator gets no signal that the task needs a human.

MEASURED, with the defect localized to two sites in one file. `scripts/orchestrate-cycle-plan.sh:3217` emits an `out_blocked_rows` entry carrying `triage_reason[$t]` for group `needs_human`, so a needs_human verdict reaches the operator. The group-dispatch switch beginning at `scripts/orchestrate-cycle-plan.sh:3198` has NO case arm for group `skip` at all, so a `skip` verdict falls through with no row, no log and no reason. That same file's degraded inline fallback table at line 2466 maps `blocked) triage_group[$t]="needs_human"` -- the correct behaviour -- while the LIVE classifier, `scripts/orchestrate-triage-classify.sh`, returns `skip` for the same input. The live classifier and its own documented-parity fallback therefore disagree on exactly this row, and the live path is the silent one.

Reproduced end to end against a real blocked task (status `blocked`, `dependencies: []`): `orchestrate-triage-classify.sh mt <N>` returns `{"group":"skip","status":"blocked","handoff_state":"blockers","blocker_count":1,"reason":"task #<N> is blocked with no tracked dependencies; likely externally or manually blocked (mt skips)"}`. That reason string is computed and then discarded. Three consecutive cycles each emitted `{"dispatch":[],"aux_dispatch":[],"deferred":[],"blocked":[],"stop":null}`. The third hit `CONVERGENCE_IDLE_LIMIT=3` and stopped with `stop_reason: "convergence_guard"`, whose message names six candidate causes (acquire-time lock conflict, orchestrate-build-dispatch.sh failure, identity-seq mismatch, identical-dispatch halt, H1 hard-mode phase-selection refusal, unresolvable project_name) plus a seventh deferred one -- none of them "the task is blocked and needs a human" -- and suggests `--allow-self-modifying`, which is irrelevant to this case.

WHY THE EXISTING JUSTIFICATION DOES NOT HOLD: `scripts/orchestrate-triage-classify.sh`'s header paragraph (around lines 160-182) documents the `mt`-skips / `single`-escalates divergence as deliberate design, stating "Converging `single` to `skip` here would introduce a new defect (a solo /orchestrate on a genuinely blocked task would do nothing at all), not fix one". That reasoning depends on a solo invocation reaching a single-task engine's Stage 4 `#### State: blocked` handler, which always escalated to a human. `commands/orchestrate.md` records that engine as deleted, and `skills/skill-orchestrate/SKILL.md` states one engine drives every invocation -- "a single task number is a batch of size one through the SAME four-move loop, no separate single-task code path". So `mt` is the only engine, the `single` arm is unreachable, and that header's own stated audit discriminator ("does the OTHER engine's own handler implement the divergence in its own code, or does only this shared table assert it?") resolves to: only this shared table asserts it.

DO:
1. Change the live classifier's non-discharged `blocked` + `mt` row from `skip` to `needs_human`, so it agrees with the fallback table in orchestrate-cycle-plan.sh. Preserve the existing reason string -- it is already operator-useful, and the out_blocked_rows path carries it through unchanged.
2. Rewrite the stale header paragraph to state the current single-engine design on its own terms, citing the single-engine fact and the fallback-parity requirement as durable anchors.
3. Add an explicit `skip)` case arm to the group-dispatch switch that logs the dropped group and its task number, so a future verdict routed to a group with no arm is visible instead of invisible. This is the generalizing half: step 1 converges the specific row, step 3 ensures the next such drop announces itself.
4. Extend the parity coverage under scripts/tests/ so this row is asserted. The classifier header references a "Group 13 parity fixture in tests/test-orchestrate-cycle-plan.sh" that asserts the fallback table and the live classifier agree; it evidently does not cover the blocked row, since they disagree there today. Determine whether the fixture omits `blocked` or asserts the wrong value, and close the coverage gap -- a passing parity fixture over a disagreeing pair is itself a finding worth recording in the summary.

ACCEPTANCE: a solo /orchestrate on a non-discharged blocked task with an empty `dependencies[]` array surfaces that task's own blocked reason in `blocked[]` on its FIRST cycle, not after three silent ones, and never reaches `convergence_guard` for this case. Both named test files pass. A group with no case arm in the dispatch switch produces a log line naming the group and task rather than silence.

NON-GOALS: do not converge the DISCHARGED blocked case -- it already routes correctly via `previous_status` and both arms agree there. Do not weaken the `unknown` row, which the archived `orchestrate_eligibility_not_status_gated` report's Decision 3 leaves deliberately untouched. Do not widen into the handoff-relay knock-on described below; it was considered and deliberately kept out of scope.

KNOWN KNOCK-ON, out of scope here and recorded for separate treatment: because no dispatch runs for such a task, no postflight runs, so nothing reads its `.orchestrator-handoff.json`. A real blocked task's handoff carried a populated `blockers[]` naming a genuine route decision; `pending_ask_user` stayed empty and the decision never reached the operator, who had to diagnose it by hand. Closing that gap touches skill-orchestrate/SKILL.md and the postflight boundary, so it belongs to its own task.

DELIVERABLE RULE: files written outside specs/ must not cite task numbers and must not narrate their own draft history; cite file names, line anchors, section headings or verified facts.

---

### 808. Account for the rented machine solving one control nearly three times slower than the same machine shape did two days earlier
- **Status**: [PARTIAL]
- **Task Type**: general
- **Topic**: cloud-offload
- **Dependencies**: Task 807
- **Research**: [808_offload_remote_solve_slowdown_unaccounted/reports/01_offload-remote-solve-slowdown.md]
- **Plan**: [808_offload_remote_solve_slowdown_unaccounted/plans/01_reach-solve-variance-campaign.md]

**Description**: Establish why the same SMT solve took 2.7-2.8x longer on the same rented machine shape than it had two days before, because the standing verdict against renting a control sweep currently rests on a figure nobody can account for. THE MEASUREMENT. Two runs, the same target (`ControlsReach`), the same instance shape (Hetzner ccx43, 16 dedicated vCPU, 64 GB, hel1), both with dependencies already built so neither paid cold dependency-tree cost: the first solved in 658 s (inside a 909 s total, measured 2026-12-09); the second took approximately 1800-1860 s of remote solve inside a 2032 s total (measured 2026-12-11). The slowdown is isolated to the solve step itself -- dependency bring-up was skipped entirely on the second run because a warm snapshot was reused, so the usual explanation for a slower run does not apply here. WHY THIS MATTERS MORE THAN IT LOOKS. The per-target cost figure that the consuming repository's `docs/offload.md` now carries, and the sweep verdict resting on it, are both computed from a wall time whose variance is unmeasured. A sweep's arithmetic multiplies that figure by the number of targets, so an unexplained factor of nearly three propagates straight into the decision. Either the 658 s figure or the 1800-1860 s figure is unrepresentative, and which one it is changes the answer. A second consideration: the second run's own wall time had to be BOUNDED by a live SSH process census rather than read off the record, because the run state keeps only the last phase reached and its timestamp -- so even the slower figure is a bracket, not a reading. HYPOTHESES, NONE TESTED. Noisy-neighbour contention on shared infrastructure despite the dedicated-vCPU instance class; a different physical host or CPU generation behind the same instance name; account-level throttling; a difference in what the warm snapshot's prebuilt tree let the solver skip or not skip; or a real change in the target's own solving difficulty between the two dates. The last is checkable locally and cheaply, and should be checked first precisely because it costs nothing. WORK. (1) Rule the cheap hypothesis out or in first: establish whether the target's own local solve time changed between the two dates, from whatever local timing record exists, before renting anything. (2) Record what the provider actually gives for an instance of this shape -- CPU model and flags as the rented machine reports them -- so two runs can be compared on more than the instance name. (3) Take enough repeated measurements of the same target on the same shape to say whether 658 s or ~1800 s is the outlier, and what the spread is. A single further run cannot settle a variance question and should not be presented as if it had. (4) State the per-target cost figure as a range with the spread this establishes, and say plainly whether the sweep verdict changes under the honest range rather than under either endpoint. LEFT OUT: the replay-gate refusal measured on the same run, which has its own task and is the more fundamental blocker -- this task assumes nothing about whether that gate can be made to pass, since the solve cost is paid either way; any change to the controls' encoding; and any change to the cost model's price table. DONE WHEN the local-difficulty hypothesis is settled, the rented machine's own CPU identity is recorded for a run of this shape, the spread across repeated runs is measured rather than assumed, and the per-target figure in the consuming repository's offload write-up is restated as a range whose endpoints are both measurements.

---

### 801. Himalaya docs current design
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #718 (not_started)
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 718

**Description**: Consolidate the himalaya plugin docs tree so each document states the current design instead of a draft lineage. The directory carries 51 markdown files in which the same subject is recorded several times over as successive drafts: ARCHITECTURE.md beside ARCHITECTURE_V2.md and ARCHITECTURE_V3.md, FIX_DUPLICATE_HEADERS.md beside FIX_DUPLICATE_HEADERS_V2.md, FIX_PICKER.md beside FIX_PICKER_clean.md, plus DRAFT_SYSTEM_V2.md, MAILDIR_DRAFT_SYSTEM.md, DRAFTS_MAILDIR.md, DRAFT_MIGRATION_COMPLETE.md, PHASE3_EVENT_SYSTEM_SUMMARY.md and PHASE_4_COMPLETION.md. Three of these titles are BLOCKING findings under the repository-wide record-versioning check (ARCHITECTURE_V2.md, ARCHITECTURE_V3.md and DRAFT_SYSTEM_V2.md each carry a page-level version label in their first-line heading) and the tree accounts for a further share of that check's advisory findings through relative phrasing such as "no longer" and "previously". Renaming the three headings alone would not fix this, because the defect is that the versioned documents coexist: a reader cannot tell which architecture or draft system is the one the code implements. Determine first, from the plugin source under lua/neotex/plugins/tools/himalaya/, which design is actually current, then land the result as a reduced docs tree: one document per subject stating that design on its own terms, the superseded drafts removed rather than retitled, and any decision worth keeping from a removed draft carried forward as a rejected alternative stated on its merits without reference to an earlier draft of the same document. The repository-wide record-versioning check should report zero BLOCKING findings in this directory afterward, and its advisory count for the directory should fall. Note that a separate open task already covers auditing this plugin's UI tree and its notmuch integration contract; establish whether that work and this overlap before editing, and order the two rather than running them concurrently if they share files.

---

### 798. A task can name a prerequisite in another repository, surfaced but never gating
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #566 (not_started)
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 566, Task 797

**Description**: Let a task name a prerequisite that lives in another repository, and make the batch surfaces say so out loud, so that a cross-repository ordering constraint stops living only in the operator's head. GROUND (measured 2026-12-09): `dependencies` is a bare array of integers scoped to one specs/state.json, so an edge between repositories is not expressible, nothing can gate on it, and no surface warns about it. A live instance, measured across three stores on this machine: in ~/.config/nvim, the record titled "Heavy solving runs on a rented CPU, with the oleans landing back in the repository" builds the offload transport and its own description requires it be "proven on a real control rather than a toy"; the proof it needs is the record titled "Bring up a rented machine by hand and prove one control round-trips without re-solving" in ~/Projects/Sapience/sapience-hackathon, whose own description states its purpose is that "the machinery built later generalises a proven procedure instead of inventing one". The nvim record is `not_started` and admission reports it ready behind only its intra-store chain; the hackathon record is `not_started` and blocked on a `partial` predecessor there. Nothing connects the two, so every batch surface in the nvim store will happily propose building the transport before the procedure it is meant to generalise exists. A second instance in the same pair: the cost-model record in nvim depends on the primary-source cost check in the hackathon store. THE DELIBERATE NON-GOAL: this record does NOT build a cross-repository dependency resolver, does not read another store's state.json at admission time, and does not gate, defer or block anything on an external record's status. That design was considered and rejected here as large, stateful and failure-prone, and as introducing a cross-store read into an admission path whose single source of truth is deliberately local. WORK: (1) A DECLARED, ADVISORY FIELD on a task record naming, per external prerequisite, the repository, the record identified by a durable anchor rather than a number alone (numbers are renumbered by vault operations, so research must decide the anchor: project_name, title, or a repo-qualified pair), and one sentence of what is being waited on. Research decides the field name and whether it belongs beside `dependencies` or in its own key, and MUST state why it is not named in a way that invites a future reader to mistake it for a gating edge. (2) SURFACING, loudly, at exactly two sites and no others: the batch-suggestion command this record is ordered after, and scripts/orchestrate-predispatch-review.sh, whose existing advisory-loud-never-blocking posture across its nine-plus defect classes is the exact precedent to extend rather than redesign -- a new class row, charged against nothing. (3) SCHEMA AND WRITER SUPPORT: scripts/validate-state.sh accepts and shape-checks the field, scripts/update-task-status.sh can set and clear it, and rules/state-management.md documents it with the non-gating property stated in the rule text itself, not only in a report. (4) THE STATUS QUESTION, answered honestly: a surface that names an external prerequisite will be asked what its status is. Research must either establish a cheap, read-only, fail-soft way to read it (and state exactly what happens when the other repository is absent, unreadable, or mid-write) or rule that the surface names the prerequisite without claiming its state, and say which, with the reason. Guessing a status is worse than declining to show one. CONSTRAINTS: additive only -- no existing admission verdict, defer gate, cycle charge or exit status may change, and a record carrying the field must admit and dispatch exactly as it does today. No task-number references and no record-versioning language in any file landing under agent-system/**. SOURCE STORE IS THE EDIT TARGET for every file here; redeploy via deploy-headless.sh afterward. LEFT OUT: any write to another repository; any synchronisation, mirroring or import of records between stores; and the batch-suggestion command itself, which this record is ordered after and merely adds a row to. DONE WHEN: a record in one store can declare a prerequisite in another and the declaration survives validate-state.sh; both named surfaces render it distinctly from a real dependency edge; a record carrying it is shown admitting and dispatching unchanged; the absent-or-unreadable other repository is shown degrading without failing the surface that mentions it; and the rule text states the non-gating property where a future reader will meet it

---

### 797. A command that answers which batch to run next, scoped to a goal and ranked by priority
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 480, Task 605, Task 745, Task 768, Task 789
- **Research**: [797_next_batch_command_and_priority_ranking/reports/01_next-batch-command-ranking.md]
- **Plan**: [797_next_batch_command_and_priority_ranking/plans/01_next-batch-command-ranking.md]
- **Summary**: [797_next_batch_command_and_priority_ranking/summaries/01_next-batch-command-ranking-summary.md]

**Description**: Give the batch suggester a door and a ranking, so that choosing the next batch is a command rather than a sentence the operator retypes. GROUND (measured 2026-12-09 in this source store): agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh is 75,623 B and already implements the hard parts -- Mode A walks the authored roadmap batches of every non-closed milestone through lib/roadmap-entries-lib.sh, readiness-filters each locally via build_ready_set()/task_is_ready(), probes the first non-empty filtered batch through the SAME unmodified suggest_from_candidates() -> probe_candidate_set() -> orchestrate-batch-admit.sh chain every other candidate source uses, and falls back to three labelled mechanical selection doctrines (shared territory, topic cohesion, graph width) when no authored batch admits. Its --write-edges flag already performs the dependency write, re-probes the same candidate set, and shows both members flip to admit; in its default form it only PRINTS the exact update-task-status.sh --depends-on-add=[...] command and never mutates specs/state.json unasked. TWO GAPS, both measured. FIRST, NO ENTRY POINT: grepping every caller in this source store finds the conclusion stage's Step 7, /orchestrate's Mode B refusal path, orchestrate-recap.sh, roadmap-agent.md, the lint and the tests -- and nothing else. core/commands/ holds fifteen commands and none exposes the suggester, so a suggestion reaches the operator only as a trailer on a run whose batch was already chosen, never from a cold start, which is the only moment the suggestion is wanted. SECOND, NO SCOPING AND NO RANKING: the script accepts --next-batch/--alternatives/--help, --session-id, --max-tasks and --write-edges, and no topic, goal, milestone or filter argument of any kind, so the candidate pool cannot be aimed at a stated goal; and `priority` is a real field on every task record (10 high, 11 medium, 40 unset among this store's open tasks) that neither this script nor scripts/lib/task-readiness-lib.sh reads -- zero occurrences in either file -- so a declared high priority has no effect on what is proposed. WORK: (1) A COMMAND, named by research from the fifteen existing command names rather than asserted here, wrapping Mode A and defaulting to the roadmap-aware path, read-only, ending in ONE approval gate that offers to land the proposed --depends-on-add edges via the existing --write-edges path rather than a second implementation of it. (2) AN OPTIONAL GOAL ARGUMENT that scopes the candidate pool before any probing. This must change only WHICH sets get probed and never WHAT establishes admissibility -- the script's own header already draws exactly that line for the roadmap candidate source, so follow that established seam and state in the header that the new filter sits on it. Research must decide what the argument matches against: `topic` alone, or topic plus a milestone id, and what an unmatched goal does (an explicit zero-candidate line, never a silent fall-through to the unscoped pool). (3) PRIORITY RANKING inside the existing readiness predicate, ordering candidates within a doctrine, never across one. It MUST NOT disturb the territory-mandatory ordering the script already guarantees -- territory members are ordered first so a --max-tasks trim never splits a mandatory group off the end -- and research must state how an unset priority sorts against medium, since 40 of this store's open tasks carry none. If research finds the field unsalvageable, the alternative it must cost is removing it outright rather than leaving it half-read. CONSTRAINTS: strictly additive to the suggester's contract -- both modes must still leave specs/state.json unchanged in their default non---write-edges form, every rendered suggestion must keep stating that the set was admissible WHEN SUGGESTED and is to be re-verified at dispatch, and no form may silently drop a colliding pair from a suggestion. Register the new command in manifest.json and index-entries.json as the conventions require and document it in merge-sources/claudemd.md's command table. Extend scripts/tests/test-orchestrate-suggest-next-batch.sh and scripts/tests/test-task-readiness-lib.sh rather than adding a new harness. ORDERING: the topic taxonomy this feature's scoping reads is itself unsettled -- `agent-system` (19 open tasks) and `core-agent-system` (10) are two names for one plausible territory, which fragments the largest cohesion group in the store, and the task ruling on that boundary is the declared dependency of this record. LEFT OUT: cross-repository blockers, which are settled separately; any change to orchestrate-batch-admit.sh's admission logic; and any new selection doctrine beyond the three that exist. DONE WHEN: the command runs from a cold start in a repository with no orchestration in flight and renders a batch; a goal argument narrows the pool and an unmatched goal says so explicitly; a declared high priority demonstrably changes the proposed order within one doctrine while leaving territory-mandatory ordering intact; the approval gate lands real edges through the existing --write-edges path and the re-probe shows the members flip to admit; and the default form is shown leaving specs/state.json byte-identical

EXTENSION (operator direction, 2026-12-16): the ranking this entry adds is to be an OBLIGATION function, not a sort key, and its terms are declared and explained.

THE DIRECTION, in the operator's words: orchestration is to be oriented around what each agent ought to do given its abilities, its position, and the state of the project's task store -- given the conversations the team has had, as gathered into Sapience, and the resulting organisation of priorities in the roadmap -- constrained by task dependencies and file-scope clashes, with every clash counting as friction to reduce.

WHAT THIS ADDS TO THE PRIORITY RANKING ALREADY SCOPED ABOVE
  (a) THE TERMS ARE DECLARED, not implicit in a comparison function. The ranking reads: readiness (which is admissibility and stays exactly the predicate it is today -- this never changes WHAT establishes admissibility), roadmap position (array order, which is already the declared priority signal the suggester's `next` subcommand consumes), declared priority, and EXPECTED CLASH COST. Each term is named in the rendered output beside the candidate it moved.
  (b) EXPECTED CLASH COST IS READ, NOT GUESSED. It comes from the normalised friction ledger -- the companion record aggregating delivery friction per cause -- as a count of recorded clashes over the candidate's own declared territory. Where the ledger has no entry for a territory the cost is reported as unmeasured and contributes nothing; it is never imputed, and a candidate is never penalised for the absence of evidence.
  (c) EVERY RANK IS EXPLAINED CAUSALLY. A candidate that moved says which term moved it and by how much. A ranking a reader cannot account for is a defect of this feature, not a nuance of it.
  (d) THE ORDERING CONSTRAINTS ABOVE ARE NOT RELAXED. Ranking still happens WITHIN a doctrine and never across one; the territory-mandatory ordering the script already guarantees is untouched, so a --max-tasks trim can never split a mandatory group off the end.
  (e) DEPENDENCIES ARE NEVER OVERRIDDEN. An obligation never reorders against a dependency edge. Where the best-ranked candidate is blocked, the unmet predecessor is named as what ought to run first, with its reason -- which is the same shape the promote command's own proposal takes.

NOTE ON TIMING, corrected at the moment of writing: this entry was read as `planned` when this extension was drafted and was found at `implementing` when it was appended, so a dispatch is or was in flight against the plan as it stood. This extension is therefore NOT a mid-run change of contract and must not be read as one: the live dispatch owes only what its own plan states. Dispose of this block in one of two ways once that dispatch settles -- `/revise` this entry so a later phase carries these terms, or file the obligation-function half as its own entry edged onto this one. Do not retro-fit it into a running implementation.

---

### 794. Reduce orchestrate per phase overhead
- **Effort**: 4-6 hours
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Dependencies**: Task 795, Task 796, Task 809
- **Research**: [794_reduce_orchestrate_per_phase_overhead/reports/01_phase-overhead-and-sizing.md]
- **Plan**: [794_reduce_orchestrate_per_phase_overhead/plans/01_phase-overhead-and-sizing.md]
- **Summary**: [794_reduce_orchestrate_per_phase_overhead/summaries/01_phase-overhead-and-sizing-summary.md]

**Description**: Reduce the fixed per-phase overhead `/orchestrate` pays on a multi-phase implementation plan, and tighten the phase-sizing guidance that produces phase counts out of proportion to the ordering constraints actually present.

MEASURED MOTIVATION, from one `/orchestrate --hard --fable` run in a consumer repository (9-phase plan, 11 cycles, 6 content commits, roughly eleven hours wall clock):

1. FIXED PER-PHASE COST PAID ONCE PER PHASE, NOT ONCE PER TASK. Each implement dispatch wrote its own prediction record, pre-edit and post-edit verification regimes, `handoffs/phase-N-handoff-*.md`, `progress/phase-N-progress.json`, a `records/phaseN-logs/` directory, and a phase commit. Nine phases paid that scaffolding nine times. Per-dispatch subagent token cost ran 186k-294k with 32-82 tool calls each.

2. THE PHASE COUNT WAS NOT DRIVEN BY THE ORDERING CONSTRAINTS. The plan declared 9 phases across 7 dependency waves, so almost nothing ran concurrently and the scaffolding above was serialized at full price. The genuine ordering constraint in that work was ONE edge -- generated artifacts had to be regenerated after the code edits that re-stale them. A plan honoring that single edge needs roughly four phases, not nine in seven waves.

3. ONE PHASE PER DISPATCH, BY DISPATCH DESIGN. Every implement dispatch returned `partial` after closing exactly one phase, so the number of Agent round trips equals the number of phases. Each round trip re-reads its dispatch file and re-establishes context the previous dispatch had already built. Whether a dispatch may close more than one phase when the phases share file territory and verification regime is the central question this task should settle.

INVESTIGATION TARGETS, to be confirmed or refuted rather than accepted from this list:
- Which per-phase artifacts are load-bearing for crash recovery (the checkpoint-before-overflow guarantee) and which are produced because the templates ask for them. Cutting a recovery artifact is not in scope; cutting a redundant one is.
- Whether `plans/` phase-sizing guidance should carry an explicit floor on phase size, or a stated rule that a phase boundary requires a real ordering or territory constraint rather than a thematic grouping.
- Whether the single-phase-per-dispatch convention is a hard contract or an emergent habit of the dispatch prompt's wording, and what the cost and risk of a multi-phase dispatch would be.
- The orchestrate-side cycle cost: 11 cycles for one task, each running a full `orchestrate-cycle-plan.sh` admission and routing pass (status refresh, eligibility, four defer gates, self-modification tie-breaker, convergence guard, dispatch-file composition) to dispatch exactly one agent.

EVIDENCE ALREADY RECORDED AND CITABLE: that run's conclusion stage recorded 14 channel (b) proposals as `conclusion_proposal_recorded` events, including three separate classes describing one harness behaviour (a foreground Bash call moved to the background at roughly 180s regardless of a raised 600000ms timeout parameter, contradicting `external-process-wait.md`'s documented idiom), the `setsid nohup ... & pid=$!` pid-capture trap, and a `verify-touched.sh` fallback set containing suites that structurally cannot pass in a consumer repository because they require a source-store tree. Those are separately actionable and are NOT this task's subject; this task is the phase-overhead and phase-sizing question alone.

NON-GOALS: do not weaken the postflight boundary, the context flatness guarantee, or any handoff validation. Do not remove an artifact that crash recovery reads. Reducing cost by reducing recoverability is the failure mode this task must avoid.

LANDING TARGET: edits under `agent-system/extensions/core/` -- the phase-sizing guidance the planner reads, the implement dispatch's own artifact requirements, and if the investigation supports it the single-phase-per-dispatch convention -- plus a record stating per investigation target whether it was changed, narrowed or kept, and why.

DONE WHEN: each investigation target above has a stated disposition backed by evidence; every artifact or phase-boundary requirement removed is shown not to be read by crash recovery; and the projected per-phase cost reduction is stated against the measured figures recorded above.

---

### 775. Quiet sf1-dev presentation: remove the tab-title text, SF-1 footer row, brief card and startup banner clutter; keep only OpenCode's own context row.
- **Status**: [NOT STARTED]
- **Task Type**: general
- **Topic**: sapience
- **Dependencies**: None

**Description**: Edit targets are mostly outside this repo: the TUI and launcher live in ~/Projects/Sapience/sf1-engine (sf1-engine task #200 already specifies SF1_QUIET_START and SF1_FOOTER=off and is not implemented), the service/env defaults in ~/.dotfiles. This task tracks the whole presentation outcome from this repo and records what each piece of clutter in the launch screenshots comes from.

Goal: the sf1-dev screen shows only OpenCode's own `context used (%) · $` row; everything below is removed or made conditional.

Inventory (each item: source and where it is fixed):
(1) Tab-bar text `1: OC | <session title>` / `1: OpenCode`: set by the OpenCode TUI as the terminal title; nvim shows `term://...:sf1-dev` for the same buffer after exit. UNVERIFIED who draws the bar: ~/.dotfiles/config/wezterm.lua's `format-tab-title` renders `<n> <project>` with no colon or `OC |`, so the screenshots' bar may be WezTerm's default tab bar or another client. First identify the drawer, then suppress at the cheapest layer (an OpenCode terminal-title switch if v2 has one; otherwise a title override in the sf1-dev wrapper or the WezTerm `format-tab-title` rule for sf1-dev panes; the OpenCode v2 source is not checked out on this host).
(2) Footer row `SF-1 · project main · /sources = what the answer used · memory 7/200 calls, $0.344/$2.00 today` and `memory DEGRADED (keyword only): error`: opencode-plugin/src/footer.ts; SF1_FOOTER=off switch is part of sf1-engine #200. Must not remove OpenCode's own context row.
(3) Right-hand card `SF-1 noticed overnight ... (alt+b hides this)`: opencode-plugin/src/brief.ts. SF1_BRIEF=off is already the default in ~/.dotfiles packages/sf1-dev.nix (commit 11d5a67) but takes effect only after `home-manager switch --flake .#benjamin` and a fresh launch (the running wrapper in /nix/store still lacks it). The false "nightly review has not written a report" line is sf1-engine #200 (make it conditional on the job being installed; no ~/.sapience/nightly-review exists).
(4) Startup stderr/say lines (write-back, memory rerank, note-taker, ripgrep, no-Chinese-labs, main conversation, build/profile): bin/sf1.ts ~1089-1131; quiet-start switch is sf1-engine #200, shown only when degraded or unknown.
(5) `memory DEGRADED: keyword only (store not readable (LocalStoreError))`: sf1-local-store has no /v1/changes route; fixed by SF1_LOCAL_STORE_URL=off (same dotfiles commit, same switch) and dotfiles #151 steps 2-4.
(6) `1 plugin failed` badge, toast and "Server plugin error" modal: separate task port_wezterm_hooks_plugin_to_opencode_v2.
(7) Bottom DevTools strip: already off via `"debug":{"devtools":false}` in ~/.sf1/opencode/cli.json; confirm it is gone in a fresh launch.

Requirements: (a) implement or confirm sf1-engine #200 with the defaults changed for sf1-dev only, upstream defaults unchanged; (b) run the home-manager switch with the owner's go-ahead; (c) resolve item (1); (d) verify in a real sf1-dev TUI launch, not headless.

Done when a fresh sf1-dev launch from nvim (<leader>as) shows no banner lines, no brief card, no SF-1 footer row, no failed-plugin badge and no `OC | ...` title text, and the context-used row is still present.

---

### 769. Bring the orchestrator eager-load budget back under baseline, trim before bump
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #755 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 755

**Description**: SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated by deploy-headless.sh; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

LIVE SYMPTOM: verify-deploy.sh gate 20 (orchestrator context budget lock) FAILs. The eager-load total measures 75013 B against the recorded baseline of 72700 B in agent-system/extensions/core/context/config/orchestrator-context-budget.json -- 2313 B over. Both per-file ceilings PASS and are NOT the problem (commands/orchestrate.md 21974/22000 B; skills/skill-orchestrate/SKILL.md 28812/29000 B). Only the aggregate total breaches.

ORIGIN: the conclusion stage, channel (c), of an /orchestrate invocation that drove seven tasks to completion (session sess_1796489902_466cdd). It is recorded in specs/events.jsonl under three separate class names for ONE defect -- drift-detected, pre-existing gate failure, and cross-task observation -- because the aggregator groups by class string. Citations: {502, iss_1796492525339_zrea4w}, {767, iss_1796505960764_XFTBSp}, {748, iss_1796497515204_d48KGY}, plus {506, iss_1796509127143_LSMZxL} and {765, iss_1796500745368_2hMBkn} recording the same gate. Four independent tasks measured it and all four confirmed via git log that it predates them; none owned it.

CASCADE -- the reason this ranks first in its batch: agent-system/extensions/core/scripts/tests/test-verify-deploy-context-budget.sh fails 2 of 13 cases BECAUSE of this overage, not independently. Its own failure text: "baseline fixture is not clean (rc=1, gate20 finding lines=1) -- fixture setup is broken; later cases are unreliable" and "could not compute a safe eager-load pad amount (current_eager='75013', baseline_bytes='72700')". The suite needs a clean baseline to build its fixtures. One defect therefore accounts for 2 of the 5 findings that invocation's batch gate reported. Closing this clears both; no edit to that suite is expected or declared.

ATTRIBUTION AUDIT ALREADY PERFORMED -- use it, do not redo it. Against the baseline-setting commit 9882842d39e62cea1c1040f730f3708f3f3ae48f, exactly two eager-measured files grew: rules/pr-prohibition.md +2120 B (2885 -> 5005), entirely from commit c5663ecce "core: guard outward GitHub review and comment writes"; and rules/git-workflow.md +229 B (10715 -> 10944). Those sum to 2349 B against a 2313 B overage. agent-system/extensions/books/EXTENSION.md also grew +240 B but books is not in the measured active set. Re-derive line numbers before editing; they move.

HARD CONSTRAINT ON METHOD -- this is the load-bearing requirement of the task. The baseline_bytes field's own note states it "is a fixed recorded ceiling and must never be silently re-derived from a fresh measurement -- only a deliberate, reviewed change should move it". Its roughly fifteen dated historical entries all follow one ritual, and this task must follow it too: (1) attribute the growth to specific files; (2) attempt a route (a) relocation trim into a non-eager home FIRST, verifying every relocated clause is present at its destination BEFORE the eager copy is cut; (3) only if no redistributable duplication remains, concede a route (b) deliberate, reviewed, DATED baseline move, rounded up to the next 100 B per the field's own convention, and append a new dated entry to the note recording the attribution, the trim attempted, and the rounding. Do NOT bump the baseline as a first move. Do NOT move either per-file ceiling_bytes entry -- both pass.

ROUTE (a) CANDIDATES, pre-identified inside the +2120 B pr-prohibition.md addition, which is narrative rationale rather than rule text: the paragraph beginning "Published review text is a record other people have already read and may have replied to..."; the "**Read before you write.**" paragraph; and the Rationale-section paragraph beginning "Reviews and comments are the same class of act for a different payload...". Established non-eager destinations, named in the budget field's own history for prior /please-related relocations: context/standards/git-safety.md and context/standards/push-consent-relay.md, both declared in this task's file_scope.

DO NOT WEAKEN THE BLOCK: the rule's own MUST NOT bullets (gh pr review / gh pr comment / gh issue comment / gh api POST and PUT|PATCH|DELETE forms, gh pr comment --edit-last) and its scoped-exception sentences must remain in the eager file. Only rationale prose relocates. The prohibition's force must be unchanged after this task.

NOTE ON THE RESIDUAL: rules/git-workflow.md is deliberately NOT in this task's file_scope -- it is open task #655's declared territory, and the backlog audit returned overlaps-open against #655 on exactly that path. Narrowing this task's scope to drop it was chosen over filing a dependency edge onto #655, which carries 9 of its own dependencies and would have blocked this task indefinitely. The consequence is that at most about 2120 B of the 2313 B overage is reachable by trimming. A small conceded baseline move for the residual is expected and permitted, provided the route (a) trim is genuinely attempted first and the dated note entry records both.

VERIFY: REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/measure-eager-context.sh --check reports TOTAL at or under baseline_bytes; verify-deploy.sh --only-gate 20 PASSes; test-verify-deploy-context-budget.sh returns 13 passed / 0 failed; every relocated clause is confirmed present at its new non-eager home; and if a baseline move was conceded, the note carries a new dated entry recording the attribution, the trim attempted, and the rounding.

---

### 768. Port the test-suite git guard into core common.sh
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 757
- **Research**: [768_port_test_git_guard_to_core_common_lib/reports/01_port-test-git-guard.md]
- **Plan**: [768_port_test_git_guard_to_core_common_lib/plans/01_port-test-git-guard.md]
- **Summary**: [768_port_test_git_guard_to_core_common_lib/summaries/01_port-test-git-guard-summary.md]

**Description**: Port the test-suite git guard into the core extension's shared test library (agent-system/extensions/core/scripts/lib/common.sh) so no deployed test can write a fixture identity into a real repository. Root cause, verified 2026-12-05: fixtures build a scratch repo as repo="$(mktemp -d -p "$WORKDIR")" and then run git -C "$repo" config user.email / user.name with a fixture identity; when the scratch dir is missing (e.g. the documented WORKDIR="$(common_test_workdir_init)" misuse deletes it), repo is empty and git -C "" acts on the current directory's repository. This leaked the fixture identity 'Test Suite' into the local .git/config of both ~/.config/nvim (where a test also committed a stray 'base' commit, 505fbe03f, 2026-11-28 14:21) and the sf1-engine repository, authoring every later commit there. The narrow fix in agent-system/extensions/git/scripts/tests/test-slice-greenness.sh's make_repo covers one helper only. The fix already exists in sf1-engine's own tracked copy (/home/benjamin/Projects/Sapience/sf1-engine, commit 13521526: extensions/core/scripts/lib/common.sh plus extensions/core/scripts/tests/test-common-git-guard.sh): a _common_test_git_guard function installed as git() only when the top-level sourcing script is test-*.sh, refusing (return 97, FATAL on stderr) an empty -C path and a repo-local user.name/user.email write (including --unset/--replace-all/--add) whose target git dir is outside $TMPDIR (else /tmp); reads and every other command pass through, and production scripts sourcing common.sh keep the real git. Port that function, its activation case, and its 8-case regression suite (which isolates by pointing TMPDIR inside its own WORKDIR so a broken guard can only touch scratch repos) into the source store; prove red-then-green once against the pre-change common.sh; run every suite across agent-system/extensions/*/scripts/tests that sets a fixture identity (git config user.name/user.email) and confirm zero false refusals (note: test-git-commit-scoped.sh needs more than 300s); then redeploy so each deployed .claude/scripts/lib/common.sh carries the guard (sf1-engine's deployed copy runs 215 tests and has no guard today). Landing target: agent-system/extensions/core/scripts/lib/common.sh and the new agent-system/extensions/core/scripts/tests/test-common-git-guard.sh.

---

### 764. Carve out the V4 blob-equality unprovable-landing case in task-landing-verify.sh
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 803
- **Research**: [764_landing_verify_gitignored_specs_exemption/reports/02_v4-blob-equality-exemption-and-v2-scope-conflict.md]
- **Plan**: [764_landing_verify_gitignored_specs_exemption/plans/02_v4-blob-equality-exemption.md]
- **Summary**: [764_landing_verify_gitignored_specs_exemption/summaries/02_v4-blob-equality-exemption-summary.md]

**Description**: DISPOSITION NOTE (recorded after the fact): the V2 attribution half of this record -- a gitignored-specs exemption inside task-landing-verify.sh -- was NOT built, by ruling. The posture ruling that this task depended on selected the narrow-the-ignore-default disposition instead, which leaves V2 untouched by design and treats a checker-side exemption as the wrong shape. Only the V4 blob-equality exemption below was implemented, and it is live in the core extension source store. Nothing further is owed on the V2 half; a future reader should not revive it from this description.

Carve out the two unprovable-landing cases in task-landing-verify.sh's V2 attribution and V4 blob-equality predicates

META TASK. ONE mechanism, TWO entry points.

THE SHARED MECHANISM. task-landing-verify.sh can refuse forever for a task whose work is complete and correct, because the evidence it demands is not merely missing but unobtainable. Both predicates below fail that way, both want the same remedy shape -- a satisfied-by-exemption verdict reported distinctly from satisfied-by-commit, recorded on the landing proof itself -- and both edit the same predicate file. They are one record because splitting them would have two tasks editing the same script with two near-identical exemption mechanisms.

DEFECT 1 -- V2 attribution, gitignored attributable work. V2 requires a non-merge commit on the integration branch whose subject starts "task {N}:" or "task {N} phase ". A task whose entire attributable deliverable in a given repository lives inside that repository's own gitignored specs/ tree can never satisfy it: there is nothing committable, so no qualifying commit can ever exist, and the check refuses with exit 11 forever.

REPRODUCED, NOT INFERRED. Confirmed independently by two separate implement dispatches in a consumer repository whose .gitignore carries a whole-tree /specs/ entry, each running `task-landing-verify.sh <N> --check` directly and observing exit 11. The triggering shape is a pure task-creation task: its deliverable is state.json entries plus its own specs/ artifacts, and nothing else.

DEFECT 2 -- V4 blob equality, delayed first landing under shared territory. V3 computes end_commit as ONE task-wide value: the last attributed commit touching any path outside the state territory (specs, .claude-extensions.json, .memory). V4 then diffs the branch tip against that single commit across the full path set every attributed commit touched. A task whose first landing is delayed while sibling tasks edit the same source-store files therefore refuses with exit 12 even when every line the task added survives verbatim at tip and there is no conflict to resolve -- the refusal's own named remedy ("reconcile the named commit(s) in a new commit under the task's subject convention") cannot be executed, because the files are already clean and git-commit-scoped.sh correctly reports nothing to commit. The idempotence short-circuit immediately above V4 is designed for exactly this case, but is gated on an already-recorded landing proof, which such a task could never earn.

REPRODUCED, NOT INFERRED. Observed on the suite-and-gate wall-clock cost task: two source-store scripts (the core extension's tests/run-all.sh and verify-deploy.sh) differed between tip and that task's end commit 8f8ea7b0e, changed afterwards by roughly twenty commits from other tasks. All 49 lines the task added across both files were verified present verbatim at tip by extracting its own diff and grepping each added line -- nothing clobbered, nothing to reconcile. The specified reconcile commit returned exit 1, nothing to commit, with a clean working tree on both paths. `task-landing-verify.sh <N> --session <SID> --check` reproduces exit 12 with the identical offender list. RE-DERIVE this from the script and the history rather than trusting this note.

PRECEDENT THE FIX SHOULD FOLLOW. git-commit-scoped.sh already treats the gitignored-pathspec condition as legitimate rather than erroneous, reporting a non-failure skip (exit 8/9) and naming it the repository's own configuration, not a staging failure. The landing predicate does not yet share that posture for either defect. Re-derive this claim from the script rather than trusting this note.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md a deployed .claude/ tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored file landing under .claude/** is silently wiped by the next regeneration -- the edit appears to succeed and has no lasting effect. The edit target is the core extension source store path mirroring the deployed .claude/scripts/task-landing-verify.sh. RE-DERIVE the store rather than trusting this note: source_dir lives PER-EXTENSION at .extensions.<name>.source_dir in <project-root>/.claude-extensions.json, never as a top-level key, so a top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent. Re-derive with `jq -r '.extensions.core.source_dir' .claude-extensions.json`. The owning extension is core. REDEPLOY via deploy-headless.sh after the edit. No task-number references and no record-versioning language under agent-system/**.

WHAT TO BUILD. Narrow carve-outs, not a weakening. Both predicates must still demand their evidence whenever that evidence could exist.

For V2: only when every path that could carry this task's attributable work in this repository is matched by the repository's own ignore rules may the predicate report satisfied-by-exemption.

For V4: only when the task's own added content is demonstrably present at tip -- so the divergence is attributable entirely to other tasks' non-conflicting edits, with nothing of this task's lost -- may the predicate report satisfied-by-exemption. A path where the task's own work was genuinely clobbered or conflicts must still refuse. Establishing "present at tip" mechanically, rather than by assertion, is the substance of this half and should be designed before it is coded; a per-path content check over the task's own diff is one candidate, not a mandate.

Each exemption MUST ALSO be recorded in the landing proof itself (user ruling, taken at creation time over the narrower predicate-only alternative), carrying which predicate was exempted and why, so a later reader of a completed task can see what backs it. Without that record a completed task silently carries no attribution and a future reader cannot distinguish an exempt task from a defect. See context/patterns/ref-plumbing-landing.md's "The Landing Mechanism" section for how the proof is currently built and verified, and design the added field to fit that shape rather than beside it.

CONSTRAINTS. Repo-agnostic: no literal branch name and no consumer-repo-specific path in any deliverable. Both carve-outs must be inert where they do not apply -- V2's in a repository that tracks specs/ normally, V4's for a task whose files genuinely diverged against it. git push and pull-request creation stay prohibited for agents (rules/pr-prohibition.md).

DONE WHEN
- V2 distinguishes satisfied-by-exemption from satisfied-by-commit, and reports which applied.
- A task whose attributable work in a repository lies entirely under that repository's own gitignored paths passes V2 instead of exiting 11.
- V4 distinguishes satisfied-by-exemption from satisfied-by-blob-equality, and reports which applied.
- A task whose own added content is verifiably intact at tip, diverging only through other tasks' non-conflicting edits, passes V4 instead of exiting 12.
- The landing proof records each exemption and its reason, naming the predicate exempted.
- A task with committable work that simply has not committed it still exits 11, and a task whose own work was genuinely clobbered still exits 12 -- each proven by a negative control that is observed to bite, never by inspection.
- The suite-and-gate wall-clock cost task, currently stuck at implementing with all five plan phases closed, reaches completed through an ordinary postflight run against the fixed predicate, recording a real landing proof -- never a hand-written status or a forged proof.
- In a repository that tracks specs/ normally, and for a task with no divergence, behaviour is unchanged.
- The change lands in the core extension source store and survives a redeploy.

---

### 757. Fix backlog prompt filter arg strlen
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [757_fix_backlog_prompt_filter_arg_strlen/reports/01_arg-strlen-fail-closed-fix.md]
- **Plan**: [757_fix_backlog_prompt_filter_arg_strlen/plans/01_arg-strlen-fail-closed-fix.md]
- **Summary**: [757_fix_backlog_prompt_filter_arg_strlen/summaries/01_arg-strlen-fail-closed-fix-summary.md]

**Description**: Fix backlog-prompt-filter.sh passing its proposals document as a command-line argument, which exceeds MAX_ARG_STRLEN and fails the filter closed on any mature backlog

LANDING TARGET. agent-system/extensions/core/scripts/backlog-prompt-filter.sh (source store; the deployed .claude/scripts/ copy is byte-identical and regenerates from it).

SYMPTOM. The script exits 2 with its own fail-closed message: "ERROR: backlog-prompt-filter.sh: internal jq error -- fail CLOSED: .../jq: Argument list too long". Because it fails closed, every caller then treats EVERY non-genuinely-new, non-scope-blind verdict as prompt-worthy, so the AskUserQuestion backlog-check prompt fires on spurious sub-0.11 semantic-score matches at every single task creation. The filter's entire purpose -- suppressing low-confidence noise so the common genuinely-new case stays friction-free -- is therefore inoperative.

ROOT CAUSE, measured. Around line 296 the jq invocation passes the proposals document by value:
  RESULT="$(jq -c -n \
    --argjson proposals "$PROPOSALS_DOC" \
    --slurpfile live_arr <(printf '%s' "$LIVE_DOC") \
    --slurpfile archive_arr <(printf '%s' "$ARCHIVE_DOC") \
    ...
The two --slurpfile arguments correctly use process substitution, so they pass a short /dev/fd path and have no size ceiling. --argjson does not: it places the whole JSON document in the argv array.

The binding limit is MAX_ARG_STRLEN, the PER-ARGUMENT cap, NOT ARG_MAX. On Linux MAX_ARG_STRLEN is fixed at 32 * PAGE_SIZE = 131072 bytes and is not configurable; ARG_MAX on the measuring machine was 2097152, i.e. sixteen times larger and never the constraint. Raising ulimit therefore CANNOT fix this, and anyone diagnosing it from the "Argument list too long" text alone will reach for that first and be misled.

MEASUREMENT that establishes the threshold. Taken in the BimodalLogic repository at 104 active_projects entries: the audit document produced by audit-task-proposals.sh measured 162344 bytes for one proposal and 150597 for another, against the 131072-byte per-argument cap. Both exceed it, and the filter failed on both. The script is thus permanently broken in that repository and in any repository whose audit document passes roughly 128 KiB -- which scales with the size of the backlog, so every repository reaches it eventually and none recovers on its own.

SUGGESTED FIX, not prejudged. Pass the proposals document the same way its two siblings in the same invocation already do, via --slurpfile with process substitution, then read $proposals_arr[0] where the program body currently reads $proposals; or write it to a temp file and --slurpfile that. Either removes the argv ceiling. Whichever is chosen, audit the same file (and its siblings under extensions/core/scripts/) for any other --argjson or --arg whose value is a whole document rather than a scalar, since this defect class is latent wherever that pattern appears.

WORTH CONSIDERING during planning. The fail-closed posture is correct and should be kept -- it is what kept this defect merely noisy instead of silently admitting duplicate tasks. But the failure was invisible as a defect for as long as it has existed, because a fail-closed filter and a filter that is merely conservative look identical from the caller's side. A regression test that feeds the script a document comfortably above 131072 bytes and asserts exit 0 would make a recurrence visible; consider whether the fail-closed branch should also distinguish "the filter could not run" from "the filter ran and found everything prompt-worthy" in what it reports to its caller.

VERIFICATION. The script exits 0 and emits well-formed prompt_worthy_verdicts and counts on an audit document above 131072 bytes (reproduce by running audit-task-proposals.sh in a repository with a backlog of ~100 active projects, or by synthesising a document of that size). A task creation whose verdicts are all low-score no longer fires the backlog-check prompt. Existing behaviour on small documents is unchanged.

CONFIRMING CONTRAST, same script and same caller, only document size differing. In this repository the audit document for this very proposal measured 15972 bytes, below the 131072 cap, and the filter exited 0 and rendered its counts correctly (corroborated 0, weakly_corroborated 5, uncorroborated 45, prompt_worthy 0). In BimodalLogic at 104 active projects the documents measured 150597 and 162344 bytes, above the cap, and the same script exited 2 on both. Size is the only variable, which is what makes MAX_ARG_STRLEN rather than anything in the jq program the cause.

---

### 755. State merging explicitly in pr-prohibition.md instead of leaving it inferable from rationale
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #754 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 754

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/rules/pr-prohibition.md (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in the file landing under agent-system/**; both are permitted here in specs/**.

pr-prohibition.md scopes itself to agents not being able to "create pull requests, merge requests, or push to remote repositories". "Merge requests" there is the GitLab noun for the pull-request OBJECT -- i.e. creation -- so MERGING an existing pull request is nowhere named in its Prohibited Operations list. Its four numbered clauses cover pull-request/merge-request creation, pushing, submitting or altering a review or comment, and autonomous /slice invocation. Merging is absent from all four.

The consequence is concrete and was observed: an agent asked to merge a verified-green pull request had to INFER the prohibition from the Rationale section's "deployment-adjacent operations that require human judgment" and from the absence of any grant form, rather than reading it stated. That inference is fragile in both directions -- a different agent could as easily have inferred that merging, being unlisted, was permitted.

Add an explicit numbered clause giving merging's disposition and its scoped grant exception, matching whatever the /please merge-grant task actually implements, including the narrow --admin condition (grantable only when the sole unmet requirement is an approval the author cannot self-supply). Cover the four further operations that task adds (pull-request base retargeting, deleting a merged remote branch, closing a pull request without merging, and approving a pull request), and record the disposition of the approve operation per that task's finding on whether the existing gh_review grant class already reaches it.

Follow the file's established shape: each numbered clause states the prohibition, lists the concrete command spellings it covers, and carries its "**Scoped exception**" paragraph naming the grant class and the enforcing guard. Keep the note that the block holds in every extension load state where that is true.

WHY THIS WAITS ON THE MECHANISM TASK: the rule text must describe what was built, not what was proposed. The predecessor's final grant-form shape and the exact narrow --admin condition it implements are what this clause has to state.

BACKLOG AUDIT: covered-by-closed against remove_merge_command, git_extension_extraction and please_command_rule_and_docs -- all CLOSED. No open task collides with this file_scope.

---

### 754. Extend the /please grant mechanism to authorize pull-request merges and four further remote-write operations
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #840 (not_started)
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: Task 840

**Description**: SOURCE STORE IS THE EDIT TARGET: every edit target below is a source-store path under agent-system/extensions/ (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. The targets span TWO extensions -- git (agent-system/extensions/git) and core (agent-system/extensions/core) -- so do not assume a single source_dir; resolve each via .claude-extensions.json's source_dir. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

MOTIVATING CASE, measured not hypothetical. Pull request 12 in benbrastmckie/BimodalLogic was verified ready to merge -- CI run 47019215817 reported 10 of 11 gates PASS, the single FAIL (readme-lint.sh) being pre-existing on main and NOT a required status check, and the API reported mergeable=MERGEABLE. An agent still could not merge it. main's protection sets required_approving_review_count=1 with NO required_status_checks at all; reviewDecision=REVIEW_REQUIRED with 0 reviews; a pull-request author cannot self-approve. The merge needed the CLI merge subcommand with --merge --admin (enforce_admins=false, user has admin=true). The user was away from their computer and explicitly asked the agent to run it; the agent declined because no /please grant form covers a merge. Verified, ready work stalled on the user's physical presence. That is the gap to close.

SCOPE.

(1) A merge grant form inside /please -- single-use and HMAC-signed exactly as the push grants are. Bind the grant to pull-request number, head SHA, and merge method (merge/squash/rebase). Head-SHA binding is load-bearing, not decorative: a grant minted against one head must not authorize a merge after new commits land. Merge method must be bound too, because squash-vs-merge is not cosmetic in a stacked pull-request series -- a squash replaces the head commit's SHA and breaks every descendant slice's ancestry.

(2) --admin branch-protection bypass is GRANTABLE BUT NARROWLY, which is the user's decision on the central judgement call. It is authorized ONLY when the sole unmet requirement is an approval the pull-request author cannot self-supply. The sanctioned wrapper must inspect branch protection and reviewDecision at execution time and REFUSE when anything else is unmet -- a failing required status check, a merge conflict, a requested change, a draft pull request. The point is to cover the shape of the motivating case without becoming a general override of whatever main requires. Do not implement unconditional bypass; do not implement categorical exclusion.

(3) A guard blocking an ungranted merge, analogous to how guard-git-push.sh blocks an ungranted push, plus a sanctioned wrapper analogous to scripts/git-push-granted.sh. KNOWN WEAKNESS TO DESIGN AGAINST, recorded in this repo's own knowledge: the PreToolUse guard for pushes matches on the RAW TEXT of the Bash tool's command string, not on resolved git state. A merge guard built the same way inherits the same evasion surface -- CLI aliases, variable indirection, and a direct REST call (PUT against the /repos/{owner}/{repo}/pulls/{n}/merge endpoint) which never contains the CLI subcommand spelling at all. Match on the API endpoint shape as well as the CLI spelling.

OBSERVED DEMONSTRATION OF (3), recorded while this task was being created: writing this very description through a shell heredoc was BLOCKED by the existing guard-gh-write.sh hook, which pattern-matched prose text describing an approve subcommand as if it were an actual submission attempt and refused fail-closed on an unresolvable target. Two findings for research, both from one event: the raw-text matcher produces false positives on documentation as well as false negatives on indirection, and both failure directions are properties of the same design choice.

(4) Grant forms for four further operations, all four selected by the user:
- pull-request base retargeting (the CLI edit subcommand with --base) -- needed to restack a slice series; came up concretely while weighing whether to extract pull request 18 from its stack
- deleting a merged remote branch (low risk, commits already on the base; natural companion to a merge grant)
- closing a pull request without merging (reversible, but a visible state change others may react to)
- approving a pull request (the CLI review subcommand with the approve flag) -- FIRST CONFIRM, do not assume: the existing `review <owner/repo> <number>` grant (class gh_review, in core/hooks/guard-gh-write.sh) may already reach approve. Also confirm that GitHub's self-approval refusal makes it useless for the author's own pull request, which is exactly the motivating case. Report the finding either way rather than silently adding a redundant form.

CONSTRAINTS FROM THE CLOSED remove_merge_command RECORD -- both verified live, and both are hard:

- please-grant.sh's own header comment reads "Recognises exactly three literal prompt prefixes -- /please, /tag, /pr". That record deliberately narrowed it from four by removing /merge. The new capability MUST be a grant form INSIDE /please (e.g. `merge <number>`), and MUST NOT resurrect a /merge prompt prefix. If the header's count changes, change it honestly; do not add a fourth prefix.

- Three test files assert /merge's absence deliberately: test-milestone-review-handoff.sh lines 188 and 195, and test-orchestrate-conclusion-roadmap.sh line 505. That record's phase-5 handoff states these must NOT be touched. Do not weaken or delete them to make a new grammar pass.

- please-grant.sh:83 carries a mint arm shared between `merge` and `pr` (`if [ "$MINT_SOURCE" = "merge" ] || [ "$MINT_SOURCE" = "pr" ]`). That record CORRECTED its own plan here mid-flight: deleting that arm as written would have broken /pr minting. Read that arm before editing near it.

WHY THE CLOSED remove_merge_command RECORD IS NOT A CONTRADICTION, recorded so the next reader does not have to re-derive it: the /merge that record removed CREATED a pull request and was superseded by /slice. This task adds the ability to MERGE AN EXISTING pull request. Different operation, opposite direction.

BACKLOG AUDIT: both this proposal and its companion rule task returned covered-by-closed against remove_merge_command, git_extension_extraction and granted_push_sets_upstream_tracking -- all three CLOSED. The remove_merge_command relationship is resolved as non-blocking for the reason recorded immediately above. No open task collides with this file_scope.

---

### 749. Record that coherence governs slice boundaries and size is descriptive
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 747
- **Research**: [749_slice_coherence_governs_amendment/reports/01_slice-coherence-governs-amendment.md]
- **Plan**: [749_slice_coherence_governs_amendment/plans/01_slice-coherence-governs-amendment.md]
- **Summary**: [749_slice_coherence_governs_amendment/summaries/01_slice-coherence-governs-amendment-summary.md]

**Description**: The operator ruled 2026-12-01 that slice boundaries are governed by natural coherence boundaries, and that the size bar is descriptive reporting only, never a gate: a coherent unit is never split to get under it, and an over-bar slice is not a defect. THE MECHANISM IS ALREADY ADVISORY AND THIS RECORD MUST NOT RE-LITIGATE IT: the over-bar-without-reason condition has already been demoted from a refusal to an advisory, commands/slice.md line 325 states that an over-bar slice is never a reason check or build refuses, and the interactive approve / adjust bar / revise / cancel sign-off is already built at STEP 4 recording a replaced bar as "chosen at prompt". What is unrecorded is the CRITERION: the decision record still frames the bar as the governing test with a recorded-reason escape, rather than as a report subordinate to coherence. DONE WHEN: a dated cross-document amendment note is applied to the size-bar decision in specs/decisions/slice-command-one-path-to-review.md stating the coherence-governs criterion -- an amendment note on the decision the record OWNS, never a competing record and never page-level version language; and task 655 (branch_aware_orchestration_and_squash_landing), which consumes the bar-as-refusal semantics, is reconciled with the amended criterion. The separate requirement that no slice absorb unrelated work still binds in full: relaxing size is not a licence to fuse.

NOTE FOR THE PLANNER: task 655 should gain a dependency edge onto THIS task rather than the reverse, since the criterion must land before 655 consumes it. That edge is therefore NOT declared as a dependency of this record.

---

### 747. Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Research**: [747_port_pipeline_and_translation_extension_design/reports/01_port-pipeline-translation-extension.md]
- **Plan**: [747_port_pipeline_and_translation_extension_design/plans/01_port-pipeline-translation-extension.md]
- **Summary**: [747_port_pipeline_and_translation_extension_design/summaries/01_port-pipeline-translation-extension-summary.md]

**Description**: Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/** in /home/benjamin/.config/nvim, resolved via .claude-extensions.json's .extensions.<name>.source_dir. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via .claude/scripts/deploy-headless.sh using the bounded-wait idiom (context/patterns/external-process-wait.md, context/patterns/bounded-build-waiter.md) -- never an unbounded foreground wait. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

== WHAT THIS RECORD OWNS ==

Three phases, three distinct deliverables:

1. RESEARCH -- a grounded study of a real, in-flight Bash-to-TypeScript port, not an abstract treatment of porting.
2. PLAN -- the design of a "translation" ADD-ON extension layered over the existing typescript extension at agent-system/extensions/typescript.
3. IMPLEMENT -- emit the build work as a dependency-wired batch of task records in THIS repository, ready to orchestrate as a unit.

This record writes NO extension file itself. The extension is DESIGNED here and BUILT by the emitted batch.

== THE EVIDENCE BASE (RESEARCH PHASE) ==

Ground every finding in one real port. The subject is the repository at /home/benjamin/Projects/Sapience/sf1-engine, which is at this moment porting its own Bash orchestration kernel to TypeScript under sf1-v2/kernel/. That repository is a SEPARATE checkout from this one: read it READ-ONLY and never write to it, including never writing a scratch file inside it.

Read specifically:

- Its specs/1*_*/ task artifacts for the kernel module records -- reports, plans and summaries. Twenty-nine such directories exist as of this writing (103, 110, 132-154). These carry per-module research findings, phase plans, carried-vs-dropped reference-case lists, and measured figures. specs/151_kernel_outcome_recovery/plans/01_kernel-outcome-recovery.md is the 193-case list named under question 2 below; specs/143_*, specs/144_*, specs/145_*, specs/147_* and specs/149_* reports each carry their own carried/dropped classifications.
- Its git history on the integration branch (currently integration/work). Each plan phase is one commit with a conventional message of the form "task {N} phase {P}: {name}", so real phase granularity, commit size and ordering are recoverable from the log rather than inferred from the plans' intentions.
- vision/decisions/task-engine-architecture.md -- the architecture record. This carries the layering discipline and the per-module gate.
- sf1-v2/diagnostics/checks/k-lints/module-map.json -- the module map. NOTE: this is NOT at sf1-v2/kernel/module-map.json; the map lives under the diagnostics lint tree, and sf1-v2/kernel/README.md (around line 89) and sf1-v2/diagnostics/README.md (around line 329) both point at it. Verify the path before citing it; it may have moved again.
- The shell/native seam: the SHELL_OPERATIONS list, which shrinks as modules land. Live sites are sf1-v2/kernel/src/engine/index.ts, sf1-v2/kernel/src/engine/shell/kernel.ts, sf1-v2/kernel/src/engine/README.md, and sf1-v2/kernel/test/engine/shell-kernel.test.ts.
- The per-module READMEs under sf1-v2/kernel/src/**, plus sf1-v2/kernel/README.md.
- sf1-v2/diagnostics/ -- the k-tier check battery, benchmark bands and coverage gate (checks/, gate-verdict.sh, baseline.json, known-failing.json, budgets.json under sf1-v2/kernel/bench/, history.jsonl). This is the worked example of how a port verifies equivalence with the scripts it replaces.

== THE FIVE QUESTIONS THE RESEARCH MUST ANSWER CONCRETELY ==

Q1. WHAT DOES A REPEATABLE PORT PIPELINE LOOK LIKE, STAGE BY STAGE, from a Bash script plus its Markdown contract to a typed module with tests, benchmarks, a case list and a gate? Derive the stages from what those records ACTUALLY DID, including what went wrong -- not from what a clean methodology would prescribe. Account for each of these failure modes, every one observed in that port:
  - Declared file_scope naming the wrong module directory names, so every research round had to emit a corrected scope.
  - Missing sibling ordering edges, discovered only at admission time.
  - Architecture-record and task-description divergence, with research agents repeatedly ruling "record over description".
  - Shared registration files -- one benchmark-registration module and one diagnostics README that every module must edit -- serializing a seven-task batch to width one.
  - Per-task closing gates dominating wall time: code phases of two to seven minutes against closing-gate phases of fifty to seventy.
State for each whether the pipeline design prevents it, detects it, or merely tolerates it.

Q2. HOW SHOULD EQUIVALENCE WITH THE REPLACED SCRIPT BE ESTABLISHED AND RECORDED? Study how those records enumerated reference cases from the shell test suites and classified them CARRIED vs DROPPED WITH A REASON PER DROPPED CASE. One module's list ran to 193 cases over seven suites: 126 carried, 67 dropped. Reconcile that figure against the artifact itself rather than restating it. Then study the shell/native seam that lets both implementations run side by side during cutover, and how an operation actually moves across it -- what has to be true for SHELL_OPERATIONS to lose an entry.

Q3. WHAT BELONGS IN THE TRANSLATION EXTENSION ITSELF -- skills, agents, context files, rules, scripts. Consider at minimum:
  - A port-research skill.
  - A port-planning skill that SIZES PHASES TO SURVIVE A DROPPED DISPATCH.
  - A port-implementation skill.
  - A case-list / equivalence contract.
  - A module-layering lint.
  - Context files covering the shell-to-typed idiom mapping: argument parsing; exit-code conventions; jq pipelines becoming typed data; flock becoming a typed lock; and the subprocess-spawning policy question of WHICH LAYER IS ALLOWED TO START A PROCESS.

Q4. HOW THE ADD-ON COMPOSES WITH THE EXISTING typescript EXTENSION. That extension's manifest declares dependencies: ["core"], task_type "typescript", and provides agents (typescript-research-agent, typescript-implementation-agent), skills (skill-typescript-research, skill-typescript-implementation), rules (typescript-rules.md), context (project/typescript, contracts), scripts (typescript-verify.sh plus its test), hard_contracts, keyword_overrides, merge_targets, and a verification-stage lifecycle hook at scripts/typescript-verify.sh. Settle what the add-on REUSES versus what it must ADD, and whether it declares typescript as a manifest dependency -- noting that dependencies auto-load silently, with circular detection and a depth limit of five.

Q5. WHAT THE AGENT SYSTEM ITSELF GOT WRONG WHILE DRIVING THE PORT, and which failures are fixable in the extension versus only in core. Named candidates, each observed:
  - Scope declared before research can know it.
  - proposed_file_scope feedback that UNIONS rather than REPLACES, so a corrected scope keeps the wrong entry alongside the right one.
  - Phase-blind collision admission that defers a PLAN-phase dispatch behind a sibling IMPLEMENTATION, even though a planner writes only under specs/.
  - Gates whose fixed timeouts and benchmark bands make them LOAD DETECTORS rather than correctness checks.
  - Transport-death accounting that charges a dropped dispatch to the work-cycle budget because the agent had already written its early metadata.
For each, rule extension-fixable or core-only, with grounds. A core-only ruling is a finding, not a deferral -- name it as such.

== THE DESIGN (PLAN PHASE) ==

The plan must specify the extension concretely enough to build from, with no design decisions left to the implementer:

- The manifest.json: name, version, dependency declaration, provides keys, any keyword_overrides for routing a port task by description, any lifecycle hooks, and any merge_targets.
- A PER-FILE INVENTORY: every skill, agent, context file, rule and script, each with its purpose in one line and its real source-store path under agent-system/extensions/<name>/.
- The routing-table entries the extension merges into the command tables and the context index (EXTENSION.md merge source, index-entries.json, opencode-agents.json where applicable).

== THE TASK BATCH (IMPLEMENT PHASE) ==

Emit the build work as task records in THIS repository, with dependency edges, so the batch can be orchestrated as a unit.

- Use the sanctioned creation path: scripts/state-write.sh with its audit-evidence gate, and scripts/update-task-status.sh --depends-on-add (or the edge_only preflight pair) for edges. NEVER hand-author specs/state.json or specs/TODO.md.
- --depends-on-add requires an operation/target pair resolving to the task's CURRENT status as a no-op replay; a not_started task takes `preflight <N> edge_only`.
- Run the backlog-reconciliation audit over the emitted proposals, as the multi-task creation standard requires (docs/reference/standards/multi-task-creation-standard.md, context/patterns/backlog-reconciliation.md), and carry its verdicts into the writes via --audit-verdict with each verdict's proposal.id set to the slug the write will use.
- Declare each emitted task's file_scope FROM THE DESIGN, not guessed -- and name shared registration files EXPLICITLY, since the research will have established that undeclared shared files are what serialized the batch being studied.
- Order the batch so shared-file contention is an explicit SEQUENCE OF DEPENDENCY EDGES rather than a chain of admission deferrals.

== PRIOR ART WORTH READING FIRST ==

Three closed records in this repository, cited by slug:

- slice_build_task_set -- the same shape as this record's implement phase: a record that produced a proposal packet, audit verdicts and a foreground runbook for a set of successor records and their edges (six successors, sixteen edges). Read how it structured that output, and note that its own summary records record-creation as owed by a FOREGROUND step rather than by the dispatched agent.
- file_scope_declaration_hygiene_remediation and narrow_coarse_file_scope_declarations -- both bear directly on the scope-declaration failure mode in Q1 and Q5. RECONCILE their findings with what the sf1-engine port independently hit, rather than rediscovering them.

== SCOPE BOUNDARIES ==

- This record writes no file under agent-system/extensions/**.
- Do not modify anything in the sf1-engine repository. It is read-only evidence.
- This record's file_scope declares specs/TODO.md and specs/state.json, which every task-creating record must write. It therefore collides in admission with the open records migrate_mis_sited_agent_system_tasks, migrate_mis_sited_agent_system_task_delta and delete_memory_extension_and_repoint_refs. DO NOT BATCH IT WITH THOSE THREE. The backlog audit's duplicate-of-open / subset-of-open / overlaps-open verdicts against those three are mechanical shared-path artifacts at semantic scores of 0.003-0.017, not subject-matter conflicts; no dependency edge is declared onto any of them.

== VERIFICATION ==

- The research report answers all five questions with citations to SPECIFIC files and commits in the evidence base, and states explicitly anything it could not verify rather than smoothing it over.
- The plan's per-file inventory is complete enough that each emitted task names real paths.
- Every emitted task validates: scripts/validate-state.sh passes, each has a non-null title and a declared file_scope, and the dependency graph is acyclic.
- The emitted batch's edges are present in specs/state.json, verified by READING IT BACK -- not by trusting the write's exit code.

---

### 745. Rule on the agent-system / core-agent-system topic boundary and document it or fold the split
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [745_topic_boundary_ruling_and_roster_docs/reports/01_topic-boundary-ruling.md]
- **Plan**: [745_topic_boundary_ruling_and_roster_docs/plans/01_topic-boundary-fold.md]
- **Summary**: [745_topic_boundary_ruling_and_roster_docs/summaries/01_topic-boundary-fold-summary.md]

**Description**: Rule on the agent-system / core-agent-system topic boundary and document it or fold the split

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (resolve via .claude-extensions.json). Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description.

THE GAP, MEASURED 2026-11-29. Two topics carry 68 of this repository's 107 active tasks between them -- agent-system at 40 and core-agent-system at 28 -- and no file anywhere under agent-system/** or the deployed .claude/context/** states what distinguishes them. A grep for the literal string "core-agent-system" across agent-system/ and .claude/context/ returns ZERO hits: the topic exists only as a value in specs/state.json's active_topics array and on individual task entries. Re-run that grep before acting; a single documenting sentence added since this was measured changes the shape of the work.

WHY THIS IS NOT COSMETIC. context/formats/task-order-format.md's "Topic Taxonomy" section states that topics are project-specific with no global hardcoded taxonomy, and that each project defines its own by adding a topic field per task plus an optional active_topics array for render order. That is the correct general rule and is NOT the defect. The defect is that this repository exercised that freedom twice for what may be one concept, and left no record of the intended distinction -- so every subsequent topic assignment is a guess, the two topics' tasks are visibly near-identical in shape (single-fix validator, gate, waiter-contract and lint items appear in both), and ROADMAP.md's own progress note already describes the undivided bucket as "still mixed".

RULE ON ONE OF THREE DISPOSITIONS, WITH GROUNDS. Do not assume which is correct; the evidence is the 68 task records themselves.
  (a) A REAL boundary exists and is simply undocumented -- e.g. core names what ships in the core extension while agent-system names the orchestration layer built on it, or one is source-store work and the other deploy-consumer work. If so, state the rule and classify every one of the 68 against it, reporting any record that resists classification rather than forcing it.
  (b) The split is STALE -- it tracked a distinction that no longer holds, or one topic was introduced as a rename that never completed. If so, fold one into the other and update active_topics plus every affected task entry.
  (c) The boundary is real but drawn in the WRONG PLACE, in which case name the correct line and the records that must move across it.
A BULK VERDICT IS NOT ACCEPTABLE OUTPUT for the classification half of (a) or (c): the ruling is per record where a record's siting is in question, each with its grounds.

LANDING TARGET. context/formats/task-order-format.md's "Topic Taxonomy" section, extended with this repository's own topic roster and the boundary rule chosen above -- OR, if disposition (b) is ruled, the same section recording that the roster is flat with a stated reason the split was folded. context/patterns/topic-assignment-pattern.md is the secondary target: its three assignment modes and its Mode C path heuristic table both currently route by file path alone and name neither topic, so whichever disposition is ruled, that heuristic must be made consistent with it or explicitly recorded as deliberately path-only.

SCOPE BOUNDARY. This record owns the topic roster's own coherence and its documentation. It does NOT own the milestone division of the undivided roadmap bucket, which the roadmap store's own aim field already assigns to a /roadmap run, and it does NOT re-decide the general no-global-taxonomy rule in task-order-format.md, which is correct as written. If the ruling implies a change to manage-topics.sh's behaviour rather than only to prose, say so and scope that change explicitly rather than widening silently.

VERIFICATION.
- A grep for each topic name across agent-system/** resolves to a stated rule, not zero hits.
- Every one of the 68 records either sits under a topic the documented rule places it in, or is named in the deliverable as an exception with grounds.
- specs/state.json's active_topics array and the documented roster agree exactly, with no topic present in one and absent from the other.
- manage-topics.sh's own suite passes, and deploy-headless.sh completes with verification clean.

---

### 730. Make the Sapience capture/activation coupling seed once instead of asserting forever, so the app panel and the local CLI become a genuine two-way pair.
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: None
- **Research**: [730_sapience_capture_coupling_seed_if_absent/reports/01_capture-coupling-seed-if-absent.md]
- **Plan**: [730_sapience_capture_coupling_seed_if_absent/plans/01_capture-coupling-seed-if-absent.md]
- **Summary**: [730_sapience_capture_coupling_seed_if_absent/summaries/01_capture-coupling-seed-if-absent-summary.md]

**Description**: Edit target: the sapience extension's source store at `agent-system/extensions/sapience/` (resolve via `.claude-extensions.json`'s `.extensions.sapience.source_dir`), never a deployed `.claude/**` copy.

The problem, already diagnosed — research verifies rather than re-derives it: `process_capture_set()` in `scripts/setup-sapience-mcp.sh` (authoring-time lines ~352-385) has an asymmetric steady-state check. For `value=on` it returns early only when the exact-path state is already `enabled`, so a `disabled` entry is treated as drift and overwritten with `on` at the next session start. The vendor client's own `capture_sync()` in `upload.py` is already fully bidirectional — it GETs `/v1/capture`, adopts the panel's edit when `panel_at` is newer, then POSTs the machine's own capture map back with `'from': 'machine'` — so app-to-local and local-to-app both already work, arbitrated by timestamp. The hook's re-assertion is the only thing defeating that, making extension activation silently outrank the app panel for any loaded repository.

The change: in the `on` branch, skip whenever the exact-path entry is anything other than `absent` — seed an entry only when none exists, and never overwrite an existing `enabled` or `disabled` entry. Keep `capture_state_for_path`'s exact-path (never longest-prefix) lookup exactly as it is; that distinction is load-bearing and documented in the script's own header.

OWNER DECISIONS (settled, not open for research): (a) the `off` branch stays asserting — unloading the extension still disables capture, since unloading is an unambiguous stop and is the safe direction. (b) Accept that a repository whose entry was deliberately turned off stays off across a reload of the extension, because the entry still exists; re-enabling is then an explicit action (the CLI, the app panel, or the companion keymap task). Document this rather than engineer around it.

Also in scope: update the hook-coupling test cases in `scripts/tests/test-sapience-mcp-registration.sh` (authoring-time capture-coupling cases 66-71 and writer capture-set cases 56-61) to assert seed-if-absent semantics, including the specific case that an existing `disabled` entry is left untouched for an active repository. Update the "Capture/Activation Reconciliation" subsection of `context/project/sapience/domain/per-repo-scoping.md`: its claim that routing writes through the vendor CLI means "no second writer exists to disagree with it" holds for byte-level serialization but not for intent, and the intent conflict is what this change resolves — state the new precedence plainly, as a dated amendment to the ruling that subsection owns. If an `index-entries.json` entry tracks that file's `line_count`, update it.

Cross-repository handover, not an edit: `~/.dotfiles/docs/sapience.md`'s "Adding a repository" section states "Turning capture off for a repository whose extension stays loaded therefore does not hold — unload the extension instead", which this change falsifies. That file lives in a different repository, so record the needed correction as an owner handover record under this task rather than editing it from here.

Done when an active repository with a `disabled` exact-path entry is left untouched across a session start, a repository with no entry still acquires one enabled, unloading still disables, the test suite passes, and `per-repo-scoping.md` states the new precedence.

---

### 729. Generalize cslib's /vet into a repo-agnostic standards-conformance gate in core
- **Effort**: large (3-6 hours)
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #728 (not_started)
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 728

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{core,cslib}/** (resolve .extensions.core.source_dir / .extensions.cslib.source_dir from <project-root>/.claude-extensions.json; both are under /home/benjamin/.config/nvim/agent-system/extensions/ on this filesystem). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in this description and elsewhere in specs/**.

=== THE CAPABILITY, AND WHY CORE LACKS IT ===

The cslib extension's /vet -- cslib/commands/vet.md (182 lines), cslib/skills/skill-cslib-vet/SKILL.md (405 lines) and cslib/agents/cslib-vet-agent.md (486 lines) -- implements a post-implementation standards-conformance gate that core has no equivalent of. Given one or more task numbers, it resolves each task's changed .lean files from git history, runs the repository's CI verification pipeline, checks the changed files against the repository's root standards documents, presents the violations it found for interactive selection, and creates scoped fix tasks behind a single approval gate. It is deliberately orthogonal to the task lifecycle: it changes no task status and operates on a task in any status.

Core's /review is not this. /review reviews code via code-reviewer-agent (or scout-agent for a brief); it does not gate a specific task's diff against the repository's own declared standards, and it does not emit fix tasks. The gap is real and the implementation to close it already exists -- in the wrong place, for one repository.

=== WHY IT BELONGS IN CORE, NOT LEAN ===

Nothing in the workflow is Lean-specific except the changed-file filter (.lean) and the particular CI commands run. The shape -- task numbers -> changed files from git history -> run the repo's checks -> compare against the repo's standards docs -> interactive violation selection -> scoped fix tasks -> commit -- is domain-neutral. Siting it in lean would deny it to every non-Lean repository that deploys this agent system and has standards documents of its own.

`slice_greenness_check_repo_agnostic` is the methodological precedent: a capability that existed only as a repo-local tool in one consuming repository, lifted into core. Follow its route.

=== WHAT HAS TO CHANGE ===

1. The hardcoded repository root. /home/benjamin/Projects/cslib is written literally throughout all three files, in command bodies, skill stages and agent instructions. Parameterize on $CLAUDE_PROJECT_DIR.

2. The literally-named standards documents. The command names cslib's four: CONTRIBUTING.md, NOTATION.md, ORGANISATION.md, CODE_OF_CONDUCT.md. Replace with discovery, so a repository is vetted against the standards documents it actually has. The BimodalLogic repository, for instance, has CONTRIBUTING.md, NOTATION.md and ORGANISATION.md at root plus docs/development/LEAN_STYLE_GUIDE.md -- overlapping but not identical, and the style guide is not at root.

3. The CI pipeline. cslib's seven-step order (cache get, build, checkInitImports, lint, lint-style, test, mk_all, shake) is one repository's. Decide whether the per-repo pipeline belongs in a repo-level declaration -- see core/context/standards/repo-level-declarations.md, which already carries `derived_artifact_probes` as a repo-declared `check_command` precedent -- or whether it is discovered from the repository's own CI workflow or verify script. The decision and its grounds are part of the deliverable. Note that the postflight boundary standard forbids build/verification commands in postflight except via a narrowly-scoped repo-declared `check_command`; a vet command is NOT a postflight body, so it carries no such restriction, but the declaration mechanism it should reuse is the same one.

4. The changed-file filter. .lean is cslib's. Make it a per-repo or per-invocation concern.

5. What cslib keeps. After the port, cslib retains only its own standards-document list and CI order as overrides, plus whatever genuinely cslib-specific violation classes its agent checks. The three large files collapse to a thin override, and cslib/manifest.json and cslib/index-entries.json are updated to match.

=== DESIGN QUESTIONS DELIBERATELY NOT PRE-DECIDED ===

- Whether the generalized command keeps the name /vet or takes one that reads less like cslib jargon.
- Whether the agent is a new vet-agent in core or whether core's existing code-reviewer-agent absorbs the role with a standards-conformance mode.
- Whether standards-document discovery is a fixed candidate list, a repo-level declaration, or a glob with a precedence order.
- Whether the fix-task creation path reuses the multi-task creation standard's components directly or keeps /vet's own lighter approval picker.

A dispatch is expected to settle these with recorded grounds, not to pick silently.

=== SEQUENCING ===

This task depends on the lint/CI promotion task: that task edits cslib/manifest.json and cslib/index-entries.json, which this one also rewrites, and it establishes what the lean extension knows about CI pipelines -- which informs how much of the pipeline knowledge this task needs to carry itself.

This is a design-and-port task, not a file move. It is sized Large deliberately.

=== DONE WHEN ===

A repo-agnostic standards-conformance gate is live in core with no hardcoded repository path and no literally-named standards document; its CI-pipeline and changed-file-filter sources are declared or discovered, with the mechanism's grounds recorded; cslib's three files are reduced to its own overrides with manifest and index updated; the four deliberately-open design questions are each settled with recorded grounds; and deploy-headless.sh reaches RESULT=landed_verify_clean.

---

### 728. Promote the Mathlib lint/CI toolchain cluster from cslib into the lean extension
- **Effort**: medium (1-3 hours)
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #530 (not_started)
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 530, Task 734

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/{lean,cslib}/** (resolve .extensions.lean.source_dir / .extensions.cslib.source_dir from <project-root>/.claude-extensions.json; both are under /home/benjamin/.config/nvim/agent-system/extensions/ on this filesystem). Never hand-author under .claude/**, a gitignored disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md. REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom (context/patterns/external-process-wait.md Rule 1). No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== THE MEASURED GAP ===

The lean extension has no coverage of the Mathlib lint/CI toolchain. Verified by grep across the whole of agent-system/extensions/lean/: `lake shake` -> no hits. `lake lint` -> no hits. `lint-style` -> no hits. `docBlame` / `simpNF` / `unusedSectionVars` / `dupNamespace` -> no hits. "environment linter" -> no hits. `mk_all` -> two incidental mentions only (domain/sentence-translation-contract.md, patterns/plan-authoring-gate-collisions.md). `cache get` -> present only in comparator and version-management contexts, never as a build-cache model.

Consuming repositories already run exactly that toolchain. In the BimodalLogic repository, lakefile.toml sets `lintDriver = "batteries/runLinter"` and `weak.linter.mathlibStandardSet = true` (with a documented `weak.linter.unicodeLinter = false` opt-out), and .github/workflows/ci.yml runs `lake exe mk_all --lib FormalSystem --check`, `lake exe lint-style`, and `lake lint` against scripts/nolints.json. That repository also has its own `lake exe checkInitImports` executable for FormalSystem.Init. So the extension that drives every Lean dispatch there knows nothing about the gates its own work must pass.

The material already exists, written and tested, in the cslib extension. cslib declares `dependencies: ["core", "lean", "literature"]`, so anything promoted into lean is inherited by cslib and the cslib copy becomes redundant.

=== WHAT TO PROMOTE, AND THE EDIT EACH ONE NEEDS ===

Paths are relative to agent-system/extensions/.

1. cslib/context/project/cslib/standards/lint-prevention-rules.md -> lean/context/project/lean4/standards/
   REQUIRED CORRECTION, do not promote as-is: its Rule 3 reads "Declaration names MUST use lowerCamelCase (no underscores)". That contradicts cslib's own mathlib-style.md in the same extension ("Theorem names use lowercase with underscores: `foo_bar_baz`"), and it misstates Mathlib's `defsWithUnderscore` linter, which targets defs and instances, not theorems. Promoted unchanged it would instruct agents to rename theorems in a Mathlib-style tree. Narrow Rule 3's scope to the declaration classes the linter actually covers. Rules 1 (docstrings/docBlame), 2 (defLemma), 4 (verify `@[simp]` before adding/simpNF), 5 (minimal section variables/unusedSectionVars), 6 (namespace instances/topNamespace) and 7 (no redundant qualified names/dupNamespace) are generic and sound as written.

2. cslib/context/project/cslib/tools/linters.md -> lean/context/project/lean4/tools/
   Keep the three-category taxonomy: syntax linters run during `lake build`; environment linters run via `lake lint` or an editor `#lint`; text linters run via `lake exe lint-style`. Strip the Cslib/Init.lean shake-comment specifics and the cslib-specific disabled-linter table; state per-repo opt-outs as something the consuming repo declares rather than a fixed list. The taxonomy is load-bearing, not decoration: it is precisely why BimodalLogic's own `unicodeLinter` opt-out comment has to spell out that a text linter never runs during a build and is read only by `lake exe lint-style`.

3. cslib/context/project/cslib/tools/build-cache-strategy.md -> lean/context/project/lean4/operations/ (beside the existing long-builds.md)
   Keep the cache-key model: the Mathlib cloud cache is keyed on the lean-toolchain version AND the lake-manifest.json Mathlib commit, and both must match or `lake exe cache get` reports a miss and falls back to a full Mathlib recompile. Keep the invalidation triggers and the time table. Drop the upstream/fork-divergence worktree strategy -- that is a contribute-to-an-upstream-library concern, not generic Lean operations.

4. cslib/context/project/cslib/tools/lake-commands.md -> merge into lean/commands/lake.md, or land as a new file under lean/context/project/lean4/tools/; the siting is the implementer's call, recorded with its grounds.
   Keep the command inventory and its "when to use" column; drop the Cslib.lean / Cslib.Init specifics. `lake shake` is NOT in BimodalLogic's CI: include it as advisory import-minimization tooling, never as a gate.

5. PARTIAL promotion: cslib/context/project/cslib/standards/citation-conventions.md -> lean/context/project/lean4/standards/
   The mechanics are generic Mathlib-documentation convention: the BibKey display format `* [A. Author, *Title*][BibKey], location`, `## References` last inside the module docstring after Main definitions / Main results / Notation / Implementation notes, and references.bib hygiene (no duplicate keys, alphabetical order). BimodalLogic has references.bib at its root, so this lands on real substrate. BUT its BibKey-case claim must NOT be promoted as stated: cslib uses CamelCase (`Blackburn2001`) as a deliberate project choice, while BimodalLogic's keys are lowercase (`brastmckie2026construction`, `gabbay1994`, `burgess1982`) -- the Mathlib convention. State the key-case convention as per-repo, or an agent reading this will mass-rename an existing bibliography. Drop cslib's legacy-pattern conversion table and its "Current State" section, both of which describe one library's migration state.

=== ALSO IN SCOPE ===

- Update lean/manifest.json's `provides.context` and lean/index-entries.json for every promoted file.
- Delete or re-point the cslib copies, given the cslib -> lean dependency edge, and update cslib/manifest.json and cslib/index-entries.json to match. Any cslib file that cross-references a promoted path (mathlib-style.md, ci-pipeline.md, hard-mode-selection.md, reuse-first.md, notation-conventions.md, contributing-standards.md all reference one or more of them) must be re-pointed, not left dangling.
- Remove the "Literature Fidelity" and "Vacuous Definitions (PROHIBITED)" sections from cslib/rules/cslib.md: both are verbatim duplicates of sections in lean/rules/lean4.md, which cslib already inherits through its dependency on lean.

=== EXPLICITLY OUT OF SCOPE ===

These stay cslib-specific and MUST NOT be promoted. Each is keyed to Foundations/, Cslib.Init, cslib's three-notation-option scheme, or cslib governance: patterns/reuse-first.md, domain/notation-conventions.md, domain/project-organization.md, domain/contributing-standards.md, standards/mathlib-style.md, domain/hard-mode-selection.md, patterns/proof-structure.md, patterns/lint-fix-wave-assignment.md. cslib/rules/cslib-lint-fix.md also stays: its lint-driven targeting is useful but its activation keywords and `cd ~/Projects/cslib` commands are repo-bound, and re-siting it is not this task's scope.

=== THE PER-REPO PARAMETERIZATION IS THE WHOLE RISK ===

Three of the five files carry a claim true of one repository and false of another: the disabled-linter table, the BibKey case, and whether `lake shake` is a gate. Promoting any of them unparameterized puts repository-specific content into the shared source store -- the exact defect the open record `repo_specific_content_in_shared_source_store` exists to clean up for four other files. Follow that record's per-file route convention: for each claim, choose explicitly between stating it as a per-repo declaration and dropping it, and record the grounds that settled the choice.

=== DONE WHEN ===

Four files (plus the partial fifth) are live under agent-system/extensions/lean/, each with its stated correction applied; lean/manifest.json and lean/index-entries.json list them; the cslib copies are gone or re-pointed with no dangling cross-references and cslib's own manifest/index updated; the two duplicated sections are out of cslib/rules/cslib.md; every per-repo claim is parameterized or dropped with its grounds recorded; and deploy-headless.sh reaches RESULT=landed_verify_clean.

---

### 722. Port retained tests, verify, and retire the himalaya tree
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #721 (not_started)
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 721

**Description**: Port only the tests that cover carried-over UI modules, verify the new surface headless, then delete the himalaya tree and clear its stale references.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Port the retained tests, verify the new email surface, and retire the himalaya tree. This is the record that actually deletes the old code, and it does so only after verification passes.

=== TESTS ===

From the 51-file, ~12,468-line himalaya/test/ tree, port ONLY the tests covering UI modules actually carried over. Drop those covering the removed CLI-coupled layers -- a test for a deleted layer is not evidence of anything. The port manifest's preserve list is the criterion.

=== VERIFICATION ===

Confirm the new surface loads and functions under nvim --headless, asserted against observed behaviour rather than inferred from a return value. Verification precedes deletion, not the reverse.

=== RETIREMENT ===

Then, and only then: delete lua/neotex/plugins/tools/himalaya/ and lua/neotex/plugins/tools/himalaya-plugin.lua, and clear stale himalaya references from the config docs and READMEs.

=== REGRESSION CHECK (required, not optional) ===

Confirm the ~/.dotfiles email wrapper binaries and the aerc querymap review flow still work untouched. This is the negative control for the whole series and must be asserted, not assumed.

=== DONE WHEN ===

The retained tests pass; the new surface loads headless; the himalaya tree and its plugin entry point are gone with no dangling references in docs or READMEs; and the wrapper binaries plus aerc flow are demonstrably unaffected.

---

### 721. Rewire the leader-m email keymaps and which-key surface
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #720 (not_started)
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 720

**Description**: Reconcile the shared <leader>m prefix now that the Himalaya bindings are gone, and register the notmuch UI entry points as one coherent email group.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Rewire the leader-m email keymaps and the which-key surface.

=== WHAT TO RECONCILE ===

1. Free the <leader>m slots the removed Himalaya bindings held: f (change folder) and S (full sync).

2. Keep the existing bindings in lua/neotex/plugins/tools/mail.lua working: aerc (<leader>me), sync (<leader>mN) and notmuch-search (<leader>mn).

3. Register the new notmuch UI entry points in lua/neotex/plugins/editor/which-key.lua as ONE coherent email group, not two overlapping sets. The pre-existing split between the mail.lua bindings and the himalaya bindings is the specific defect this record closes.

=== CONSTRAINT ===

Per this repository's Neovim conventions, every vim.keymap.set call this record adds or edits carries a desc.

=== DONE WHEN ===

No <leader>m binding points at a removed Himalaya surface; the three retained bindings still work; and which-key renders a single email group covering both the retained wrappers and the new notmuch UI.

---

### 720. Port the preserved email UI layer onto the notmuch adapter
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #719 (not_started)
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 719

**Description**: Re-point the preserved sidebar, envelope list, message reader, compose and draft UI modules at the notmuch adapter, and make the improvements the Himalaya CLI made awkward.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Port the preserved email UI layer onto the notmuch adapter, following the port manifest.

=== WHAT TO PORT ===

The preserved sidebar, envelope list, message reader, compose and draft modules, each re-pointed from its Himalaya-CLI call sites to the adapter. Carry over the sync-status display and the UI state model intact -- these are the parts the user built and wants kept.

=== WHAT TO IMPROVE ===

Three things the Himalaya CLI made awkward and notmuch makes natural: (a) thread-aware listing rather than flat envelope lists; (b) tag display in place of folder-only navigation; (c) multi-account views spanning the Gmail and Logos maildirs rather than one account at a time.

=== CONSTRAINT ===

Every data access goes through the adapter. If a UI module needs something the adapter does not expose, extend the adapter -- do not shell out from the UI module.

=== DONE WHEN ===

Every module on the port manifest's preserve list runs against the adapter with no residual Himalaya-CLI call site; the sync-status display and UI state model behave as before; and the three improvements above are present rather than deferred.

---

### 719. Install notmuch.nvim and build the notmuch data-layer adapter
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #718 (not_started)
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 718

**Description**: Add the notmuch.nvim plugin spec and write the single adapter module that replaces every Himalaya-CLI call the preserved UI layer makes.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

Install yousefakbar/notmuch.nvim and build the notmuch data-layer adapter. This record owns the boundary; it does not touch UI modules.

=== WHAT TO BUILD ===

1. The lazy.nvim spec for yousefakbar/notmuch.nvim (Neovim 0.10+; requires notmuch and libnotmuch; optional w3m for inline HTML), following the packaging verdict from the port-manifest record.

2. The adapter module under lua/neotex/plugins/tools/notmuch/, exposing the surface the preserved UI layer calls instead of the Himalaya CLI: envelope listing, message read, thread and tag queries, draft save, send, flag operations, and folder/tag operations. Backed by notmuch.nvim's Lua API plus direct notmuch and msmtp invocations.

=== HARD BOUNDARY ===

The adapter is the SINGLE place that shells out to a mail binary. No UI module may invoke notmuch, msmtp or any other mail binary itself. This is the property that makes the remaining records tractable and must hold at the end of this one.

=== SYNC ===

Reuse the existing mail-sync wrapper and mbsync channels. Do NOT introduce a second sync path.

=== DONE WHEN ===

notmuch.nvim loads under the declared spec; the adapter answers every call in the port manifest's enumerated surface; and no path outside the adapter invokes a mail binary.

---

### 718. Audit the himalaya UI tree and settle the notmuch.nvim integration contract
- **Status**: [NOT STARTED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None

**Description**: Measure which modules under the himalaya tree are portable, settle the open notmuch.nvim integration questions, and produce the port manifest the four downstream records implement against.

EDIT TARGET: Neovim Lua configuration under lua/neotex/plugins/ in this repository. These are deliverable Lua config paths, NOT .claude/** and NOT an agent-system source store -- the source-store/deploy-boundary rule does not apply to this record, and this repository is the correct siting because every path in file_scope exists on its own filesystem.

=== DECISION AND RATIONALE ===

Replace the Himalaya-CLI-backed local email plugin with yousefakbar/notmuch.nvim (v0.5.0 Sep 2026, last commit 2026-10-23, 83 stars, pure Lua). The local plugin is ~46k lines across 128 files built against Himalaya CLI v1.2.0; the CLI has since moved toward JSON/REPL/MCP consumers and broken compatibility repeatedly -- v2.0.0 removed `account configure`, which this plugin calls, and removed built-in OAuth/keyring; a 3.0.0 changelog entry dated 2026-11-25 renames `--json` keys to camelCase. The official pimalaya/himalaya-vim is 30 commits and its README asks for new maintainers.

=== SUBTREE SIZES, MEASURED 2026-11-25 ===

ui/ 10,185 lines / 17 files; test/ 12,468 / 51; data/ 4,793 / 7; core/ 3,863 / 13; commands/ 3,326 / 8; features/ 2,551 / 7; sync/ 2,188 / 5; config/ 1,983 / 6; utils/ 1,880 / 7; setup/ 1,157 / 2; migrations/ 394 / 1.

=== STANDING CONSTRAINT (applies to every record in this series) ===

The ~/.dotfiles email wrapper binaries (email-census, email-classify, email-unsubscribe-extract, email-archive-confirmed, email-delete-confirmed) and the aerc querymap review flow MUST keep working untouched; aerc remains the fallback client. The backing stack stays mbsync + notmuch + msmtp with the maildir at ~/Mail (Gmail and Logos accounts), declared in ~/.dotfiles/modules/home/email/.

=== USER'S EXPLICIT SCOPE REQUIREMENT ===

PRESERVE AND IMPROVE the UI developed in the himalaya tree. The UI layer is salvaged and re-pointed at the adapter; this is NOT a clean-slate adoption of notmuch.nvim's own buffers.

=== BACKLOG AUDIT (audit-task-proposals.sh, 2026-11-25) ===

No genuine duplicate and no closed-task coverage. Every verdict returned is low-confidence noise against unrelated agent-system records (max semantic 40-46%, zero shared paths) -- the known weak-predicate false-positive class. This is the first email-client record in the backlog; nothing else in it touches lua/neotex/plugins/tools/himalaya/ or a notmuch surface.

=== AIM ===

RESEARCH-FIRST. The terminus of this record is a PORT MANIFEST, not code.

=== WHAT TO MEASURE ===

For each module under lua/neotex/plugins/tools/himalaya/{ui,data,core,features,utils}, determine whether it is genuinely decoupled from the Himalaya CLI (and therefore portable) or CLI-coupled (and must be dropped). commands/, sync/, config/ and migrations/ are the PRESUMED-coupled set -- VERIFY this rather than assuming it; a presumption carried forward unverified is the failure mode to avoid here. Enumerate the concrete Himalaya-CLI call sites in every module judged portable, since those are exactly the lines the downstream records rewrite.

=== OPEN INTEGRATION QUESTIONS TO SETTLE ===

Against yousefakbar/notmuch.nvim: (a) what its Lua API actually exposes, module by module; (b) how it sends mail, and whether it can use the existing msmtp configuration unchanged; (c) how it handles the two-account Gmail/Logos maildir split under ~/Mail; (d) whether its WIP Telescope integration matters given this config already depends on telescope; (e) whether it is packaged in nixpkgs or must be declared as a lazy.nvim git dependency.

=== WHAT TO PRODUCE ===

A port manifest naming, for each preserved module: its path, its current Himalaya-CLI call sites, and the adapter surface it needs. Plus an explicit drop list with the verified reason each entry is CLI-coupled. Plus answers to (a)-(e) above, each grounded in a cited source rather than inference.

=== DONE WHEN ===

Every module under the five audited subtrees carries a preserve-or-drop verdict with evidence; the five integration questions are answered from the plugin's own source or docs; and the adapter surface the downstream records build is fully enumerated.

---

### 686. Create the per-batch worktree and batch branch when isolation is declared on
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 669, Task 789, Task 809

**Description**: Create the per-batch worktree and batch branch when isolation is declared on

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

ON HOLD AT CREATION, 2026-11-23, by operator direction: worktree isolation is deferred while the branch-and-PR workflow is built isolation-off first. This task exists so the deferred element is recorded rather than lost, and so the admission task has a named target to point its refusal message at. Do not dispatch it until the hold is lifted.

ORIGIN: this is the worktree-creation element carved out of the integration-branch admission task when that task was narrowed. The ruling it builds is specs/decisions/batch-worktree-isolation-and-task-squash-landing.md, sections "R2, amended" and "R5, amended", and built-mechanism verdict D3. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md, whose finding 4 gives the measured sparse-checkout recipe, and specs/decisions/external-worktree-harness-behaviour.md, the measurement of how the harness behaves with a worktree outside the project directory.

1. WORKTREE CREATION, only when `worktree_isolation` is `batch`: `git worktree add <dir> -b <batch-branch> <integration-branch>`, sited per R2, idempotent on resume (keyed on the batch record), sparse and excluding `specs/` wherever `specs/` is tracked. Nothing is cloned, hardlinked or symlinked in -- the hardlink-clone hazard class is what the two removal verdicts record, and this design must not reintroduce it.
2. BATCH RECORD FIELDS: add the batch-branch name and the absolute worktree path to the batch record the admission task registers. No script derives the worktree path; every consumer reads it from the record. The admission task is required to have made this an additive field write.
3. ADMISSION REFUSAL REMOVED: the admission task refuses loudly when `worktree_isolation` is declared `batch` while this machinery is absent. Removing that refusal is part of this task, not a separate cleanup, and the refusal's test must be replaced rather than deleted.
4. COMPOSITION: one worktree per invocation, never per dispatch or per task. Must compose with task-lock, the session registry, the orchestration queue and MAX_TASKS, and preserve the batching-by-default doctrine.
5. THE LANDING MECHANISM MAY HAVE MOVED. The landing task is required to rule how a reviewable unit is produced with no batch branch, and to record that ruling. Read it before planning: if it chose a plumbing-built per-batch ref, the batch branch this task creates may be redundant or may need to become that ref rather than a checkout. Reconcile rather than assume.

PREREQUISITES BEYOND THE EDGES: the two-root contract tasks and the batch-worktree cleanup task are held alongside this one and are its real companions. Lifting this hold without them produces a worktree no script is root-aware about.

VERIFICATION CRITERIA THIS TASK OWNS:
- A multi-task batch produces one worktree and one batch branch.
- A repository with isolation off is unaffected: no worktree, no batch branch, no behaviour change.

---

### 679. Sapience collaborator setup for plain claude code
- **Status**: [RESEARCHED]
- **Task Type**: meta
- **Topic**: sapience
- **Dependencies**: Task 677, Task 678, Task 682, Task 683, Task 730
- **Research**: [679_sapience_collaborator_setup_for_plain_claude_code/reports/01_sapience-collaborator-setup.md]

**Description**: Give a collaborator who does not use this extension picker a documented, minimal path to contribute to a linked project from Claude Code. The deployed .claude/ tree is a gitignored artifact of this loader, so a clone of a linked repo carries none of the Sapience wiring, and the Nix module, sops secrets, enforced hooks key and /nix/store paths in the MCP entry are specific to one machine. Territory: agent-system/extensions/sapience/ docs plus whatever in-repo files the path needs. Write and test the path: (1) the prerequisites (their own Sapience account and token, the vendor client at a version that resolves the link, accepted membership of the shared project); (2) MCP registration by `claude mcp add` or a committed .mcp.json that names no machine path and no secret; (3) the hooks a member needs for injection (session-start briefing, per-prompt context) as a settings snippet, and what they get with the MCP server alone and no hooks; (4) what in the repo is committed for everyone (.sapience/project.json and nothing else) versus per person; (5) a verify step that proves a write from their session lands in the project and a search returns project notes; (6) the same for a collaborator who does load this extension. State plainly which behaviours depend on the person's own configuration, since each collaborator wires injection their own way. Run the path once on a clean Claude Code profile and record the result. Done when a second person can follow the page from a fresh clone to a verified project note without help.

---

### 674. Build batch worktree cleanup, retention on partial batches, and orphan reporting in /refresh
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 664, Task 673

**Description**: Build batch worktree cleanup, retention on partial batches, and orphan reporting in /refresh

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record sections "Cleanup and retention" and "Defects engaged" entry 1.

1. WHEN: only when every task of the batch has a recorded landing proof in the batch record. Never on an inferred verdict, never on an empty or nothing-to-land verdict. `git merge-tree --write-tree` equal to the integration tree is a necessary check and never by itself a proof.
2. REMOVAL PRECONDITION: in the worktree, `git status --porcelain --ignored` shows nothing outside a declared allowlist. `git worktree remove` does not refuse on ignored files (report finding 6), so a build product or report on an ignored path would otherwise be deleted silently. Define the allowlist and where it is declared.
3. REMOVAL: `git worktree remove` WITHOUT --force. A refusal is reported and the worktree stays.
4. BRANCH DELETION: `git branch -d` refuses a squash-landed branch as unmerged. Delete by compare-and-swap, `git update-ref -d <ref> <proven tip>`, against the tip recorded with the landing proof, so a branch that advanced after its proof cannot be deleted.
5. RETENTION: a task left [PARTIAL], [BLOCKED], failed or abandoned keeps worktree and branch for resume. A batch holding both landed and retained tasks keeps both.
6. /refresh LISTS batch records whose session is not live and whose worktree still exists. It REMOVES NOTHING.

Shares commands/refresh.md, skills/skill-refresh/SKILL.md and claude-refresh.sh with `refresh_tmp_sweep_pass`; order the two at admission rather than editing concurrently.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- After a fully landed batch the worktree and branch are gone; after a partial one they remain.

---

### 672. Classify every remaining project-root consumer as code-root, state-root or both
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is HOLD, held by task #670 (hold)
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 670

**Description**: Classify every remaining project-root consumer as code-root, state-root or both

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: the remainder of the two-root audit, after the commit scripts and the hooks.

INPUT: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_two-root-consumers.tsv (one row per file with per-mechanism counts), plus the report's cross-check set and the agent, skill and command documents that invoke `.claude/scripts/` by relative path.

DO: classify every row as code-root, state-root, or both, and fix each consumer that resolves the wrong one under a batch worktree. Three resolution mechanisms behave differently (report finding 8): fixed-depth from the script's own location follows the path the script was invoked by and so yields the state root; `rev-parse --show-toplevel` follows the working directory; $CLAUDE_PROJECT_DIR is always the primary tree. A consumer that needs the code root and gets the state root must refuse loudly, never degrade to a warning.

TREAT THE REPORT'S COUNTS AS A HYPOTHESIS TO RE-DERIVE, not as a premise: it records 168 table rows, 26 further cross-check files (194 files) and 27 instruction documents. Re-run the enumeration at plan time and state the live counts. The report flags its own coverage gap: a consumer that reaches a root only through a sourced library function, with neither search token in its own file, matches neither pattern, and the instruction documents were counted by one pattern only. Close that gap by tracing the callers of the shared root resolvers (common_repo_root and its siblings), not by widening a grep.

The eight loaded extensions are in scope (core, lean, literature, sapience, email, nvim, nix, approvals); edit each extension's own source store. The file_scope below names only the shared resolvers known at creation; WIDEN it at plan time from the classification, file by file, never to a directory.

Expect to divide: if the classification shows more than one plan's worth of wrong-root consumers, split by extension or by resolution mechanism and record the split.

VERIFICATION CRITERIA THIS TASK OWNS: none of the originating task's running-behaviour criteria; its own criterion is stated in the body above.

---

### 671. Make the write-time and git-guard hooks two-root aware
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 668, Task 669

**Description**: Make the write-time and git-guard hooks two-root aware

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record section "Defects engaged", entries 1 and 2 (the hook routes), and "Cleanup and retention" (its last bullet).

1. guard-destructive-git.sh evaluates the tree the command TARGETS. Today it judges safety from `git status --porcelain` in its own process directory with no handling of `cd` or `git -C` in the command text; the report observed it blocking commands aimed at a scratch repository because this repository's tree was dirty. The same logic in reverse allows a destructive command aimed at a dirty batch worktree whenever the primary tree is clean, which is a route back to the destructive-release defect.
2. While a batch record is live for the session, a write-time hook REFUSES an edit to a tracked non-state path under the primary root, naming the code root the edit should have targeted. This is the most likely failure in practice: an agent's working directory resets to the project directory on every Bash call and every relative path resolves there.
3. CLASSIFY the payload-path hooks and libraries the report's cross-check found: they resolve no root of their own and take a path from the hook payload or a caller (the report names validate-no-task-references.sh, validate-meta-write.sh, validate-state-sync.sh and the email extension's mail-guard.sh). A payload path inside an external worktree is outside the project directory; each hook must either handle it or refuse loudly, never pass silently. Deployed settings reference $CLAUDE_PROJECT_DIR in hook commands, so hooks resolve the primary tree whatever the worktree contains.

Depends on the harness measurement: what working directory and payload path a hook actually receives for a worktree file is measured there, not assumed here.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- No script commits from the wrong root, and a wrong-root invocation refuses loudly -- the HOOK half (the commit-path half is owned by the commit scripts task).

---

### 670. Build the two-root contract in the dispatch composer and the commit scripts
- **Status**: [HOLD]
- **Held**: 2026-11-23
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 536, Task 553, Task 567, Task 669

**Description**: Build the two-root contract in the dispatch composer and the commit scripts

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree. Edit the mirrored path, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

RULING THIS TASK BUILDS: specs/decisions/batch-worktree-isolation-and-task-squash-landing.md (the amending record). Read the sections named below before planning; they are cited, not restated, and the record wins over this description wherever the two differ. Evidence: specs/667_amend_branch_topology_per_batch_worktree_squash/reports/01_batch-worktree-squash-amendment.md (the research report; if its task directory has been archived, find it by filename under specs/archive/).

STANDING CONSTRAINTS: (1) every behaviour built here must hold in a repository with isolation declared off (worktree_isolation undeclared or `off`), where no worktree and no batch branch exist; (2) add NO prose to skill-orchestrate/SKILL.md or commands/orchestrate.md, both of which sit at their byte ceilings -- mechanics go in scripts and the dispatch composer; (3) repo-agnostic: no literal branch name and no consumer-repo path in any deliverable; (4) git push and PR/MR creation stay prohibited for agents, guard-destructive-git.sh is respected, and git rebase -i is unavailable.

BUILDS: record section "Defects engaged", entry 2 (the wrong-root defect, NOT closed by design and the amendment's primary risk), and "R6, consequence".

THE CONTRACT: the CODE root is the batch worktree; the STATE root is the primary tree, which holds specs/ and .claude/. Symlinking either into the worktree is rejected by the record. State is reached by absolute path; the code root is passed explicitly.

1. orchestrate-build-dispatch.sh carries an absolute code-root path in the dispatch file whenever a batch record is live. It carries no isolation field, so nothing can be forwarded to the harness's own per-agent worktree option.
2. Make two-root aware: git-commit-scoped.sh and git-commit-phase.sh (code pathspecs to the code root, specs/ pathspecs to the state root), git-snapshot.sh (snapshots the tree holding the task's edits), verify-touched.sh, orchestrator-postflight.sh, skill-base.sh, and the callers of lake-build-guard.sh (it already resolves from --dir; pass it the code root). commit-source-store-path.sh already takes an explicit target root and is the model.
3. THE REFUSAL. While a batch record is live for the session, a code pathspec arriving with no code root is REFUSED before staging. The report's finding 3 reproduced the surviving silent shape with the live script: a relative pathspec naming a file modified only in the worktree prints "nothing to commit ... (non-blocking)" and exits 1, which every caller treats as benign. After this task that case must be unreachable, and a fixture must prove it. Also close the `cd <worktree>; git ...` shape the report observed, where a failed cd continues in the primary tree.
4. Give phase_commit_boundary_mechanical_check's expected-ref parameter its per-tree value where isolation is on.

UNCONFIRMED ASSUMPTION, NOT A USER RULING: in a repository where specs/ is tracked, this task assumes bookkeeping commits keep landing directly on the integration branch in the primary tree, and the per-task squash carries code only (record section "Unconfirmed assumption", option A). The user has not answered. If the user answers that bookkeeping must be held and folded into the squash, RE-PLAN this task's two-root split before building: it changes which root every specs/ pathspec targets.

VERIFICATION CRITERIA THIS TASK OWNS (from the originating task's VERIFICATION block; each is owned by exactly one task):
- No script commits from the wrong root, and a wrong-root invocation refuses loudly -- the COMMIT-PATH half (the hook half is owned by the hooks task).

---

### 655. Declare generated paths so they collapse in review
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #833 (not_started)
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 517, Task 553, Task 598, Task 654, Task 657, Task 688, Task 701, Task 717, Task 749, Task 789, Task 809, Task 812, Task 833

**Description**: RE-GROUNDED 2026-11-24 ON THE /slice RULING. specs/decisions/slice-command-one-path-to-review.md gives this record's generated-path declaration a second consumer and overturns the ground it was last given ("Verdict on each open record", this record's row). A slice is a declared set of paths cut from the work-branch tip, and a slice over the size bar is reported, not refused ("The size bar", as amended 2026-12-01: coherence boundaries govern the partition and the bar is descriptive reporting subordinate to that criterion, never a gate). That bar counts added lines over the slice's paths, and "What is counted" in the same section excludes paths declared generated from the line count while still listing them. The declaration of generated paths is this record's. Until it exists every path counts toward the bar and the /slice proposal prompt says so, which makes the reported figure wrong, on the high side, in any repository that commits generated files. The urgency is not that an over-count drives a wrong refusal -- the bar refuses nothing. It is that the bar is a report the operator approves from at the proposal prompt, with the per-slice lines / bar column visible, and an over-counting report misleads exactly that read: the operator is shown a coherent slice as far larger than the work a reviewer will actually read. The ruling calls this a hard edge from the accuracy of the bar onto this record, and the amended criterion sharpens rather than removes it, because a report is now the bar's whole function.

So this record now serves two readers of one declaration: the review surface, where declared paths collapse, and the /slice line count, where they are excluded. Design the declaration so both read the same list. The count lives in the /slice script, and the exclusion-list place exists today, already built: slice-series.sh emits a not_landing_generated line ("none declared; every path counts toward the bar") and the proposal table carries a generated row saying the same. This record wires its declaration into that existing place, touching nothing else in the script. Do not chase slice_bar_measurement_and_declaration for it: that record is abandoned ("The size bar", operator amendment 2026-11-24, which withdrew the declared-object and 75th-percentile sources and left the shipped default as the sole source), so there is no predecessor to wait on and no place left for it to leave. The wiring target is the emission and the table row named above.

=== ORIGINAL DESCRIPTION BELOW, UNCHANGED ===

Declare generated paths so they collapse in review

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** in the repository that owns the source store, never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language under agent-system/**.

SCOPE: THE GENERATED-FILE DECLARATION ONLY. This record's slug still names branch-aware orchestration and squash landing; that work is no longer here. See "WHAT MOVED" below.

=== WHAT TO BUILD ===

A repo-agnostic mechanism declaring machine-written paths so they collapse by default in review. `.gitattributes` with `linguist-generated=true` is the mechanism; the declaration site, and whether it is generated or hand-maintained, is the design question. The system already knows which paths it generates -- task-management artifacts under specs/, the deployed .claude/** tree, the regenerated task list and roadmap -- so it can declare them rather than asking the operator to enumerate them. It must not change what is COMMITTED, only how it RENDERS in review.

Inputs to design for:
- `.claude-extensions.json` top-level keys, documented in context/standards/repo-level-declarations.md, are the existing home for a per-repository declaration (specs/decisions/commit-layer-cluster-ordering.md, "Inputs to the branch feature", item 5).
- A repository may ignore `specs/` wholly or in part; a declaration for an ignored path must be harmless there.
- Under the batch-worktree topology, and on that record's own unconfirmed assumption about bookkeeping commits (its "Unconfirmed assumption" section; the user has not ruled), the per-task squash commit carries code only wherever `specs/` is tracked, so the generated state files reach review as separate bookkeeping commits, not inside the squash. Design the declaration for the review surface a reader actually sees: the integration branch's range.

=== WHAT MOVED ===

Every branch-topology element this record used to carry is superseded by specs/decisions/batch-worktree-isolation-and-task-squash-landing.md, which amends specs/decisions/branch-topology-and-landing-strategy.md, and is owned by the task named here:
- Admission-time starting-branch verification, and per-invocation branch creation: `integration_branch_admission_and_batch_worktree`.
- Phase commits landing on the invocation's branch: `two_root_contract_dispatch_and_commit_scripts`, with `two_root_contract_in_hooks` and `two_root_classification_of_remaining_consumers`.
- Per-task squash landing: `per_task_attribution_squash_landing`.
- Failure and partial retention: `per_task_attribution_squash_landing` (the branch is left intact on a refusal) and `batch_worktree_cleanup_retention_orphan_report` (retention and cleanup).
- Documentation parity for the branch strategy: `branch_topology_documentation_parity`.
Do not build any of those here.

=== CARRIED STATE TO CORRECT AT PLAN TIME ===

- `file_scope` still lists the seven files of the superseded scope (two orchestration scripts, two commit scripts, one rule file, two standards documents). It was left unchanged because this description does not fix which files the declaration touches. Re-declare it from the plan, file by file; until then it over-claims territory on the commit scripts.
- `dependencies` still lists the predecessors of the superseded scope. They were left in place; the amending record's Edges section states which of them this scope still needs.

=== CONSTRAINTS ===

- Repo-agnostic: no literal branch name and no consumer-repo-specific path in any deliverable.
- git push and pull-request creation stay prohibited for agents (rules/pr-prohibition.md).
- Must not change commit scope, pathspec containment, or staging. This is a rendering declaration.

VERIFICATION. The declared generated paths render collapsed in review. Nothing that was committed before is committed differently. In a repository that ignores `specs/`, the declaration is inert and produces no warning.

---

### 642. Re-propagate the amended bounded-wait contract bullets to the carrying agent contracts and reconcile the lint checks
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #641 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 641

**Description**: Re-propagate the amended bounded-wait contract bullets to the carrying agent contracts and reconcile the lint checks.

== WHY ==

`bounded-build-waiter.md`'s "Canonical Agent-Contract Bullet (Generated-Copy Source)" section is the single authoritative source for a MUST/MUST NOT bullet pair that is copied VERBATIM into the `## Critical Requirements` lists of dispatchable agent contracts. Its own Brittleness Note states the consequence directly: a wording change at the source "is expected to be followed by a mechanical re-propagation pass across every literal copy."

The upstream task re-grounds that wording against a measured harness foreground cap, and the current MUST bullet contains exactly the two claims the measurement falsifies -- that the idiom belongs "all inside one Bash call that does not return control until the wait resolves," and that the plain foreground form is preferable "whenever the command plausibly fits within the Bash tool's own ceiling." Left unpropagated, 23 agent contracts keep instructing the single-call shape that was auto-backgrounded at roughly 180 seconds, which is the defect the upstream change exists to remove. A fix that lands only in the pattern document is a fix no dispatched agent reads at its point of use.

MEASURED SURFACE: 23 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter` (core 2, books 2, cslib 3, nix 2, nvim 2, python 2, rust 2, web 2, z3 2, email 1, latex 1, lean 1, typst 1). `extensions/core/scripts/lint/lint-agent-contracts.sh` enforces this surface mechanically and reads its forbidden phrasings from the source document's own fenced blocks at runtime: Check H verifies PRESENCE of the bullet pair across a curated in-scope array, Check K verifies ABSENCE of contradicting prose across every dispatchable agent contract using four anchor lines read verbatim from the "Forbidden-Shape Lint Anchor" block, and Check M covers the research-agent in-scope array (`BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS`).

Because the checks read from source at runtime, a wording change upstream shifts what the lint demands without any edit to the lint itself -- so this task must verify the lint still passes against the amended text rather than assume it does.

== DEPENDS ON ==

The upstream re-grounding task. Do not start until the amended bullet wording exists at its authoritative source; this task propagates that wording, it does not decide it.

== EDIT TARGET ==

SOURCE STORE, not the deployed tree. Per `.claude/rules/source-store-deploy-boundary.md`, read `source_dir` from `.claude-extensions.json` and edit at the mirroring path beneath it -- `/home/benjamin/.config/nvim/agent-system/extensions/` for the agent contracts and the lint script.

== SCOPE ==

(1) Determine which of the 23 referencing files actually carry a literal copy of the bullet pair versus merely a by-path pointer to the pattern document. Only the literal copies need the mechanical pass; a by-path pointer resolves to the amended text on its own. Record the classification -- the upstream document already models this with its own per-file measured classification tables, and the same standard of evidence applies here.

(2) Propagate the amended wording verbatim into every literal copy, honoring the source document's stated copy discipline: both bullets on a single physical line each, inserted as the next sequential item of the MUST and MUST NOT lists respectively, with no renumbering or rewording of surrounding bullets, and no divergent second copy left anywhere.

(3) Re-run `lint-agent-contracts.sh` and reconcile Checks H, K, and M against the amended text. Check K's predicate is the live hazard: it FAILs a file where a notification phrase and a background phrase co-occur in one window without a prohibitive marker, and the upstream task adds affirmative prose about what `run_in_background` IS for -- prose that could legitimately place those phrases near each other. If the amended text trips the predicate, fix the text or the window, not the predicate's intent; `CHECK_K_EXCLUDED_RELATIVE_PATHS` is currently empty and should stay empty unless a genuine domain-adapted mechanism justifies an entry, recorded inline with its reason.

(4) Confirm the curated in-scope arrays are still accurate. The upstream document records that three `-hard`-suffixed research agents were retired in the `routing_agents_hard` -> `hard_contracts` migration (23 research agents measured, now 20); verify the arrays reflect the current file set rather than carrying stale entries.

== OUT OF SCOPE ==

Do not re-litigate the bullet wording -- it is settled upstream, and a second divergent wording is the specific failure the single-source discipline exists to prevent.

Do not widen the propagation to agents that have never carried the bullet pair. The upstream document's Item 4 ruling and its Rule 5 Non-Propagation Ruling both record deliberate scope boundaries with stated reasons; extending coverage to new files is separate work, not part of a wording refresh.

Do not change any script's actual waiting behavior, including `lake-build-guard.sh`.

== ACCEPTANCE CRITERIA ==

(1) Every literal copy of the bullet pair matches the amended authoritative text exactly; a repository-wide search finds no surviving copy of the superseded wording and no divergent variant.
(2) The by-path-pointer-only files are identified as such and left unmodified, with the classification recorded.
(3) `lint-agent-contracts.sh` passes, with Checks H, K, and M each confirmed against the amended text rather than assumed.
(4) Any lint exclusion added carries an inline reason naming the domain-adapted mechanism that justifies it; no exclusion is added merely to make a check pass.
(5) Per `.claude/rules/no-task-references-in-deliverables.md`, no edited agent contract or lint script carries a task-number reference.
(6) Every edit lands in the source store, not under `.claude/**`.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `repropagate_bounded_wait_agent_bullets`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

PARENT RECORD STAYS BEHIND: authored as a child of the originating repository's
`produce_fresh_complete_gate_record`, COMPLETED there and not migrating. `parent_task` is null
here; the relation is prose, not an edge.

DEPENDENCY EDGES AT MIGRATION: the single declared edge -- on the upstream re-grounding record,
`reground_foreground_wait_cap_and_idiom` -- survives the move because both ends migrated
together, remapped into this repository's numbering space. Note also that this repository already
holds `audit_cross_extension_bounded_wait_duplication`, which rules on whether the bullet pair
should be INHERITED from one canonical place instead of copied into each contract. If that ruling
lands first, the mechanical propagation this record prescribes changes shape, so check it before
dispatch. No separate edge was added for it: it is already transitively upstream, via the
`same_turn_gate_runs_foreground` edge carried by the re-grounding record this one depends on.

FILE SCOPE AT MIGRATION: DERIVED -- the record carried none. Derived from its `== EDIT TARGET ==`
and `== MEASURED SURFACE ==` sections: the lint script plus the carrying agent contracts.

RE-MEASURED AT MIGRATION, and the body above is now stale on this point: the description states
23 files under `agent-system/extensions/*/agents/` reference `bounded-build-waiter`. Today the
count in this repository is TWENTY-FIVE (`grep -rl bounded-build-waiter agent-system/extensions/*/agents/`),
per extension: books 2, core 2, cslib 3, email 1, latex 1, lean 1, nix 2, nvim 2, python 2,
rust 2, typescript 2, typst 1, web 2, z3 2. The typescript extension's two agents are the
addition. Treat 25 as the live figure, re-derive again at dispatch, and keep Scope item (1)'s
literal-copy-versus-by-path-pointer classification as the thing that actually governs which of
them need the mechanical pass.

---

### 641. Re-ground the documented foreground-wait cap and make the bounded-waiter idiom survive a long wait
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #454 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 454, Task 561

**Description**: Re-ground the documented foreground-wait cap and make the bounded-waiter idiom survive a long wait.

== WHY ==

The canonical bounded-waiter idiom does not behave as documented, and two agents in one orchestration run lost real wall-clock to it.

MEASURED (task 286, issues.jsonl entry_id iss_1794369582063_zvzSyC, class waiter-infra-deviation, severity minor): the canonical idiom -- an inner `timeout 540 bash -c 'while kill -0 "$pid"; do sleep N; done'` loop issued with the Bash tool's own `timeout` parameter raised to 600000 -- was auto-backgrounded by the harness at roughly the 180-second mark DESPITE the raised parameter. This is a harness-level foreground cap distinct from the documented 120000ms Bash-tool default, and neither pattern document anticipates it. The implement agent recovered without ending its turn by switching to a sequence of ~150-second-bounded foreground `kill -0` polls on the same captured PID, issued back-to-back across 8 segments until the process exited naturally with EXIT=0.

This falsifies load-bearing prose in both documents, not a detail. `external-process-wait.md` Rule 1 step (2) states that raising the tool parameter to 600000 is what makes an inner bound "meaningful at all," and its "Why 540 < 600" paragraph derives the 60-second margin from a 600-second foreground budget that the measurement says does not exist. `bounded-build-waiter.md`'s canonical idiom carries `timeout 3000`, and its shape taxonomy declares sub-case 3a ("the call fits under the 600s ceiling but the parameter was left at its default") resolvable by raising the parameter alone. If the real cap is near 180s, 3a's remedy is wrong for everything above the cap and the 3b sequencing path is the normal case rather than the exception.

CORROBORATING OBSERVATION from the same run, attributed to the orchestrate lead's own transcript rather than to a logged entry: the research-phase agent on the same task stalled the orchestration loop across FOUR separate returns because it launched its waiters with `run_in_background` -- which returns immediately -- and therefore idled instead of waiting, returning no-op text of the form "I'll wait for this notification before continuing" each time. The orchestrate lead had to hold the bounded wait itself in the foreground to keep the loop alive. The failure mode therefore has two distinct faces: (a) the documented foreground idiom silently exceeding a harness cap it does not know about, and (b) an agent reaching for `run_in_background` as the apparent fix and thereby not waiting at all. Both cost wall-clock in a run already dominated by a 26-minute gate, so the remedy's value is concrete rather than stylistic.

Face (b) is a documentation gap even though both documents already forbid the shape. `external-process-wait.md` Rule 3 prohibits `run_in_background` for CI waits inside a subagent, and `bounded-build-waiter.md`'s taxonomy shape 1 prohibits it for agent-chosen local-gate backgrounding. The prohibition did not stick because it is stated only negatively: neither document states the mechanical reason -- that `run_in_background` returns control immediately, so it is structurally incapable of being a wait -- nor what the affordance IS legitimately for.

== EDIT TARGET ==

SOURCE STORE, not the deployed tree. Per `.claude/rules/source-store-deploy-boundary.md`, read `source_dir` from `.claude-extensions.json` and edit at the mirroring path beneath it. For the core extension this resolves to:

- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/patterns/external-process-wait.md`
- `/home/benjamin/.config/nvim/agent-system/extensions/core/context/patterns/bounded-build-waiter.md`

Note the source-store copy of `bounded-build-waiter.md` is ahead of the deployed copy (35572 vs 26113 bytes); read the source copy, never the deployed one, as the basis for any edit.

== SCOPE ==

(1) Establish what the real foreground cap actually is. One observation at ~180s is a signal, not a specification. Measure it rather than writing 180 into the documents as given -- determine whether the cap is wall-clock on the call, whether the raised `timeout` parameter has any effect on it at all, and whether it varies. If the measurement cannot pin a single number, the documents should say what is known and prescribe a margin that is safe under the uncertainty, rather than asserting precision that was not measured.

(2) Make the documented idiom one that survives a long wait. The chained-bounded-segments shape is what empirically worked, so prescribe a loop of bounded segments against a captured PID with an explicit re-entry instruction -- not a single call with a large inner timeout. This means `bounded-build-waiter.md`'s "Sizing a Wait Near the Per-Call Ceiling" subsection stops being an edge case for jobs near a 600s ceiling and becomes the governing shape for any wait beyond the measured cap, and `external-process-wait.md` Rule 1's four steps plus its "Why 540 < 600" derivation are restated against the measured cap.

(3) Reconcile the 3a/3b sub-case split in `bounded-build-waiter.md`'s shape taxonomy and in `external-process-wait.md` Rule 1 against the measurement. Whatever band 3a still covers after the measurement, state it; do not leave prose asserting that raising the parameter is sufficient for calls the measurement shows it is not sufficient for.

(4) State plainly why `run_in_background` is NOT the fix for a wait -- it returns immediately, so it cannot block -- and say what it IS for, so the affirmative mechanism is on the page next to the prohibition rather than the prohibition standing alone.

(5) Record the cost of both faces concretely, so a reader can see the remedy is load-bearing rather than cosmetic.

== OUT OF SCOPE ==

Do not change any script's actual waiting behavior as part of this task. If a script needs changing, record it as a separate finding rather than absorbing the work here.

Do not update the literal bullet-pair copies carried by the 23 agent contracts that reference `bounded-build-waiter`, and do not touch `extensions/core/scripts/lint/lint-agent-contracts.sh`. That propagation is a separate, downstream task; `bounded-build-waiter.md`'s own Brittleness Note anticipates it as a mechanical pass following any wording change here. Amend the "Copy this exact text" fenced block in this task only insofar as it is the authoritative source for that wording -- leave its downstream copies alone.

== ACCEPTANCE CRITERIA ==

(1) The real foreground cap is established by measurement, with the method and the result recorded; no number appears in either document that is not either measured or explicitly flagged as a safety margin under stated uncertainty.
(2) Both documents prescribe a chained-bounded-segments shape with a captured PID and an explicit re-entry instruction for any wait beyond the measured cap.
(3) No surviving prose in either document asserts a 600-second foreground budget, or asserts that raising the Bash `timeout` parameter alone resolves a call above the measured cap.
(4) Both documents state affirmatively why `run_in_background` cannot serve as a wait, and what it is for.
(5) The cost of both failure faces is recorded with its source: the implement-side cap overrun cited to the issue-log entry above, the research-side idling attributed to the orchestrate lead's transcript and NOT presented as a logged entry.
(6) Per `.claude/rules/no-task-references-in-deliverables.md`, the documentation edits themselves carry NO task-number references. Task numbers and the entry_id are permitted in this description and in specs/** artifacts only; in the pattern documents, cite durable anchors (file names, section headings, the measured behavior itself).
(7) Every edit lands in the source store, not under `.claude/**`.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `reground_foreground_wait_cap_and_idiom`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

PARENT RECORD STAYS BEHIND: this record was authored as a child of the originating repository's
`produce_fresh_complete_gate_record`, which is COMPLETED there and is not migrating. That edge
cannot be expressed in this repository's numbering space, so `parent_task` is null here and the
relation is recorded as prose instead. The parent is the run the measurement came from, not
unfinished upstream work.

DEPENDENCY EDGES AT MIGRATION: the downstream propagation record
(`repropagate_bounded_wait_agent_bullets`) migrated together with this one, so the edge between
them survives, remapped into this repository's numbering space. Two further edges were ADDED at
migration, against the two tails of the serialized chains already standing in this record's exact
two-file territory: `same_turn_gate_runs_foreground` (which declares both of this record's files)
and `bounded_waiter_load_sizing_and_output_capture` (tail of the
detach-form -> lint-coverage -> load-sizing chain over `bounded-build-waiter.md`). Unlike the
`git-commit-phase.sh` territory, the bounded-waiter cluster here IS serialized by observed house
practice, and this record amends the same load-bearing prose those records amend; dispatching it
concurrently would produce a three-way race on one document.

FILE SCOPE AT MIGRATION: DERIVED -- the record carried none, which the pre-dispatch review
reports as a defect in its own right. Derived from its own `== EDIT TARGET ==` section, which
names both pattern documents explicitly.

== CORROBORATING EVIDENCE, FACE (b), OBSERVED IN THIS REPOSITORY (appended 2026-12-12) ==

Face (b) above -- an agent reaching for a detached run and then idling instead of waiting -- recurred in THIS repository and is re-measurable here, unlike the carried-unverified originating evidence recorded above. Directly observed by the orchestrate lead during session sess_1797115621_82864c, a three-task solver-extension batch.

WHAT HAPPENED. A general-implementation-agent dispatched on the swap-provisioning task committed two phases and then ended its turn with: "I'll pause here and wait for the background suite run to finish; I'll report back once the notification arrives." No notification ever arrived; no suite process was alive anywhere in the session's process tree by the time the lead checked. The dispatch never resumed and the remaining two plan phases were never started.

WHY THIS ENTRY IS WORTH MORE THAN THE ONE ALREADY RECORDED. The phrasing is near-identical to the no-op text this record already attributes to the orchestrate lead's transcript ("I'll wait for this notification before continuing"), reproducing face (b) independently, in a different repository, on a different task type, five weeks later. More pointedly: the agent was carrying the prohibition verbatim in its own body at the time. agents/general-implementation-agent.md states "MUST NOT end the turn on an unresolved local background wait. Detaching a local command and then stopping to wait for a harness completion notification hands the dispatch back unfinished with no handoff and no .return-meta.json". So face (b) is not a documentation gap in the agent contracts -- the literal bullet was present and reached the agent -- which is direct evidence for this record's own premise that the prohibition "did not stick because it is stated only negatively", and for scope item (4), stating affirmatively why a detached run cannot serve as a wait.

MEASURED COST. Phase 1 committed 15:16:14 local, phase 2 at 15:23:23; the turn-ending idle notice followed at 15:27:53. scripts/orchestrate-dispatch-watchdog.sh classified the dispatch STRANDED at 15:54:54 on three independent signals (heartbeat_stale, artifact_quiescent, commit_quiescent). Nothing moved for a further 2 hours 8 minutes, until a human asked why the run was slow -- so the wall-clock cost of this single occurrence exceeded two hours, against the roughly 5 minutes recorded for the originating incident.

CONTRIBUTING HOST HAZARD, relevant to scope item (1)'s measurement. A Bash tool call on this host is moved to the background after roughly 170 to 180 seconds regardless of the timeout requested, and a requested timeout above 600000 ms silently caps at 600000 ms. An agent that detaches a long run and expects a completion callback can therefore find its output already complete on disk with no notification ever delivered -- which is consistent with what was observed here and independently corroborates the ~180s cap figure this record's scope item (1) exists to establish.

SEPARATE FINDING, DELIBERATELY NOT ABSORBED HERE (per this record's own OUT OF SCOPE direction). That a carrying agent violated a literally-present MUST NOT raises whether this class is enforceable mechanically at all: lint-agent-contracts.sh Check K lints agent FILES for the detach-then-await antipattern, but nothing observes agent BEHAVIOR at turn end, so no existing surface could have caught this. Whether a Stop-stage or return-metadata-stage check could observe an outstanding detached job is a question for its own record, not this one; the prose scope above is unchanged by it.

---

### 640. Add a derived-percentage bug class to the census methodology standard
- **Effort**: 30 minutes
- **Status**: [RESEARCHED]
- **Task Type**: markdown
- **Topic**: agent-system
- **Dependencies**: None
- **Research**: [640_guard_derived_percentage_claims/reports/01_guard-derived-percentage-claims.md]

**Description**: Observed during task 275's research phase, session sess_1791884846_4f1288; cited evidence: entry_id iss_1791885300710_wlLHuY in specs/275_refactor_repo_tooling_to_four_layer_architecture/issues.jsonl. MEASURED: task 275's seed report claimed 'docs/ci.md is 94% generated (1,372 of 1,457 lines inside GENERATED markers)'. The true figure is 7% (103 lines). The author measured the span from the first BEGIN marker to the last END marker, rather than summing the content inside each marker pair; the numerator was thereby inflated by every line lying between the generated regions, and 1,354 lines of hand-written prose were counted as generated. The false figure was load-bearing -- it was the stated justification for the program's entire recommended first wave -- and it was caught only because the research phase was instructed to re-derive rather than trust the seed. context/standards/census-methodology.md already codifies a Three-Part Rule (derive once; record the exact command; cross-check before publishing or acting) and a 'Three Bug Classes' catalogue, each class a specific previously-observed way a repo-wide count silently comes out wrong. This defect is a fourth such class and belongs in that catalogue: for a RATIO or PERCENTAGE over delimited regions, measuring the outer span between the first opening delimiter and the last closing delimiter instead of summing each delimiter pair's own interior. SCOPE DISCIPLINE -- this is deliberately the smallest and lowest-value of the three items in its batch, approved on the understanding that this instance was already caught and corrected. It must not be inflated. Add the bug class as prose, with the concrete 94%-vs-7% numbers as its worked example and both measurement methods named, plus the authoring/review instruction that a published percentage states its numerator and denominator separately and is cross-checked per part 3 of the existing Three-Part Rule. Do NOT add a new enforcement script, a new census-count.sh subcommand, a lint, or a hook. ACCEPTANCE CRITERIA: (1) census-methodology.md carries the new bug class in the same shape as the three existing ones, with the measured 94%/7% worked example and both the wrong (outer-span) and right (per-pair sum) methods named; (2) the authoring instruction for derived-percentage claims is stated explicitly and tied to the existing Three-Part Rule rather than restating it; (3) no new script, subcommand, test or hook is added by this task; (4) the file stays internally consistent with its own claim that census-count.sh is the shipped tool implementing the method -- if the new class has no corresponding subcommand, say so plainly rather than implying one exists. EDIT TARGET: the source store at /home/benjamin/.config/nvim/agent-system/extensions/core -- this repo's .claude/ is a gitignored deploy artifact and edits there are wiped by the next regeneration.

== MIGRATION PROVENANCE (appended on relocation; everything above is the original record, verbatim) ==

RELOCATED into this repository on 2026-11-16 from the Logos/Verification repository
(~/Projects/Logos/Verification/specs/), where it was filed as `guard_derived_percentage_claims`. Every edit target it
names resolves only under this repository's source store at `agent-system/extensions/**`, and the
originating repository carries no `agent-system/` directory at all -- only a deployed `.claude/`
tree plus a `.claude-extensions.json` whose `source_dir` points here. A dispatch picking this
record up there could read nothing it was meant to edit and commit nothing it managed to write.
Procedure followed: `context/patterns/cross-repo-task-migration.md`.

CITATION RESOLVABILITY: every `specs/{NNN}_{slug}/issues.jsonl` path and `iss_*` entry_id cited
above resolves under the ORIGINATING repository, not this one. Read them repository-qualified --
`~/Projects/Logos/Verification/specs/<task-dir>/issues.jsonl`. No evidence was copied across; that
repository remains the single store of record for those entries.

DEPENDENCY EDGES AT MIGRATION: none in either direction, before or after the move.

FILE SCOPE AT MIGRATION: the single declared path, rewritten from the originating repository's
absolute source-store form to this repository's relative house style. Nothing dropped, nothing
derived.

TERRITORY CONTENTION: none. No open record in this repository declares
`context/standards/census-methodology.md`.

---

### 605. Flag an advisory known-failures roster row whose named suite now passes
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 476, Task 480, Task 523, Task 586, Task 604
- **Research**: [605_known_failures_roster_staleness_check/reports/01_known-failures-staleness-check.md]
- **Plan**: [605_known_failures_roster_staleness_check/plans/01_roster-staleness-check.md]
- **Summary**: [605_known_failures_roster_staleness_check/summaries/01_roster-staleness-check-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. scripts/tests/known-failures.txt is an ADVISORY-ONLY baseline roster: run-all.sh reads it to
annotate a failing suite EXPECTED vs NEW, and a missing or truncated file changes nothing about
which suites run. That advisory status is exactly why a row that has gone STALE -- its named suite
now passes -- fails nothing and rots silently. Three such rows existed and were found only because
a human looked during planning; neither the dispatch description nor the research report had named
them. Add a check that FLAGS a roster row whose named suite now passes.

=== WHERE THE TWO INPUTS ALREADY MEET ===

run-all.sh already holds both halves at classification time:
  - KNOWN_FAILURE_CATEGORY, the basename-keyed map built from the roster (~lines 538-547), and
  - the per-suite pass/fail results it classifies against (~lines 966-988).
The stale-row check is the INVERSE of the lookup already there: today it asks "is this FAILING
suite in the roster"; the new check asks "is this ROSTER ROW's suite passing". Prefer that site
over a new standalone scanner unless there is a stated reason not to -- a separate scanner would
have to re-run the corpus to learn what run-all.sh already knows.

=== THE LOAD-BEARING DISTINCTION: PASSED vs NOT RUN ===

run-all.sh supports narrowing its suite set. A roster row whose suite was NOT RUN in a given
invocation must NOT be reported stale -- only a row whose suite RAN and PASSED. Getting this wrong
turns every narrowed run into a false-positive generator, which is how an advisory report earns
being ignored or deleted. State the predicate explicitly and cover the narrowed-run case in the
verification, not just the full-corpus case.

=== ADVISORY STATUS MUST SURVIVE ===

The roster is advisory by deliberate design (see known-failures.txt's own header and run-all.sh's
--fail-on-new contract). A stale-row report must therefore stay a REPORT, not become a new failure
mode. Rule explicitly on which it is -- an unconditional warning line, a --fail-on-new-style
opt-in, or silent-by-default -- and do not let it change the exit status of a run that would
otherwise be green absent an explicit opt-in.

=== CURRENT ROSTER STATE (verified at task-creation time, so no cleanup is owed) ===

The three stale rows that motivated this are ALREADY REMOVED. known-failures.txt currently carries
exactly three rows, none naming the repaired suites:
  test-run-all-parallel.sh|intermittent|...
  test-gate-cache-equivalence.sh|load-sensitive|...
  test-verify-deploy-context-budget.sh|real-defect|...
This task is therefore purely the missing CHECK. Do not spend a phase re-removing rows that are
already gone, and do not treat those three live rows as stale without actually running them.
Note the roster header already states the standing policy this check mechanizes: a `needs-owner`
row "is a known gap, not an accepted steady state".

=== NON-GOALS ===
- Do NOT make the roster authoritative or non-advisory.
- Do NOT remove or re-triage the three live rows as part of this work.
- Do NOT build the fixture dependency-declaration drift lint here; that is the prerequisite task.

=== DEPENDENCY RATIONALE ===

Depends on the fixture-drift-lint task for SERIALIZATION, not semantics -- nothing here needs that
detector to exist first. Both tasks land guidance in context/standards/shell-script-testing.md, and
an unordered overlap on a shared file is batched as a sequence rather than excluded, per
context/patterns/batch-orchestration-guardrails.md's "Batching Is the Default".

=== AUDIT TRAIL (citations backing this proposal) ===
Raised by /orchestrate's conclusion stage, session sess_1794402680_74378a, channel (b)
(agent-system change request); approved by the user at the orchestrate-lead level before dispatch.
- task 569, entry_id iss_1794382676221_Vzf8li -- class "incomplete prior remedy", severity minor:
  the three stale known-failures.txt rows, named by neither the dispatch description nor the
  research report, discovered during planning and added as a plan phase. This is the citation that
  drives this task.
- task 569, entry_id iss_1794382148686_HUfPaU -- class "stale dispatch description", severity
  minor: the paired citation, which drives this proposal's sibling fixture-drift-lint task.
Both citations are from the same task, so there is no cross-task grouping to preserve. Neither
carried a suggested_channel hint, so no hint override applies.

=== GAP CONFIRMED MECHANICALLY AT TASK-CREATION TIME ===
run-all.sh's classification loop iterates FAILED_SUITE_NAMES only and asks
KNOWN_FAILURE_CATEGORY["$base"] per FAILING suite. Nothing anywhere in the script iterates the
roster itself, and a grep for stale/now-pass/obsolete row handling returns no hit in any
roster-related code path. The inverse direction is genuinely absent, not merely undocumented.

=== FILE TERRITORY (backlog reconciliation run at task-creation time) ===
Mechanically corroborated overlaps against the open backlog, from
scripts/audit-task-proposals.sh. None is a duplicate; each is shared territory to sequence:
  BOTH scripts/tests/run-all.sh AND scripts/tests/known-failures.txt
        -- shared with #586 (the standing suite/gate wall-clock cost consumer, whose
           delete/optimize/DEMOTE remit edits roster rows). This is the strongest mechanical
           overlap in the corpus for this task: two shared paths. Subjects are disjoint (cost
           versus row staleness), so this is a sequencing concern, not a merge. Note #586 is a
           STANDING task, so do not take a dependency on its completion.
  scripts/tests/run-all.sh                 -- also shared with #476 (declare the red Gate 8
                                              suites expected, i.e. ADDING roster rows -- the
                                              opposite direction from this task) and #584.
  context/standards/shell-script-testing.md -- shared with #511, #523, and this proposal's own
                                              prerequisite task.
Every other audit verdict was Pass-2 semantic only (mech=none, no shared paths) and is
uncorroborated noise -- the scorer's known inflation against verbose corpus records. The closed
record that built the EXPECTED/NEW machinery this task inverts was checked; the absence of any
roster-side iteration in today's run-all.sh is the direct evidence that it stopped at the
failure-side direction.
=== AMENDMENT: A SECOND STALENESS DIMENSION -- DANGLING PATH CITATIONS ===

The check this task builds must cover TWO kinds of roster rot, not one. The original dimension
above is "the named suite now passes". The second, added here, is "a path this row CITES no
longer resolves".

MEASURED INSTANCE. known-failures.txt's test-gate-cache-equivalence.sh row cites
`specs/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md` as its triage
home. That task has since been archived, so the live path is
`specs/archive/170_isolate_shell_suites_from_host_state/reports/02_corpus-triage-ledger.md`. The
cited path does not resolve. Nothing flagged it; it was found only because a human followed the
citation while triaging that suite.

WHY THIS BELONGS HERE RATHER THAN IN ITS OWN TASK. It is the same silent rot in the same advisory
file, discovered the same way (a human happening to look), and closable by the same check at the
same site. A roster row's value is almost entirely in its reason text and the pointers that text
carries -- a row whose citation dead-ends has already lost most of its worth, exactly like a row
whose suite now passes. Building a separate scanner for it would duplicate this task's own
machinery.

SCOPE OF THE PATH CHECK. Validate `specs/`-rooted path citations appearing in a roster row's
reason field: flag a cited path that does not exist on disk, and where an archived sibling DOES
exist at `specs/archive/<same-basename>/...`, say so in the finding so the fix is obvious. Do not
attempt to repair the row automatically -- a citation may be stale for reasons other than
archival (a renamed report, a genuinely deleted record), and guessing is worse than reporting.
Do not extend this to arbitrary URLs or to prose mentions that are not path-shaped.

THE ADVISORY-STATUS AND PASSED-vs-NOT-RUN RULINGS ABOVE APPLY UNCHANGED to this second dimension.
A dangling citation is a REPORT, never a new failure mode, and must not change the exit status of
an otherwise-green run absent an explicit opt-in.

=== CORRECTION TO "CURRENT ROSTER STATE" ABOVE ===

That section states the roster carries exactly three rows. It now carries FOUR -- a
test-double-loading-check.sh row (class real-defect, Case 5 bucket-classification assertion) has
been added since this description was written. The section's substantive point is unaffected: the
three stale rows that motivated this task are still gone, and this task is still purely the
missing check. Verify the live roster contents before relying on any count stated here.

---

### 596. Separate generator-written files from hand-edited read-only scope declarations
- **Effort**: medium
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #593 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 594, Task 595, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 918, iss_1794387273674_2UjfIi}

OBSERVED DEFECT (severity: minor). Two provisions of ONE plan contradicted each other about the
same file. 918's plan risk table declared
`FormalSystem/Metalogic/Decidability/RaySummary/README.md` READ-ONLY (a sibling task holds it in
its `file_scope`), while that same plan's Phase 7 Scope Hypothesis instructed the implementer to
"add any file they touch that is absent here" -- and `check-module-invariants.sh --emit-inventory`
rewrites four tracked files, that README among them.

The implementation resolved it by running the regeneration anyway (leaving the INV gate red from
the task's own new module was the worse outcome) and recorded the tension rather than silently
picking a side.

ROOT SHAPE OF THE DEFECT. The plan-authoring contract has a single category -- "read-only" --
covering two materially different things: a file a HUMAN/agent must not hand-edit because another
task owns it, and a file a GENERATOR rewrites wholesale as a side effect of a gate the plan
itself requires to be green. The second is not an edit the plan can decline to make; declaring it
read-only states an obligation the plan cannot keep.

CHANGE REQUEST. Reconcile the contract so a risk table's read-only declaration and a phase's
generated-file regeneration surface cannot disagree. The suggested shape (not mandated -- assess
it): require generator-written files to be declared as a DISTINCT category from hand-edited
read-only ones, so a plan can say "this file will be rewritten by <generator>, not hand-edited,
and that is expected" without either lying about read-only status or being silently out of scope.
Whatever shape is chosen must also settle how such a file interacts with the Scope-Hypothesis
self-consistency obligation and with a sibling task's `file_scope` claim on the same path.

CURRENT STATE TO READ FIRST. plan-format.md already carries a "Files to modify" authoring shape
with its own enforcement level, a "### Scope-Hypothesis / task-list self-consistency obligation",
and a "## Risks & Mitigations" section in the skeleton. The fix almost certainly belongs in the
interaction between those, not in a new top-level section.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir for the `core` extension resolves
from .claude-extensions.json to /home/benjamin/.config/nvim/agent-system/extensions/core. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "Files to modify" enforcement-level subsections, the Scope-Hypothesis self-consistency
  obligation, and the "## Risks & Mitigations" skeleton entry)

NOTE ON FILE TERRITORY: plan-format.md is shared with the sibling tasks created from this same
approved batch; this task is last in that serialized chain.

OPEN-RECORD RECONCILIATION -- READ THIS BEFORE PLANNING (backlog audit run at creation time;
verdict recorded verbatim in this entry's `audit_verdict` field). Verdict `subset-of-open` against
#912 `coupled_generated_surfaces_in_plan_authoring` [not_started]: this task's entire declared
file scope (`core/context/formats/plan-format.md`) is a mechanical SUBSET of #912's, and the
subject is adjacent rather than merely co-located.

#912's Defect A targets the same mechanism from the other side: it asks for "a general,
repo-agnostic coupled-generated-surface declaration obligation in
core/context/formats/plan-format.md's 'Files to modify' contract", i.e. that a phase whose edits
move a quantity a generated artifact derives MUST declare that artifact's path in the SAME phase's
Files to modify block and schedule its regeneration there. #912 names
`scripts/check-module-invariants.sh` and the generated README inventory blocks explicitly -- the
very generator and the very README this task's evidence is about.

RULING, rendered at creation time rather than deferred: this record is filed as a REFINEMENT of
#912's remedy (i), not as independent work, and carries a hard dependency on #912. #912 establishes
that a generated surface must be DECLARED; this record adds the distinction #912 does not make --
that a generator-written file is a DIFFERENT CATEGORY from a hand-edited read-only one, so a risk
table cannot declare the former read-only without stating an obligation the plan cannot keep. The
918 evidence is the post-#912-filing recurrence that shows declaration alone is insufficient.

THEREFORE, explicitly admissible outcomes for this record, to be decided in its own research phase
rather than assumed: (a) if #912's implementation already distinguishes generator-written from
hand-edited read-only scope when it lands, close this record as covered, naming #912's artifact as
the discharging evidence -- do NOT re-litigate it; (b) otherwise, implement the distinction here on
top of #912's landed obligation. Silently duplicating #912's remedy is the one outcome ruled out.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 595. Define Goal Polarity semantics for decision-gate plans
- **Effort**: medium
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #593 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 539, Task 593, Task 594, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 917, iss_1794372876974_DWXNdc}

OBSERVED DEFECT (severity: minor). plan-format.md requires a `## Lean Challenge Statements` block
whose identifier set equals the plan's Goals, and lean-plan-compliance-check.sh's Final
Verification Stage spot-check then requires every named identifier to be PRESENT in the resolved
Lean source roots. A DECISION-GATE plan -- one whose later phases may legitimately close
`[COMPLETED WITH EXCLUSIONS]` because the gate resolved the other way -- cannot satisfy those
must-exist semantics. The `refutation` polarity is equally wrong for it: the identifiers are not
required to be ABSENT either.

917 worked around this by declaring an explicit non-`refutation` Goal Polarity value, which makes
the spot-check record `compliance_check: "skipped"` with a stated reason. That is the documented
mixed-polarity escape hatch, used here for a purpose it was not written for.

CHANGE REQUEST. The polarity vocabulary has no `conditional` value. Pick one of two resolutions
and implement it fully:
(a) add a `conditional` value with DEFINED check semantics for decision-gate plans (what the
    spot-check asserts, and what it records, when the gate may foreclose a Goal); or
(b) document the non-`refutation`-polarity workaround as the SANCTIONED route for decision-gate
    plans, named as such in plan-format.md, so the next planner does not rediscover it.
Resolution (b) is cheaper and may well be correct -- do not assume (a) is the answer. Whichever
is chosen, the existing `refutation` and mixed-polarity semantics must not change behaviour for
plans already relying on them.

CURRENT STATE TO READ FIRST. plan-format.md's "## Goal Polarity (optional, lean/lean4 plans)"
section already defines: field-absent default (every identifier must be present), `refutation`
(every identifier must be absent), and the mixed-polarity ruling (any explicitly declared
non-`refutation` value records `skipped` with a stated reason). Note the implication: the escape
hatch already works mechanically -- what is missing is naming it for this case.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir resolves from .claude-extensions.json
to /home/benjamin/.config/nvim/agent-system/extensions/{core,lean}. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "## Goal Polarity (optional, lean/lean4 plans)" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh
  (only if resolution (a) is chosen)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh

NOTE ON FILE TERRITORY: plan-format.md and lean-plan-compliance-check.sh are shared with the
sibling tasks created from this same approved batch; this task is serialized behind the
symmetric-pair phase-sizing task, which is itself behind the pinned-signature-measurement task.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). Verdict `overlaps-open` against #912
`coupled_generated_surfaces_in_plan_authoring` and #914
`batch_gate_deferral_narrowing_for_project_sources`, both [not_started], 1 shared path each:
`core/context/formats/plan-format.md`. RULING: not duplicates -- file territory only; neither
record concerns Goal Polarity. Dependency edges on both are recorded rather than exclusions.
Separately, the audit's highest-scoring closed match is #785
`lean_plan_gate_collision_authoring_guidance` (semantic 0.68), which authored the gate-collision
conditions this plan-format area sits in, and #827 `plan_self_consistency_and_artifact_existence`
(0.64). Read both before planning and decide explicitly whether the decision-gate polarity case is
already addressed there; the 917 evidence is a post-closure recurrence, which is why it is filed.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 594. Size symmetric-pair phases and iteration obligations separately
- **Effort**: medium
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #593 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 593, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entry; audit the proposal against it before acting):
- {task 918, iss_1794387530357_nlDygI}

OBSERVED DEFECT (severity: costly). Phase sizing. 918's Phase 3 budgeted 2.5 hours and an
estimated +220 lines for "both directions" of the composite splice. The raising primitive's
ADMISSIBILITY HALF ALONE came to +276 lines -- the single estimate for a symmetric pair was
already exceeded by one of its two halves.

Two compounding omissions, both invisible in the plan's task list:
- The raise must be ITERATED to reach an exact multiple of `P + 1`. The only landed iterate
  carries the pending-forever hypothesis that the task's own regime DENIES -- in two separate
  places. None of this appeared as a task-list item.
- The composite's formulation had to be REDESIGNED mid-phase to be iterable at all.

Outcome: three of seven phases landed rather than seven.

CHANGE REQUEST. Add a plan-authoring rule with two clauses:
(1) A phase claiming "both directions" -- or any symmetric pair, biconditional, or round-trip of
    a primitive -- must size and schedule EACH DIRECTION SEPARATELY. One budget covering a
    symmetric pair is not a budget.
(2) An ITERATION or CLOSURE obligation on a landed primitive (iterate to reach a multiple, take a
    transitive/reflexive closure, discharge a hypothesis the regime denies) must appear as its
    OWN NAMED task-list item, not be absorbed into the primitive's phase.
Make both clauses checkable: state the enforcement level (blocking vs advisory) in the same style
as plan-format.md's existing enforcement-level subsections, and say what a reviewer or script
looks for.

CURRENT STATE TO READ FIRST. plan-format.md already carries "## Implementation Phases (format)",
a "### Counts-are-hypotheses obligation", a "### Cross-phase ceiling consistency obligation", and
per-obligation "### Enforcement level" subsections -- the new rule should match that established
shape rather than invent a new one. hard-mode-routing.md separately states phase sizing (H8) as
"each phase bounded to one agent run (~100-500 lines output)"; the +276-line half inside a
+220-line budget is a direct H8 datapoint, so check whether H8's wording also needs the
symmetric-pair clause. planner-agent.md is the agent that must actually apply the rule.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir for the `core` extension resolves
from .claude-extensions.json to /home/benjamin/.config/nvim/agent-system/extensions/core. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  ("## Implementation Phases (format)" and its obligation/enforcement-level subsections)
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/guides/hard-mode-routing.md
  (the H8 phase-sizing entry)
- /home/benjamin/.config/nvim/agent-system/extensions/core/agents/planner-agent.md

NOTE ON FILE TERRITORY: plan-format.md is shared with the sibling tasks created from this same
approved batch; this task is serialized behind the pinned-signature-measurement task.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). The audit emitted `duplicate-of-open` against #912
`coupled_generated_surfaces_in_plan_authoring` [not_started] (2 shared paths:
`core/context/formats/plan-format.md`, `core/agents/planner-agent.md`; semantic score 0.40).
RULING: NOT a duplicate -- the shared verdict is driven by file territory, not subject. #912's two
defects are (A) coupled generated surfaces going undeclared in a phase's Files to modify, and (B)
`linter.style.longFile` acceptance-window semantics. Neither is phase SIZING of a symmetric pair,
and neither covers an unscheduled iteration/closure obligation. What IS shared is the authoring
surface: #912 adds a declaration obligation to plan-format.md's "Files to modify" contract and adds
a lean-context pointer to planner-agent.md. A dependency edge on #912 is recorded rather than an
exclusion, so this task amends plan-format.md and planner-agent.md after #912's edits land, not
against a stale reading of them. #914 also carries plan-format.md in its scope; an edge on it is
recorded for the same reason.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 593. Require pinned Lean Challenge signatures to be measured at plan time
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 451, Task 588, Task 597, Task 599

**Description**: Agent-system change request from the /orchestrate conclusion stage (channel b), approved by the user.

ORIGINATING EVIDENCE (issue-log entries; audit the proposal against these before acting):
- {task 917, iss_1794374793101_psy7sY}
- {task 917, iss_1794375246019_OW3KwL}

OBSERVED DEFECT (severity: blocking). Pinned Lean Challenge signatures were authored without
being measured. 917's Phase 4 pinned statement for `exists_deleted_ladderPath_of_next_region_nxt`
was unprovable AS PINNED -- incomplete by exactly one hypothesis (`nxtAt g z <= cntAt g z`).

The plan's own Decision 3 had assumed every pin between `z` and the deleted block is undisplaced.
Their POSITIONS are; but `delCnt` lowers the VALUE of the pin starting the region that contains
the block, by exactly `l`. The deficit was measured by compiling the proof with and without the
hypothesis (both variants preserved under that task's evidence/), the phase was marked BLOCKED
per lean plan-compliance.md's Statement Fidelity rule rather than laundering the extra hypothesis
under the pinned name, and a mid-task plan revision was required.

THE PRACTICE THAT AVOIDED IT ALREADY EXISTS, VOLUNTARILY. 918's planner then measured all four of
its pinned arithmetic statements through `lake env lean` BEFORE closing the plan, and deliberately
left its gate-dependent signatures unpinned -- recording in its own Decisions that an unmeasured
pin is exactly what forced 917's revision.

CHANGE REQUEST. Promote that voluntary practice into the plan-authoring contract: a pinned
Challenge signature must EITHER be compiled sorry-free at plan time (evidence recorded) OR be
explicitly marked unpinned / gate-dependent. Define what "measured" means operationally (what
command, what evidence, where recorded) and what the compliance checker does with an unmeasured
pin, so the obligation is checkable rather than aspirational.

CONSTRAINT TO PRESERVE. Statement Fidelity must stay intact: the point is not to permit
weakening a pinned statement once reality disagrees, it is to make the disagreement surface at
plan time instead of mid-implementation.

EDIT TARGET (source store, NOT the deployed mirror). Per .claude/rules/source-store-deploy-boundary.md,
`.claude/**` here is a gitignored deploy artifact; source_dir resolves from .claude-extensions.json
to /home/benjamin/.config/nvim/agent-system/extensions/{core,lean}. Edit:
- /home/benjamin/.config/nvim/agent-system/extensions/core/context/formats/plan-format.md
  (the "## Lean Challenge Statements (format, lean/lean4 plans only)" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/rules/plan-compliance.md
  (the "## Statement Fidelity" section)
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh
- /home/benjamin/.config/nvim/agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh

NOTE ON FILE TERRITORY: plan-format.md and lean-plan-compliance-check.sh are shared with the
sibling tasks created from this same approved batch (goal-polarity semantics for decision-gate
plans; generator-written vs read-only scope; symmetric-pair phase sizing). This task is first in
that serialized chain; the others depend on it.

OPEN-RECORD RECONCILIATION (backlog audit run at creation time; verdict recorded verbatim in this
entry's `audit_verdict` field). Verdict `overlaps-open` against #912
`coupled_generated_surfaces_in_plan_authoring` and #914
`batch_gate_deferral_narrowing_for_project_sources`, both [not_started], 1 shared path each:
`core/context/formats/plan-format.md`. RULING: not duplicates -- neither record concerns Lean
Challenge pin measurement; the shared verdict is file territory only. Dependency edges on both are
recorded rather than exclusions, so this task amends plan-format.md after their edits land.
Separately, two CLOSED records sit near this subject and must be decided explicitly rather than
silently resurrected or silently skipped: #813 `lean_plan_challenge_block_authoring_contract` and
#824 `fixture_dependent_challenge_statement_pinning` (both surfaced `covered-by-closed`). Read
both before planning: if either already fixes the measurement obligation, say so and close this
record against it; the 917 evidence is a post-closure recurrence, which is why it is filed.
=== MIGRATION NOTE (filed in this repository, not in the one that generated it) ===

ORIGIN. This record was created by the conclusion stage (channel (b), agent-system changes) of an
/orchestrate invocation over the ProofChecker repository, user-approved at the lead level and
dispatched to the meta builder for task creation only. It was first written into that repository's
task space by mistake and migrated here, because its work targets the shared source store under
~/.config/nvim/agent-system/** and therefore cannot be performed or committed from the repository
it was authored in. The description above this note is preserved verbatim from that authoring,
including every iss_* citation id; only this note was added.

CITATION RESOLVABILITY (how the cross-repo citation requirement was discharged). Every iss_* id
cited above was confirmed present in the originating repository and nowhere else. Read from inside
this repository a bare specs/NNN_.../issues.jsonl path resolves to nothing, so the approach chosen
here is REPO-QUALIFIED ABSOLUTE PATHS. The two issue logs holding every id cited above are:
  /home/benjamin/Projects/BimodalLogic/specs/917_forward_slack_witnessed_discharge_or_refutation/issues.jsonl
  /home/benjamin/Projects/BimodalLogic/specs/918_ladder_cell_index_positive_factorization/issues.jsonl
Each cited id was verified to resolve in one of those two files at migration time. Where the text
above names a bare task number from the originating repository, read it as a pointer into that
repository's space, never this one's.

FILE SCOPE. The scope above declares source-store paths only, matching this repository's house
style. The authoring repository recorded them as absolute ~/.config/nvim/agent-system/** paths;
they are relativized here because agent-system/** is a real path in this repository's tree, which
is what this repository's own admission overlap gate runs over. This is a consequence of the move,
not a correction of an authoring error.

DROPPED DEPENDENCY EDGES, RULED ON EXPLICITLY. The authoring repository gave this record numeric
dependency edges on two records in ITS space. Those numbers are meaningless in this repository's
space, so the edges were dropped rather than carried across or silently reinterpreted. Neither
record has been migrated here yet; both are part of the known mis-sited-agent-system-task delta
that this repository already tracks. Their durable anchors are the slugs
coupled_generated_surfaces_in_plan_authoring and batch_gate_deferral_narrowing_for_project_sources.
Re-point the edge at whichever one is migrated here if it lands before this record is planned;
until then, read whichever of the two touches this record's own file_scope before planning, so
nothing plans against a stale reading of a file they will rewrite.

EDGES RE-POINTED (amended 2026-11-11). The paragraph above recorded that the two records whose
numeric edges were dropped on migration had not yet been migrated into this repository. Both have
since been migrated in a later sweep of the same backlog and are live here, so the edges they
stood for are now expressible and have been restored as real dependency edges on this record:
coupled_generated_surfaces_in_plan_authoring and
batch_gate_deferral_narrowing_for_project_sources. Match on those slugs; the numbers now carried
in this record's dependencies array belong to this repository's own space. Nothing else about the
dropped-edge reasoning changes -- it records correctly why the source repository's numbers could
not be carried across.

---

### 586. Stand up the suite and gate wall-clock cost consumer: delete, optimize, or demote every suite the probe indicts
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476, Task 764, Task 776
- **Research**: [586_suite_gate_cost_standing_consumer/reports/02_suite-cost-verdict-table.md]
- **Plan**: [586_suite_gate_cost_standing_consumer/plans/02_suite-cost-consumer-actions.md]
- **Summary**: [586_suite_gate_cost_standing_consumer/summaries/02_suite-cost-consumer-actions-summary.md]

**Description**: STANDING CONSUMER for the suite/gate wall-clock cost probes (measure-gate-costs.sh -> gate-cost-model.csv, tests/suite-cost-hints.txt), neither of which has a consumer acting on its output. Filed as ONE standing task per ROADMAP Settled decision 16 (a systemic cost is filed against a probe's output, not as a stream of point defects), which also records that the predecessor probe has had no standing consumer since its own work landed.

MEASURED 2026-11-10, CARRIED-UNVERIFIED, re-derive first: 149 suites, 23.5 min total serial wall time; the top 10 are 78% of that and test-gate-cache-equivalence.sh alone is 38% (543s). gate-cost-model.csv puts gate8 at 662,462ms. 35 of 149 suites re-invoke the full run-all.sh or verify-deploy.sh inside throwaway fixture copies; 1,780 leaked /tmp fixtures totalling 1.1GB were observed, because run-all.sh dispatches suites under 'timeout -k 5 600' and SIGKILL skips the EXIT trap.

NOT A DUPLICATE of the archived systematic script-and-test-corpus-efficiency record, and the backlog audit's 50% semantic match on it is the recall-biased over-inclusion that matcher's own header warns about. That record optimised for CORPUS SIZE (duplication, boilerplate, NET-TEST/NET-MD deletion deltas), not wall clock. Its one runtime-touching phase built a shared deployed-tree fixture and found the eligible consumer set to be exactly ONE suite, explicitly excluding gate-cache-equivalence and the other flag-matrix meta-suites BY CONSTRUCTION on the ground that 'the variance across invocations is what it verifies'. That exclusion is precisely why the expensive suites survived, and this record's objective function (wall clock, with deletion authority) is different.

OWNER RULING: this audit MAY DELETE suites outright, not merely optimize or demote them. Settled discrimination rule for the recursive meta-suite class: DELETE when a verify-deploy gate already asserts the same property against the real tree; KEEP when the fixture reaches a state the real tree cannot be put into (crash nets, stale-lock reclaim, nested invocation, fail-open degradation).

Seed report: specs/586_suite_gate_cost_standing_consumer/reports/01_suite-gate-cost-audit.md

SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh.
=== AMENDMENT 2026-11-26: FOUR FINDINGS RE-DERIVED LIVE, ONE OF THEM A CHANGE IN KIND ===

Re-derived this date from agent-system/extensions/core/scripts/tests/suite-cost-hints.txt and
scripts/tests/run-all.sh, independently of the carried 2026-11-10 figures above. Two of the
carried figures CORROBORATE within rounding and may now be treated as re-derived rather than
carried-unverified: the hinted corpus totals 1,406,493ms across 156 hinted suites (23.4 min
serial), and test-gate-cache-equivalence.sh accounts for 543,000ms of it (39%). The suite count
has grown from the carried 149 to 184 test-*.sh files in core, and 220 across all extensions.

(1) A CHANGE IN KIND, not degree -- the tail suite no longer merely dominates, it now returns
NOTHING. run-all.sh dispatches every suite under a uniform RUN_ALL_SUITE_TIMEOUT_S bound of 600s
(scripts/tests/run-all.sh, `timeout -k 5 "$RUN_ALL_SUITE_TIMEOUT_S"`). At the carried 543s,
test-gate-cache-equivalence.sh fit inside that bound with ~57s of headroom. It no longer does: it
was observed exceeding the bound and being killed twice independently on this date, by two
separate dispatches, and the harness itself tags the result "1 expected, 0 NEW" via its
known-failures.txt row. The sweep therefore now spends its single largest cost block -- a full ten
minutes -- to obtain zero verification signal. This reframes the discrimination rule above for
this one suite: the DELETE-vs-KEEP question is no longer only about whether a verify-deploy gate
asserts the same property, because a suite that cannot finish inside the harness's own bound is
asserting nothing either way. Rule explicitly on whether the remedy is to fix it, split it,
raise or tighten its bound, or move it to a cost class the sweep does not run -- and if it is
reclassified out of the sweep, name its new home rather than leaving it homeless.

(2) PARALLELISM IS CAPPED FAR BELOW THE HOST. run-all.sh sets JOBS_CAP=4 as a fixed constant, so
`--jobs auto` resolves to 4 on a host reporting nproc=24. The script's own header carries a
rejected-alternatives note arguing that raising the cap "would buy nothing", explicitly derived
against suite-cost-hints.txt's figures at the time it was written. That derivation predates the
current profile, in which a single killed 600s suite sets the wall-clock floor regardless of job
count -- which both weakens the case for raising the cap (Amdahl: the tail dominates) AND changes
what the remaining ~863s of work costs at 4 jobs versus more. Re-derive the cap against measured
evidence; do not assume either direction, and if the existing note's conclusion survives
re-derivation, say so rather than silently leaving it unexamined.

(3) A SERIAL PREFIX RUNS BEFORE THE POOL. Seven suites named in run-all.sh's
LOAD_SENSITIVE_BASENAMES array (test-lake-build-guard.sh, test-state-write-concurrency.sh,
test-state-write-regen-timing.sh, test-four-tier-conflict.sh, test-run-all-parallel.sh,
test-lint-shellcheck-parallel.sh, test-gate-lock.sh) are run alone and serially BEFORE the
parallel pool starts, regardless of --jobs, because they make timing or lock-contention
assertions. That is a sound reason to serialize them, so this is a measurement request rather
than a defect report: the prefix's own wall-clock contribution is not currently stated anywhere,
so it cannot be weighed against the pool's.

(4) 28 SUITES ARE SCHEDULED BLIND. suite-cost-hints.txt carries 156 entries against 184 core
suites on disk. Scheduling order is derived from that file, so 28 suites are ordered with no cost
data at all. Regenerate hints covering every suite; the file's own header already states it is a
re-runnable probe output rather than a hand-curated snapshot, and that truncating it must never
change WHICH suites run, only their order.

(5) --full-sweep MULTIPLIES PER ROOT. scripts/verify-touched.sh's --full-sweep branch loops over
every declared root, resolving each root's own run-all.sh and invoking the complete unnarrowed
battery once per root. In a repository declaring several roots the whole cost above is paid per
root. Note this interacts with the narrowing-data work filed separately against
suite-selection-map.data / suite-selection-noclass.data: that work makes a TOUCHED-PATH pass
narrower, whereas --full-sweep deliberately skips resolution entirely, so it is untouched by
better mapping data and needs its own answer here.

DELIVERABLES THIS AMENDMENT ADDS. A real timing profile captured from run-all.sh's own --timings
output rather than from the hinted file; an explicit ruling on test-gate-cache-equivalence.sh per
(1); a re-derivation of JOBS_CAP per (2); the serial prefix's measured cost per (3); and
regenerated hints covering all 184 suites per (4).

INVARIANT, unchanged and non-negotiable. The owner ruling above grants deletion authority; it
does not grant coverage reduction as a way to buy wall clock. No suite may leave the battery
merely because it is slow, and any suite reclassified out of the sweep must have its new home
named explicitly. Converting a slow check into a silent one is the failure mode to avoid.

---

### 576. Record the Lean verification-tier gate-naming rule, the Constraints-consumed marker duty, and the build-guard replay window
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #533 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 533, Task 549

**Description**: Add three new conditions to the Lean plan-authoring gate-collisions checklist, each one a fact a
plan can enumerate in advance rather than discover when a phase's verification turns out not to
cover what it needed to.

MEASURED, NOT HYPOTHESIZED. All three come from completed Lean work in the consumer repository
/home/benjamin/Projects/BimodalLogic. Citations are issue-log entries, by entry_id:
  - specs/898_plus_invariance_base_without_saturation/issues.jsonl  iss_1794279386715_kPDOR6
  - specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl  iss_1794271994301_33gjJM
  - specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl  iss_1794271994258_ZM5jTE

CONDITION A -- A PER-PHASE VERIFICATION TIER THAT NAMES ONLY BUILD-SHAPED CHECKS IS SILENT ABOUT
THE REPOSITORY'S MARKER, INDEX AND LINTER-BASELINE GATES. This is the sharpest of the three and
the reason this record exists. Four consecutive phases each closed on a green full `lake build`
plus the plan's own declared interface-tier dependent builds plus `verify-deploy.sh --only-gate 4`,
and all four were COMMITTED on that evidence. `scripts/check-module-invariants.sh`, which no
phase's Verification Tier named, then reported five classes of failure introduced by exactly those
phases: C34 closed-vocabulary marker violations (twelve), C34b (three), C34a (one), C15 (two), C16
(two), plus a stale invariant baseline. All were repaired in a later phase, so nothing shipped
broken -- but the evidence four phase commits rested on was silent about real failures those
phases had introduced. The generalizable fact is that a full build covers NONE of the docstring-
marker, index-anchoring or linter-baseline gates, so a tier naming only build-shaped checks cannot
see them.

State the rule with a trigger a plan author can check before writing the criterion, not as a
blanket instruction. `check-module-invariants.sh` belongs in a phase's Verification Tier when that
phase does any of three things: (i) touches a `Constraints consumed:` docstring marker; (ii) adds
or changes a `docs/theorem-index.md` row; or (iii) changes which binders a proof actually reads --
which is what C16's `unusedArguments` linter detects, and is the least obvious of the three
because a proof refactor that leaves a signature untouched still meets it.

CONDITION B -- A BRACKETED BUNDLING BINDER PLUS A CONSTRAINT NAMED IN PROSE OWES A MARKER LINE,
AND THE MARKER VOCABULARY IS CLOSED. Two distinct facts, both observed, that belong together
because the second is the trap inside the first.

C34b flags any declaration whose docstring names a constraint while the declaration carries a
bracketed BUNDLING binder: the bundle supplies the constraint, so a prose mention without a marker
line reads as an unmarked constraint claim. The observed instance was a declaration carrying
`[F.IsRegular]` whose docstring named Saturation; the gate's own remedy is a
`Constraints consumed:` line enumerating ALL FOUR constraints that binder supplies --
Compositionality, Seriality, Limit, Saturation -- so that C34a stays green too. Enumerating only
the one the prose happened to mention satisfies C34b and then fails C34a. Any new declaration that
takes such a binder and mentions a constraint name in prose owes this line.

The trap: the `Constraints consumed:` marker vocabulary is CLOSED. A side-attributing form -- the
shape `source F': <constraints>; base F: none`, which reads naturally and which a plan did in fact
specify -- is INADMISSIBLE on the marker line, because the parser accepts only vocabulary terms
there. That is what produced twelve of the C34 violations cited above: a plan specified a marker
form the gate cannot accept, and every declaration written to that plan inherited it. A plan that
needs to express side attribution puts it in prose around the marker, never on the marker line.

CONDITION C -- `lake-build-guard.sh` REPLAYS A RECORDED RESULT WITHIN ITS 900s WINDOW, SO A BUILD
ISSUED RIGHT AFTER AN EDIT CAN REPORT THE PRE-EDIT VERDICT. Observed: the guard replayed a
recorded result of age 115s for a build issued immediately after an edit, reporting a warning that
edit had already fixed. `--no-share` is required for any build issued after an edit that lands
inside the replay window. State the window as the checkable condition (an edit newer than the
recorded result) rather than as a blanket "always pass --no-share", which would discard the
sharing the guard exists to provide.

ALREADY DOCUMENTED IN THIS SAME FILE -- DO NOT ADD A CONDITION FOR EITHER, AND DO NOT RESTATE
THEM. Two further collisions recurred in the same two tasks and are ALREADY covered by this
checklist's existing conditions, verified by reading the file as it stands:
  - A Lean line-count change drifting `typst/generated/status.typ`'s `formalsystem-line-count` and
    being refused by the pre-commit gate is Condition 1's surface (b), including the
    `--fix`-plus-stage remedy and the file-scope consequence.
  - `linter.style.longFile` tripping against a file's in-source baseline, and the
    bump-per-the-documented-convention remedy, is Condition 7, including its acceptance window.
Both recurred ANYWAY, which makes them evidence about DISCOVERABILITY rather than about missing
content: the conditions exist and were not reached by the authoring dispatch. Do not treat that as
licence to restate them more loudly. If research concludes the discoverability gap is the real
defect, say so as a finding and raise it separately rather than duplicating two conditions.

WHY CONDITIONS A AND B ARE ONE RECORD BUT MUST STAY TWO CONDITIONS. They interact -- the
`Constraints consumed:` marker is the subject of A's trigger (i) and of all of B -- and they are
nonetheless different obligations addressed to different readers at different moments: A is about
WHICH GATE a phase's verification criterion must name, read by a plan author choosing a tier; B is
about WHAT A DECLARATION'S DOCSTRING OWES, read by an implementer writing the declaration. They
are filed as one record because they land in one file and would otherwise race it, and they must
appear as two separately-triggered conditions because a reader checks them separately. A single
merged condition covering both would be unreachable from either reader's question.

SCOPE BOUND, deliberate. Extend the EXISTING checklist file; no new context file. The core
plan-format Verification Tiers section is DELIBERATELY EXCLUDED from file_scope: the gate named
here is a consumer-repository script, not a universal tier rule, and that file is claimed by
several other open records. If research concludes a core-side cross-reference is genuinely
required, STOP and raise it rather than taking that territory.

TERRITORY. `agent-system/extensions/lean/context/project/lean4/patterns/plan-authoring-gate-collisions.md`
is also claimed by the open record `lean_unusedarguments_narrow_remedy_route`, whose subject --
the narrow remedy route for the `unusedArguments` finding -- is adjacent to this record's
Condition A trigger (iii), which names that same linter as a TRIGGER without prescribing its
remedy. A dependency edge on that record is declared to serialize the shared file. Read its landed
state first: if it has already added a condition covering that linter, Condition A cites it for
the remedy and states only the trigger, rather than restating it.

Extending any of these files changes its recorded `line_count`, so
`agent-system/extensions/lean/index-entries.json` is part of THIS change and is declared in
file_scope, not left as a follow-up.

SOURCE-STORE BOUNDARY. Edit under the source store, never under a deployed `.claude/**` tree,
which is a gitignored artifact regenerated by the next deploy. Re-derive the store rather than
trusting this note: `jq -r '.extensions.lean.source_dir' .claude-extensions.json` in the consumer
repository. Note that `source_dir` is PER-EXTENSION, at `.extensions.<name>.source_dir`; a
top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent.

DELIVERABLE HYGIENE. Every edited file lies outside `specs/**`, so its prose carries no
task-number references and no record-versioning language. The gate names, check identifiers
(C34, C34a, C34b, C15, C16), script names, the marker string and the vocabulary terms are durable
anchors and may be cited; the originating task numbers and issue entry_ids may NOT appear in the
guidance prose -- they live in this record only. Describe each condition as a fact a plan author
checks, never as a narration of a past incident.

ACCEPTANCE. (1) Each of the three conditions states a trigger the reader can check BEFORE writing
a criterion, and names the concrete command or marker form at issue rather than describing one.
(2) Condition A names all three trigger conditions and says plainly that a full build covers none
of the gates in question. (3) Condition B states both the enumerate-all-constraints duty and the
closed-vocabulary inadmissibility of the side-attributing form, and says why satisfying C34b alone
can still fail C34a. (4) Condition C states the replay window as a checkable condition rather than
a blanket flag instruction. (5) No condition duplicates existing Condition 1 or Condition 7.
(6) `index-entries.json`'s `line_count` for the edited file agrees with the file as landed.
(7) A redeploy reports a clean verify.

---

### 566. Document that the validate-state.sh cycle check requires --deep at every call site that specifies it
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 452, Task 480

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change) of an /orchestrate invocation over BimodalLogic:#902 (re-assess the L-plus ZTime completeness NO-GO against CSLib omega-automata), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, matching the standing precedent set by the records for the settled-user-decision route and baseline-relative gate criteria, both filed here from this same channel. BimodalLogic carries only the deployed, disposable .claude/ tree; a record filed there whose edit targets resolve only under this store cannot be worked or committed from there, which is why the audit-verdict argv record filed there was abandoned as mis-sited by owner direction, and why the mis-sited-delta migration records exist.

RESOLVING THE SOURCE STORE, because the originating session got this wrong and the correction is load-bearing: source_dir is a PER-EXTENSION key, not a top-level one. Resolve with `jq -r '.extensions.core.source_dir' .claude-extensions.json`, which yields /home/benjamin/.config/nvim/agent-system/extensions/core. The originating issue entry read the top level, found no source_dir, and concluded the source store was unreachable; that conclusion is FALSE -- the store exists and every file named below was confirmed present at filing time.

CITATION: the plan-defect cluster in BimodalLogic:specs/902_reassess_lplus_ztime_nogo_cslib_omega_automata/issues.jsonl -- entries iss_1794232152215_azaeZh, iss_1794232152239_LNegjQ, iss_1794232478589_ECQN4Z, iss_1794232478611_zThTVn, iss_1794232627189_lpNGZD. The load-bearing one is iss_1794232478589_ECQN4Z. Read these before editing; the cluster as a whole is the evidence that unsatisfiable and vacuous verification criteria are a recurring authoring failure in that session, not a single slip.

THE DEFECT. The dependency-cycle check is Check D5, inside validate-state.sh's --deep block. A bare `bash .claude/scripts/validate-state.sh` runs only the base-mode checks, NEVER reaches D5, and exits 0 either way. Nothing in the usage text a caller reads says so. Measured: a plan specified "validate-state.sh exits 0, cycle check included" as a phase verification criterion with a bare invocation. That criterion WOULD HAVE PASSED VACUOUSLY. Re-run as `validate-state.sh --deep` it reported 19 passed / 19 warnings / 0 failed, exit 0, with "No dependency cycles detected among active_projects" explicitly observed -- so the claim happened to be true, and the criterion that asserted it was still worthless. A verification criterion that cannot fail is worse than no criterion, because it manufactures confidence that nothing checked.

THE ASK, two surfaces:
(1) validate-state.sh's own usage output and --help must state that the dependency-cycle check requires --deep and is NOT run in base mode. The script's doc header already distinguishes base from --deep checks; the usage text a caller actually reads does not. Additionally, make the base-mode summary output name that deep checks were not run, so a reader of the OUTPUT -- not only a reader of the flag list -- can tell that a cycle check did not happen. The output-side notice is the part that would actually have caught the cited plan, since the plan author read output, not usage.
(2) Plan-authoring guidance (context/formats/plan-format.md, with the planner agent's verification-criteria guidance pointing at it rather than restating it) must state that a cycle-check verification criterion MUST specify --deep, naming the vacuous-pass failure mode as the reason. State the rule once; point to it from the second surface.

GENERALIZE EXACTLY ONE STEP, NO FURTHER. While here, check whether any OTHER check a plan is likely to cite as a verification criterion is likewise gated behind a flag that a bare invocation never reaches. The --strict and --archive modes are the obvious candidates, and the script's doc header notes that no current caller passes --strict. Name whichever ones are real in the same guidance sentence. Do NOT restructure the flag layout and do NOT promote D5 into base mode: the fix is honest documentation of a real gate, not a change to what the gate is or what it costs.

VERIFY: `validate-state.sh --help` states the --deep requirement for the cycle check; a base-mode run's output names that deep checks did not run; plan-format.md states that a cycle-check criterion must specify --deep and names the vacuous-pass failure mode; the planner agent points at that rule without duplicating it; and a grep of the guidance surfaces shows no remaining example specifying a bare validate-state.sh as a cycle-check criterion. Extend the existing validate-state.sh suite with a fixture pinning the base-mode "deep checks not run" notice.

TERRITORY AND ORDERING. This record declares context/formats/plan-format.md and agents/planner-agent.md, both also declared by the baseline-relative-gate-criteria record and the evidence-discipline record in this backlog. The baseline-relative record edits the same verification-criteria guidance in the same two files, so a dependency edge is FILED on it: land it first and write this rule into the structure it leaves behind, rather than having two records edit that guidance concurrently. Its subject is distinct (an absolute criterion over a gate carrying standing pre-existing findings, versus a criterion naming a check that a bare invocation cannot reach), so this is a serialization edge, not a duplication claim. The evidence-discipline record's overlap is on different sections of the same files; no edge filed, re-check at admission.

NON-GOALS. No hand-authored file under any deployed .claude/** tree; no change to which checks run in which mode and no promotion of D5 into base mode; no attempt to fix the pre-existing legacy file_scope warnings the deep run reports; no new validation script.

---

### 561. Record the load-sized bound and the diagnostic-preserving output capture on the bounded-waiter idiom
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #552 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 552, Task 737

**Description**: Record two conditions the bounded-waiter guidance assumes but never states: that a waiter's bound
must be sized from its writer's measured worst case under CONCURRENT AGENT LOAD rather than its
solo expected runtime, and that a bounded run's output capture must be one that preserves partial
output when the bound fires.

NOTHING IN ANY SCRIPT IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is guidance
prose in the core extension's source store plus its index wiring.

=== THE TWO MEASURED FACTS ===

(1) A full `verify-deploy.sh` re-measurement, bounded at `timeout 540` and piped through
`tail -150`, was killed by its own 540s bound before producing ANY output, under concurrent
multi-agent CPU load -- many sibling `verify-deploy.sh` invocations were observed running
concurrently. It completed only on a retry bounded at 900s.

(2) That same killed run yielded ZERO diagnostic signal: the caller could not tell how far it had
got or which gate it died in, because the `tail` pipe emitted nothing. A direct file redirect
preserves partial output across a kill.

=== READ THIS BEFORE WRITING ANY PROSE: THE "RAISE IT TO 900" FRAMING IS WRONG TWICE OVER ===

The obvious reading of fact (1) is "the bound was too small, use 900." Do NOT write that. It is
wrong on two independent, checkable grounds, and both must be reflected in the guidance.

FIRST, 900 DOES NOT FIT. The Bash tool's `timeout` parameter has a documented CEILING of
`600000`ms (600s). An inner `timeout 900` inside a foreground Bash call can therefore never fire:
the harness auto-backgrounds the call at 600s at the latest, which is precisely the failure
`external-process-wait.md` Rule 1 step (2) and `bounded-build-waiter.md`'s canonical-idiom section
both already exist to prevent. A bound above ~540 is not a tuning choice available to the
foreground form at all; it is a statement that the job has left the foreground form's reach.

SECOND, AND MORE IMPORTANTLY, THE BOUND WAS KILLING THE WRONG THING. In the foreground form
(`timeout N cmd`), the bound kills the SUBJECT -- the work is destroyed when the bound fires. In
the detach-plus-waiter form (`cmd >log 2>&1 & pid=$!` then a bounded liveness wait), the bound
ends only the WAITING; the writer runs on and the log survives on disk, so an expired waiter costs
one more bounded call rather than the whole run. The measured incident used the foreground form
for a job that needs the detached one. Under the detached form a 540s waiter expiry is a non-event
and fact (2) cannot arise either, because the writer's output is already going to a file by
redirect.

So the correct resolution of fact (1) is NOT a bigger number. It is that a full `verify-deploy.sh`
run under concurrent batch load is `external-process-wait.md` Rule 1's sub-case 3b -- a job that
cannot fit under the 600s ceiling -- and sub-case 3b is already resolved, in full, by
`bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section: launch once
with a captured PID, then issue a SEQUENCE of separate bounded calls, each gated on liveness and
sized safely under the ceiling, reading the log once liveness ends. THAT SECTION IS ALREADY
CORRECT AND MUST NOT BE REWRITTEN. What is missing is only the sizing INPUT that tells a caller
they are in 3b rather than 3a.

=== THE SIZING INPUT IS THE ACTUAL GAP ===

`bounded-build-waiter.md` Rule 1 currently reads, in part, "Size `N` to the command's expected run
time, within whatever the calling tool allows." A caller reads "expected run time" as the duration
they have observed, which in practice is a solo run on an idle machine. Under a batch
orchestration, concurrent agent load is the NORMAL case rather than the exception, and the
measured spread for this one process crosses the ceiling: comfortably inside 540 solo, above 600
under load. The rule must say that the sizing input is the measured worst case under the
concurrency the job will actually meet, and that when that figure approaches or exceeds the
ceiling the job is 3b and takes the sequence form -- not a larger inner bound.

State this as a property of the sizing INPUT, governed by the EXISTING 3a/3b split. Do NOT
introduce a new numeric threshold of any kind: the 3a/3b split already decides when the sequence
form is warranted, and a second arbiter would contradict it. Any number cited for the tool
`timeout` parameter is `120000`ms (default) or `600000`ms (ceiling).

=== THE OUTPUT-CAPTURE CONDITION, AND THE MEASUREMENT THAT REFUTES THE OBVIOUS PHRASING ===

READ THIS BEFORE WRITING ANY PROSE. It is tempting to state fact (2) as "a pipe buffers, so never
pipe a bounded run." That is measurably WRONG and would be an over-broad prohibition. Measured
directly, a writer emitting 200 lines then sleeping, killed by a 3s bound, with the capture varied:

  (a) `cmd 2>&1 | tail -150 > out`   -- out is 0 bytes, 0 lines. TOTAL LOSS.
  (b) `cmd > out 2>&1`               -- out is 3692 bytes, 200 lines. FULL partial output.
  (c) `cmd 2>&1 | head -150 > out`   -- out is 2742 bytes, 150 lines. Output SURVIVED.
  (d) `cmd 2>&1 | cat > out`         -- out is 3692 bytes, 200 lines. Output SURVIVED IN FULL.

The pipe is not the mechanism. `cat` through a pipe preserved everything and `head -N` preserved
everything it had taken. The mechanism is specific to `tail -N`: it cannot know which lines are
the LAST N until the stream ends, so by its own semantics it emits nothing before EOF, and a kill
before EOF yields nothing at all. The rule to write is therefore a POSITIVE property, not a
blocklist: the capture must be one that writes incrementally and does not require end-of-stream,
for which a direct redirect to a file is the simple guaranteed form. Name `tail -N` as the
concrete violating instance WITH its mechanism, so a reader does not generalize to every pipe and
go looking for pipes to remove elsewhere.

A SECOND, INDEPENDENT DEFECT OF THE PIPE FORM, ALSO MEASURED. The pipeline form destroys the
`exit 124` discrimination that `external-process-wait.md` Rule 1 step (3) depends on. Measured on
the same writer, reproducibly across runs:

  `timeout 3 cmd 2>&1 | tail -150 > out`  -- the caller's `$?` is 143, PIPESTATUS is (124, 143)
  `timeout 3 cmd > out 2>&1`              -- the caller's `$?` is 124

A pipeline's exit status is its LAST command's, so the `124` that step (3) tells the caller to
read as "the bound fired, re-check state rather than reading this as a failure of the command's
subject" is not what `$?` reports; the caller sees 143 and has lost the distinction unless they
reach into `PIPESTATUS[0]`. This is worth stating because it means the pipe form degrades the
bounded-wait contract in two places at once, not just diagnostics.

=== SITING: THREE FILES, AND WHY THE THIRD IS THE ONE THAT NAMES THE GATE ===

Measured by reading the store, the generic-540 prescription the change request describes is NOT in
either pattern file in the form the request implies. Precisely:

  - `context/patterns/bounded-build-waiter.md` Rule 1 owns the local sizing rule ("Size `N` to the
    command's expected run time"). The under-load sizing input belongs HERE. Its
    `## The Canonical Idiom` section owns the `cmd >log 2>&1 & pid=$!` form; the output-capture
    condition belongs HERE, as the stated rationale for a redirect the idiom already uses.
  - `context/patterns/external-process-wait.md` carries the `540`-versus-`600` arithmetic, but its
    `timeout 540` is a `gh run watch` example and the file states explicitly that it covers "the
    case where there is no local writer to probe." A local gate run is not its case. DO NOT edit
    it; its Rule 1 sub-case 3b already points at the bounded-waiter file by name and so inherits
    whatever this record lands. This matches the standing ruling in the sibling record on this
    file family that `external-process-wait.md` carries no restatement.
  - `context/contracts/batch-gate-stage.md` is the file that actually prescribes a bound for THIS
    process. Its `## The Executable Stage Body` step 2 directs the complete `verify-deploy.sh`
    gate set -- run by `scripts/orchestrate-batch-gate.sh`, whose own header states it "Runs the
    complete verify-deploy.sh gate set EXACTLY ONCE for the whole batch" -- to be invoked via "a
    captured PID, a `kill -0` liveness loop, an outer `timeout 540` inside a single Bash tool call
    whose own `timeout` parameter is raised to `600000`."

That last prescription is the sharpest finding in this record and the reason it names a specific
file rather than only amending generic prose. It hard-codes BOTH a 540 bound AND "a single Bash
tool call" for the heaviest gate in the system, at the one site where that gate runs under
maximum batch concurrency -- exactly the conditions under which 540 was measured insufficient and
exactly where the Sizing section calls for a SEQUENCE rather than a single call. Note the
prescription is not flatly wrong: it is correct for a solo-ish run that fits, and under-specified
for the loaded run it will routinely meet. Research should decide whether the fix is to replace
"a single Bash tool call" with the sequence form by reference, or to state the load condition and
let the Sizing section's existing 3a/3b split route it. Do not resolve that by guessing here.

=== HARD SCOPE BOUNDARY: DO NOT TOUCH THE GENERATED-COPY CONTRACT BULLET ===

`bounded-build-waiter.md`'s `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section
is the single authoritative source for a MUST / MUST NOT bullet pair whose MUST half names "a
captured `pid=$!`, a `kill -0` liveness loop, and an outer `timeout N`". MEASURED: the binding
string `bounded-build-waiter.md's canonical idiom VERBATIM` appears in 28 files across the
extensions tree, and `lint-agent-contracts.sh` Check H keeps every copy byte-identical by
comparing against this file. Verify with a grep for that literal string across the source store.

Both conditions in this record are plainly tempting additions to that bullet -- it already names
"an outer `timeout N`" (which this record says how to size) and it is the text agents actually
read. DO NOT ADD EITHER. Doing so converts a two-file prose change into a synchronized edit across
every carrier, gated by a blocking lint. The bullet already binds its carriers to the canonical
idiom VERBATIM and so already inherits whatever the idiom and Rule 1 say. If research concludes
the bullet genuinely must change, RAISE IT rather than executing a multi-file edit under a record
scoped and sized as a guidance change.

=== RELATIONSHIP TO THE THREE OPEN RECORDS ON THESE FILES ===

A backlog audit run at creation time returned `superset-of-open` against
`bounded_waiter_detach_form_pid_fidelity` (mechanical class `superset`, the highest semantic score
of any corpus match) and `duplicate-of-open` against `bounded_waiter_lint_beyond_rule_two` and
`bounded_block_edit_index_and_assert`. The matcher never decides duplication, so those verdicts
are a shortlist, and the ruling is recorded here rather than left implicit:

  - `bounded_waiter_detach_form_pid_fidelity` is COMPLEMENTARY, not overlapping. Its subject is
    launch-side PID fidelity -- whether the detach form's `$!` is the writer process itself -- and
    it says nothing about bound duration or output capture. This record says nothing about which
    detach form to use. They meet only in that both amend the same file's rules, and in one
    genuine adjacency worth stating once: this record's reframe pushes callers of the heaviest gate
    TOWARD the detached form, which is precisely the form whose PID fidelity that record governs.
    The two are mutually reinforcing and neither subsumes the other.
  - `bounded_waiter_lint_beyond_rule_two` is a MECHANICAL-COVERAGE record (a hook plus its tests)
    that touches this file only to record which shapes are not detectable. No prose contention.
  - `bounded_block_edit_index_and_assert` shares only `index-entries.json`.

DEPENDENCY EDGE, AND WHY AN EDGE RATHER THAN AN EXCLUSION. Those three already form a chain
(`bounded_block_edit_index_and_assert` -> `bounded_waiter_detach_form_pid_fidelity` ->
`bounded_waiter_lint_beyond_rule_two`, itself behind a completed record on `jq` reserialization of
JSON record files). This record's edits land in `bounded-build-waiter.md`, claimed by two links of
that chain, and in `index-entries.json`, claimed by a third. Per this repository's batching
discipline, shared file territory is serialized by an explicit edge rather than excluded, so this
record depends on `bounded_waiter_lint_beyond_rule_two` as the chain's current tail, extending it
to four rather than racing a fourth writer into the same two files. There is one substantive
reason beyond territory: the detach-form record's own folded-in addition edits
`### Sizing a Wait Near the Per-Call Ceiling`, the same subsection this record's 3a/3b reasoning
turns on, so landing after it means amending settled text rather than colliding in it.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next
regeneration and will appear to succeed while having no lasting effect. The owning extension is
`core`. RE-DERIVE the store rather than trusting this note -- `source_dir` lives per-extension at
`.extensions.core.source_dir`, not as a top-level key, so a top-level lookup returns null and must
not be read as the key being absent:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
It currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so every edit
target is `agent-system/extensions/core/**` and never a deployed `.claude/**` path, per
`rules/source-store-deploy-boundary.md`. Redeploy afterwards via
`bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under
`/home/benjamin/.config/nvim/`. That is the same deliberate, previously approved condition carried
by its three sibling records on these files, and it is load-bearing here: a dependency edge cannot
span two repositories' task spaces, so filing this record anywhere else would silently drop the
serialization that keeps four writers out of one file. A migrator should treat the siting as a
deliberate choice, not an authoring slip. Three records in the source-store repository's own task
space bear on this class and are named so a future reader finds them without a search:
`migrate_mis_sited_agent_system_tasks`, `cross_repo_source_store_gate_blindness`, and
`agent_system_task_siting_and_target_root`.

=== AN EDITING HAZARD THE IMPLEMENTER WILL VERY LIKELY HIT ===

`hooks/validate-bounded-waiter.sh` is a PreToolUse hook that blocks a command whose text supplies
three legs at once (a loop keyword, a delay call, and a process-name-matching liveness test). It
matches raw command TEXT, heredoc payloads included, so writing prose ABOUT the forbidden shape
can itself be blocked -- the sibling record on this file family documents exactly that happening
while its own description was being written via a heredoc. Reach for a non-Bash file-writing tool
for these edits rather than concluding the edit is malformed. This is a known false-positive class
and is NOT part of this record's deliverable.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references
(`rules/no-task-references-in-deliverables.md`) and no record-versioning language
(`rules/no-record-versioning-in-deliverables.md`). Durable anchors may be cited freely: the script
names (`verify-deploy.sh`, `orchestrate-batch-gate.sh`, `lint-agent-contracts.sh`), the shell
tokens (`tail`, `head`, `cat`, `>log 2>&1`, `$!`, `kill -0`, `timeout`, `PIPESTATUS`), the rule
numbers, the sub-case labels `3a`/`3b`, and the section headings of the edited files. The
originating task number, the issue entry_id, the specific byte and line counts from the capture
measurement, and the observed concurrent-invocation count may NOT appear in the guidance prose --
they live in this record only. State each condition as what a caller does and what the shell does,
never as a narration of a past run.

=== ACCEPTANCE ===

(1) `bounded-build-waiter.md` Rule 1 states that the sizing input for `N` is the writer's measured
    worst case under the concurrent load the job will actually meet, not its solo expected
    runtime, and that concurrent agent load is the normal case in a batch orchestration.
(2) It states that when that figure approaches or exceeds the ceiling the job is sub-case 3b and
    takes the `### Sizing a Wait Near the Per-Call Ceiling` sequence form -- never a larger inner
    bound. The existing 3a/3b split remains the sole arbiter of when the sequence form is
    warranted, and NO new numeric threshold is introduced anywhere.
(3) The guidance states the foreground-versus-detached consequence once: a foreground bound kills
    the subject, a detached bound ends only the waiting and leaves the log intact.
(4) `## The Canonical Idiom` states the output-capture condition as a positive property -- the
    capture must write incrementally and must not require end-of-stream -- with a direct redirect
    named as the guaranteed form, and `tail -N` named as the concrete violating instance WITH its
    mechanism (it cannot know the last N lines before EOF). It does NOT state or imply that pipes
    generally buffer or that piping is generally forbidden.
(5) The `exit 124` consequence is stated: a pipeline's status is its last command's, so the
    pipe form costs the caller step (3)'s `124` discrimination.
(6) `batch-gate-stage.md`'s complete-gate-set prescription no longer directs a bound and a single
    call that the loaded case is measured to exceed; whichever resolution research chose is
    recorded with its reason.
(7) `external-process-wait.md` is unedited and carries no restatement of either condition.
(8) The `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section is byte-identical to
    its current text, every carrier copy is untouched, and `lint-agent-contracts.sh` Check H still
    passes.
(9) `index-entries.json` reflects the landed files: `line_count` for every file whose length
    changed agrees with the file as landed, and the file remains valid JSON parseable by `jq`.
(10) The guidance carries no task-number references, no record-versioning language, and none of
     the measured counts named under DELIVERABLE HYGIENE.
(11) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the Lean plan-gate-collision authoring-guidance record and approved
at the orchestrate-lead level as an agent-system change request, dispatched through
/orchestrate's conclusion stage agent-system channel in session `sess_1794089411_892cf6`. The
originating entry is `specs/785_lean_plan_gate_collision_authoring_guidance/issues.jsonl`,
entry_id `iss_1794090161774_0yd94u` (class `gate-collision`, severity minor, phase implement,
dispatch_seq 16). The four-form capture measurement and the `PIPESTATUS` measurement in this
record were performed fresh during task creation; the originating run measured only the failing
form.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #892 (project_name `bounded_waiter_load_sizing_and_output_capture`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.

---

### 559. Stop one low-specificity shared path from producing duplicate-of-open, and settle Component 7 under /orchestrate
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 492
- **Research**: [559_backlog_audit_duplicate_predicate_component7/reports/01_duplicate-predicate-component7.md]
- **Plan**: [559_backlog_audit_duplicate_predicate_component7/plans/01_duplicate-predicate-component7.md]
- **Summary**: [559_backlog_audit_duplicate_predicate_component7/summaries/01_duplicate-predicate-component7-summary.md]

**Description**: META TASK. TWO changes to the task-creation pipeline, ONE record, because both are consumed by
the same Component 4b/Component 7 confirmation surface and both edit the same two source files:
item 1 is a mechanical tuning of the duplicate predicate, item 2 is the contract clause that
says what the confirmation gate means when no human is in the loop.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a
hand-authored file landing under `.claude/**` is silently wiped by the next regeneration -- the
edit appears to succeed and has no lasting effect. Make every edit under the source store at the
path mirroring the deployed one. RE-DERIVE the store rather than trusting this note, but know
what re-derivation currently yields: `source_dir` lives PER-EXTENSION at
`.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, NOT as a top-level
key. A top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent.
Re-derive with:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so the edit
targets are `agent-system/extensions/core/scripts/audit-task-proposals.sh`,
`agent-system/extensions/core/context/patterns/backlog-reconciliation.md`,
`agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md`, and
`agent-system/extensions/core/scripts/tests/test-audit-task-proposals.sh`.

=== ITEM 1 -- ONE LOW-SPECIFICITY SHARED PATH MUST NOT ALONE PRODUCE duplicate-of-open ===

MEASURED. During a multi-task creation attempt, `audit-task-proposals.sh` returned a
`duplicate-of-open` verdict for a proposal named `oriented_forest_saturation` against open task
869 (`open_modal_invariance_ray_agreement_lifting`) on `mechanical_class: overlap`,
`semantic_score: 0.43`, `shared_paths: ["FormalSystem/Semantics/README.md"]`. Inspection showed
the two are unrelated in content: 869 is open-future/open-past modal invariance along ray
agreement; the proposal was an oriented-forest Saturation lemma. The entire overlap was ONE
shared catch-all README. Disposition at the time: the proposal's declared `file_scope` was
narrowed by hand to drop `FormalSystem/Semantics/README.md`, keeping only
`FormalSystem/Semantics/TaskFrame.lean`, rather than auto-applying a fold or adding a spurious
dependency edge between unrelated records. That manual narrowing is the defect's cost: it
distorts a record's declared scope to satisfy the matcher.

RE-REPRODUCED WHILE THIS RECORD WAS BEING FILED, and this is the strongest available evidence
that the predicate is miscalibrated rather than merely unlucky. An audit of this very proposal
against the live backlog returned `duplicate-of-open` against SIX open records -- 827, 785, 822,
834, plus others -- every one of them with `mechanical_class: "none"` and `shared_paths: []`,
i.e. NO file overlap at all, on semantic scores between 0.41 and 0.48. A verdict named
"duplicate" is being emitted for records that share literally nothing mechanically and that a
reader can confirm in one glance are unrelated. The full audit document is committed as this
record's evidence; re-derive it, do not trust this summary.

WHAT THE SCRIPT ALREADY SAYS ABOUT ITSELF, and why that is not a defence. The script's own
header states plainly that Pass 2 is "a recall-biased, over-inclusive SHORTLIST" and that "THE
SCRIPT NEVER DECIDES DUPLICATION" -- a Pass-2-only verdict is "this script's own best-effort
disposition at its stated threshold", not a certified fact. That posture is correct and must be
PRESERVED: the fix is not to start suppressing records, which the header explicitly forbids. The
problem is the LABEL, not the recall. Emitting the word `duplicate-of-open` for a zero-shared-path,
0.41-semantic-score pair spends the caller's attention and, worse, trains a caller to dismiss the
verdict vocabulary wholesale -- which is precisely how a real duplicate gets filed.

DESIGN QUESTION THE RESEARCH PHASE MUST SETTLE, not a decision this record makes. Candidate
shapes, to be weighed against `context/patterns/backlog-reconciliation.md`'s False-Negative
Posture and D5 (read that document first; it owns the vocabulary and the rationale for every
existing choice):
  (a) require mechanical corroboration -- a non-`none`, non-`scope-blind` mechanical_class --
      before the `duplicate-of-open` label may be used, demoting the uncorroborated cases to a
      weaker existing verdict (`overlaps-open`) or to a new shortlist-only label;
  (b) weight a shared path by its specificity, so a catch-all (`README.md`, `index.json`,
      `manifest.json`, a directory-level entry) counts for less than a leaf source file, with
      a single low-specificity path alone insufficient for `duplicate-of-open`;
  (c) raise the semantic threshold for the uncorroborated case only, leaving the corroborated
      case where it is.
Whichever is chosen, the chosen rule belongs in `backlog-reconciliation.md` alongside the
vocabulary it constrains, and gets a regression case in
`scripts/tests/test-audit-task-proposals.sh`. NO SUPPRESSION: every corpus record must still
appear in the output with SOME verdict, per the script's standing no-suppression guarantee.

=== ITEM 2 -- COMPONENT 7 UNDER AN /orchestrate DISPATCH ===

MEASURED CONTRACT AMBIGUITY, resolved once by hand and not written down. The Multi-Task Creation
Standard's Component 7 requires foreground user confirmation before tasks are filed. Inside an
`/orchestrate` dispatch there is no foreground user to confirm, and the dispatched task's own
description can itself pre-authorize the filing (the observed wording: "file the implementation
as its own task"). The two requirements collide, and the standard is silent on the collision.

HOW IT WAS RESOLVED IN PRACTICE, which is the candidate the standard should either adopt or
explicitly reject: the dispatch treated the task description's own pre-authorization as
standing in for the Component 7 prompt, kept the full Component 4b audit evidence intact, and
RENDERED the Component 7 confirmation table into the task summary as a durable record instead
of prompting with it. The deviation was stated as an assumption in the plan's Risks table rather
than applied silently.

WHAT THIS RECORD OWES. State the resolution in
`docs/reference/standards/multi-task-creation-standard.md`'s Component 7 section: who may
pre-authorize, what artifact the confirmation table must be written into when it is not
prompted, and -- the part the hand-resolution did not settle -- whether a pre-authorization must
be explicit in the dispatched task's description or whether the `/orchestrate` context alone
suffices. Note that `meta-builder-agent` cannot call `AskUserQuestion` at all (it is withheld
from dispatched subagents), so Component 7 is ALREADY relocated upstream to `skill-meta`'s
pre-delegation stage for the `/meta` path; the clause must be consistent with that existing
relocation rather than contradict it.

=== PROVENANCE ===

Item 1: issue-log entry iss_1793896439283_Vm6ITF in
specs/865_tm_plus_lc_axiomatization_and_automaton_obstruction/issues.jsonl.
Item 2: issue-log entry iss_1793894998996_z69HrN in the same log.
Read both `what_happened` fields before planning; they are the primary record and this
description is a compression of them.

=== ORDERING ===

Depends on the open record that owns the `--audit-verdict` argv overflow
(`state_write_audit_verdict_argv_overflow`). That record's declared scope already includes
`scripts/audit-task-proposals.sh`, `context/patterns/backlog-reconciliation.md` and
`scripts/tests/test-audit-task-proposals.sh` -- three of this record's four paths -- and a live
audit of this proposal returned `duplicate-of-open` against it on `mechanical_class: overlap`
for exactly those three. The overlap is real and the two must not run concurrently. Sequence
them: the argv fix lands first (it changes how the verdict document reaches the gate), then this
record's predicate tuning (which changes what that document contains).

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #883 (project_name `backlog_audit_duplicate_predicate_component7`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 2 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 858 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.

---

### 552. Extend the bounded-waiter lint beyond Rule 2 to the backgrounded-and-blocked shape that stranded two dispatches
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 506, Task 542

**Description**: Give the bounded-waiter discipline mechanical coverage of the shape that actually stranded two
dispatches, instead of leaving a blocking gate on the one rule that was not broken.

ORIGIN. Recorded as context rather than as a numbered observation in the change request that
/orchestrate's conclusion stage handed the meta builder for session `sess_1793665477_08dde0`:
"two implementation dispatches in this run stranded themselves by backgrounding a command and then
blocking on a completion notification whose waiter had already died; both needed an out-of-band
resume."

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

THIS IS NOT A GUIDANCE GAP. `extensions/core/context/patterns/bounded-build-waiter.md` already
states every rule the strand broke: Rule 1 (wrap the wait in `timeout N` so the waiter cannot
outlive its writer), Rule 3 (a dead writer ends the wait immediately -- treat a missing sentinel as
"the writer died", never as "keep waiting"), Rule 4 (one waiter per log; a second would-be waiter
attaches or fails loudly and "must never silently stop and hand the turn back"), and its "Shape
Taxonomy" section, whose shape 1 prohibits `Bash(run_in_background: true)` and an armed `Monitor`
outright for agent-chosen local-gate backgrounding. The observed strand is a VIOLATION of rules
that already exist in full. The deliverable is therefore mechanical coverage, not more prose.

THE GAP, measured by reading the hook. `extensions/core/hooks/validate-bounded-waiter.sh` enforces
Rule 2 ONLY -- its own header says so, naming Rule 2's prohibition on `ps | grep`, `pgrep -f` and
any process-name-matching test -- and it does so by pattern-matching the raw command STRING,
deliberately without parsing shell structure. Nothing mechanically catches:
  - a wait with no outer `timeout` (Rule 1);
  - a wait with no `kill -0` liveness check backing it (Rule 3);
  - a `Bash(run_in_background: true)` or armed-`Monitor` wait (shape 1's outright prohibition).
Rule 2 has a blocking gate. The rules the strand actually broke have none.

WHAT TO DECIDE AND RECORD. Which of those shapes is detectable from the command string alone at
the hook's existing fidelity, and which is not. A shape that is NOT detectable must be recorded as
not-detectable WITH THE REASON -- never approximated by a lint that fires on correct code, since
this hook blocks. Note in particular that detecting the ABSENCE of a liveness check is a different
problem from detecting a textual pattern's presence, and that the `run_in_background` and `Monitor`
shapes are tool-call parameters rather than command text, so they may not be visible to a
command-string hook at all; if they are not, name the surface that could see them instead of
forcing them into this one.

DO NOT REOPEN A SETTLED DECISION WITHOUT ENGAGING IT. The hook's own header already REJECTS a
shared pattern library for this file, recording the `validate-no-task-references.sh` /
`scripts/lib/task-reference-patterns.sh` split as the established precedent and explaining why it
does not apply here. If this record's fix needs that split after all, address the recorded
reasoning directly rather than silently adopting the rejected shape.

DEPENDENCY AND RELATION. Task 822 holds `bounded-build-waiter.md` and
`agent-system/extensions/core/index-entries.json` in its own `file_scope` and is unstarted, so this
record depends on it rather than editing the same guidance file concurrently -- the batching
guardrail's rule for an unordered overlap is to add the edge and run as a sequence. That task's
subject is adjacent but distinct: it states the launch-side condition that the detach form's `$!`
be the writer process itself, i.e. a waiter resolving IMMEDIATELY against the wrong live process,
whereas this record concerns a waiter that DIED and left the dispatch blocked indefinitely. Both
are Rule-2-adjacent failures that Rule 2's own lint cannot see.

VERIFICATION: extend `tests/test-validate-bounded-waiter.sh`. Every newly-blocked shape needs both
a positive case and a negative case proving the hook stays silent on the canonical idiom from
`bounded-build-waiter.md`'s own "The Canonical Idiom" and "Conforming Examples"
sections.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #843 (project_name `bounded_waiter_lint_beyond_rule_two`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 550. Probe the Lean LSP index state at dispatch start and propagate the degraded evidence tier downstream
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 463

**Description**: Make a cold or unavailable Lean LSP index a measured, propagated condition instead of a notice the
research round observes and nothing downstream ever learns.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration. Make every edit under
the source store at the mirroring path. RE-DERIVE the store rather than trusting this note, but
know what re-derivation currently yields: the rule says to read `source_dir` from
`<project-root>/.claude-extensions.json`, and that file DOES carry it -- per-extension, at
`.extensions.<name>.source_dir`, not as a top-level key. All seven loaded extensions (core, lean,
formal, typst, memory, literature, filetypes) resolve to
`/home/benjamin/.config/nvim/agent-system/extensions/<name>`, so the store root is
`/home/benjamin/.config/nvim/agent-system` and resolution works exactly as the rule documents.
Re-derive the path for the extension you are editing with:
  jq -r '.extensions.core.source_dir' .claude-extensions.json
A top-level `jq -r '.source_dir'` returns null and must not be read as the key being absent; that
mistake is what produced an earlier claim of a missing key. If `source_dir` is
still absent when this task runs, record that as an observation of its own rather than silently
hand-authoring under `.claude/**`.

MEASURED {task 836, entry_id iss_1793666803790_QXkGkm}. `lean_local_search` reported
`index: unavailable` for this project at research-dispatch start (phase `research`, dispatch_seq 2),
so every existence and absence claim in that research round is grep-backed rather than LSP-backed.
Per the MCP contract an empty `lean_local_search` result is proof of absence ONLY when its `index`
field says `consulted`; under `unavailable` or `warming` the search never happened, so absence was
never established.

WHAT ALREADY EXISTS -- DO NOT REBUILD IT. `extensions/lean/scripts/lean-mcp-preflight-check.sh
--dispatch-block` is already called unconditionally and already injects a
`<lean-readiness-context>` block into Lean dispatches, and that block already carries both a
REACHABILITY tier (`reachable` / `not_reachable` / `unknown`) and the full three-state `index`
interpretation rule, ending with the instruction to "Proceed, but announce this evidence tier
rather than treating a degraded or unavailable index" as proof of absence.
`context/project/lean4/tools/mcp-tools-guide.md`'s `lean_local_search` subsection already carries
the same three-state table and already tells the agent to check for the readiness block before its
first call. So this is NOT a documentation gap and NOT a missing readiness block.

THE ACTUAL GAP, TWO PARTS:
  1. The probe measures REACHABILITY, never index STATE. A server can be reachable while its index
     is `unavailable` or `warming` -- which is what the cited research round hit -- so the injected
     tier was silent about the condition that actually degraded the evidence. The injected prose
     explains how to interpret an `index` value the probe never obtains.
  2. Nothing carries the degraded tier OUT of the research round. The research agent did announce
     it -- the cited issue record is that announcement -- and the downstream planner received no
     machine-readable signal, so a plan was built on grep-backed absence claims with no indication
     they were weaker than LSP-backed ones.

DECIDE AND RECORD, both questions, with the rejected option stated:
  - Should the preflight WARM the index, or only CLASSIFY it? Warming must be bounded against the
     hook's absolute existing contract, which this record must not weaken: always exits 0, always
     emits exactly one line of valid JSON, WARN-never-BLOCK, silent on success, and degrades every
     failure path to a silent empty object rather than non-JSON noise. The `--dispatch-block`
     mode's measured non-Lean early exit of ~6ms is also a cost baseline to respect.
  - What is the propagation carrier for the degraded tier: a field in the research return metadata,
     an explicit statement in the research report, or both? Name the consumer that reads it.

ALSO SETTLE: whether `extensions/lean/hooks/lean-lsp-register-project.sh`'s own documented
session-start snapshot trap -- "a SessionStart hook's own write is NOT reliably visible within the
SAME session that performed it" -- is a contributing cause of `index: unavailable` on a first call,
or an unrelated mechanism. State the finding either way; a negative finding here is a useful result,
not a dead end.

SCOPE BOUND, deliberate: no new context file, and no edit to `extensions/lean/manifest.json` or
`extensions/lean/index-entries.json`. Task 810 holds `extensions/lean/manifest.json` and task 785
holds `extensions/lean/index-entries.json` in their own declared `file_scope`; this record stays
off that territory on purpose. If the chosen design turns out to require a new context file and
therefore index wiring, STOP and raise it rather than taking the overlap.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #841 (project_name `lean_lsp_index_state_probe_and_evidence_tier`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

=== ADDED EVIDENCE (2026-11-09): A SECOND INSTANCE THAT PINS GAP PART 1 EXACTLY ===

A SECOND independent instance, in a different task's research dispatch, and it is sharper than the
first because this time BOTH values were observed in the same dispatch and they DISAGREED.

The dispatch's injected lean-readiness block reported the reachability tier as `reachable`. The
FIRST `lean_local_search` of that same dispatch then returned `index: unavailable` with
`sources_searched: [source_text]` only -- no language server running. Per the block's own
interpretation rule this put the whole research session in the degraded evidence tier: every
Mathlib and FormalSystem name in the resulting report is evidenced by a grepped declaration site
(file:line) rather than an LSP lookup, and no empty result was treated as proof of absence. The
report states this honestly, so nothing unsound was concluded -- the cost is that an entire
research round's evidence is weaker than its own readiness block implied, and nothing said so until
the first search returned.

Provenance: consumer repository /home/benjamin/Projects/BimodalLogic, issue-log entry
iss_1794262004178_C6fQLK in
specs/897_universal_cover_oriented_forest_two_way_bounded/issues.jsonl, class `tooling-degraded`,
severity `minor`, phase `research`. Raised at an orchestrate conclusion stage and approved at the
lead level as an agent-system change request.

WHY THIS IS THE DECIDING MEASUREMENT FOR GAP PART 1, NOT MERELY A REPEAT. This record already
states that the probe measures REACHABILITY and never index STATE, and that a server can be
reachable while its index is `unavailable` or `warming`. That was an inference about a mechanism.
This instance OBSERVES the disagreement directly: the printed verdict said `reachable` while the
tool reported `unavailable`, in one dispatch, minutes apart. So the probe's verdict is not merely
incomplete -- it is affirmatively misleading at the moment a reader most relies on it, because
`reachable` is the reassuring value and it was printed while the condition that actually degrades
the evidence was already true.

A DISTINCTION THE FIX MUST PRESERVE, AND WHICH THE PROBE'S OWN DOCUMENTATION ALREADY STATES. The
probe is honest about its own limits in prose: it records that a live process is a NECESSARY but
not SUFFICIENT condition, since a live-but-hung server still reports `reachable` from a process
presence check. The defect is therefore NOT that the probe lies about what it measured; it is that
the ONE-LINE VERDICT a dispatch actually reads carries a word implying readiness, while the
qualification that makes it conditional sits in the interpretation prose below it. Whichever
option this record's planning selects -- obtaining the real index state, or surfacing the degraded
POSSIBILITY in the verdict line itself -- the fix is about what the verdict LINE says, not about
adding more interpretation prose. More prose is what already exists and what already failed to
prevent this.

CONSTRAINTS RESTATED, UNCHANGED BY THIS EVIDENCE. The probe's absolute existing contract still
binds any warming or state-querying option: always exits 0, always emits exactly one line of valid
JSON, WARN-never-BLOCK, silent on success, every failure path degrading to a silent empty object
rather than non-JSON noise, and the measured non-Lean early exit treated as a cost baseline. This
instance adds no licence to weaken any of those.

GAP PART 2 IS ALSO CORROBORATED, SECOND-HAND. As in the first instance, the research agent DID
announce the degraded tier -- this issue-log entry is that announcement -- and nothing carried it
to the planner in machine-readable form. The plan for that task was built on grep-backed absence
claims with no marker distinguishing them from LSP-backed ones. Both gap parts are now evidenced
twice, independently.

---

### 546. Diagnose the zero-result literature retrieval and settle the degraded-signal contract
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Diagnose why a ranked literature query over indexed material returned nothing, and settle the `degraded` field's contract on an empty result set. Two coupled items in `literature-search.sh`, which must be investigated together: item 2 is the signal that misled the caller about item 1, and item 2's correct remedy depends on what item 1 turns out to be.

NOTHING IN THE CORPUS IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is a fix (or, for item 2, a possibly documentation-only correction) in the literature extension's source store. Do NOT re-ingest, re-convert or re-chunk any source as part of this record; if the diagnosis concludes that a reindex is required, state that conclusion and raise it rather than performing a corpus operation under a record scoped as a script fix.

=== ITEM 1 -- A RANKED QUERY RETURNED NOTHING FOR MATERIAL THAT IS PRESENT ===

MEASURED, in the originating run: `literature-search.sh` returned `degraded=true` with ZERO results for a query about the HWZ quasimodel construction. The caller worked around it by grepping the corpus source directory directly for `Theorem 14` and `Definition 12`, and found the material. So the content was reachable by substring search at the moment the ranked search reported nothing.

MEASURED FRESH DURING THE CREATION OF THIS RECORD, not copied from the originating run: this repository's `specs/literature-index.json` holds 106 entries and contains both the token `HWZ` and the token `quasimodel` (the latter at several entries). The material is therefore NOT absent from this repository's literature sub-index.

THE DISCRIMINATION THE DIAGNOSIS MUST MAKE FIRST, BEFORE ANY FIX. The sub-index and the ranked search read DIFFERENT STORES. `specs/literature-index.json` is per-repo metadata; the ranked search reads an FTS5 full-text database over converted chunk files. Presence in the former is not evidence of presence in the latter, and the measurement above establishes only the former. Settle, in this order, which of these is the actual cause before changing any code:

  (a) The chunks for that source were never indexed into the FTS5 database, or the database is stale with respect to them -- a coverage/freshness problem, whose fix is not in this script at all.
  (b) The chunks are indexed but the query did not match them -- a tokenization, query-construction or ranking problem, whose fix may be in this script.
  (c) The query raised an FTS5 error that was swallowed into an empty result rather than surfaced -- note that the envelope carries a `query_error` field precisely for this, so check whether it was populated and, if it was, why the caller did not see it.

Report which of (a), (b) or (c) it was. If it is (a), this record's item 1 deliverable is that finding plus whatever authoring or diagnostic guidance prevents the next caller from reading a coverage gap as a tool failure -- NOT a speculative change to the ranking code.

=== ITEM 2 -- `degraded` CARRIES NO INFORMATION EXACTLY WHEN THE RESULT SET IS EMPTY ===

MEASURED in the deployed copy, at THREE separate envelope-construction sites (the single-query builder and two others; locate all three by searching for the assignment, and fix or document all three rather than the first one found -- line numbers drift and are not durable anchors). Every site has the same shape:

    if merged:
        ... fallback_tier = 'bm25' | 'phrase_retry' | 'trigram' | 'none'
    else:
        fallback_tier = 'none'
    degraded = fallback_tier != 'bm25'

On an empty result set `fallback_tier` is unconditionally `'none'`, so `degraded` is unconditionally `true`. A genuine zero-result query and a retrieval-degraded zero-result query are therefore INDISTINGUISHABLE in the envelope: both report `degraded=true, fallback_tier='none'`.

THIS CONTRADICTS THE FIELD'S OWN DOCUMENTED CONTRACT. The comment sitting immediately above the first of those sites states that `degraded` "is the honest, never-silent signal that distinguishes 'retrieval degraded' from 'genuine zero-result'". The code cannot make that distinction. Whatever else this record does, that comment and the code must be brought into agreement -- either by making the code deliver what the comment promises, or by correcting the comment. Leaving a comment that overpromises a field's meaning is what produced the originating confusion.

CONSUMER SCOPE, MEASURED -- AND ONE PASSAGE THAT MUST NOT BE "FIXED". `literature-briefing.sh` gates its `[DEGRADED RETRIEVAL - fallback_tier: ...]` banner on `degraded` being true AND the briefing line array being NON-EMPTY. The briefing path is therefore ALREADY guarded against the tautology above and never shows a degraded banner on a zero-result query. Do not change that gate: it is correct as it stands, and an implementer who "fixes" it will be removing the one guard that works. The unguarded consumer is any caller that reads the raw envelope JSON directly, which is exactly what the originating run did.

THE REMEDY IS A CHOICE, NOT A FOREGONE CONCLUSION -- MAKE IT IN RESEARCH, WITH THE CONSUMERS ENUMERATED. Two defensible shapes, and the decision must be recorded with its reason:

  - Make the value honest: report `degraded=false` when the result set is empty and `query_error` is null (a genuine zero-result), reserving `degraded=true` for a real degradation. This CHANGES THE FIELD'S VALUE for existing callers and is therefore an interface change -- enumerate every consumer of `degraded` and `fallback_tier` across the source store before choosing it, including the legacy bare-array envelope shape the briefing script still accepts.
  - Keep the value and correct the contract: document that `degraded` is meaningful only when `results` is non-empty, and state the rule a raw-JSON consumer should use instead -- most plausibly that an empty `results` with a null `query_error` is a genuine zero-result, while a non-null `query_error` is a hard failure.

Whichever is chosen, a raw-JSON caller must be left with a stated, checkable rule for telling "nothing matched" from "retrieval broke". That is the actual deliverable of item 2.

=== WHY THE TWO ITEMS ARE ONE RECORD ===

Item 2 alone does not explain item 1, and fixing item 2 in isolation would be the worse outcome of the two: a tidied flag reporting an honest `degraded=false` on a query that STILL returns nothing for material that is present would retire the only signal that anything was wrong, while leaving the retrieval failure untouched and harder to notice next time. Item 1 is the primary; item 2 is the reason the caller misread it. Settle item 1 first.

=== DEPENDENCY EDGE, AND WHY IT IS AN EDGE RATHER THAN AN EXCLUSION ===

`agent-system/extensions/literature/scripts/literature-search.sh` is already claimed by the open grouped defect record `agent_system_batch_defect_group`, whose own `file_scope` lists this exact path and whose DEFECT 4 fixes the `--read` chunk-file path resolution in the same script. That is an unordered overlap on shared file territory. Per this repository's batching discipline, shared territory is serialized by an explicit edge rather than excluded: this record therefore depends on that grouped record rather than racing a second writer into the same script. The two concerns are genuinely distinct -- that record's DEFECT 4 is about resolving a chunk file's path once a row has been FOUND, while this record is about no row being found at all -- so folding this into it was considered and rejected in favour of the edge; it is also a record consolidated by an explicit user ruling, which a later writer should extend only deliberately.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. The owning extension is `literature`: resolve `source_dir` from `<project-root>/.claude-extensions.json` and edit under it at the path mirroring the deployed one, per `.claude/rules/source-store-deploy-boundary.md`. At the time of writing that resolves to `/home/benjamin/.config/nvim/agent-system/extensions/literature`, so every edit target is `agent-system/extensions/literature/**` and never a deployed `.claude/**` path -- but re-resolve it rather than trusting this sentence. Redeploy afterwards via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. Note that the measurements in this record were taken against the DEPLOYED copy; confirm each against the source-store copy before editing, since the two can differ.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate, previously approved condition carried by the sibling records `lean_plan_gate_collision_authoring_guidance` and `bounded_waiter_detach_form_pid_fidelity`: the record sits beside the run that measured it. A migrator should treat it as a deliberate choice, not an authoring slip. No dependency edge or `file_scope` overlap gate spans the two repositories, so any coordination with records in the source-store repository's own task space is a manual read.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose and comments must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The script and field names (`literature-search.sh`, `literature-briefing.sh`, `specs/literature-index.json`, `degraded`, `fallback_tier`, `query_error`, `results`, `bm25`, `phrase_retry`, `trigram`) are durable anchors and may be cited freely. The originating record's number, the issue entry_id, the specific HWZ query, the `Theorem 14` / `Definition 12` strings and the 106-entry count may NOT appear in the shipped prose -- they live in this record only. If any context document is edited, that extension's `index-entries.json` `line_count` for it must be updated to agree with the file as landed and the file must remain valid JSON parseable by `jq`.

=== ACCEPTANCE ===

(1) The diagnosis states which of causes (a), (b) or (c) produced the zero-result query, with the evidence that settled it, and says explicitly whether the FTS5 database covered the chunks in question.
(2) If the cause was coverage or staleness rather than a script defect, no speculative change was made to the ranking or query-construction code, and the finding is recorded with whatever guidance keeps the next caller from reading a coverage gap as a tool failure.
(3) The `degraded` field's code and its documenting comment agree with each other in the landed result, at ALL THREE envelope-construction sites.
(4) A raw-JSON consumer is left with a stated, checkable rule for distinguishing a genuine zero-result from a degraded or failed retrieval, and the chosen remedy shape is recorded with its reason.
(5) If the field's VALUE was changed, every consumer of `degraded` and `fallback_tier` in the source store was enumerated and each was checked or updated, the legacy bare-array envelope shape included.
(6) `literature-briefing.sh`'s banner gate is byte-identical to its current text.
(7) The landed files carry no task-number references, no record-versioning language, and none of the originating run's query strings or counts.
(8) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the ladder-realization-theorem record (task 761) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. The originating entry is in `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1791766528048_mRmvAU` (class `tooling bug or gap`, severity minor, resolution `worked_around`). The three-site `degraded` measurement, the `literature-briefing.sh` banner-gate measurement and the sub-index token measurement in this record were all performed fresh during task creation; the originating entry recorded only the symptom.


=== FOLD DIRECTION, MEASURED 2026-11-04 -- THIS RECORD IS THE LARGER ONE ===

This record and the source-store repository's open record #453
degraded_retrieval_zero_result_directive share the SAME originating entry_id,
iss_1791766528048_mRmvAU, and are the same defect. DO NOT ABANDON THIS RECORD AS COVERED: at 12,222
characters against #453's 8,124 it is the RICHER of the two, so the correct disposition is a fold
of this record's content INTO #453, with roughly 4 KB to move, before this one is retired. The
identifier #453 is a number in THAT repository's task space and does not resolve here.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #826 (project_name `literature_search_zero_result_degraded_contract`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 810 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #761 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


=== FOLDED IN 2026-12-01 -- RULED FRESH, REVERSING THE 2026-11-04 DIRECTION ===

Re-measured 2026-12-01: this record stands at 14,217 characters (12,222 substantive plus the
appended migration-provenance block) against #453 degraded_retrieval_zero_result_directive's
8,124. The 2026-11-04 note above said fold THIS record's content INTO #453; ruled fresh here with
both descriptions read in full, the correct direction is the opposite -- #453 is folded into this
record, which survives, and #453 is now abandoned with a pointer here plus the shared originating
id iss_1791766528048_mRmvAU.

GROUNDS. #453's own analysis and this record's ITEM 2 reach opposite conclusions on the same
code: #453 reads literature-briefing.sh's existing banner guard (`degraded` AND non-empty results)
as a defect and proposes adding a fourth banner variant specifically for the degraded-plus-zero-
results case. This record's three-site measurement of fallback_tier/degraded establishes that
fallback_tier is unconditionally 'none' -- and therefore degraded is unconditionally true -- on
every empty result set, degraded or not; the existing guard is exactly what keeps that tautology
from firing a banner on every ordinary empty-result query, and changing it (or adding an
equivalent banner on the same untreated condition) would do precisely that. The richer measurement
is the one that should stand, so #453's proposed fourth banner is NOT adopted as written. It is
preserved below as a live disagreement rather than discarded, because it becomes directly
applicable once item 2's own choice (make `degraded` honest, or document its contract) is settled:
once `degraded=true` on an empty result set is reserved for genuine degradation (or callers have a
stated rule for telling the two apart), a banner naming that condition stops being a tautology and
#453's drafted directive content is the right starting point for it.

TRANSPLANTED FROM #453 (content this record did not already carry):
- The three existing banner variants are named explicitly: trigram_fallback, phrase_retry, and
  generic. Whatever lands for item 2 must preserve each of these three verbatim in its own
  triggering case -- this record's own text said "do not change that gate" without naming them;
  naming them here closes that gap for whoever implements the fix.
- Candidate directive content for a future degraded-and-zero-results banner, conditional on item
  2's remedy landing first as explained above: distinguish "nothing in the corpus answers this"
  from "the index did not answer this query" and say which the tool can and cannot tell apart; name
  re-querying with narrower or alternative terms (including --multi mode for per-term recall in one
  process), --toc/--doc navigation by structure instead of ranking, and reading the corpus source
  directly as the explicit last resort; and state whether an index-health problem is indicated and
  where that is checked (/literature --validate and its index-health mode).
- Territory edge to #328 systematic_script_and_test_corpus_efficiency: this record's own
  `dependencies` field did not carry this edge. #453 declared it as a direct, named collision on
  literature-search.sh and the scripts/tests/ directory. Re-measured 2026-12-01: #328 is now
  `completed`, so the edge is discharged and is not added here -- recorded as provenance only.
- Adjacent-record check against #437 (Zotero sqlite-reconstruction export path repair): #453
  checked it explicitly and ruled it disjoint (different files, different mechanism -- a lossy
  sqlite reconstruction versus a dropped retrieval-health banner). Re-confirmed here: #437's
  file_scope is still the Zotero export/search path only, so the disjoint ruling still holds and no
  edge is added.
- Duplicate check: #453 recorded that no open record other than this pair named
  literature-briefing.sh. Still true at this record's own file_scope (below).

FILE_SCOPE UNIONED (constraint (7) applied to a fold, source-store paths only -- #453 declared no
local paths to strip): this record's own two entries plus #453's four, five total after removing
the one entry both declared.

DEPENDENCY EDGE RESOLVED (constraint (8)): this record's own `dependencies: [453]` pointed at the
record just folded into it -- a self-reference once merged, so it is dropped rather than rewritten.
#453's own `dependencies: [328]` is independently satisfied (#328 completed) and does not carry
forward since #453 is terminal.

---

### 544. Make a fixture-dependent Lean gate statement expressible and mechanically checkable in a plan Challenge block
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 539
- **Research**: [544_fixture_dependent_challenge_statement_pinning/reports/01_namespace-blind-name-matching.md]

**Description**: Give the Lean Challenge-pinning mechanism a way to express and mechanically check a gate statement that depends on a model-layer fixture. Today such a statement cannot be pinned at all, and the workaround in use -- a per-phase "Target statement" line in prose -- is checked by nothing.

MEASURED MECHANISM. `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh` forces EVERY matched declaration body to `sorry` when it assembles the standalone challenge module. The declaration regex (`DECL_RE`, the `(?:theorem|lemma|def|instance)` alternation) matches `def` as well as `theorem`, so a fixture `def` is not exempt: its body is replaced too, by the same `head + " := sorry"` rewrite at the body-forcing assembler, and again at the git-pinned signature reader's own `header + " := sorry"` site. The consequence to confirm against the script before designing the fix: a fixture `def` reduced to `sorry` no longer carries the model it defined, so a gate theorem whose statement mentions that fixture cannot elaborate standalone in the assembled module, and the whole pin attempt fails rather than the one statement degrading. Verify the precise failure mode -- whether elaboration fails on the fixture `def` itself (an unannotated `:= sorry` has no inferrable type) or downstream on the theorem's own statement -- since the two admit different remedies and the design choice depends on which it is.

THE WORKAROUND, AND WHY IT IS UNENFORCED. The approach actually used was to pin only the fixture-free generic theorems in the plan's `## Lean Challenge Statements` block, and to record each fixture-level gate theorem's intended signature per phase under a "Target statement" line, naming the statement-fidelity obligation in prose. That split is sound as a plan-authoring judgment and should not be condemned; the defect is that it has no contract and no check. The string "Target statement" appears NOWHERE in the source store's context or rules trees -- not in `plan-format.md`, not in `challenge-snapshot.md`, not in `plan-compliance.md` -- so it is private ad-hoc prose, carrying none of the standing a pinned block carries and verified by nothing. A pinned statement is diffed declaration-by-declaration; a Target statement line is read by a human or not at all.

DESIGN SPACE -- DECIDE, DO NOT ASSUME. At least three shapes are available and the record deliberately does not pick one:
  (a) Exempt fixture declarations from body-forcing, so the assembled module retains enough of the model layer for a fixture-dependent statement to elaborate. This is the most direct fix and the most invasive: it weakens the "every body is `sorry`" invariant the script's own comment asserts, and the reason that invariant exists (a challenge module must not smuggle in a proof) must be re-established for whatever carve-out is chosen. An opt-in marker on the fixture, rather than a blanket `def` exemption, is likely the narrower form.
  (b) Promote "Target statement" from prose to a recognised plan-format construct with its own mechanical check -- a declaration-by-declaration signature diff against the implemented declaration, with the same advisory standing `--check` has. This leaves the script's sorry invariant untouched and makes the workaround enforceable as-is.
  (c) Allow a pinned statement to declare its fixture dependencies explicitly, so the snapshot can assemble a module that includes them unforced while still forcing every theorem body.
Choose on the merits during the plan round, state the reasoning, and record the rejected options on their own merits.

SECONDARY ANGLE -- SAME TOOL, AND LARGELY ALREADY OWNED ELSEWHERE. At implement time `lean-challenge-snapshot.sh --check` was unavailable: it exited 71 because no snapshot had been taken at plan time, so even the pinned generic statements were verified only by a hand token-by-token comparison against the plan. CORRECT THE FRAMING BEFORE ACTING ON IT: the failure is not silent. The script prints `ERROR: no manifest found at <path> -- run the snapshot (without --check) first.` to stderr before exiting. The real deficiencies are that exit 71 is overloaded (it is also the identifier-set-mismatch code and the catch-all config-error code, at several distinct sites), and that nothing at plan time makes the snapshot prerequisite visible before `--check` is written into a Verification criterion. BOTH of those are already owned by #813 `State the precedence and snapshot-prerequisite rules for a lean plan's pinned Challenge block` [not_started], whose item 2 states the prerequisite rule in both directions, names the declaration-by-declaration diff as the sanctioned self-contained substitute, and adds the no-manifest case to the exit-code table's 71 row -- while explicitly binding itself NOT to change the script. Do not re-do that work here and do not close either record as a duplicate of the other. The residue genuinely left to this record is the tooling question that record forbade itself: whether the script should distinguish no-manifest from identifier-mismatch at all, and if so how, given that a new exit code is a vocabulary change with its own consumers. Treat that as a scoped decision with "leave the exit code alone, the contract fix suffices" as a legitimate outcome -- in which case say so in the completion summary rather than leaving it unaddressed.

OVERLAP ON THESE SAME FILES -- TWO RECORDS IN THIS REPO, ONE ACROSS REPOS. Both in-repo records are claimed as dependency edges rather than excluded, because the overlap is unordered and the territory is shared:
  - #768 `lean-challenge-snapshot swallows declarations, mishandles Unicode names, and over-reads Goals prose` [not_started] owns three defects in this same script and touches the same declaration-alternation and body-forcing sites this record must touch. Its record also warns that the source store carries UNCOMMITTED repairs to the script and its test suite plus two untracked fixtures, and that the DEPLOYED copy is stale and will mislead anyone who reads it to establish current behaviour. Read the source store, not the deploy tree, and read that record's landed state first.
  - #813, delimited above, owns `challenge-snapshot.md` and `plan-compliance.md`. If the option chosen here requires a change to the design record `challenge-snapshot.md`, coordinate rather than editing a file another record claims.
  - CROSS-REPO, AND NOTHING MECHANICAL WILL CATCH IT: the source-store repository (~/.config/nvim) holds `lean4_plan_with_zero_lean_goals` [not_started] -- "Define the sanctioned shape for a lean4-typed plan that commits to no theorem, and make lean-challenge-snapshot.sh distinguish it from a malformed one" -- whose file_scope is exactly `agent-system/extensions/core/context/formats/plan-format.md`, `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`, and `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md`. Its subject (a deliberate no-theorem plan being indistinguishable from a malformed one, both exiting 71) is different from this one, but it is the third claimant on the same three files and the two task spaces cannot see each other. Re-derive its state at implement time and coordinate.

ACCEPTANCE.
  (1) The fixture-dependent failure mode has been reproduced against the script as it stands in the SOURCE STORE (including its uncommitted modifications), and the completion summary names which elaboration step actually fails.
  (2) One of the design options is implemented, with the rejected ones recorded on their own merits, and the chosen option states explicitly what remains of the "every theorem body is `sorry`" invariant and why a challenge module still cannot smuggle in a proof.
  (3) A fixture-dependent statement is now expressible AND mechanically checkable -- a change that makes it expressible but still unchecked does not satisfy this record, since unenforceability is the defect.
  (4) `agent-system/extensions/lean/scripts/tests/test-lean-challenge-snapshot.sh` reports zero failures, with a failing-first case covering a gate statement that depends on a fixture declaration. Demonstrate the case fails against the source-store script before the fix, not against the stale deployed copy.
  (5) The secondary angle is dispositioned: either the exit-code distinction is implemented, or the summary records the decision to leave it to the contract-level record and why.
  (6) The deployed tree is not hand-authored. Every edit lands under `agent-system/extensions/lean/**` (or `core/**` if plan-format is touched) and reaches `.claude/**` only by deploy.

DELIVERABLE PROSE CONSTRAINTS. Every edited file lies outside `specs/**`: no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors citable freely: the script name `lean-challenge-snapshot.sh`, flag spellings (`--check`, `--force`, `--dry-run`), exit codes (`65`, `71`, `73`), section names (`## Lean Challenge Statements`, `**Goals**:`), the manifest path shape `specs/{NNN}_{SLUG}/challenge/manifest.json`, and neighbouring file names. MUST NOT appear: the originating task number, the issue entry_id, and the specific declaration or fixture names from the measured run -- those live in this record only.

PROVENANCE. Raised during orchestration and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. Originating entry: {task: 820, entry_id: iss_1792348402766_UnLOsz}, class `planning`, severity `minor`, phase `plan`, in specs/820_*/issues.jsonl. No `suggested_channel` hint was carried, so there is no hint-versus-decision override to record.

FILE_SCOPE IS DELIBERATELY NARROWER THAN THE DESIGN SPACE -- RAISE, DO NOT WIDEN SILENTLY. This record's file_scope names only the script, its test suite and its fixtures directory. It deliberately OMITS `agent-system/extensions/lean/context/project/lean4/domain/challenge-snapshot.md` and `agent-system/extensions/core/context/formats/plan-format.md`, because #813 claims the first and the cross-repo record claims both. Design option (b) in particular -- promoting "Target statement" to a recognised plan-format construct -- cannot be executed without one or both of them. If the chosen option requires either file, RAISE IT at plan time and have the scope widened or the work re-sited by agreement, rather than editing a file another record claims or quietly expanding scope at implement time. "The option I picked needs a file outside scope" is a planning signal, not an obstacle to route around.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #824 (project_name `fixture_dependent_challenge_statement_pinning`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 768 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.
PARENT: source-repository parent #820 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

---

### 540. Record five measured lean4 facts: the decide-synthesis working form, the axiom-free maxRecDepth remedy, the probe guard's total arithmetic, instance synthesis at a coerced carrier, and structural recursion not reducing by rfl
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 399, Task 536, Task 539

**Description**: Record three measured Lean authoring and probe-guard facts from one evidence-probe implementation round: the working form for a `Decidable` instance under nested `Finset` binders, the axiom-free `set_option maxRecDepth` remedy and its first precedent in this probe collection, and the arithmetic behind the evidence-probe guard's printed probe total.

NOTHING IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. All three facts were measured during one implementation round and all three were already handled in that round: the synthesis failure was resolved in the probe source, the recursion budget was raised in the probe file, and the off-by-one was in a plan's predicted output rather than in the guard. `scripts/check-evidence-probes.sh` is CORRECT as it stands -- its total is right and the prediction was wrong -- so do NOT change the script, its arrays, or any probe file. This record's entire deliverable is prose plus index wiring.

=== ITEM A -- `Decidable` SYNTHESIS UNDER NESTED Finset BINDERS (the first thing an implementer hits) ===

MEASURED. The first compile of a pinned Challenge block failed on exactly one `Decidable` synthesis. The box clause, written as a nested iff under two `Finset` binders, would not synthesize:

    decide (forall x in R, forall psi in closure, isBox psi -> (psi in x.2.1 <-> forall y in R, argOf psi in y.2.1))

Two changes resolved it and recompiled to exit 0: pushing the INNER universal into its own `decide` and comparing `Bool`s rather than leaving it inside the iff, and factoring the stab clause into a named `stabOk` helper rather than inlining it.

THE DURABLE LESSON TO RECORD. Capture the WORKING FORM, not merely the failure: a decidable clause of the shape "for every element of a Finset, a membership test iff a further Finset-quantified membership test" should be written with the inner quantifier decided separately and the two `Bool`s compared, and a multi-clause structure predicate should factor each clause into a named helper. The guidance should say WHY this is worth pre-empting rather than discovering: this shape is the first thing an implementer meets on the `stab`/`box` fields of a structure predicate over a closure, so a plan that pins such a predicate should pin the working form rather than the natural-looking nested-iff form.

=== ITEM B -- `set_option maxRecDepth` IS AXIOM-FREE, AND IS NOW PRECEDENTED HERE ===

MEASURED. Six component `decide`s of one certificate acceptance theorem (`certLoc`/`certBiInf`/`certFwd`/`certBwd`/`certStab`/`certBox` over a three-element candidate relation) all overran the default `maxRecDepth` of 512. The carrier was never enumerated -- the anticipated "`decide` over a 2^18 x 8 space" hazard did not fire at all; this was purely a kernel stack budget on reducing a closure literal and its membership tests. The remedy was a file-level `set_option maxRecDepth 20000` carrying a comment recording that it adds no axiom.

THE DURABLE LESSON TO RECORD, in two parts:

  - `set_option maxRecDepth <n>` is an AXIOM-FREE remedy: it raises an elaboration/kernel recursion budget and adds nothing to a declaration's axiom set, UNLIKE `native_decide`, which does. The contrast with `native_decide` is the load-bearing part and should be stated explicitly, because the two look like interchangeable "make `decide` finish" moves and are not: one is free, the other changes what the result certifies.
  - The hazard it addresses is DISTINCT from search-space size. A budget overrun on reducing a literal and its membership tests can fire even when the carrier is never enumerated, so a plan that has ruled out the large-search-space hazard has NOT thereby ruled out this one. Before this round no probe in the collection had a `maxRecDepth` precedent; it now has one, which is worth saying so a later author treats the option as established practice in this collection rather than a novel escape hatch.

A PLACEMENT NOTE, to check before writing: `context/project/lean4/domain/lean4-syntax.md` already mentions `set_option maxRecDepth` -- but only in the narrow context of where a docstring may sit relative to a `set_option ... in` prefix, which is a different subject. Decide whether item B lands in `patterns/tactic-patterns.md` beside the `### decide` material or beside that existing mention, and do not leave two divergent statements of the same fact in the two files; a pointer from one to the other is preferable to a second copy.

=== ITEM C -- THE EVIDENCE-PROBE GUARD'S PRINTED TOTAL IS THE SUM OF TWO ARRAYS ===

MEASURED. A phase's Scope Hypothesis predicted that the `WIRED` array in `scripts/check-evidence-probes.sh` would go from 37 to 38 entries (CONFIRMED by measurement) and inferred that the guard would therefore report "all 38 wired probe(s) compile". It reports "all 39": the script computes `wired_total` as `WIRED` plus the one-entry `WIRED_REPO` array (the archived fmp-hypothesis probe, cited by its task-directory path). The array figures were exactly as predicted; only the derived printed total was wrong, by exactly the size of `WIRED_REPO`.

THE DURABLE LESSON TO RECORD. State that the guard's printed "all N wired probe(s) compile" total is the SUM of the `WIRED` and `WIRED_REPO` arrays, so a prediction of the printed total from the `WIRED` count alone is short by the size of `WIRED_REPO`. Verify the current `WIRED_REPO` size against the script rather than carrying the figure from this record, and prefer stating the relationship (sum of both arrays) over any particular numbers, which drift as probes are added.

A SITING NOTE FOR THIS ITEM, which differs from A and B. The script is this repository's own (`scripts/check-evidence-probes.sh`), not an agent-system file, and `scripts/README.md` already carries a one-row description of it -- extending that row is the smallest edit that puts the fact where a reader of the script will find it, and it is an ORDINARY REPOSITORY EDIT with no source-store boundary implication. The alternative home is a lean-extension context file, serving the plan author who writes a Scope Hypothesis about the guard's output; `context/patterns/task-abandon-mode.md` and `skills/skill-todo/SKILL.md` already mention the `WIRED_REPO` form for a different purpose (re-pointing a guard that cites a file by its task-directory path) and are NOT the right home for counting semantics. Both candidate paths are in `file_scope`; choose one, or state the fact in the repository row and add a pointer from the lean side. If a third path is chosen, widen `file_scope` first.

=== WHY ONE RECORD RATHER THAN THREE ===

All three facts come from the same implementation round, all three are one-to-three-sentence additions to files that already exist, and each alone is far too small to carry a record's overhead. A and B share a single edit surface (the `### decide` material in `patterns/tactic-patterns.md`) and would collide there if filed separately with nothing to serialize them. C has a different edit surface and no overlap with A or B, but is a single clause. The guidance must state the three as three separately checkable facts, not blur them into one "watch out for `decide`" paragraph.

=== DEPENDENCY ===

This record depends on the lean plan-authoring Challenge-block contract record (task 813), for a mechanical reason: both edit the lean extension's `index-entries.json` (813 updates `challenge-snapshot.md`'s `line_count`, this record updates `tactic-patterns.md`'s), and an unordered overlap on that file is exactly the collision a dependency edge exists to serialize. There is no logical dependency between the two bodies of guidance.

=== SOURCE-STORE BOUNDARY, AND ITS RESOLUTION STEP ===

Items A and B are agent-system edits. `.claude/**` in this repository is a gitignored, regenerated deploy artifact: a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect (`.claude/rules/source-store-deploy-boundary.md`). Those edits land in the source store at the path mirroring the deployed one, never under `.claude/**`.

RESOLVE THE SOURCE STORE BEFORE EDITING, AND DO NOT ASSUME A PATH. This repository's `<project-root>/.claude-extensions.json` has NO `source_dir` key at all -- its only top-level keys are `extensions` and `version` -- so the documented resolution step does not yield a path here. The convention adjacent records use, and which is present on this machine, is `/home/benjamin/.config/nvim/agent-system/extensions/lean`; confirm it holds before writing, and if the source store is unreachable or ambiguous, REPORT THAT AND STOP rather than falling back to editing the deploy tree. The owning extension for both agent-system paths in `file_scope` is `lean`, not `core`.

Item C's `scripts/README.md` option is a plain edit in THIS repository and carries no source-store implication; the boundary rule governs only the agent-system paths.

After the agent-system edits, redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== WIRING ===

`context/project/lean4/patterns/tactic-patterns.md` has an entry in the lean extension's `index-entries.json` carrying a `line_count` (and `keywords`), both of which must agree with the file as landed. If `lean4-syntax.md` is edited instead or as well, its entry needs the same treatment. No new context file is expected; if one is created, it needs its own entry plus at least one referrer reachable by a reader who does not already know its name.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors that MAY be cited freely: the option spelling `set_option maxRecDepth`, `native_decide`, `decide`, `Decidable`, `Finset`, `Bool`, the script name `scripts/check-evidence-probes.sh`, the array names `WIRED` and `WIRED_REPO`, the variable name `wired_total`, and the guard's printed string shape. The illustrative clause in item A may be shown as a generic shape with ordinary binder names; the run's own identifiers (`certLoc`/`certBiInf`/`certFwd`/`certBwd`/`certStab`/`certBox`, `stabOk` as a specific declaration, the specific closure and candidate-relation names) MUST NOT appear, nor may the measured array figures (37/38/39), the measured carrier-size hazard figure, the originating task numbers or the issue entry_ids -- those live in this record only. `set_option maxRecDepth 20000` may be cited as an illustrative value, stated as an example rather than as a required constant.

=== CROSS-REPO SITING NOTE ===

As with the companion record, this one is filed in the BimodalLogic task space while items A and B resolve only under `/home/benjamin/.config/nvim/`. That is a deliberate, known condition -- the record sits beside the run that measured the facts -- not an authoring slip. The source-store repository's own task space holds adjacent records on exactly this condition (`migrate_mis_sited_agent_system_tasks`, `agent_system_task_siting_and_target_root`, `cross_repo_source_store_gate_blindness`). No dependency edge can span the two task spaces; the coordination is a manual read. Item C, being a repository-local edit, is unaffected.

=== ACCEPTANCE ===

(1) Item A's guidance gives the WORKING form (inner quantifier decided separately with `Bool`s compared; each clause factored into a named helper) and says why it is worth pinning in advance, rather than only reporting that the nested-iff form fails.
(2) Item B's guidance states that `set_option maxRecDepth` adds no axiom, states the explicit contrast with `native_decide`, and states that a budget overrun is a distinct hazard from search-space size -- so ruling out a large enumeration does not rule it out.
(3) Item B's fact is stated in ONE place, with a pointer rather than a second copy if both `tactic-patterns.md` and `lean4-syntax.md` are reachable homes.
(4) Item C's text states that the guard's printed total is the sum of `WIRED` and `WIRED_REPO`, and states the relationship rather than relying on figures that drift; the current `WIRED_REPO` size was verified against the script.
(5) The three facts are presented as three separately checkable statements.
(6) `scripts/check-evidence-probes.sh`, its arrays and every probe file are unchanged.
(7) Agent-system edits landed in the resolved source store at mirroring paths; no file under `.claude/**` was hand-authored.
(8) Every edited indexed file's `index-entries.json` `line_count` (and `keywords`, where touched) agrees with the file as landed.
(9) The prose carries no task-number references, no record-versioning language, and none of the run-specific identifiers or figures listed under DELIVERABLE HYGIENE.
(10) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean`.

=== PROVENANCE ===

Raised during orchestration of the realizable-type adequacy / countdown-profile probe (task 809) and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. All three originating entries are in `specs/809_realizable_type_adequacy_countdown_profile/issues.jsonl`: item A is entry_id `iss_1792222011856_qMPlOk` (class `lean-elaboration`, severity minor), item B is entry_id `iss_1792223234777_xNq0su` (class `tactic-budget`, severity minor), item C is entry_id `iss_1792224038265_EsUSH3` (class `scope-hypothesis-miss`, severity minor). The lead classified all three as knowledge-capture items; the aggregator supplied no `suggested_channel_hints` for any of them, so no hint was overridden.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #814 (project_name `lean_decide_authoring_and_probe_guard_facts`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 3 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
SCOPE ENTRIES NOT CARRIED (they resolve only in the source repository, and are FIXTURES rather than edit
targets here): scripts/README.md. Read them repo-qualified to /home/benjamin/Projects/BimodalLogic/.
PARENT: source-repository parent #809 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

=== ADDED SCOPE (2026-11-09): TWO FURTHER MEASURED ELABORATION FACTS, SAME FILES ===

Two more measured lean4 facts are folded into this record rather than filed separately. The
backlog-reconciliation audit returned `duplicate-of-open` against this record with mechanical class
EXACT -- the proposed file_scope was identical to this record's own, all three paths -- and this
record is the established record-the-measured-facts bucket for exactly these two context files. A
third record over the same file pair would race it, which is the hazard a sibling record in this
backlog already documents at length. Both facts were verified ABSENT from the whole source store
before folding, by searching every relevant term (`inferInstanceAs`, `reducible transparency`,
`discrimination tree`, `brecOn`, `equation compiler`, `equation lemma`), which returned nothing.

PROVENANCE. Completed Lean work in the consumer repository /home/benjamin/Projects/BimodalLogic,
task directory specs/897_universal_cover_oriented_forest_two_way_bounded, raised during an
orchestrate conclusion stage and approved at the lead level as an agent-system change request.
Citations by entry_id: iss_1794261778524_FaBz8T (fact 4), iss_1794264437834_r64t14 (fact 5).

FACT 4 -- A CLASS APPLIED AT A COERCED CARRIER DOES NOT SYNTHESISE; THE REMEDY IS POSITIONAL.
Instance search runs at REDUCIBLE transparency. When a structure's carrier field is not
SYNTACTICALLY the underlying type, the discrimination tree does not see through the projection, so
an instance of a class at that coerced carrier is invisible to instance search and does not
synthesise -- even though it is provably available and typechecks when supplied. Observed:
`SuccOrder (coe intOrder)` failed to synthesise because the order's carrier field is not
syntactically the integer type for discrimination-tree purposes (recorded at a declaration site in
FormalSystem/Semantics/ShiftSet.lean). The remedy is to pass the instances POSITIONALLY at the
application site via `inferInstanceAs`, which elaborates at default transparency. State the
consequence for a signature, not only the workaround: a theorem taking such classes as
instance-implicit binders cannot be applied at a coerced carrier by unification alone, so EVERY
application site at that carrier must supply them. Cite the existing worked call sites in the
consumer repository as the pattern rather than inventing an example, and name the diagnostic shape
-- a failed-to-synthesize error for an instance the reader knows exists -- so a reader recognises
the condition before reaching for a workaround.

FACT 5 -- A DEF BY STRUCTURAL RECURSION OVER A MULTI-INDEX INDUCTIVE DOES NOT REDUCE BY `rfl`.
The equation compiler routes such a definition through `brecOn`, so it does NOT reduce at its own
constructors by `rfl`, and every proof that assumed it would fails. The remedy is simp-tagged
equation lemmas, one per constructor, each proved by `simp` on the definition, which restores the
reductions; downstream proofs then use `simp` rather than `rfl` for every equation of that
definition. STATE THE DISCRIMINATING OBSERVATION, because it is what makes this checkable rather
than a vague warning: a NON-RECURSIVE sibling definition over the same inductive DOES still reduce
by `rfl`. The trigger is the recursion, not the inductive's shape, so a reader can tell which of
two neighbouring definitions is affected without experiment. Observed: a walk-length function by
structural recursion over a three-index inductive needed three such lemmas, while the
non-recursive parent function beside it reduced normally.

SITING FOR THESE TWO. Both are elaboration behaviour rather than tactic technique, which argues
for the lean4 syntax-and-elaboration file; fact 5's remedy and the `simp`-not-`rfl` discipline it
imposes downstream are tactic guidance, which argues for the tactic-patterns file. Decide the split
during planning and record the rejected alternative. Do not write the same fact into both files:
one carries it, the other points at it if it needs to.

NO SCOPE WIDENING. Both facts land inside this record's already-declared file_scope -- the two
context files plus the index -- so no file_scope change is required for this fold. The sibling
record `lean4_context_three_measured_gotchas` also claims the syntax file and the index; read its
landed state first and prefer adding to a section it has already created over opening a parallel
one about elaboration behaviour.

DELIVERABLE HYGIENE FOR THESE TWO, as for the rest of this record. The class names,
`inferInstanceAs`, `brecOn`, `rfl`, `simp` and the transparency setting are durable anchors and may
be cited in the guidance prose; the originating task number and the issue entry_ids may NOT -- they
live in this record only.

---

### 533. lake-build-guard replays stale result for env lean FILE
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 410

**Description**: Stop `lake-build-guard.sh` from replaying a stale shared result when the verified unit is a single file passed through to `env lean`.

OBSERVED LIVE, NOT HYPOTHESIZED. `bash .claude/scripts/lake-build-guard.sh build -- env lean FILE` REPLAYED the previous invocation's captured output -- errors citing line numbers of the OLD contents of FILE -- after FILE had been rewritten at the same path. The run was worked around with `--no-share`. The staleness fingerprint evidently does not cover an arbitrary file argument forwarded to `env lean`.

WHY THIS IS THE HIGHEST-VALUE ITEM IN ITS BATCH. A guard that silently replays a stale result undermines EVERY single-file verification in the system, including verifications later cited as evidence in reports, summaries and gate decisions. A stale green replay is indistinguishable from a fresh green run to the caller unless the caller inspects stderr for the `lake-build-guard: REPLAY:` marker -- the script's own usage text says exactly this under `--no-share`. The failure mode is silent acceptance of an obsolete result, not a crash, so nothing downstream flags it.

WHERE TO LOOK -- RE-DERIVE RATHER THAN TRUST; the following is a snapshot of a ~1242-line script. `collect_fingerprint_files()` documents itself as listing every `*.lean` source under the project tree. `compute_fingerprint()` defaults to `stat` mode (file METADATA), with content hashing available only opt-in via `LAKE_BUILD_GUARD_FINGERPRINT=hash`; the header notes hash mode exists specifically to close a gap stat mode leaves open. `compute_scope_key()` keys sharing on scope, and `decide_sharing()` gates the replay. The header's own list of known limitations ALREADY concedes that a caller "cannot distinguish a replay from a fresh run without passing --no-share". `LAKE_SUBCOMMANDS` includes `env` and `lean`, so an `env lean FILE` invocation passes the subcommand allowlist unremarked.

DISCRIMINATE BETWEEN TWO CANDIDATE MECHANISMS BEFORE FIXING ANYTHING -- they have different remedies and only measurement settles which occurred. (i) The rewritten FILE is not a member of the fingerprinted set at all -- it lies outside the collected root, or outside the `*.lean` glob -- so rewriting it CANNOT move the fingerprint, and no amount of strengthening the hash helps. (ii) FILE is in the set, but stat-mode metadata did not change discernibly between the two runs, in which case content hashing for named file arguments is sufficient. Reproduce the replay mechanically first; do not infer the mechanism from the header's prose.

DECIDE AND LAND ONE OF TWO. The originating request names both and they are NOT equivalent. (a) Extend the fingerprint and/or the scope key to cover the explicit file arguments of the forwarded command, so an `env lean FILE` invocation's shareability tracks FILE's own content. (b) Refuse to share a result for an `env lean ...` invocation at all -- treat it as implicitly `--no-share`. Option (b) is strictly safer and much cheaper to reason about, at the cost of giving up sharing for a real use case. Option (a) preserves sharing but must be shown correct for a file lying OUTSIDE the fingerprinted tree, which is the harder case and the one mechanism (i) above describes. If (a) is chosen, prefer content hashing over stat metadata for explicitly named file arguments regardless of the ambient `LAKE_BUILD_GUARD_FINGERPRINT` mode: stat-mode equality is the weaker predicate and this is precisely where it failed.

ACCEPTANCE -- A FAILING-FIRST REGRESSION TEST IN `tests/test-lake-build-guard.sh`, WHICH ALREADY EXISTS AND MUST BE EXTENDED RATHER THAN REPLACED. The test must: (1) run `build -- env lean FILE`; (2) rewrite FILE at the SAME path so its compile outcome changes; (3) re-run the identical command WITHOUT `--no-share`; (4) assert the second run reports the NEW outcome. Demonstrate the test fails against the unmodified script before landing the fix. Additionally, the script's documented STALENESS POLICY -- the numbered conditions in its header, which include "the record's POST-build fingerprint equals the WAITER's CURRENT fingerprint" and "a missing or empty recorded scope_key is treated as NOT shareable (fail closed)" -- MUST end up agreeing in writing with whatever behavior is landed. The acceptance condition for the documentation half is that a reader of the header alone can predict the file-argument case.

SOURCE-STORE BOUNDARY. `.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. Resolve `source_dir` from `<project-root>/.claude-extensions.json` for the owning extension (`core`, whose source store is `/home/benjamin/.config/nvim/agent-system/extensions/core`) and edit at the mirroring path there, per `.claude/rules/source-store-deploy-boundary.md`. Then redeploy via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. The `.claude/**` paths in file_scope are declared only so the admission overlap gate can see the collision surface; they are NOT the edit target.

DELIVERABLE HYGIENE. Every edited file is outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). Cite durable anchors -- file names, function names, section headings, flag names -- only.

PROVENANCE. Raised during orchestration of the ladder-model cell-stabilization work and approved at the lead level as an agent-system change request. The originating issue-log entry is in `specs/760_ladder_model_cell_stabilization_lemma/issues.jsonl`, entry_id `iss_1791710205724_8rTs68` (the change request also referenced it as `iss_1791711671927_8rTs68`), severity minor, class "tooling bug or gap", resolution worked_around, hinted channel `agent_system` (hint not overridden).

RELATED RECORDS, FOR ORIENTATION ONLY -- NO DEPENDENCY EDGES. The `lean-challenge-snapshot.sh` declaration-chunk and Unicode-identifier record came out of the same orchestration and is the sibling Lean-extension script defect; the plan-format decision-gate record covers the contract-prose surface from the same batch. Nothing here blocks on either, and the three touch disjoint files.

=== SECOND INDEPENDENT REPRODUCTION, AND ONE MECHANISM CLAIM TO CONFIRM RATHER THAN TRUST ===

This defect was re-observed independently during orchestration of the ladder-realization-theorem record and approved at the orchestrate-lead level through the conclusion stage's agent-system change-request channel. The citation is recorded here rather than filed as a duplicate record because this record already owns the defect and already carries both candidate remedies. Entry: `specs/761_ladder_realization_theorem/issues.jsonl`, entry_id `iss_1792362861192_o99zDu` (class `tooling-trap`, severity `costly`, phase `implement`).

NOTHING IN THIS RECORD'S SCOPE, REMEDY SET OR ACCEPTANCE CONDITIONS CHANGES. The second observation matches the account above in every structural respect: a repeated `build -- env lean <same path>` invocation replayed the previous run's captured output after the file at that path had been corrected on disk, and the run was worked around with `--no-share`. Two things it adds are worth carrying into the fix.

  (1) A MECHANISM CLAIM BEARING ON THE (i)/(ii) DISCRIMINATION ABOVE, WHICH IT DOES NOT SETTLE. The second observation reports that the `scope_key` is the lake ARGUMENT VECTOR and that the project inputs were unchanged between the two runs. That is consistent with candidate mechanism (i) -- the rewritten file is not a member of the fingerprinted set at all -- and inconsistent with (ii). It is NOT a measurement of set membership; it is an inference from reading the script, which is exactly what this record already forbids relying on ("Reproduce the replay mechanically first; do not infer the mechanism from the header's prose"). Treat it as a prior that makes (i) the first hypothesis to test, never as the finding itself.

  (2) THE SEVERITY IS NOW EXHIBITED, NOT ONLY ARGUED. This record argues that a silent stale replay "undermines EVERY single-file verification in the system". The second run supplies a concrete instance in the opposite polarity from the one the prose above imagines: two successive signature-fidelity diffs reported a phantom `end Generic` syntax error that no longer existed on disk, so a CORRECT file was made to look broken. A stale replay therefore produces false negatives as readily as false greens, and the caller cannot distinguish either from a fresh run without inspecting stderr for the `lake-build-guard: REPLAY:` marker. This strengthens the case for remedy (b) -- refuse to share for an `env lean ...` invocation at all -- on the ground that the failure is silent in both directions, and it supplies a second regression-test polarity worth asserting: a run whose second outcome is PASS after a first outcome of FAIL, not only the reverse.

ONE ATTRIBUTION CORRECTION, SO IT IS NOT RE-INTRODUCED FROM THE CHANGE REQUEST. The dispatching change request attributed `lake-build-guard.sh` to the `lean` extension. VERIFIED DURING THE CREATION OF THIS NOTE, two ways: the script exists in the source store only at `/home/benjamin/.config/nvim/agent-system/extensions/core/scripts/lake-build-guard.sh`, and `<project-root>/.claude-extensions.json` attributes the deployed `.claude/scripts/lake-build-guard.sh` to the `core` extension. The owning extension is `core`, which agrees with this record's existing `file_scope`; no `file_scope` change is required.


=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #767 (project_name `lake_build_guard_stale_replay_env_lean_file`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 3 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.

---

### 530. Land the three agent-system context extensions recorded by the cslib omega-automata survey
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Land the three agent-system context extensions recorded by the cslib omega-automata survey

WHY THIS EXISTS. The cslib omega-automata survey (task 736, completed) closed with an operator hand-off list of six findings it deliberately did not act on, stating in its own summary: "This task spawns no follow-on tasks of its own; filing any of these is the operator's call." Five of the six are now discharged or owned: (a) the falsified `Nat.nth` note in FormalSystem/ForMathlib/Combinatorics/InfiniteRamseyPairs.lean was corrected by task 711 (the module now reads "available in this project's..."); (b) the two stale statements in specs/ROADMAP.md's E3 section are gone; (d) the Hodkinson-Reynolds Handbook sections are owned by task 734; (e) "port nothing, treat cslib as a read-only reference" is settled and relitigates nothing; (f) the 736 file_scope drift is descriptive and was flagged rather than fixed by design. Item (c) -- three context-extension recommendations -- was NEVER FILED. Verified 2026-10-08 against every non-terminal meta and markdown record (729, 730, 731, 738): none covers any of the three. This task is that filing.

THE EDIT TARGET IS THE SOURCE STORE, NOT `.claude/**`. `.claude/` here is a gitignored, disposable deploy artifact; a hand-authored file landing there is silently wiped by the next regeneration. Resolved 2026-10-08 from .claude-extensions.json: the source store is `/home/benjamin/.config/nvim/agent-system/extensions/<name>/`, and each deployed path mirrors a path under it. Re-resolve before editing rather than trusting this note. Task 736 recorded `.claude/` as STALE for `core filetypes lean typst` at its own dispatch; a 2026-10-08 orchestration re-observed STALE for `core` and `typst`. Remedy is `bash .claude/scripts/deploy-headless.sh`, never a hand-patch of a deployed file, which would mask the divergence instead of fixing it.

WHAT IS OWED, three items, each independently completable. A partial outcome (two landed, one recorded as declined with a reason) is complete and valid.

(1) `proof_wanted` AS A TRUST SURFACE DISTINCT FROM `sorry`, in the lean extension's metadata-trust-surfaces.md. Source file verified present at `lean/context/project/lean4/domain/metadata-trust-surfaces.md`. The substance, from 736's own Decisions section item 1: a `sorry`-grep returned 0 across all 54 surveyed cslib files while 8 main theorems were unproved, because `proof_wanted` emits NO declaration at all -- so `#print axioms` on such a name returns "unknown constant" rather than a `sorryAx` line, and both the grep and the axiom probe read as clean. 736 logged this as a `false-negative-verification` issue at severity `costly`. The document already catalogues what Lean metadata rows are NOT checked by; this adds the `proof_wanted` row to that catalogue. State the detection method that does work (a `proof_wanted` census per file) alongside the two that do not.

(2) A NEW `external-library-port-assessment.md` PATTERN. Verified absent from the entire source store 2026-10-08; the name implies `lean/context/project/lean4/patterns/`, which exists. The content is 736's own assessment method, which produced a defensible "port nothing" verdict and should be reusable rather than re-derived: toolchain and Mathlib-pin distance as the first gate (76 commits apart was the decisive figure); a `proof_wanted`/`sorry` census of the candidate declarations before treating any as a resource; fork-versus-upstream divergence (the local fork was 155 commits behind, and several files the consuming description listed as upstream were absent from it); the cost of a Lake `require` edge stated as a concrete consequence for the consuming tree rather than as a preference; and the read-only-reference verdict as the default. Record the dissent-and-rejection shape too: 736 reported the dependency alternative the dispatch invited, and rejected it on a stated ground, rather than silently omitting it.

(3) A STEM-COLLISION PASS FOR THE LITERATURE AUDIT. Candidate hosts verified 2026-10-08 under `literature/scripts/`: literature-audit.sh, literature-fidelity-audit.sh, literature-combining-audit.sh; choose by reading them, do not assume. The substance: ids must be matched WHOLE against the global index, never by author-year stem. 736 ran this pass by hand over one sub-index and found THREE unrecorded collisions -- `piterman_2007` (two directories for apparently one paper, divergent fidelity, one `verified_conversion` and one unset); `vardi_1996` (`vardi_1996_automata_ltl` `verified_conversion` versus `vardi_1996_automata-theoretic-ltl` `no_source_pdf`, OPPOSITE fidelity verdicts, and the pre-existing entry carried no hazard); and `vardi_wolper_1986` (file-level versus directory-level records in the same directory, both `verified_conversion`, no fidelity divergence but not interchangeable). The pre-existing `thomas_1997` / `thomas_1997_languages_automata` hazard is the precedent the pass generalizes: one stem, two papers, one of them `no_source_pdf`. A hand pass finding three unrecorded instances in one sub-index is the argument for mechanizing it.

CONSTRAINTS. No Lean, no proofs, no edits under FormalSystem/ or Tests/. Make no claim about cslib's mathematical correctness: the deliverable is agent-system context about how to ASSESS such a library, not a verdict on one. Do not relitigate the "port nothing" recommendation -- it is settled and item (2) documents the method that reached it, not the question. Do not weaken the identity-hazard convention to make a mechanized pass easier; if whole-id matching cannot be mechanized without loosening it, record that as the finding and leave the pass unimplemented. Each of the three items is in a DIFFERENT extension (lean, lean, literature), so expect three separate source-store trees and do not collapse them into one file.

ACCEPTANCE. For each of the three: either the content landed in the named source-store file (new or extended), the deployed tree regenerated via deploy-headless.sh so the deployed copy matches, and a one-line record of what was added; or a recorded reason for declining it, naming what made it not worth doing. Mixed outcomes across the three are expected. The acceptance signal is that the source store, not `.claude/**`, carries every edit -- a change visible only in the deployed tree has not landed.

SCOPE. Source-store files under /home/benjamin/.config/nvim/agent-system/extensions/{lean,literature}/ plus the regenerated deployed copies. SET file_scope AT PLAN TIME, after reading the three candidate literature-audit scripts to decide which hosts the pass. Do not edit specs/archive/** and do not edit task 736's records: they are the historical source being acted on.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #741 (project_name `agent_system_context_extensions_cslib_survey`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.
DEPENDENCY EDGES (procedure step 8): dropped edge(s) on source-repository task(s) 736 -- each referent is completed, archived, or stays behind, so the edge cannot be expressed in this
repository numbering space and is recorded here as provenance.

---

### 529. Evaluate whether formal:logic implement routing should resolve to a Lean-capable agent
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None

**Description**: Evaluate whether the formal:logic implement-phase routing should resolve to a Lean-capable agent when the plan touches .lean files.

EVIDENCE. The formal extension's manifest declares, explicitly and not as a fallback, `routing_agents.implement["formal:logic"] = "general-implementation-agent"` (confirmed by `command-route-agent.sh implement formal:logic`, which resolves `via=noncore-exact`). The task_type `formal:logic` therefore never reaches `lean-implementation-agent`, which the lean extension reserves for `lean4`, `lean4:lake` and `lean4:version`. A formal:logic task whose work is substantially Lean runs without the lean-lsp MCP path, the Lean-specific implementation contracts, and the lake build guidance that a lean4-typed task receives.

OBSERVED CASE. A completed formal:logic task ran its implement phase under general-implementation-agent across seven files, four of them requiring new Lean theorems in `FormalSystem/Metalogic/Decidability/PlusWitnessFamily/Incompleteness.lean`, a `#print axioms` baseline probe in `scripts/check-module-invariants.sh`, scoped and full `lake build` runs, and `lake build BimodalTest`. It completed successfully, so this is a potential improvement rather than a defect report — but it did the Lean work without Lean tooling.

FRAME THIS AS AN EVALUATION, NOT A PREDETERMINED CHANGE. `formal:logic` legitimately covers modal-logic research, proof theory and Kripke-semantics work that touches no Lean at all; the research phase already routes it to `logic-research-agent` rather than `lean-research-agent` for exactly that reason. A blanket reroute of the implement phase to `lean-implementation-agent` would therefore be wrong for part of the population. The question to answer is whether routing should become conditional on the plan's harvested `file_scope` containing `.lean` paths, and if so, where that conditional belongs: in the manifest schema (which today maps task_type to agent name with no predicate), in `command-route-agent.sh`, or in the orchestrator's dispatch composition.

SCOPE. (1) Determine how many non-terminal and recently-completed formal / formal:logic / formal:math / formal:physics tasks declare or harvest `.lean` paths in file_scope, to size the affected population rather than generalizing from one case. (2) Decide among: leave as is and document the rationale; reroute formal:logic wholesale; or introduce a file_scope-conditional routing predicate. (3) If a conditional is chosen, specify where it lives and what it does when file_scope is absent (29 non-terminal tasks currently have no file_scope key at all, so the predicate must have a defined behavior for the unknown case, and must not silently pick the heavier agent on no evidence). (4) Apply the resulting decision in the SOURCE STORE (`~/.config/nvim/agent-system/extensions/formal/manifest.json` or the routing library), never by hand-patching the deployed `.claude/` tree, then redeploy via `deploy-headless.sh`.

NON-GOALS: no change to research-phase or plan-phase routing, both of which are working as intended; no change to the lean extension's own `lean4*` routing; no new agent definitions.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #730 (project_name `formal_logic_implement_routing_lean_capable_agent`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3): no iss_* ids cited; nothing to re-point.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.

---

### 498. Replace the email preference harvest tally substrate
- **Status**: [HOLD]
- **Held**: 2026-11-10
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 496

**Description**: Port `skill-email-cleanup`'s Stage 7 sender/domain preference harvest off the local knowledge vault, so the memory extension can be retired without breaking email triage. This is the hardest break in the migration and it BLOCKS retirement.

SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/email/**`, never a deployed `.claude/**` tree, which is a gitignored disposable deploy artifact regenerated from the source store (see `rules/source-store-deploy-boundary.md`). Resolve `source_dir` from `<project-root>/.claude-extensions.json` and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via `deploy-headless.sh`.

== WHAT CURRENTLY DEPENDS ON THE LOCAL VAULT ==

Stage 7 of `skill-email-cleanup` is live, executable prose, not a design sketch. It calls `email-preference-harvest.sh dedup .memory/memory-index.json "email/preferences/${ACCOUNT}/${KEY}"` to decide CREATE vs EXTEND vs UPDATE, then applies tally arithmetic via that script's `tally-op` subcommand, gates on its `threshold` subcommand, and resolves mixed senders via `dominant`. It depends on four things the local store provides and the hosted store does not:

1. NAMESPACE-SCOPED TALLY ARITHMETIC -- CREATE once, then UPDATE/EXTEND an accumulating per-sender action count, never one record per message.
2. EXACT-KEY DEDUP FOR RESERVED NAMESPACES -- an exact hit/miss lookup on the key `email/preferences/{account}/{key}`, not a fuzzy or semantic match.
3. ARCHIVE-SCOPE TALLY ISOLATION -- an archive-scope pass records its delta in a separate sub-section and must never merge into the inbox-scope tally.
4. A READABLE INDEX -- the ground-truth tally is read back from the record body before each update.

The hosted store offers none of these. Its write tool is a freeform note with no tally arithmetic, no exact-key namespace dedup, and no local index to read back; and as established in the sapience per-repo storage task, there is no delete API, so a mis-accumulated tally cannot be removed.

== WHAT THIS TASK MUST SETTLE ==

The ruling is deliberately NOT pre-made and is the first thing to decide at plan time: whether the tally substrate becomes (a) a small local state file owned by the email extension itself, with the hosted store receiving only the settled preference as a durable note, or (b) a fully hosted representation read back through repo-filtered search. Argue it both ways and record the verdict with its reason.

Considerations for (a): tally accumulation is high-frequency, low-value intermediate state -- exactly what should NOT go to a store with permanent, undeletable, unreviewed writes. The hosted store's noise gate would also judge most intermediate tally updates operational chatter. Considerations for (b): a second local store is the substrate the migration exists to remove, and reintroducing one under a different name needs justifying.

Whichever is chosen, preserve: the exact-key (not fuzzy) dedup semantics for the reserved namespace, archive-scope isolation as a first-class separate accumulator, the evidentiary threshold gate (uniform-batch this round, or rolling N>=3 at >=80% against the post-update tally), the mixed-sender branch that splits or declines rather than averaging into a false scalar action, and the single consolidated never-silent approval gate.

== CONSTRAINTS ==

- Stage 7 must keep firing ONLY after Stage 6, reading ONLY the Stage 6 executed diff -- never the Stage 2 candidate manifest and never an approved-but-not-yet-executed manifest. The migration must not relax this.
- `.memory/` is READ-ONLY for the duration of the whole migration. This task may read the existing tallies to carry them forward; it must not write to them.
- The deterministic subcommands of `email-preference-harvest.sh` (`normalize`, `freemail`, `identity`, `tally-op`, `dominant`, `threshold`) are pure and should be REUSED unchanged wherever possible. Only `dedup`'s substrate changes. Do not fork the tally arithmetic.

== VERIFICATION ==

- A uniform-batch pass over a fixture produces a CREATE, and a second pass over the same sender produces an EXTEND or UPDATE with a correctly accumulated count -- never a second parallel record.
- An archive-scope pass's delta lands in the archive accumulator and does not perturb the inbox tally.
- A mixed-sender group with no uniform majority either splits by token into distinct keys or declines to aggregate, and never averages.
- A sender below both evidentiary bars is tallied but NOT presented as a strong preference.
- The existing tallies in `.memory/` are carried forward without loss, and `.memory/` is not written to.

---

### 480. Advisory detector for research tasks stranded at RESEARCHED with artifacts but no named landing target
- **Effort**: low
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 479
- **Research**: [480_stranded_research_task_detector/reports/01_stranded-research-task-detector.md]
- **Plan**: [480_stranded_research_task_detector/plans/01_stranded-research-task-detector.md]
- **Summary**: [480_stranded_research_task_detector/summaries/01_stranded-research-task-detector-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Resolve source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. REDEPLOY AFTERWARDS via deploy-headless.sh using the bounded-wait idiom (timeout 540, Bash tool timeout 600000). The originating repo's .claude/ currently reports STALE against its source store, so do NOT read a deployed file as authoritative -- re-derive every line number and every quoted clause from the source store before citing it. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

=== WHAT THIS BUILDS ===

A periodic check that flags any task resting at [RESEARCHED] which carries report or probe artifacts but names NO LANDING TARGET -- surfaced the way the backlog audit surfaces duplicate proposals: advisory and loud, listing each stranded task together with WHAT IT WOULD LOSE ON ARCHIVAL (the specific report and probe paths that leave version control when /todo moves the task directory into the gitignored specs/archive/).

The output's job is to make the loss concrete before it happens. "Task X is stranded" is a line nobody acts on; "Task X is stranded; archiving it removes these 3 files from version control, including a probe no Lake target reaches" is.

=== ADVISORY, NEVER BLOCKING -- THIS IS A HARD CONSTRAINT ===

A stranded task is an OBSERVATION ABOUT THE BACKLOG, not a failure of any build. The check must never fail a build, never block an admission, never gate a commit, and never change an exit code that something else consumes. Ship it advisory, state the promotion criterion if one is even conceivable, and say explicitly in the deliverable that promotion to blocking is NOT part of this change. A loud advisory that an operator reads is worth more than a gate an operator disables.

=== DEFINITION DEPENDENCY ===

"Names no landing target" is defined by the task_landing_target_requirement record, not here. That record defines a landing target as a durable artifact outside specs/ -- a library module, a theorem-index or ledger row, a document or manual section, or a tracked probe under specs/evidence/ -- and establishes both where a task records one and what a research dispatch must emit. This detector DETECTS AGAINST THAT DEFINITION, so it cannot be specified before that record lands. The dependency edge is a genuine content dependency, not a serialization edge: building the detector first would mean inventing a second, drifting definition of the thing being detected.

=== WIRING ===

Wire the check where the other repo-health probes are wired, rather than inventing a new invocation surface. Candidates to evaluate, in writing, before choosing:
  - scripts/validate-state.sh, which already carries a numbered sequence of state.json-level checks and already distinguishes advisory findings from failures. Its per-check conventions are the ones to follow.
  - scripts/assess-repo-health.sh, which emits the repository_health object consumed by /todo's "Sync Repository Metrics" stage. A stranded-task count is plausibly a repository_health metric; note that assess-repo-health.sh's header records `manageable` and `concerning` as deliberately-reserved status values for a future graded metric, so decide whether a stranded count is that metric or a separate advisory entirely.
Rule on which surface owns the check and why; do not wire it into both.

Note the natural adjacency to /todo: archival is the moment the loss becomes real, so an advisory surfaced at /todo time has the best chance of being acted on. The task-abandon-mode.md pattern already states the related obligation for abandonment -- that a guard citing a file by its task-directory path "must be re-pointed, or the file promoted into specs/evidence/, before the task is archived". Re-read that section and make the new check consistent with it rather than duplicating it.

=== FILE SCOPE (re-derive before editing; the planner may narrow or widen with cause) ===

  agent-system/extensions/core/scripts/check-stranded-research.sh   -- new: the detector itself
  agent-system/extensions/core/scripts/validate-state.sh            -- candidate wiring site
  agent-system/extensions/core/context/standards/task-creation-standard.md  -- where the detector's relationship to the landing-target definition is recorded

=== ACCEPTANCE ===

- A task at [RESEARCHED] with report or probe artifacts and no landing target is flagged, by number and name, with the concrete list of paths it would lose on archival.
- A task at [RESEARCHED] that names a landing target is NOT flagged; a task at any other status is not flagged.
- The check's exit code is unaffected by any finding it emits, demonstrated by a fixture test in both the fires and does-not-fire directions.
- The wiring-site decision is recorded with its reasoning, and the check is wired to exactly one surface.
- Run against the real backlog and report the flag count; if it is large, that is a finding about the backlog, not a defect in the check.
- The new script is shellcheck clean per context/standards/shell-strict-mode.md, no task-number references and no record-versioning language land under agent-system/**, and the tree is redeployed and no longer STALE.

---

### 454. State the result-needed-this-turn criterion for choosing the foreground form, and name the arrived-but-unconsumed notification as its own wait failure shape
- **Status**: [BLOCKED]
- **Dependency-blocked**: resting status is NOT STARTED, held by task #561 (not_started)
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 328, Task 435, Task 439, Task 515, Task 561

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation over BimodalLogic:#761 (ladder realization theorem), user-approved at the lead level and dispatched to the meta builder for task creation only. FILED HERE, NOT IN BIMODALLOGIC: an agent-system change belongs in the repository that owns the source store, per the mis-siting correction recorded under this repo's #390 and the authoring hole recorded under #391. All issue-log citations below are entry_ids in the ORIGINATING repository's log, BimodalLogic:specs/761_ladder_realization_theorem/issues.jsonl -- the identifier #761 is a BimodalLogic number and does NOT resolve in this repository's state.json. Cross-repo overlap has no mechanical representation today (#401); where it matters below it is stated in prose.

CITATION: BimodalLogic:#761:iss_1791769683332_IvywxW -- class process, severity minor, phase implement, dispatch_seq 3, 2026-10-12.

PROVENANCE OF THE FIGURES BELOW: every file, line number, and quoted string in the ROOT CAUSE sections was re-derived by direct read of the source store at creation time (2026-10-18), not copied from the originating report. Line numbers move -- re-derive before editing. The incident narratives and measured costs are CARRIED-UNVERIFIED from the cited issues.jsonl entries; they are not re-measurable from this repository, since the incidents happened in BimodalLogic.

LIVE SYMPTOM -- a detached evidence-gate run COMPLETED SUCCESSFULLY (exit 0, 31 PASS) and its completion notification was not acted on before the turn ended. The team lead flagged a stall and the gate was re-run in the foreground, producing the identical result (exit 0, 31 PASS) at a MEASURED cost of about 5 minutes plus the stall triage. The implementer recorded the lesson in the entry itself: for a gate whose result is needed in the same turn, run it in the foreground within the tool timeout.

FIRST OBLIGATION OF THIS RECORD: DETERMINE WHETHER IT IS ALREADY FIXED, AND CLOSE AS NO-CHANGE IF SO. The incident is dated 2026-10-12. This repository's #376 -- "Lean implementation agents mandate the detach-then-await-notification path core forbids, stranding dispatches mid-phase" -- is COMPLETED, with a last_updated of 2026-10-17, and its file_scope includes context/patterns/bounded-build-waiter.md and all four lean agent definitions. So the cited incident PREDATES that fix by five days, and the agent that hit it was running the pre-fix lean contract. Research MUST first establish whether the landed wording already governs this case. If it does, close this record as no-change with the finding recorded -- that is a successful outcome here, not a failure.

WHAT IS NEVERTHELESS NOT COVERED, AS FAR AS A SOURCE-STORE READ AT CREATION TIME CAN TELL (re-derive; line numbers move):
- The existing foreground-preference rule is keyed on DURATION, not on when the result is needed. context/patterns/bounded-build-waiter.md's `## The Canonical Idiom` (around line 99) says "Prefer the simpler foreground form, `timeout 3000 cmd`, whenever the command fits within the" per-call ceiling, and goes on (around lines 103-106) to warn that preferring the foreground form for anything longer than two minutes REQUIRES raising that timeout, since otherwise it reproduces the very failure the file's idiom exists to avoid. That is a cost-and-fit test. The cited lesson is a DIFFERENT test -- do I need this answer before this turn ends -- and it can select the foreground form even for a command whose duration would otherwise argue for detaching.
- The forbidden path is stated as ending a turn on an UNRESOLVED wait. The canonical agent-contract bullet (around lines 201-207) forbids using run_in_background or a Monitor to watch a local gate from within a dispatched subagent, and forbids ever ending "the turn on an unresolved local background wait", on the ground that the harness's asynchronous detach-then-await-notification path hands the dispatch back unfinished. In the cited incident the wait RESOLVED and the notification ARRIVED -- the failure was that it was not CONSUMED before the turn ended. A strict reading of 'unresolved' does not cover that.
- bounded-build-waiter.md carries a `## Shape Taxonomy: Three Ways a Wait Goes Wrong, Distinguished by Trigger` section (around line 440) enumerating three shapes, the third being harness-initiated backgrounding of an ordinary foreground call. An arrived-but-unconsumed completion notification is a candidate FOURTH shape, distinguished by its own trigger, and the taxonomy is the natural home for it.
- context/patterns/external-process-wait.md's six Required Rules and its `## Local vs. Remote Waits` section (around line 162) govern long remote waits (its rule 3 already forbids run_in_background and Monitor for CI waits inside a subagent). A grep of that file for 'same turn' / 'this turn' returns nothing.

SCOPE -- deliberately small, and prose-only:
(1) State the result-needed-this-turn criterion where the foreground/detach choice is actually made, as an ADDITIONAL and independent reason to take the foreground form, alongside the existing fits-the-ceiling reason. Make clear it can override the duration-based preference, and say what to do when the command genuinely cannot fit the ceiling AND the result is needed this turn (the honest answer is probably: raise the timeout per the existing guidance, or restructure so the result is not needed this turn -- never detach and hope).
(2) Add the arrived-but-unconsumed notification to the Shape Taxonomy as a fourth shape with its own trigger, so the diagnosis is nameable. One sentence of remedy, pointing at (1).
(3) Cross-reference from external-process-wait.md's `## Local vs. Remote Waits` so a reader who arrives at the remote-wait file first is not told a local same-turn gate may be detached.
NOTHING IS BROKEN IN ANY SCRIPT and this is not a data-repair record. The deliverable is guidance prose in the core source store plus any index wiring it needs.

HARD CONSTRAINTS:
- Do NOT weaken the livelock protection that detachment exists to provide. #376's own record is explicit that lean's underlying concern -- a killed build caches no artifact, so retries restart at the same module and livelock -- may well be sound, and that the correct shape keeps detachment while fixing the WAIT step. Adding a same-turn criterion must not become a blanket 'always foreground'.
- Preserve the canonical idiom verbatim: captured `pid=$!`, a `kill -0 "$pid"` liveness loop, an outer `timeout N`, all inside ONE Bash call that does not return control until the wait resolves, never `ps | grep` or `pgrep -f`, one waiter per log.
- bounded-build-waiter.md is a GENERATED-COPY SOURCE, not an @-import: it carries a `### Canonical Agent-Contract Bullet (Generated-Copy Source)` section with a `### Copy this exact text` block and a `### Forbidden-Shape Lint Anchor` with a NOTIFICATION_PHRASE and a Check K predicate in scripts/lint/lint-agent-contracts.sh. IF the copied bullet text changes, every consuming agent file must be updated in the same change and the lint must still pass -- and note the file documents a deliberate self-trip exemption for the bullet pair's authoritative home. If the change can be made WITHOUT touching the copied bullet, prefer that and say so; it keeps this record to two files.
- Respect the file's own scoping rulings rather than silently widening them: hard variants do not inherit, research agents are out of scope there, and rule 5 does not propagate. Each has a recorded ruling section; do not re-litigate them in passing.

VERIFY:
- scripts/lint/lint-agent-contracts.sh must still pass, including Check K and its self-trip exemption. If the copied bullet text is unchanged, pin that it is byte-identical.
- If a validator exists for this corpus (scripts/tests/test-validate-bounded-waiter.sh was observed in another record's scope), run it and keep it green.
- Record the #376 determination explicitly in the research report: covered, or not covered, with the quoted landed wording either way. That finding is the primary deliverable even if the answer is 'no change needed'.
- Use the scoped narrowing, not the full aggregator, while other sessions are active.

TERRITORY EDGES:
- 328 (SERIALIZATION only, OPERATOR-LIFTABLE): covers core/context/ at DIRECTORY level as part of a net-deletion corpus consolidation that would churn these files. Liftable with update-task-status.sh --depends-on-remove.
- CROSS-REPOSITORY OVERLAP, NOT MECHANICALLY EXPRESSIBLE: the BimodalLogic repository carries a record of its own (BimodalLogic:#822, "Record the launch-side PID-fidelity condition on the bounded-waiter detach form", topic agent-system) whose deliverable is also guidance prose in THIS core extension's bounded-build-waiter.md -- specifically the launch-side condition that Rule 2 assumes but never states, that the detach form's `$!` must be the writer process itself. Same file, disjoint section, and it too declares nothing is broken in any script. Dependency numbers are repo-local so this cannot be an edge; #401 is the open record for that visibility gap, and #390 covers migrating mis-sited agent-system records out of BimodalLogic. RECONCILE BY HAND before editing: if both are open, land them as one change or sequence them deliberately.
- 376 (completed, NO EDGE): same file, and the determination above is a research obligation rather than a dependency. 359 and 405 (both completed) also touched this file.

DUPLICATE CHECK PERFORMED. 376 (completed) is the nearest neighbour and is handled as a first-order research obligation above rather than assumed disjoint -- this record may well close as no-change against it. 415 (not_started, exact-pid process checking as a parallelism-safety suite-authoring standard) is adjacent in subject but governs how a TEST SUITE checks a process, not how an agent chooses a wait form. BimodalLogic:#822 is the closest live overlap and is flagged above for manual reconciliation. No absorption candidate found in this repository.

ADDITIONAL TERRITORY EDGES, SURFACED MECHANICALLY BY validate-state.sh AFTER THIS RECORD WAS WRITTEN (declared with labelled rationale rather than as bare numbers, per the open concern that dependency edges conflate semantic and serialization rationale -- see #438):
- 435 (SERIALIZATION only, OPERATOR-LIFTABLE): declares agent-system/extensions/core/context/ coarsely, covering both pattern files this record edits.
ALL EDGES IN THIS PARAGRAPH ARE SERIALIZATION-ONLY AND OPERATOR-LIFTABLE. They exist because the OTHER record declares a coarse directory rather than because this record's targets are contested; validate-state.sh flags each as a "Coarse file_scope declaration" warning against that other record. An operator who confirms the predecessor does not touch this record's named files may lift any of them with update-task-status.sh --depends-on-remove.

---

### 437. Repair the Zotero sqlite-reconstruction export path: lost CSL fields and a shrink guard calibrated against a corrupt baseline
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: literature
- **Dependencies**: None

**Description**: CONTEXT. Three defects in the Zotero export/search path were found and partially worked around by hand. The immediate breakage is already repaired (a correct 1556-entry export is installed and `zotero-export-status.sh` reports it fresh); what remains is the underlying tooling, which will reproduce all three on the next regeneration. Every figure below was MEASURED, not inferred.

DEFECT 1 -- Path 3 (direct sqlite reconstruction) SILENTLY DROPS the CSL fields that container-level search depends on. Measured: an entry emitted by this path carries only `citation-key`, `title`, `author`, `issued`, `keyword`, `abstract`, `attachments`. It carries NO `type`, NO `container-title`, and NO `page`. Consequence, observed directly: a search of the export for "Handbook of Modal Logic" returns zero results, while the SAME query against the live sqlite finds two chapters of that book -- `Higher Order Modal Logic` (Muskens, pp. 621-653, `publicationTitle` = "Handbook of Modal Logic") and `6 Algebras and coalgebras` (pp. 331-426, `publicationTitle` = "Studies in Logic and Practical Reasoning", DOI 10.1016/s1570-2464(07)80009-7). So a chapter-level item is UNFINDABLE by its book or series title through the export, and a user can be told a work is absent from their library when it is present. That is the load-bearing failure: a false negative on an acquisition question. Fix by carrying `type` (from `itemTypes.typeName`), `container-title` (from the `publicationTitle`/`bookTitle` fields), `page`, and `DOI` through the reconstruction into the emitted entries.

DEFECT 2 -- the shrink guard is calibrated against a baseline that may itself be corrupt, and fires as a FALSE POSITIVE when a correct export replaces a bad one. Measured: the previous export held 4042 entries, which is EXACTLY the row count of the sqlite `items` table. It had enumerated every row -- including 1770 attachments, 670 annotations and 62 notes -- as top-level pseudo-entries; 716 of its entries had NO `title` at all. The true bibliographic count is 1556 (`items` minus attachment/annotation/note types, minus `deletedItems`), which is precisely what the reconstruction produced. The guard therefore blocked a CORRECTION as though it were data loss, and `--allow-shrink` -- whose own log line reads "shrink guard bypassed without evaluation" -- was the only way through, which discards the check entirely rather than evaluating it. Make the guard compare like with like: validate baseline quality (e.g. the fraction of entries lacking a title, or an entry count suspiciously equal to the raw `items` row count) before treating it as authoritative, and/or report WHICH items disappeared rather than only a count delta. A count-only comparison between a correct export and a corrupt one carries no information.

DEFECT 3 -- the fallback is reached silently and its degraded shape is not surfaced. The Zotero 7 local API probe returned HTTP 000 (no Zotero process running), so Path 3 was selected automatically. That is correct behaviour, but nothing downstream records that the resulting export is field-poor: `zotero-export-status.sh` reports it simply "fresh", and `zotero-search.sh` returns its zero-results with no indication that container-level fields were never present to match against. A freshness stamp that cannot distinguish "complete" from "reconstructed and field-poor" will keep producing confident false negatives. Record the generating path in `.zotero-library.meta.json` and have the search and status surfaces say so when the export came from reconstruction.

ACCEPTANCE: a reconstruction-path export carries `type`, `container-title`, `page` and `DOI`; searching that export for "Handbook of Modal Logic" finds both chapters named above; the shrink guard distinguishes a correction from a regression and does not require `--allow-shrink` to replace a baseline it can itself detect as corrupt; and the meta stamp plus the search/status surfaces name the generating path when it was reconstruction. Re-verify every measured figure above against the tree as it then stands rather than trusting this description.

NOTE for whoever picks this up: `/home/benjamin/Projects/Literature/zotero-library.json` currently holds the corrected 1556-entry export. A pre-repair copy of the corrupt 4042-entry file was kept only in a session scratchpad and should be assumed gone; the corruption is reproducible by running the generator before this fix lands.

EDIT TARGET. Per `.claude/rules/source-store-deploy-boundary.md`, a consumer repository's `.claude/` tree is a gitignored, disposable deploy artifact. Resolve `source_dir` from the consumer's `.claude-extensions.json` and make every change under the source store at the mirroring path -- `agent-system/extensions/literature/` for all of these. NEVER hand-author under `.claude/**`. Redeploy afterwards via the bounded-wait idiom (`timeout 540 bash .claude/scripts/deploy-headless.sh`, Bash tool `timeout` raised to 600000), never a hand-patch of a deployed file.

---

### 384. Adjudicate whether a books reconciliation postflight lifecycle hook is warranted, and add it only if the ruling is yes
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 383

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/books/** (never a deployed .claude/** tree -- see rules/source-store-deploy-boundary.md). REDEPLOY AFTERWARDS. No task-number references in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md).

GOAL. Rule on whether a lifecycle postflight hook is warranted for books reconciliation, and add one only if the ruling is yes. A reasoned NO, recorded so the question is not re-litigated, is an acceptable and complete outcome for this task.

VERIFIED STARTING FACTS (2026-10-10).
- agent-system/extensions/books/manifest.json has NO top-level `hooks` block at all today. It carries only provides.hooks (validate-evidence-append-only.sh, which is a file-copy target, NOT a lifecycle hook) and an `observers` block (books-observe). The two are distinct mechanisms and must not be conflated.
- The lean extension's hooks/ directory contains only lean-lsp-register-project.sh -- the sole in-repo lifecycle-hook precedent available to model against.
- The lifecycle hook schema (preflight, context_injection, verification, postflight stages, dispatched by skill-base.sh) is documented in docs/guides/creating-extensions.md#lifecycle-hooks.
- The books extension already has an advisory, non-blocking telemetry path: books-observe (scripts/books-observe.sh) writes one OBSERVATION record per books-topic task to specs/{NNN}_{SLUG}/book.observation.json, per context/project/books/standards/observation-record.md.
- The reconciliation probes themselves are books/tool/docs-stage.sh --json and books/tool/book-health.sh --json, both strictly read-only, stdout-only and build-free.

ADJUDICATION CRITERIA to settle during research.
- Does a postflight reconciliation hook add signal the books-observe observer does not already capture? If the observation record can carry the drift signals instead, the hook is redundant.
- Must such a hook stay advisory/non-blocking (the observers posture), or could it block? A blocking postflight gate over a whole-graph drift probe risks failing postflight on pre-existing drift wholly unrelated to the task that triggered it.
- Does it duplicate what an explicit on-demand /reconcile invocation already gives the user?
- Cost: a postflight hook runs on every books-topic task completion. Both probes are build-free but not free.

SCOPE. If the ruling is YES: add the top-level `hooks` block to agent-system/extensions/books/manifest.json, add the hook script under agent-system/extensions/books/hooks/, and document the stage and its posture in agent-system/extensions/books/merge-sources/claudemd.md. If the ruling is NO: record the ruling and its reasoning in merge-sources/claudemd.md (or the book convention record, whichever the research argues is the durable home) and change nothing else.

SERIALIZATION. This task is sequenced after the /reconcile command task: both edit agent-system/extensions/books/manifest.json, and the hook ruling depends on the command surface existing first.

ACCEPTANCE. A written ruling with reasoning grounded in the verified facts above. If YES, deploy succeeds and the hook fires at books postflight without blocking on pre-existing drift.

---

### 342. Refactor the books extension's context corpus against the settled convention: role-scoped loading, agent-set review, version-pinned files
- **Effort**: 2-3 days
- **Status**: [HOLD]
- **Held**: 2026-10-05
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 340, Task 341, Task 346
- **Research**: [342_refactor_books_context_corpus_role_scoped/reports/01_seed-books-context-engineering.md]

**Description**: SOURCE STORE IS THE EDIT TARGET (agent-system/extensions/books/..., never .claude/**). `.claude/` is a
gitignored, disposable deploy artifact regenerated from the source store; a file hand-authored there
is silently wiped by the next deploy. See rules/source-store-deploy-boundary.md.

No task-number references in any file written into the source store
(rules/no-task-references-in-deliverables.md). Cite durable anchors -- filenames, section headings,
decision numbers -- instead. Task numbers are permitted in this description and in specs/**.

== PROSE PRECONDITION (not a dependency edge) ==

This task refactors against the SETTLED record, not the one in flight. Before it runs, the consuming
repository ~/Projects/Logos/Verification must have landed its alpha review of the book convention WITH
THE VERSION STAMPED. If the review has not landed, this task waits -- refactoring the corpus against a
record still being revised buys a second refactor.

== GOAL ==

The books context corpus is 21 files, about 4,450 lines, WRITTEN BEFORE THE SPLIT AND BEFORE THE ALPHA
REVIEW. Review it against the settled record and refactor it so each books agent loads EXACTLY THE CONTEXT
ITS JOB NEEDS, with the AGENT SET ITSELF reviewed and EVERY FILE PINNED to the convention version.

== THE MEASURED STARTING POINT ==

  - `index-entries.json` (538 lines, 21 entries): only `project/books/README.md` and
    `patterns/signal-tagging.md` carry `load_when.task_types: ["books"]` -- AND NO REAL CONSUMING-REPO TASK
    CARRIES TYPE `books` (measured: fourteen books-topic tasks are `lean4`, two `general`, one `typst`).
    The other 19 entries are on-demand with empty `task_types`. NOTHING IS KEYED BY ROLE.
  - Corpus line counts: `README.md` 88; `domain/` known-gap-register 275, layer-vocabulary-and-matrix 230,
    book-toml-v2 187, certificate-ledger-and-records 275, identity-and-versioning 237,
    status-and-trust-vocabularies 163, gate-tiers 194; `patterns/` authoring-workflow 213,
    warning-driven-convergence 174, gate-collision-ledger 198, signal-tagging 204, books-review-submode 219,
    books-revise-submode 288; `standards/` metadata-split 180, forgery-probe-discipline 171,
    reconciliation-contract 231, observation-record 249; `tools/` tooling-inventory 213,
    typst-template-contract 244, certify-guide 214.
  - FIVE domain files restate Decisions 2, 3, 7, 8, 9, 11 and 12, which after the split are SINGLE FILES OF
    70 TO 330 LINES WITH STABLE ANCHORS. Before the split, restating Decision 7 saved an agent from
    ingesting a 359 KB file; after it, that decision is a short file at a stable path, so the
    restatement's REMAINING value is only whatever it ADDS.
  - FOUR agents split by LIFECYCLE PHASE (research 188, research-hard 295, implementation 294,
    implementation-hard 285 lines), NOT BY JOB.

== THE FIVE JOBS, MEASURED ==

| Job | Files needed today | Lines |
|---|---|---|
| Author a book | layer-vocabulary-and-matrix, metadata-split, book-toml-v2, authoring-workflow, warning-driven-convergence, rules/books.md | ~1,050 |
| Certify / diagnose | gate-tiers, gate-collision-ledger, certify-guide, tooling-inventory, forgery-probe-discipline | ~990 |
| Document a book | typst-template-contract, reconciliation-contract, status-and-trust-vocabularies | ~640 |
| Maintain the record | the record-editing guardrail rule and maintenance pointer, identity-and-versioning, known-gap-register | ~580 |
| Review / revise the convention | observation-record, signal-tagging, books-review-submode, books-revise-submode | ~960 |

Nothing in the extension selects by job. A research dispatch that reads the corpus README is pointed at all
of it.

== FIVE DELIVERABLES ==

(1) A PER-FILE REVIEW TABLE, all 21 files: what it RESTATES, what it ADDS BEYOND THE DECISION FILE MEASURED
IN LINES, which job needs it, and a disposition -- KEEP / TRIM TO THE DELTA / MERGE / RETIRE INTO THE RECORD
/ SPLIT BY ROLE. "Lines that are not in the decision file" is a measurement, not a judgement; make it.

(2) A LOADING MATRIX for the five jobs, giving each agent and skill an EAGER SET and an ON-DEMAND SET,
expressed in `index-entries.json` `load_when` keys and in each agent's context references, with a
PER-DISPATCH EAGER BUDGET MEASURED BEFORE AND AFTER.

(3) THE AGENT-SET RULING: which jobs need their own agent and which are served by EXISTING agents given a
role-specific context slice -- including whether the existing typst and planner agents already cover
documenting and planning -- with the frontmatter and routing-table changes that implement it.

(4) A `- **Reviewed against convention version**:` HEADER ON EVERY CORPUS FILE, matching the extension pin,
plus THE RULE THAT A BUMP OBLIGES RE-REVIEW of every file whose header is BELOW the pin. This turns "update
all the parts" from a search into a list.

(5) Registration (`README.md`, `EXTENSION.md`, `index-entries.json`, `manifest.json`), the gate suite green,
and A STATED MEASUREMENT THAT NO DISPATCH KIND'S EAGER CONTEXT GREW.

== BINDING PREFERENCES AND PROTECTED FILES ==

PREFER TRIMMING TO THE DELTA over retiring a file, unless the delta is empty. PREFER A ROLE-SPECIFIC
CONTEXT SLICE over a new agent, unless the slice would exceed the budget for an existing agent's other jobs.

These carry MEASURED FAILURE MODES THE RECORD DOES NOT HAVE and MUST SURVIVE: `gate-collision-ledger`
(the six gate collisions), `forgery-probe-discipline`, `warning-driven-convergence` (the `book_requires`
loop), and `certify-guide` (the certifier's economical operation) -- along with the `Books.+` glob failure
and the `certificate/` directory discovery corruption these files record.

Deleting the corpus and pointing agents at the record directly was considered; it is REJECTED AS AN
ASSUMPTION and must instead be MEASURED per file, precisely because of those failure modes.

== OWNER GATE ==

The owner looks at THE LOADING MATRIX DURING PLANNING, BEFORE the rewrite. Role separation is a design
choice, not a mechanical consequence of the measurements.

== SCOPE BOUNDARY ==

NO change to the record. NO change to `/books` sub-mode SEMANTICS beyond their context references. NO
repo-side files. Applying the same loading-matrix method to the lean4 and typst corpora is a possible later
task, NOT this one.

== ACCEPTANCE ==

The review table covers all 21 files with measured deltas and a disposition each; the loading matrix names
an eager and on-demand set per job with before/after budgets; the agent-set ruling is recorded with reasons;
every corpus file carries the version header and the bump rule is stated; the four protected files survive;
no dispatch kind's eager context grew, stated as a measurement. Gate: `verify-deploy.sh`,
`check-extension-docs.sh`, `check-task-references.sh`, and the books test suites.

== DEPENDENCIES ==

Depends on the books-extension split-retarget task (the retargeted anchors and the version pin every corpus
header must match) and on the record-editing guardrails task (the rule and maintenance pointer that the
"maintain the record" job's eager set loads).

Seed report: specs/342_refactor_books_context_corpus_role_scoped/reports/01_seed-books-context-engineering.md
