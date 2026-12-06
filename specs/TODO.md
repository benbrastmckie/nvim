---
next_project_number: 787
---

# TODO

## Task Order

*Updated 2026-12-06. Generated from state.json dependency graph.*

**Goal**: Make specs/ROADMAP.md generated (306, 307, 308, 313) so planning stops drifting, then push consent and admission posture.

**Dependency Waves**:
| Wave | Tasks | Blocked by | Topics |
|------|-------|------------|--------|
| 1 | 342,384,437,439,480,498,521,523,529,530,533,536,544,546,550,559,593,640,671,674,686,718,730,745,747,750,753,754,757,764,768,775,776,777,783,784,785 | -- | core-agent-system, extensions, literature, ... |
| 2 | 540,542,548,566,576,586,594,679,719,728,749,752,755,756,778,779,780 | 439,480,530,533,536,593,718,730,747,750,754,776,777 | core-agent-system, extensions, neovim, ... |
| 3 | 552,553,595,605,720,729,769,781,782 | 523,542,548,586,594,719,728,755,780 | core-agent-system, extensions, neovim, ... |
| 4 | 561,596,598,670,721,786 | 552,553,595,720,778,779,781,782,783,784,785 | neovim, orchestrator, agent-system |
| 5 | 454,655,672,722 | 561,598,670,721 | core-agent-system, neovim, orchestrator |
| 6 | 641,751 | 454,655 | orchestrator, agent-system |
| 7 | 642 | 641 | agent-system |

**Grouped by Topic** (indented = depends on parent):

### Core Agent System

439 [NOT STARTED] — Rule on the propagation model for the bounded-wait agent contract
480 [NOT STARTED] — Advisory detector for research tasks stranded at RESEARCHED...
  └─ 566 [NOT STARTED] — Document that the validate-state.sh cycle check requires...
521 [PARTIAL] — Fix the agent glob to match the -implement-agent.md variant
523 [PLANNING] — Make Gate 27 MISSING\_DECLARATION count call sites, not...
  └─ 605 [NOT STARTED] — Flag an advisory known-failures roster row whose named suite...
745 [NOT STARTED] — Rule on the agent-system / core-agent-system topic boundary...
757 [NOT STARTED] — Fix backlog-prompt-filter.sh passing its proposals document...
768 [NOT STARTED] — Port the test-suite git guard into core common.sh
776 [PLANNING] — Resolve the two SCOPE-DEFERRED decisions and the one UNBUILT...
  └─ 586 [PARTIAL] — Stand up the suite and gate wall-clock cost consumer: delete,...
    └─ 605 [NOT STARTED] — Flag an advisory known-failures roster row whose named suite... (see above)
454 [NOT STARTED] — State the result-needed-this-turn criterion for choosing the...
769 [NOT STARTED] — Bring the orchestrator eager-load budget back under baseline,...

### Extensions

342 [HOLD] — Refactor the books extension's context corpus against the...
384 [NOT STARTED] — Adjudicate whether a books reconciliation postflight...
498 [HOLD] — Replace the email preference harvest tally substrate
747 [NOT STARTED] — Bash-to-TypeScript port pipeline: study the sf1-engine port,...
  └─ 749 [NOT STARTED] — Record that coherence governs slice boundaries and size is...
750 [NOT STARTED] — Define re-cutting a slice that already has an open pull request
  └─ 752 [NOT STARTED] — Give ss\_cmd\_next a series-order fallback when no slice id...
  └─ 756 [NOT STARTED] — Report per-slice gate greenness at /slice proposal time,...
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

### Orchestrator

671 [HOLD] — Make the write-time and git-guard hooks two-root aware
674 [HOLD] — Build batch worktree cleanup, retention on partial batches,...
686 [HOLD] — Create the per-batch worktree and batch branch when isolation...
753 [PLANNING] — Make every batch-presenting surface agree with live...
777 [NOT STARTED] — Route-verdict vocabulary, storage and validation contract
  └─ 778 [NOT STARTED] — Every research round ends with a calibrated route verdict
    └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands
  └─ 779 [NOT STARTED] — Tiered plans sized to the research verdict, ending in a plan...
    └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands (see above)
  └─ 780 [NOT STARTED] — Orchestrator next-move policy consumes stored route verdicts
    └─ 781 [NOT STARTED] — Divide, probe and hold-until moves wired end to end
      └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands (see above)
    └─ 782 [NOT STARTED] — Task creation records an entry route estimate
      └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands (see above)
783 [NOT STARTED] — Faster sequencing: rolling dispatch and shared-record territory
  └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands (see above)
784 [NOT STARTED] — Roadmap tracks what changed and names the next natural milestone
  └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands (see above)
785 [NOT STARTED] — Loop robustness: quota failures and watchdog reaping
  └─ 786 [NOT STARTED] — Simplify the orchestration layer after the route policy lands (see above)
655 [NOT STARTED] — Declare generated paths so they collapse in review
  └─ 751 [NOT STARTED] — Adaptive task orchestration in the core extension, for...
670 [HOLD] — Build the two-root contract in the dispatch composer and the...
  └─ 672 [HOLD] — Classify every remaining project-root consumer as code-root,...

### Agent System

529 [NOT STARTED] — Evaluate whether formal:logic implement routing should...
530 [NOT STARTED] — Land the three agent-system context extensions recorded by...
533 [NOT STARTED] — lake-build-guard replays stale result for env lean FILE
  └─ 576 [NOT STARTED] — Record the Lean verification-tier gate-naming rule, the...
536 [NOT STARTED] — Source-store-aware commit path and plan-time...
  └─ 540 [NOT STARTED] — Record five measured lean4 facts: the decide-synthesis...
  └─ 548 [NOT STARTED] — Harvest a plan's declared contingency files into file\_scope,...
    └─ 553 [NOT STARTED] — Name the typst-sync gate as the cause when...
      └─ 598 [NOT STARTED] — Provide a sanctioned in-dispatch remedy for a mechanically...
544 [NOT STARTED] — Make a fixture-dependent Lean gate statement expressible and...
546 [NOT STARTED] — Diagnose the zero-result literature retrieval and settle the...
550 [NOT STARTED] — Probe the Lean LSP index state at dispatch start and...
559 [NOT STARTED] — Stop one low-specificity shared path from producing...
593 [NOT STARTED] — Require pinned Lean Challenge signatures to be measured at...
  └─ 594 [NOT STARTED] — Size symmetric-pair phases and iteration obligations separately
    └─ 595 [NOT STARTED] — Define Goal Polarity semantics for decision-gate plans
      └─ 596 [NOT STARTED] — Separate generator-written files from hand-edited read-only...
640 [NOT STARTED] — Add a derived-percentage bug class to the census methodology...
542 [NOT STARTED] — Record the launch-side PID-fidelity condition on the...
  └─ 552 [NOT STARTED] — Extend the bounded-waiter lint beyond Rule 2 to the...
    └─ 561 [NOT STARTED] — Record the load-sized bound and the diagnostic-preserving...
641 [NOT STARTED] — Re-ground the documented foreground-wait cap and make the...
  └─ 642 [NOT STARTED] — Re-propagate the amended bounded-wait contract bullets to the...

### Sapience

730 [PARTIAL] — Make the Sapience capture/activation coupling seed once...
  └─ 679 [RESEARCHED] — Give a collaborator who does not use this extension picker a...
775 [NOT STARTED] — Quiet sf1-dev presentation: remove the tab-title text, SF-1...

### Agent System Git Surface

754 [NOT STARTED] — Extend the /please grant mechanism to authorize pull-request...
  └─ 755 [NOT STARTED] — State merging explicitly in pr-prohibition.md instead of...
764 [NOT STARTED] — Carve out the gitignored-specs case in...

## Tasks

### 786. Simplify the orchestration layer after the route policy lands
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 778, Task 779, Task 780, Task 781, Task 782, Task 783, Task 784, Task 785

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: After the route policy, rolling dispatch and robustness work land, delete or merge mechanisms they supersede: the needs_research fork, research-first default triage rows, forced-phase special cases the policy now covers, redundant recovery paths. Slim the Move 4/5 conclusion stage (fewer steps, fewer approval gates, one compact report; context/contracts/conclusion-stage.md). Shrink orchestrate-cycle-plan.sh and orchestrate-cycle-postflight.sh (currently ~3.5k and ~3k lines). Rewrite docs/architecture/orchestrate-state-machine.md and the /orchestrate command doc (commands/orchestrate.md, skills/skill-orchestrate/SKILL.md) to state the new design only (no record-versioning language).

MEASUREMENT: on the next real batch, measure pre-implementation share of wall-clock and plan size against the 150-task baseline (30% median research+plan share, 44KB median plan), and record route-verdict accuracy (implement_direct tasks that later needed a plan; light plans that needed revision).

Evidence (sf1-engine specs/ history, 150 tasks with metrics): research median 12 min, plan median 12 min, implement median 58 min; research+plan is a median 30% of a task's wall-clock (p75 47%). Plans median 44KB vs summaries 8KB (e.g. a 42KB plan for ~220 lines of non-test code, a 44KB plan for ~40). Planners re-verify research and measure baselines the implementer re-measures at HEAD anyway (30/150 tasks logged plan drift or stale plan figures). Research caught a wrong/stale description premise in 65/150 tasks: valuable when a description asserts facts about current code, often wasted when the description is a self-contained spec (latest batch: decisive for 3 of 5, cosmetic for 2). --fast skips research but keeps the full plan, which is backwards relative to where the waste is.

DONE WHEN: removed paths have no remaining callers (grep-verified); every remaining suite passes; line counts of orchestrate-cycle-plan.sh and orchestrate-cycle-postflight.sh drop materially; the measurement and verdict-accuracy figures are recorded in the implementation summary; redeploy clean.

---

### 785. Loop robustness: quota failures and watchdog reaping
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL:
(a) A dispatch that ends with a model usage-limit / quota failure (e.g. an idle notification whose failureReason names a usage limit) is classified as INFRASTRUCTURE: no stall re-prompt (it would hit the same limit), no RECOVERY_DECLINED system defect, the task keeps its pre-dispatch status rather than being left at an in-progress status, and the run stops cleanly with a resume line naming the reset time and the model alternatives. Observed: a usage-limit failure was classified as stranded / RECOVERY_DECLINED.
(b) The dispatch watchdog (orchestrate-dispatch-watchdog.sh) re-execs under `timeout`, so killing its pidfile pid leaves the child alive. Run it in its own process group (or record the inner pid) so the reap kills the `timeout` child too; also reap prior-cycle watchdogs at each new launch.

DONE WHEN: fixtures for a quota failure (status preserved, infra classification, clean stop with resume line) and for watchdog reaping (no surviving child after reap; prior-cycle watchdogs reaped at launch) pass; context/patterns/infra-failure-discrimination.md documents the quota class; existing suites pass; redeploy clean.

---

### 784. Roadmap tracks what changed and names the next natural milestone
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: Each orchestration run records what changed (tasks completed, route verdicts that re-routed work, new tasks spawned) against roadmap milestones, and the conclusion names the next natural milestone with its remaining ready and blocked tasks. The batch-proposal lint (lint-roadmap-batch-proposals.sh) is scoped by default to milestones the run touched and to findings with a concrete remedy (the last run emitted 92 findings nobody acted on); a full scan stays available behind a flag. The next-batch suggester (orchestrate-suggest-next-batch.sh) prefers the batch that completes the next natural milestone.

DONE WHEN: a run's conclusion shows a changes line and a next-milestone line; the lint emits only touched-milestone, remedy-bearing findings by default and the full scan behind a flag; a suggester fixture prefers the milestone-completing batch; context/patterns/roadmap-update.md documents the behavior; existing suites pass; redeploy clean.

---

### 783. Faster sequencing: rolling dispatch and shared-record territory
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: Increase speed of sequencing tasks in series and in parallel.
(a) Rolling dispatch: when one task's dispatch returns, run its postflight and admit/dispatch newly eligible work immediately instead of waiting for every Agent call in the cycle to return (the cycle barrier), keeping the per-run cycle budget meaningful.
(b) Shared append-only records (e.g. a diagnostics result.json / history.jsonl every task appends to) are declared as a shared-record territory class that serializes at COMMIT time (git-commit-scoped.sh), not at dispatch admission.
(c) An unordered in-batch file_scope overlap gets a serialization edge automatically at admission (recorded with dependency_rationale kind serialization) instead of a defer that needs a hand-added edge.

EVIDENCE: in the latest sf1-engine run, shared diagnostics files forced dispatch-time serialization with hand-added edges.

DONE WHEN: a fixture batch of three tasks where one finishes early starts its dependent before the others return; two tasks sharing only a declared shared-record file dispatch in parallel and both commits land; an unordered overlap is auto-edged and drains without manual intervention; context/patterns/batch-orchestration-guardrails.md documents all three; existing suites pass; redeploy clean.

---

### 782. Task creation records an entry route estimate
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 780

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: /task, /meta and /spawn record an initial route estimate on each created task using the cheap signals of research_agents_emit_route_verdict's rubric (context/contracts/research-route-rubric.md): a description that asserts facts about current code starts at research; a self-contained spec may start at light_plan or implement_direct. Stored in the route_verdict_contract shape (phase = creation). The orchestrator's route policy honors it as the first move, still validated by the policy (budget/admission) like any other proposal.

Evidence (sf1-engine specs/ history, 150 tasks with metrics): research median 12 min, plan median 12 min, implement median 58 min; research+plan is a median 30% of a task's wall-clock (p75 47%). Plans median 44KB vs summaries 8KB (e.g. a 42KB plan for ~220 lines of non-test code, a 44KB plan for ~40). Planners re-verify research and measure baselines the implementer re-measures at HEAD anyway (30/150 tasks logged plan drift or stale plan figures). Research caught a wrong/stale description premise in 65/150 tasks: valuable when a description asserts facts about current code, often wasted when the description is a self-contained spec (latest batch: decisive for 3 of 5, cosmetic for 2). --fast skips research but keeps the full plan, which is backwards relative to where the waste is.

DONE WHEN: each creation path (commands/task.md, context/workflows/meta-interview.md + agents/meta-builder-agent.md, skills/skill-spawn/SKILL.md) writes the estimate; the policy dispatches a self-contained-spec fixture straight to plan or implement and a code-claim fixture to research; existing suites pass; redeploy clean.

---

### 781. Divide, probe and hold-until moves wired end to end
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 780

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: Fill the refused-by-name slots orchestrator_route_policy leaves for three moves:
- divide: spawn child tasks with dependency edges from the parent onto them, keeping the parent LIVE (no `expanded` write); the parent delivers after its children complete; a split depth bound is respected. Align split semantics with the SF-1 record's live-parent rulings (sf1-engine vision/design/adaptive-tasks.md).
- probe: one cheap, bounded dispatch (via orchestrate-build-aux-dispatch.sh) that answers a single named question and returns a verdict; produces no plan.
- hold_until: records a machine-checkable condition (a task completes, a file exists, a command exits 0, a date) and the cycle plan re-admits the task automatically when the condition is met; a human-only condition surfaces in Needs Attention instead.

SF-1 COMPATIBILITY (binding): this series supersedes adaptive_task_orchestration_for_comparison and keeps cross-harness compatibility with sf1-engine's vision/design/adaptive-tasks.md (/home/benjamin/Projects/Sapience/sf1-engine). The verdict travels as the optional `next` proposal key on .return-meta.json; the verdict vocabulary is a SUPERSET of that record's closed move union (research | plan | implement | pr | deliver | ask | split) -- every verdict maps onto exactly one of those moves plus a tier/qualifier field; status values, state fields and task-directory formats stay readable and rewritable by the SF-1 kernel with no field lost; every proposal is validated against depth budget, effort budget and admission before being acted on, with refusals recorded and the default move taken (that record's rulings AT1-AT3, AT10).

DONE WHEN: end-to-end fixtures pass for each move (divide with live parent and child edges, probe returning a verdict with no plan artifact, hold_until re-admission for each condition kind, human-only hold surfacing in Needs Attention); a task depending on a split parent waits instead of being handed to a person; existing suites pass; redeploy clean.

---

### 780. Orchestrator next-move policy consumes stored route verdicts
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 777

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: One named policy function in orchestrate-cycle-plan.sh's decision pass maps a task's stored route verdict to its next dispatch:
- implement_direct -> implement with no plan artifact. Implement admission becomes "a plan OR an accepted implement_direct verdict"; general-implementation-agent (and the dispatch built by orchestrate-build-dispatch.sh) receives the research report as its spec.
- needs_more_research / research -> another research round, within a per-task effort budget.
- light_plan / phased_plan -> plan at that tier.
- revise -> reviser.
- probe / divide / hold_until -> hand-off slots for the moves built in divide_probe_hold_moves; refused BY NAME until those exist (refusal recorded, default move taken).
Every proposal is validated against depth budget, effort budget and admission; a refusal is appended to the verdict history with the refusing gate's name and the default linear move is taken. orchestrate-cycle-postflight.sh reads `next` from .return-meta.json and persists it through the route_verdict_contract write path.

REPLACES: the needs_research fork and the `--fast` research skip (orchestrate-triage-classify.sh and related). Decide and document whether `--fast` survives as an alias that only lowers reasoning effort or is removed.

SF-1 COMPATIBILITY (binding): this series supersedes adaptive_task_orchestration_for_comparison and keeps cross-harness compatibility with sf1-engine's vision/design/adaptive-tasks.md (/home/benjamin/Projects/Sapience/sf1-engine). The verdict travels as the optional `next` proposal key on .return-meta.json; the verdict vocabulary is a SUPERSET of that record's closed move union (research | plan | implement | pr | deliver | ask | split) -- every verdict maps onto exactly one of those moves plus a tier/qualifier field; status values, state fields and task-directory formats stay readable and rewritable by the SF-1 kernel with no field lost; every proposal is validated against depth budget, effort budget and admission before being acted on, with refusals recorded and the default move taken (that record's rulings AT1-AT3, AT10).

Evidence (sf1-engine specs/ history, 150 tasks with metrics): research median 12 min, plan median 12 min, implement median 58 min; research+plan is a median 30% of a task's wall-clock (p75 47%). Plans median 44KB vs summaries 8KB (e.g. a 42KB plan for ~220 lines of non-test code, a 44KB plan for ~40). Planners re-verify research and measure baselines the implementer re-measures at HEAD anyway (30/150 tasks logged plan drift or stale plan figures). Research caught a wrong/stale description premise in 65/150 tasks: valuable when a description asserts facts about current code, often wasted when the description is a self-contained spec (latest batch: decisive for 3 of 5, cosmetic for 2). --fast skips research but keeps the full plan, which is backwards relative to where the waste is.

DONE WHEN: with no verdict written, every orchestration suite passes unchanged; end-to-end fixtures run for (a) research twice then plan, (b) research -> implement_direct -> completed with no plan artifact, (c) light_plan -> implement, (d) a refused proposal falling back to the linear move with the refusal recorded; docs/architecture/orchestrate-state-machine.md describes the policy; redeploy clean.

---

### 779. Tiered plans sized to the research verdict, ending in a plan verdict
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 777

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: planner-agent and reviser-agent read the task's stored research verdict and produce a plan at the matching tier:
- light plan: phases, files, acceptance checks only; target <= ~10KB; NO baseline measurement and NO re-verification of research (the implementer measures at HEAD).
- phased plan: multiple phases with explicit phase dependencies (waves) so the implementer can run independent phases in parallel.
Every plan round ends with a plan verdict (research | probe | revise | divide | hold_until <condition> | implement, per route_verdict_contract's context/contracts/route-verdict.md) plus a one-line rationale in `next`.

FORMAT: context/formats/plan-format.md, rules/plan-format-enforcement.md and scripts/validate-artifact.sh updated so both tiers validate (light-tier plans are not failed for omitting sections only the phased tier requires).

Evidence (sf1-engine specs/ history, 150 tasks with metrics): research median 12 min, plan median 12 min, implement median 58 min; research+plan is a median 30% of a task's wall-clock (p75 47%). Plans median 44KB vs summaries 8KB (e.g. a 42KB plan for ~220 lines of non-test code, a 44KB plan for ~40). Planners re-verify research and measure baselines the implementer re-measures at HEAD anyway (30/150 tasks logged plan drift or stale plan figures). Research caught a wrong/stale description premise in 65/150 tasks: valuable when a description asserts facts about current code, often wasted when the description is a self-contained spec (latest batch: decisive for 3 of 5, cosmetic for 2). --fast skips research but keeps the full plan, which is backwards relative to where the waste is.

DONE WHEN: both tiers validate under validate-artifact.sh; a light plan produced for a fixture small task is under the size target; planner and reviser return contracts require `next`; fixtures exist for each plan verdict value; existing suites pass; redeploy clean.

---

### 778. Every research round ends with a calibrated route verdict
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 777

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: Every research agent -- core and extension (general-research-agent plus every *-research-agent under agent-system/extensions/*/agents/: python, typescript, lean, nix, latex, etc.; enumerate from the source store, do not rely on this list) -- ends each research round by writing a research verdict (needs_more_research | implement_direct | light_plan | phased_plan | divide, as defined by route_verdict_contract's context/contracts/route-verdict.md) plus a one-line rationale and its evidence signals into the `next` key of .return-meta.json.

RUBRIC: one shared contract file, context/contracts/research-route-rubric.md, referenced (not restated) by every research agent. Signals: premise claims the description makes about current code, each checked or refuted; unknowns remaining; file count and likely phase count of the change; divisibility into independent children; risk (shared territory, gates, irreversible state). Short calibration examples drawn from the evidence below: a description asserting stale code facts -> research was needed (and may need another round); a self-contained spec with no code claims -> implement_direct or light_plan; many files with ordered phases -> phased_plan; independent separable pieces -> divide.

Evidence (sf1-engine specs/ history, 150 tasks with metrics): research median 12 min, plan median 12 min, implement median 58 min; research+plan is a median 30% of a task's wall-clock (p75 47%). Plans median 44KB vs summaries 8KB (e.g. a 42KB plan for ~220 lines of non-test code, a 44KB plan for ~40). Planners re-verify research and measure baselines the implementer re-measures at HEAD anyway (30/150 tasks logged plan drift or stale plan figures). Research caught a wrong/stale description premise in 65/150 tasks: valuable when a description asserts facts about current code, often wasted when the description is a self-contained spec (latest batch: decisive for 3 of 5, cosmetic for 2). --fast skips research but keeps the full plan, which is backwards relative to where the waste is.

DONE WHEN: every research agent definition in the source store references the rubric and its return contract requires `next`; validators reject a research return without `next` (a grace mode that warns rather than fails is allowed for extension agents not yet updated, if needed, and must be named and documented); fixtures cover each research verdict value; existing suites pass; redeploy clean.

---

### 777. Route-verdict vocabulary, storage and validation contract
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**.

Part of the orchestration route-policy series (route_verdict_contract, research_agents_emit_route_verdict, planner_tiers_and_plan_verdict, orchestrator_route_policy, divide_probe_hold_moves, task_creation_entry_estimate, rolling_dispatch_and_shared_record_scope, roadmap_change_and_next_milestone, orchestrate_loop_robustness_quota_watchdog, orchestration_simplification_pass). Overall goal: make orchestration faster, cheaper, adaptive and dynamic by having every research round and every plan round end in a stored, validated route verdict the orchestrator acts on.

GOAL: Define the route-verdict contract every later task in the series consumes. Two closed sets:
- Research verdict (ends every research round): needs_more_research; implement_direct (skip planning; the research report is the implementer's spec); light_plan; phased_plan (multi-phase with explicit phase dependencies / waves); divide (spawn child tasks).
- Plan verdict (ends every plan round): research (back to research); probe (one cheap bounded question); revise; divide; hold_until (carries a named, machine-checkable condition: a task completes, a file exists, a command exits 0, a date, or an explicitly human-only condition); implement.
Each verdict carries a one-line rationale and the evidence signals that produced it.

STORAGE: carried as the optional `next` proposal key on .return-meta.json; persisted on the task entry in state.json as the current verdict plus an append-only history (verdict, phase, dispatch_seq, timestamp, disposition: accepted | refused+gate name). Write path through update-task-status.sh / state-write.sh (no raw jq writes).

MAPPING: a table in a new contract file (context/contracts/route-verdict.md) mapping every verdict onto exactly one SF-1 move (research | plan | implement | pr | deliver | ask | split) plus a tier/qualifier field (e.g. light_plan -> plan+tier=light, phased_plan -> plan+tier=phased, implement_direct -> implement+qualifier=no_plan, divide -> split, hold_until -> ask or a held qualifier per the SF-1 record, probe -> research+qualifier=probe). The contract records that it supersedes the comparison-only scope of adaptive_task_orchestration_for_comparison (the lead abandons that task separately).

SF-1 COMPATIBILITY (binding): this series supersedes adaptive_task_orchestration_for_comparison and keeps cross-harness compatibility with sf1-engine's vision/design/adaptive-tasks.md (/home/benjamin/Projects/Sapience/sf1-engine). The verdict travels as the optional `next` proposal key on .return-meta.json; the verdict vocabulary is a SUPERSET of that record's closed move union (research | plan | implement | pr | deliver | ask | split) -- every verdict maps onto exactly one of those moves plus a tier/qualifier field; status values, state fields and task-directory formats stay readable and rewritable by the SF-1 kernel with no field lost; every proposal is validated against depth budget, effort budget and admission before being acted on, with refusals recorded and the default move taken (that record's rulings AT1-AT3, AT10).

SCHEMA SURFACES: context/schemas/state-schema.json (documented-optional fields; absent means no verdict), context/formats/return-metadata-file.md (`next` key), docs/architecture/handoff-schema.md. Validators reject an unknown verdict value, a hold_until without a condition, and a verdict from the wrong set for the phase.

Evidence (sf1-engine specs/ history, 150 tasks with metrics): research median 12 min, plan median 12 min, implement median 58 min; research+plan is a median 30% of a task's wall-clock (p75 47%). Plans median 44KB vs summaries 8KB (e.g. a 42KB plan for ~220 lines of non-test code, a 44KB plan for ~40). Planners re-verify research and measure baselines the implementer re-measures at HEAD anyway (30/150 tasks logged plan drift or stale plan figures). Research caught a wrong/stale description premise in 65/150 tasks: valuable when a description asserts facts about current code, often wasted when the description is a self-contained spec (latest batch: decisive for 3 of 5, cosmetic for 2). --fast skips research but keeps the full plan, which is backwards relative to where the waste is.

DONE WHEN: schema + validators + fixtures exist for every verdict value in both sets (valid and rejected cases); a state file carrying a verdict history round-trips through the SF-1 kernel's reader with no field lost (or a documented fixture proves the shared-contract shape if the kernel reader is not runnable from this repo); every existing test suite passes unchanged when no verdict is written; deploy-headless.sh redeploy is clean.

---

### 776. Battery invocation cost profile and fix
- **Status**: [PLANNING]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [776_battery_invocation_cost_profile_and_fix/reports/01_invocation-cost-profile.md]

**Description**: Resolve the two SCOPE-DEFERRED decisions and the one UNBUILT compensating mechanism that together pin the agent-system shell battery's per-orchestration cost, and land the fix. The battery's length has been audited repeatedly; its INVOCATION COUNT AND DEPTH have never been profiled, and the three records that came closest each declined the decisive change as out of their own scope while naming the next record's job. This is that record.

=== THE HEART: TWO DEFERRALS AND ONE MISSING MECHANISM ===

(A) --skip-unchanged WAS NEVER REJECTED ON MERIT FOR THE BATCH-GATE CLOSE -- IT WAS DECLINED ON SCOPE. context/contracts/batch-gate-stage.md's "Decisions Carried as Contract" records: "Adopting it would require amending that shared library's policy for all six call sites, or bypassing the function and losing its own SENTINEL/FINDING-line normalization -- neither is in scope here." That is an out-of-scope deferral wearing a rejection's clothes. THIS record carries exactly the scope that one lacked: amending lib/deploy-baseline-lib.sh's policy per call site is in scope here.

The deferral also rests on a characterization that must be checked before it is inherited: both the contract and deploy-baseline-lib.sh's own header justify the unconditional filter by "a cache skip landing on one side of THIS STAGE'S OWN pre/post findings diff." The batch-gate close is not a pre/post diff. It is one absolute Capture snapshot, optionally followed by a Confirm snapshot whose purpose is a FLAKE FILTER (intersect to drop findings that did not reproduce), not a before/after comparison -- and a flake-filter pair's two halves would cache identically, so the asymmetry the rationale names cannot arise between them. The four genuinely pre/post callers (command-gate-out.sh:235/:258, orchestrate-cycle-plan.sh:1063/:1131/:1207) are a different case and their filter must survive untouched. Adjudicate PER CALL SITE, not globally. If the filter should hold even for a one-sided absolute capture, state the reason affirmatively so this is never re-proposed on scope grounds again.

(B) THE DEPTH ASYMMETRY WAS REPORTED, NOT RESOLVED. #181 ("Unify the /orchestrate inter-cycle redeploy checkpoint gate depth and verdict trustworthiness", COMPLETED 2026-09-08) found the fast/full depth mismatch between deploy-headless.sh's internal --skip-slow verify and the checkpoint's full-depth comparison, and deliberately chose to SURFACE it -- a "DEPTH NOTE" stderr line plus a depth_disagreement field on the defer_ledger entry -- rather than unify it. Reporting a disagreement is not resolving it. Measured live 2026-12-06: four of five deploy_findings_snapshot call sites pass --skip-slow; orchestrate-batch-gate.sh:329/:345 alone runs full depth, its own comment reading "Capture: full depth (no --skip-slow)". Revisit #181's choice against measured cost: name what property a full-depth gate 8 at batch close establishes that the --skip-slow snapshots during the same orchestration run did not. #181 also INTRODUCED the Confirm filter as a correctness measure, so its filter semantics are owned and must be preserved -- the open question is only whether Confirm's GATE SELECTION can narrow to the gate set Capture actually indicted, since those are the only findings it can confirm or drop.

(C) THE COMPENSATING MECHANISM IS NAMED AS NOT YET BUILT. batch-gate-stage.md rejects --gate8-touched because narrowing the suite signal "absent a periodic full-sweep cadence would trade that signal away for a per-batch cost reduction with nothing yet built to compensate." That names the real architectural answer to "how often does this need to run": the full suite signal belongs on a CADENCE, not on every batch close. The primitives already exist and are unused for this -- records/full-sweep-owed.jsonl with its recorded_ts/discharged_ts-null-until-paid shape, orchestrate-batch-gate.sh's owed-sweep discharge (already gated on scope == "full"), and report-suite-coverage.sh's whole-tree unconverged backlog. Rule on whether a cadence built from these primitives discharges the signal --gate8-touched was protecting, and if it does, build it; (C) is the gate that unlocks both (A) and (B) without trading coverage for wall clock.

=== WHY THIS IS NOT A DUPLICATE OF THE STANDING SUITE-COST CONSUMER (#586) ===

#586 owns the CORPUS -- which suites exist, how long each takes, delete/keep/demote per suite -- with the serial wall clock of ONE run-all.sh sweep as its objective function. It has landed a verdict table and five phases and remains [partial].

This record owns the INVOCATION -- entries per orchestration run, depth per entry, cache eligibility per call site, and the cadence that lets an entry be skipped safely -- with total battery-seconds per orchestration run as its objective function. The two MULTIPLY; neither substitutes for the other. #586's own 2026-11-26 amendment names a real captured --timings profile as a deliverable it never produced, and no suite verdict can be correct without knowing how often that suite's battery is entered, which is why the serializing dependency edge runs from #586 to this record rather than the reverse. The backlog audit returned overlaps-open on #586 at semantic 0.17 and covered-by-closed on #696/#181 at 0.17/0.13 -- all three read and reconciled above, none of them the decision this record makes.

=== LIVE EVIDENCE, MEASURED 2026-12-06, RE-DERIVE BEFORE ACTING ===

(1) THE COST SHAPE IS FORK/EXEC CHURN, NOT CPU SATURATION. 621 new processes per second sustained, at load average 3.1 on a 24-core host (~13% utilization), 17Gi of 62Gi memory. Every existing probe (measure-gate-costs.sh, suite-cost-hints.txt, run-all.sh --timings) measures wall clock per suite or per gate; NONE emits a spawn count or a battery-entry count. That is precisely why this cost shape has stayed invisible to every prior pass, and why "optimize the slow suites" has not moved the fans.

(2) OBSERVED NESTING FOUR LEVELS DEEP. One ancestry chain showed a timeout-1800 wrapper above three successive verify-deploy.sh frames above two run-all.sh frames above test-gate-cache-equivalence.sh. Separately, two test-gate-cache-equivalence.sh processes were live simultaneously, started about six minutes apart. Both run-all.sh and verify-deploy.sh carry nesting guards (RUN_ALL_NESTED / RUN_ALL_WAS_NESTED_AT_ENTRY forcing --jobs 1, plus verify-deploy's own equivalent) whose stated purpose is to stop exactly this multiplication. Establish whether they fired and this is benign re-entry, or whether they were defeated -- and if defeated, how.

(3) THE NARROW PATH WORKS AND IS SOMETIMES TAKEN. #696 built it: scopes_overlap() against the batch's union of invocation_modified_files selects scope "narrowed" (--only-gate 10 on both Capture and Confirm) or "full". Observed working in a sibling repository's close on the same date -- narrowed, finished in seconds. In THIS repository, the source store, most tasks touch agent-system/** and so take the full path. The predicate is sound; the open question is granularity -- whether per-gate input_corpus intersection, data gate-registry-lib.sh already carries, narrows far further than "touched the deploy tree at all" without losing attestation.

(4) ELAPSED COST AT OBSERVATION. The close had run 12 minutes under its BATCH_GATE_BATTERY_TIMEOUT_SEC bound of 1800s and had not reached Confirm. Gate 8 is ~457s by its own header; test-gate-cache-equivalence.sh is 543s isolated and has been observed exceeding run-all.sh's uniform 600s per-suite bound and being killed -- spending the single largest cost block to return no verification signal (that specific suite's disposition is #586's to rule on, not this record's; cited here only as a cost input).

=== DELIVERABLES ===

A. AN INVOCATION CENSUS, measured on an instrumented run, not inferred from call sites: for one representative /orchestrate run in this repository, how many times the battery is entered end to end, attributed per call site, with each entry's depth, gate selection and measured wall clock, plus a spawn count. This is the number the owner reports not having and no probe emits.

B. A REAL --timings PROFILE from run-all.sh's own --timings on the current corpus, stating which of #586's carried figures it corroborates and which it overturns. Hand the result to #586 rather than ruling on suite dispositions here.

C. A PER-CALL-SITE RULING TABLE over all six deploy_findings_snapshot callers plus orchestrate-batch-gate.sh's Capture and Confirm: required depth (full / --skip-slow / --only-gate N), cache eligibility under (A)'s adjudication, and the evidence for the row. A row preserving today's behavior must cite the property that justifies it, never retain it by default.

D. A RULING ON THE FULL-SWEEP CADENCE per (C) above, and if affirmative, the cadence built on the existing owed-ledger primitives.

E. THE FIX, landed and verified, plus a RE-MEASURED census (A) afterward, so the saving is demonstrated rather than projected.

=== INVARIANT, NON-NEGOTIABLE, INHERITED FROM #586 AND TIGHTENED ===

Coverage may not be reduced to buy wall clock. This record carries MORE temptation toward that failure than #586 did: skipping a battery entry is cheaper than making a battery fast, and a silently skipped entry is indistinguishable at the report surface from one that ran clean. Every entry removed, narrowed or cache-served must either (i) be shown redundant against a named other entry in the same orchestration run establishing the same property, or (ii) have its lost property named and re-established at a named place -- which is what (C)'s cadence is for. Converting a slow check into an absent one, or into a cache hit that can mask a real finding, is the failure mode to avoid. The batch gate's attestation contract -- its [COMPLETED]-is-provisional semantics, its red-close demotion path via orchestrate-close-status-bind.sh, and its owed-sweep discharge -- must still hold after the fix.

=== SOURCE STORE IS THE EDIT TARGET ===

agent-system/extensions/core/** -- never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. Recursive hazard specific to this record: the battery under investigation is the same battery that verifies this record's own redeploy, so measure with an explicitly captured before/after rather than trusting a single post-change run, and expect the instrumentation itself to appear in its own census.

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

### 774. Distill the orchestration recap to accomplished, why, and next under a checked word bound
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [774_recap_distilled_accomplished_why_next/reports/01_recap-distillation-contract.md]
- **Plan**: [774_recap_distilled_accomplished_why_next/plans/01_distill-recap-word-bound.md]
- **Summary**: [774_recap_distilled_accomplished_why_next/summaries/01_distill-recap-word-bound-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated by the <leader>al loader; see .claude/rules/source-store-deploy-boundary.md). The source directory is resolved from .claude-extensions.json's .extensions.core.source_dir. Because verification requires a redeploy, this task's file_scope declares the __WHOLE_TREE__ sentinel alongside its six real source paths.

OPERATOR'S AIM (verbatim): "I want the recap message to always be distilled at the end of any session where the aim is to provide as concise and simple a statement as possible that is accurate and I can rely on to know exactly what was accomplished, why, and what's next. Wasting no words."

WHAT THIS TASK DOES: rewrite the conclusion stage's Step 6 recap composition instruction as a three-element distillation contract (what was accomplished, why, what's next), enforce a bound on the recap text mechanically at the orchestrate-recap.sh --write chokepoint, and distill the script's wordy mechanical fallback sentences on the same contract.

== SCOPE DECISION (settled by the operator at the clarification gate -- do NOT widen it) ==

The operator's phrase "any session" admits a broader reading: today a recap is written ONLY at /orchestrate's conclusion stage (Move 5 Step 6), so a non-orchestrate session (conversational work, /meta, /email, /review) writes no recap at all, and /recap replays an older run's text with nothing marking it stale. The operator was shown that reading explicitly and chose the NARROW scope: tighten the distillation contract where a recap is ALREADY written, and add NO new write sites.

Out of scope, and NOT to be reintroduced by research or planning:
- A recap write site for non-orchestrate sessions.
- A staleness guard on the speak path.

== ENFORCEMENT DECISION (settled by the operator at the same gate) ==

The bound on the recap text is to be MECHANICALLY CHECKED at the --write site, not merely stated in prose.

This is feasible here and is NOT a reversal of disposition D3 in context/contracts/conclusion-stage.md. D3 refused a mechanical check on the on-screen why-account paragraph precisely because that paragraph is composed fresh at Move 4 and never persisted. The recap text is different: it IS durably persisted, as the `text` field of specs/.orchestration/.recap-*.json, and it already passes through exactly one chokepoint -- orchestrate-recap.sh --write, on stdin. State this distinction explicitly in the implementation so D3 is not later read as forbidding the check.

== THE FOUR MEASURED GAPS THIS TASK CLOSES ==

(Measured at task-creation time against the live source store. Do not take them on faith -- re-verify -- but they are the starting point.)

1. "Why" is absent from the recap contract. The Step 6 instruction in context/contracts/conclusion-stage.md reads: "Keep it short, plainly worded, and pleasant read aloud: name what landed, what failed if anything, and the single most useful next action." It names what landed, what failed, and the next action -- it never asks for WHY. A why-account paragraph does exist, but only in the on-screen report (Move 4 / R1(i)), never in the spoken recap. The operator wants three elements: accomplished, why, next.

2. "Wasting no words" is a tone hint, not a contract. "Short, plainly worded, and pleasant read aloud" states no bound, forbids no filler or hedging, and gives no instruction to OMIT an element with nothing to report rather than negate it ("with no failures", "nothing failed"). The replacement should state the three elements, an explicit bound, a forbidden-moves list (filler, hedging, narration, verbatim status restatement, negated empty elements), and omission-over-negation.

3. The mechanical fallback sentences are wordy and shapeless. orchestrate-recap.sh's recap_text_from_multi_meta() composes "The last orchestration run finished with status ${status}. ${N} task or tasks completed, with no failures. Check the written report for the next recommended step." plus a failure variant; GENERIC_SENTENCE is "No recent orchestration recap is available right now." These spend words on "task or tasks", restate the status verbatim, carry no why, and end by pointing at a report instead of naming a next action. If the operator is to RELY on the recap, this path must be distilled on the same contract -- or must say plainly that a mechanically recomposed recap cannot carry a why, rather than papering over the gap.

4. The checked bound needs a settled failure posture. --write's caller contract is currently non-fatal by design: the conclusion stage warns on stderr and proceeds on a non-zero exit (stated both in the script header and in the Step 6 body). Adding a refusal above the bound interacts with that. Settle and RECORD whether an over-bound refusal is fatal, warn-and-store-anyway, or warn-and-refuse-to-store -- and keep the conclusion stage's own non-fatal posture coherent with whatever is picked.

== BINDING CONSTRAINTS THE IMPLEMENTATION MUST RESPECT ==

- Source store only. Every edit lands under agent-system/extensions/core/, never under .claude/**.

- Context Flatness Constraint. The conclusion stage MUST NOT read reports/*.md, plans/*.md, summaries/*.md, or handoffs/*.md (see skills/skill-orchestrate/SKILL.md's "## MUST NOT (Context Flatness Constraint)" section and the Prohibited list in context/standards/postflight-tool-restrictions.md's Move 5 table). The per-task "why" material must be sourced from mt_state_file.task_summaries, which already holds it. Adding an artifact read to reach a better "why" is FORBIDDEN.

- Disposition D2 (no second why-account prose field). Do not introduce a second durable prose field alongside the existing why-account. The recap's why is composed from the same task_summaries source, not from a new persisted field.

- Disposition D5. The recap mechanism's wiring is untouched: orchestrate-recap.sh --write still runs at Step 6 on every invocation, and /recap still plays it. Only the composition contract, the bound check, and the fallback prose change.

- Allowed-tool surface. orchestrate-recap.sh's --write form is already named in context/standards/postflight-tool-restrictions.md's Move 5 Allowed Bash row. If the refusal posture changes the caller contract described there, that file is in scope to update; if not, leave it untouched.

- Regression coverage. scripts/tests/test-orchestrate-recap.sh already covers write round-trip, speak-with-file, recompose, generic fallback, and malformed input. The new bound check needs coverage there -- both an at-bound pass and an over-bound refusal.

== BACKLOG RECONCILIATION FINDING (recorded so it is not re-litigated) ==

The proposal audit returned covered-by-closed / mechanical_class `subset` against archived task 644 orchestration_recap_spoken_on_demand, because all six files in scope are ones 644 created. Semantic similarity was 0.021. 644's own summary (specs/archive/644_orchestration_recap_spoken_on_demand/summaries/01_orchestration-recap-spoken-summary.md) confirms it BUILT the recap mechanism and deliberately left prose composition to the lead's own instruction ("The orchestrate lead composes the recap prose at Step 6 ... the script only stores and plays"); it settled no three-element contract and no length bound. The `subset` class is a file-footprint artifact of 644 having created these files, NOT semantic coverage. This task is therefore a genuine gap fill on top of 644's mechanism, not a reversal of anything 644 decided. The other 11 corroborated verdicts are low-similarity co-tenants of conclusion-stage.md / postflight-tool-restrictions.md and need no per-row treatment.

== ACCEPTANCE SHAPE (for the plan phase to sharpen) ==

- Step 6's composition instruction states three elements, an explicit bound, and a forbidden-moves list.
- --write mechanically enforces the bound, with a settled and documented failure posture.
- The mechanical fallback sentences are distilled on the same contract, or honestly annotated as unable to meet it.
- The regression suite covers the bound (at-bound pass and over-bound refusal).
- Nothing was written under .claude/**.
- No artifact read was added at the conclusion stage.
- No new recap write site exists.

---

### 773. Port .opencode/plugins/wezterm-hooks.js to the OpenCode v2 plugin format so sf1-dev stops reporting a failed plugin.
- **Status**: [COMPLETED]
- **Task Type**: general
- **Topic**: sapience
- **Dependencies**: None
- **Research**: [773_port_wezterm_hooks_plugin_to_opencode_v2/reports/01_port-wezterm-hooks-opencode-v2.md]
- **Plan**: [773_port_wezterm_hooks_plugin_to_opencode_v2/plans/01_port-wezterm-hooks-opencode-v2.md]
- **Summary**: [773_port_wezterm_hooks_plugin_to_opencode_v2/summaries/01_port-wezterm-hooks-opencode-v2-summary.md]

**Description**: Edit target: `.opencode/plugins/wezterm-hooks.js` (and, only if needed, `.opencode/hooks/`).

ROOT CAUSE (verified in ~/.local/share/opencode/log/opencode-local.log, refs err_7ac04a84, err_3f713a25, err_7536f82f, err_dadc8783; 16 identical failures): sf1-dev runs OpenCode v2, whose loader (`PluginModule`) requires `export default { id, setup | effect }`. The plugin has only the old named export `export const WeztermHooksPlugin = async ({ $, directory }) => ({ event, "command.execute.before" })` (line 28), so the load fails with `SchemaError(Missing key ["default"])`. sf1-dev auto-discovers it because it runs with this repo as its working directory; it is not listed in any config (`~/.sf1/opencode/opencode.jsonc` lists only `sapience.sf1`; `~/.config/opencode` has no plugin entry). No credential, dependency or environment variable is involved. The user sees a "Server plugin error" modal, a "1 plugin failed" footer badge and a toast on every launch.

Reference for the v2 shape: `~/Projects/Sapience/sf1-engine/sf1-v2/opencode-plugin/src/plugin.ts` (`const plugin = { id: "sapience.sf1", async setup(ctx) {...} }`, line ~1753) and its `index.ts` re-export. The v2 plugin receives `ctx` and consumes an event stream (types such as `session.execution.succeeded`), not the v1 `event` / `command.execute.before` callbacks or the `$` shell helper; the exact v2 equivalents of session.idle, permission.asked, question.asked and command.execute.before MUST be confirmed against the v2 runtime/docs before porting, not guessed.

Requirements: (1) Decide with the owner whether the WezTerm TTS / amber-tab alerts are wanted inside sf1-dev. If not, do not port: stop sf1-dev loading project plugins through its config generator in sf1-engine (not by editing the generated `~/.sf1/opencode/opencode.jsonc`, which `sf1 install` rewrites). (2) If wanted, port to `export default { id: "wezterm-hooks", setup(ctx) }`, keeping the same hook scripts, the trailing-edge TTS debounce (`TTS_TRAILING_DELAY`, default 1500 ms) and the task-number / clear-status behaviour. (3) Keep plain OpenCode (v1.4.0, `~/.config/opencode`) working, or record explicitly that it is dropped.

Done when a fresh `sf1-dev` launch shows no "plugin failed" badge, `/plugins` lists no failed server plugin, the log has no new "failed to load plugin" line for this file, and (if ported) an idle turn still triggers the TTS and amber tab.

---

### 772. Fix test-lint-agent-contracts.sh failing under parallel execution only
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [772_lint_agent_contracts_suite_parallel_flake/reports/01_lint_agent_contracts_parallel_flake.md]
- **Plan**: [772_lint_agent_contracts_suite_parallel_flake/plans/01_fix-suite-parallel-flake.md]
- **Summary**: [772_lint_agent_contracts_suite_parallel_flake/summaries/01_fix-suite-parallel-flake-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated by deploy-headless.sh; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

LIVE SYMPTOM: agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh fails under parallel execution only. Task #765's Phase 3 diagnosis measured 0 of 73 failed across THREE isolated re-runs versus 1 failure under a single parallel run.

ORIGIN: the conclusion stage, channel (b), of the /orchestrate invocation in session sess_1796489902_466cdd. Citations: {502, iss_1796492196126_92f8TW} -- 21 failures, classified NEW, in an isolated-scratch-REPO_ROOT fixture suite that never reads the dispatching task's real files -- and {502, iss_1796492843098_ZPhby3} -- verify-touched.sh reporting 101 passed / 1 failed of 102, the sole failure being this suite. That session's batch gate also reported it as a gate 8 finding, unattributed to any task.

WHY IT MATTERS despite minor severity: two tasks in one batch independently hit it, diagnosed it, and worked around it by re-running in isolation and recording the result rather than treating it as a regression. That posture is correct, but it means the flake stays live and charges every future dispatch the same diagnosis cost.

THE ASK: find the shared-state cause and fix it. Candidates to CHECK, explicitly NOT conclusions: inherited RUN_ALL_NESTED or GATE_MUTEX_HELD environment variables going vacuous under nesting; a fixture workdir collision between parallel cases; or an unserialized lock. Determine which it actually is by measurement before changing anything.

VERIFY: a case that fails under --jobs greater than 1 BEFORE the fix and passes after; the suite green both standalone and under parallel execution; and no loss of coverage in the existing 73 cases.

RELATED SIGNAL, worth checking but NOT to be assumed the same bug: test-gate-cache-equivalence.sh was also a gate 8 / gate 31 finding in that session and exceeds 150 s standalone, so "slow" versus "hung" is currently undistinguished for it. If it proves a separate defect, record that finding (via issue-record.sh) rather than folding it into this task's fix.

---

### 771. Rule on code-reviewer-agent's tool contract, prose versus frontmatter
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [771_code_reviewer_agent_tools_contract_ruling/reports/01_tools-contract-ruling.md]
- **Plan**: [771_code_reviewer_agent_tools_contract_ruling/plans/01_tools-contract-ruling.md]
- **Summary**: [771_code_reviewer_agent_tools_contract_ruling/summaries/01_tools-contract-ruling-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated by deploy-headless.sh; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

LIVE SYMPTOM: agent-system/extensions/core/agents/code-reviewer-agent.md carries frontmatter name, description and model: sonnet, and NO tools: key -- so it inherits the broad default tool set. Its own "## Allowed Tools" body section documents only three: Read, Glob, Grep. Sibling agents in the same directory DO declare the key (scout-agent "tools: Read, Grep, Glob, Bash"; spawn-agent "tools: Read, Write, Glob, Grep, Bash(jq:*)"; roadmap-agent "tools: Read, Write, Edit, Bash"), so the omission is an outlier rather than house style.

ORIGIN: the conclusion stage, channel (b), of the /orchestrate invocation in session sess_1796489902_466cdd. It was surfaced by task #767's research phase as a measured discrepancy and recorded as a memory candidate; that task explicitly did NOT rely on it.

CURRENT BLAST RADIUS, stated here so it is not rediscovered: nothing dispatches this agent today. commands/review.md writes its own report (its own line 195, "Write to specs/reviews/review-{DATE}.md") and dispatches scout-agent; agent-system/extensions/git/commands/slice.md cites code-reviewer-agent by NAME ONLY, deliberately carrying no Agent grant. The agent nonetheless remains reachable as a subagent_type, so the gap is latent rather than closed.

THE ASK: RULE between narrowing the frontmatter to match the documented Read/Glob/Grep contract, and widening the body section to match the inherited reality. Adding a tools: key is not by itself the deliverable -- the ruling and its recorded reasoning are.

WEIGH HONESTLY against a trap already measured and recorded in docs/reference/standards/agent-frontmatter-standard.md's "Tool Withholding from Dispatched Subagents" section: an explicit tools: allowlist SILENTLY DROPS tools it names (literature-agent's declared AskUserQuestion was dropped), and ToolSearch is itself withheld from dispatched subagents, so an agent cannot discover its own missing grant from the inside. If narrowing is the ruling, first confirm the agent genuinely needs no write surface -- a silent drop is unrecoverable from within the agent.

VERIFY: whichever way the ruling goes, the agent's frontmatter and its "## Allowed Tools" body section state the SAME contract afterward; lint-agent-contracts.sh stays green (note its Check A forbids the allowed-tools: key for agents -- tools: is the correct key); and the reasoning is recorded where a future reader of this agent file will find it.

---

### 770. Rule on suite-selection library anchoring so byte-identical copies agree
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [770_suite_selection_self_dir_anchoring_divergence/reports/01_suite-selection-anchoring-ruling.md]
- **Plan**: [770_suite_selection_self_dir_anchoring_divergence/plans/01_suite-selection-anchoring-ruling.md]
- **Summary**: [770_suite_selection_self_dir_anchoring_divergence/summaries/01_suite-selection-anchoring-ruling-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: every file this task modifies lives under agent-system/extensions/core/ (never a deployed .claude/** tree, which is a gitignored disposable deploy artifact regenerated by deploy-headless.sh; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

LIVE SYMPTOM as measured: suite_selection_select returns DIFFERENT output for the same input path depending on which copy of the byte-identical library is sourced. For the input agent-system/extensions/git/commands/slice.md, the DEPLOYED copy at .claude/scripts/lib/suite-selection-lib.sh returns test-slice-series.sh, while core's source-store copy of the same byte-identical file returns the __FULL_SWEEP__ sentinel. The cause named in the originating entry: the function anchors suite discovery to its own _SSL_SELF_DIR, so which copy is sourced silently changes the answer.

ORIGIN: the conclusion stage, channel (b), of the /orchestrate invocation in session sess_1796489902_466cdd. Citation: {748, iss_1796491293493_XE2Pa6}, class "tooling divergence", severity COSTLY -- the only costly-severity entry in that batch outside gate collisions.

CONSEQUENCE, why this is costly rather than cosmetic: task #748's planner measured suites in source-store mode and claimed the __FULL_SWEEP__ sentinel for three separate phases. validate-artifact.sh, which uses the DEPLOYED library, caught all three and the plan had to be corrected before acceptance. A planner measuring in one mode and a validator checking in the other disagree silently, and the resulting failure is a plan that under- or over-claims its own verification scope -- with no error surfaced at measurement time.

THE ASK: RULE on what the correct anchoring is, and implement that one ruling. Candidate anchorings to weigh, none of them pre-decided: the repository root; the location of the sourced copy; or an explicit caller-passed root. Do not merely document the divergence -- a documented divergence leaves both measurement modes live and the silent disagreement intact. Record the reasoning for the chosen anchoring, including what breaks under each rejected alternative, where a future reader of the library will find it.

VERIFY: a fixture that sources BOTH copies of the library and asserts identical output for the same input path, failing before the fix and passing after. Keep the existing cases in test-gate8-suite-selection.sh green.

---

### 769. Bring the orchestrator eager-load budget back under baseline, trim before bump
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

**Description**: Port the test-suite git guard into the core extension's shared test library (agent-system/extensions/core/scripts/lib/common.sh) so no deployed test can write a fixture identity into a real repository. Root cause, verified 2026-12-05: fixtures build a scratch repo as repo="$(mktemp -d -p "$WORKDIR")" and then run git -C "$repo" config user.email / user.name with a fixture identity; when the scratch dir is missing (e.g. the documented WORKDIR="$(common_test_workdir_init)" misuse deletes it), repo is empty and git -C "" acts on the current directory's repository. This leaked the fixture identity 'Test Suite' into the local .git/config of both ~/.config/nvim (where a test also committed a stray 'base' commit, 505fbe03f, 2026-11-28 14:21) and the sf1-engine repository, authoring every later commit there. The narrow fix in agent-system/extensions/git/scripts/tests/test-slice-greenness.sh's make_repo covers one helper only. The fix already exists in sf1-engine's own tracked copy (/home/benjamin/Projects/Sapience/sf1-engine, commit 13521526: extensions/core/scripts/lib/common.sh plus extensions/core/scripts/tests/test-common-git-guard.sh): a _common_test_git_guard function installed as git() only when the top-level sourcing script is test-*.sh, refusing (return 97, FATAL on stderr) an empty -C path and a repo-local user.name/user.email write (including --unset/--replace-all/--add) whose target git dir is outside $TMPDIR (else /tmp); reads and every other command pass through, and production scripts sourcing common.sh keep the real git. Port that function, its activation case, and its 8-case regression suite (which isolates by pointing TMPDIR inside its own WORKDIR so a broken guard can only touch scratch repos) into the source store; prove red-then-green once against the pre-change common.sh; run every suite across agent-system/extensions/*/scripts/tests that sets a fixture identity (git config user.name/user.email) and confirm zero false refusals (note: test-git-commit-scoped.sh needs more than 300s); then redeploy so each deployed .claude/scripts/lib/common.sh carries the guard (sf1-engine's deployed copy runs 215 tests and has no guard today). Landing target: agent-system/extensions/core/scripts/lib/common.sh and the new agent-system/extensions/core/scripts/tests/test-common-git-guard.sh.

---

### 767. Open /slice with a review-and-revise pass over the branch before any division
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 766
- **Research**: [767_slice_branch_review_revise_pass/reports/01_slice_branch_review_revise_pass.md]
- **Plan**: [767_slice_branch_review_revise_pass/plans/01_slice-branch-review-revise-pass.md]
- **Summary**: [767_slice_branch_review_revise_pass/summaries/01_slice-branch-review-revise-pass-summary.md]

**Description**: GOAL. Make reviewing and revising the accumulated branch work the FIRST move of /slice, before any division into slices is proposed -- so final improvements land on the branch while it is still one body of work, rather than being discovered per-PR after the stack is cut and then needing a repair spread across several open requests.

MEASURED ABSENT. Every `revise` arm in commands/slice.md today revises the DIVISION PLAN, never the code: STEP 4's approve / adjust bar / revise / cancel family regroups slices, changes the bar or edits dependencies, and STEP 6's revise arm edits a request body. No step reviews the branch's own diff for defects, and no step applies a fix to it. This is new surface, not a repair.

SHAPE. The pass runs once per invocation against the (work ref, target) diff, surfaces what it found, and -- since /slice is USER-ONLY -- always gates any application behind an explicit prompt. It never applies a fix unprompted, never pushes, never opens a request, and never mints a push grant. Rule on and record: whether the pass is skippable and how (an operator with a already-reviewed branch must not be forced through it); whether its fixes land as one commit or several; and what happens when a fix changes the file territory the division was about to be computed from -- the division MUST be computed after the fixes land, not before, or the stack is cut from a ref that no longer exists.

RELATIONSHIP TO THE PREPARATION-TASK OFFER. The sibling work that adds a create-a-preparation-task arm to STEP 4 answers a DIFFERENT question: what to do when preparation is required before a series can be cut at all. This pass is the ordinary opening move on a branch that IS sliceable. Keep them distinct surfaces; do not fold one into the other, and state the boundary in slice.md so a future reader does not merge them.

REUSE BEFORE BUILDING. The repository already has review machinery. Establish by measurement whether an existing reviewer surface can be invoked here rather than authoring a second review path, and record the finding either way -- a new bespoke reviewer is justified only if the measurement shows no existing one fits.

DONE WHEN: the pass is slice.md's documented first step; it is gated, skippable and never self-applying; the division is provably computed from the post-fix ref; the boundary against the preparation-task arm is written down; the reuse question is answered by measurement; and the suite covers the skip arm, the apply arm and the recompute-after-fix ordering.

SOURCE STORE IS THE EDIT TARGET: resolve the source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md).

---

### 766. A goal-grain entry point for /slice, with the member file_scope union ruled on
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 765, Task 748
- **Research**: [766_slice_goal_grain_entry_point/reports/01_goal_grain_slice_entry_point.md]
- **Plan**: [766_slice_goal_grain_entry_point/plans/01_goal-grain-slice-entry-point.md]
- **Summary**: [766_slice_goal_grain_entry_point/summaries/01_goal-grain-slice-entry-point-summary.md]

**Description**: GOAL. Close the gap that makes the goal review handoff's own invitation misleading. The handoff drafts specs/goals/<gid>-review-handoff.md and prints a `/slice` line, but that line invites a MILESTONE-grain cut, because /slice has no goal-grain entry point. MEASURED: commands/slice.md resolves its candidate through `milestone_maturity_candidate` (around line 82), drafts one slice per ready milestone at STEP 4, and reads `primary_goals` NOWHERE in the file. The handoff already states this limit in its own `## Next Step` section rather than hiding it -- this task removes the limit.

WHAT IT NEEDS (enumerated in specs/761_slice_invitation_on_mature_goal/records/slice-goal-grain-followup.md -- READ THAT FIRST; it is the prior ruling, not a hint):
1. A `goal_maturity_*` sibling pair in scripts/lib/milestone-maturity-lib.sh (candidate resolver + predicate), built the way the milestone-grain pair is built and REUSING the shared member done-ness rule rather than restating it. Which predicate it reuses is settled by the predicate-family ruling this task depends on -- consume that ruling, never re-litigate it.
2. Goal branches in commands/slice.md's STEP 1 (candidate resolution) and STEP 4 (slice drafting), so a goal resolves to a slice or an ordered stack of slices.
3. THE HARD PART, with no existing analogue: a goal-level `file_scope` union across every member milestone's tasks. A milestone-grain slice unions ONE milestone's members' scopes; a goal spans several milestones whose scopes may overlap or outright conflict. Rule on the union's semantics explicitly -- what happens to an overlapping path, and whether an overlap orders the stack or merges slices -- and record the ruling. Do not leave it to the implementer's judgment at drafting time.

BOUNDARIES. /slice is user-only: it never creates a task on its own initiative and never dispatches work. Preserve every existing STEP 4 arm and the partly-merged-stack handling; this is additive. The `__WHOLE_TREE__`-free, plumbing-only, never-rebase posture of the builder stands unchanged.

DONE WHEN: a goal id is a valid /slice candidate end to end; the goal predicate reuses the shared done-ness rule with no second copy; the file_scope union semantics are ruled on, implemented and covered by a fixture pinning at least one overlapping-path case; the goal handoff's `## Next Step` text is corrected to match the capability that now exists; and both touched suites are green.

SOURCE STORE IS THE EDIT TARGET: resolve the source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md).

---

### 765. Rule on the maturity predicate family and give it one documented home
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Research**: [765_maturity_predicate_family_one_home/reports/01_maturity-predicate-family.md]
- **Plan**: [765_maturity_predicate_family_one_home/plans/01_maturity-predicate-family.md]
- **Summary**: [765_maturity_predicate_family_one_home/summaries/01_maturity-predicate-family-summary.md]

**Description**: GOAL. Three predicates now range over the same milestone ids, each with its own consumer, and no single surface states all three side by side. Rule on which (if any) can collapse, and give the family one documented home with a comparison table a future reader can check against the code. REDUCING COMPLEXITY IS THE POINT -- but a ruling of 'all three stay, now documented together' is an ACCEPTABLE AND POSSIBLY CORRECT OUTCOME, not a failure to converge. Do not force a unification the evidence does not support.

THE THREE, MEASURED PRESENT:
(1) `milestone_maturity_evaluate` in scripts/lib/milestone-maturity-lib.sh -- 'ready to cut' = dispatched with all declared work done. Consumer: /slice (commands/slice.md STEP 1/STEP 4). Its own header already records WHY it is deliberately weaker than closed: a milestone is cut BEFORE it closes, since closing follows the merge, so requiring closed would make it false for exactly the milestones a cut targets.
(2) Rendered goal maturity -- `progress.status == "closed"`, computed inside roadmap-integration.sh's MS_RENDER_JQ. Consumer: specs/ROADMAP.md.
(3) Goal review-readiness -- every member `closed OR (b >= 1 AND b_done == b)`, in scripts/milestone-review-handoff.sh's GOAL_DERIVE_JQ. Consumer: the goal review handoff. Its divergence from (2) is deliberate and already reasoned in that script's own header: the roadmap closing convention EMPTIES a closed milestone's `batches`, so a closed-based goal trigger would be structurally unable to list a single member task -- and the per-task landing-proof listing is the whole substance of the handoff. VERIFY this still holds (all 8 closed milestones declared zero batches when last measured) rather than carrying it.

DELIVERABLE. A comparison table naming, per predicate: its rule, its home, its consumers, and the one sentence saying why it is not one of the others. Landed in a durable standards surface, not only in shell comments. State explicitly which substitutions are FORBIDDEN, so a future agent reaching for the wrong one is stopped by a document rather than by a reviewer.

DONE WHEN: every predicate's rule, home and consumer set is verified against live code, not quoted from a comment; the table exists on one durable surface; each kept divergence carries its own measured justification; any collapse that IS warranted is implemented with its consumers' suites green; and the forbidden-substitution list is explicit.

SOURCE STORE IS THE EDIT TARGET: resolve the source_dir from <project-root>/.claude-extensions.json and edit at the path mirroring the deployed one. Never hand-author under a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store (rules/source-store-deploy-boundary.md). REDEPLOY afterwards via deploy-headless.sh under the bounded-wait idiom. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md).

---

### 764. Carve out the gitignored-specs case in task-landing-verify.sh's V2 attribution predicate
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None

**Description**: Carve out the gitignored-specs case in task-landing-verify.sh's V2 attribution predicate

META TASK. ONE defect, ONE record.

THE DEFECT. task-landing-verify.sh's V2 attribution check requires a non-merge commit on the integration branch whose subject starts "task {N}:" or "task {N} phase ". A task whose entire attributable deliverable in a given repository lives inside that repository's own gitignored specs/ tree can never satisfy it: there is nothing committable, so no qualifying commit can ever exist, and the check refuses with exit 11 forever. The task's work is complete and correct; only the postflight completion write is blocked.

REPRODUCED, NOT INFERRED. Confirmed independently by two separate implement dispatches in a consumer repository whose .gitignore carries a whole-tree /specs/ entry, each running `task-landing-verify.sh <N> --check` directly and observing exit 11. The triggering shape is a pure task-creation task: its deliverable is state.json entries plus its own specs/ artifacts, and nothing else.

PRECEDENT THE FIX SHOULD FOLLOW. git-commit-scoped.sh already treats this exact condition as legitimate rather than erroneous, reporting a non-failure skip (exit 8/9) for a gitignored pathspec and naming it the repository's own configuration, not a staging failure. The landing predicate does not yet share that posture. Re-derive this claim from the script rather than trusting this note.

EDIT TARGET, binding. Per rules/source-store-deploy-boundary.md a deployed .claude/ tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored file landing under .claude/** is silently wiped by the next regeneration -- the edit appears to succeed and has no lasting effect. The edit target is the core extension source store path mirroring the deployed .claude/scripts/task-landing-verify.sh. RE-DERIVE the store rather than trusting this note: source_dir lives PER-EXTENSION at .extensions.<name>.source_dir in <project-root>/.claude-extensions.json, never as a top-level key, so a top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent. Re-derive with `jq -r '.extensions.core.source_dir' .claude-extensions.json`. The owning extension is core. REDEPLOY via deploy-headless.sh after the edit. No task-number references and no record-versioning language under agent-system/**.

WHAT TO BUILD. A narrow carve-out, not a weakening. V2 must still demand a qualifying commit whenever one could exist. Only when every path that could carry this task's attributable work in this repository is matched by the repository's own ignore rules may the predicate report satisfied-by-exemption, and it must report that verdict distinctly from satisfied-by-commit so an operator reading the output can tell the two apart.

The exemption MUST ALSO be recorded in the landing proof itself (user ruling, taken at creation time over the narrower predicate-only alternative), so a later reader of a completed state-only task can see why no commit backs it. Without that record a completed task silently carries no attribution and a future reader cannot distinguish an exempt task from a defect. See context/patterns/ref-plumbing-landing.md's "The Landing Mechanism" section for how the proof is currently built and verified, and design the added field to fit that shape rather than beside it.

CONSTRAINTS. Repo-agnostic: no literal branch name and no consumer-repo-specific path in any deliverable. The carve-out must be inert in a repository that tracks specs/ normally. git push and pull-request creation stay prohibited for agents (rules/pr-prohibition.md).

DONE WHEN
- task-landing-verify.sh's V2 predicate distinguishes satisfied-by-exemption from satisfied-by-commit, and reports which applied.
- A task whose attributable work in a repository lies entirely under that repository's own gitignored paths passes V2 instead of exiting 11.
- The landing proof records the exemption and its reason for such a task.
- A task that has committable work and simply has not committed it still exits 11 -- proven by a negative control that is observed to bite, never by inspection.
- In a repository that tracks specs/ normally, behaviour is unchanged.
- The change lands in the core extension source store and survives a redeploy.

---

### 763. An SF-1 agent-system dashboard on leader-ad, discord commented out and kept
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 758, Task 762
- **Research**: [763_sf1_agent_system_dashboard_in_neovim/reports/01_sf1-agent-system-dashboard.md]
- **Plan**: [763_sf1_agent_system_dashboard_in_neovim/plans/01_sf1-agent-system-dashboard.md]
- **Summary**: [lua/neotex/plugins/ai/sapience/dashboard.lua]

**Description**: EDIT TARGET: lua/** directly -- this repository's own deliverable tree, which is NOT a deploy artifact (unlike .claude/**, see rules/source-store-deploy-boundary.md). No task-number references and no record-versioning language in any file landing under lua/**; both are permitted in specs/**.

WHAT THE OPERATOR ASKED FOR, VERBATIM IN SUBSTANCE: a dashboard for the SF-1 agent system displayed in Neovim on `<leader>ad`, replacing the discord sessions binding, which is to be COMMENTED OUT AND KEPT -- not deleted.

MEASURED CURRENT STATE 2026-12-05, RE-VERIFIED: `<leader>ad` is bound to `<cmd>DiscordSessions<CR>` in TWO places and both must be handled, or which-key and the plugin spec will disagree: lua/neotex/plugins/editor/which-key.lua line 299 (with icon, `desc = "discord sessions"`, `icon = ""`) and lua/neotex/plugins/ai/opencode.lua line 100 (the plugin's own `keys` table, `desc = "discord sessions"`). Both line numbers confirmed present as described. The command itself is registered in opencode.lua at line 94 via nvim_create_user_command("DiscordSessions") onto lua/neotex/plugins/ai/opencode/discord-session-picker.lua. The adjacent `<leader>ar` `OpenCodeLinkDiscord` binding is NOT in scope and stays live. A third, already-commented reference exists at lua/neotex/plugins/ai/claude/core/worktree.lua line 1323 and needs nothing.

KEEP MEANS KEEP: comment out both live `<leader>ad` registrations in place, in the established style of the neighbouring commented bindings in that same which-key block, leaving the DiscordSessions command registration and discord-session-picker.lua untouched and functional so the feature can be restored by uncommenting. Do not delete any discord file.

THE SWAP IS ATOMIC, AND THAT IS DELIBERATE: the comment-out and the new binding land together in one phase. Commenting discord out before the dashboard exists would leave `<leader>ad` dead, which is a worse state than either end.

WHAT THE DASHBOARD SHOWS: the living model this system already holds, read per repository and separated by repository -- goals, their milestones, and the tasks under each with their status and their dependency edges. It is a READER, never a writer: it must not mutate state.json, must not create or transition a task, and must not dispatch anything.

WHERE ITS DATA COMES FROM: the repo registry this record depends on supplies which repositories exist; each repository's own specs/state.json supplies goals, milestones, tasks, states and dependencies. Research must establish whether the dashboard reads state.json directly or reads the prepared export the SF-1 harness writes, and must state the consequence either way -- reading the export shows only repositories SF-1 has prepared, reading state.json shows every registered repository but duplicates derivation the export already does.

NOTE ON THE GOALS IT RENDERS: structured goals with derived maturity are being established separately in the core agent system, and the goal shape this dashboard renders (id, title, gate, member milestones, derived maturity) comes from that work. This record does not depend on it mechanically -- the dashboard must render whatever shape it finds, and must not fail on a repository whose primary_goals is still a flat array of prose strings.

HOUSE STYLE CONSTRAINT: lua/neotex/plugins/ai/sapience/ stays free of any `neotex.*` require beyond the one backend line so the directory remains liftable; host wiring belongs in sapience-plugin.lua. The directory's README.md, its spec file, the which-key description and the keymap table are brought up to date, exactly as the sibling SF-1 picker record requires. Note the directory today contains init.lua, init_spec.lua, README.md, terminal.lua, sf1_proxy.py and sf1_proxy_test.py; dashboard.lua is new.

DONE WHEN: `<leader>ad` opens the dashboard; both discord registrations are commented and the discord files are intact and restorable by uncommenting; the dashboard renders goals, milestones and tasks with states and dependencies grouped by repository; it performs no write of any kind; headless specs cover the render with a registry returning several repositories, with one repository absent, and with a repository holding no goals; and which-key shows the new description.

---

### 762. A repo registry the app dashboard can walk
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: None
- **Research**: [762_trustworthy_repo_registry_for_dashboard/reports/01_registry-trust-mechanism.md]
- **Plan**: [762_trustworthy_repo_registry_for_dashboard/plans/01_trustworthy-repo-registry.md]
- **Summary**: [lua/neotex/plugins/ai/shared/extensions/repo_registry.lua]

**Description**: EDIT TARGET: lua/** directly -- this repository's own deliverable tree, which is NOT a deploy artifact (unlike .claude/**, see rules/source-store-deploy-boundary.md). No task-number references and no record-versioning language in any file landing under lua/**; both are permitted in specs/**.

Research must FIRST locate the registry's real writer and reader paths in this repository and correct this record's assumed file_scope if it is wrong; the paths in file_scope are a starting hypothesis, not a finding.

LOCATED 2026-12-05, file_scope ALREADY CORRECTED ONCE: the record was proposed against lua/neotex/plugins/ai/claude/core/registry.lua and lua/neotex/util/repo-registry.lua, and NEITHER EXISTS. The only module in this repository referencing extension-repo-registry is lua/neotex/plugins/ai/shared/extensions/repo_registry.lua, with its headless spec alongside at lua/neotex/plugins/ai/shared/extensions/repo_registry_spec.lua; file_scope now names those two plus the contract file. This is a located starting point, not a completed survey -- research must still establish who WRITES the registry (the deploy path that registers an extension load) as distinct from who READS it, and widen file_scope if the writer lives elsewhere.

THE MEASURED DEFECT, from the closed ruling extension_repo_registry_deploy_enumeration: the cross-repo registry at ~/.local/share/nvim/neotex-ai/extension-repo-registry.json is unusable as an enumeration source. Measured 2026-11-08: 313 entries, of which 311 are /tmp paths and only 2 are real repositories (/home/benjamin/Projects/BimodalLogic and /home/benjamin/Projects/Logos/Theory). The /tmp entries are genuine test-fixture residue -- agent scratchpad trees and `mktemp -d` deploy fixtures -- written by test runs that loaded an extension into a temporary project directory.

RE-MEASURED 2026-12-05, AND THE DEFECT HAS CHANGED SHAPE -- READ THIS BEFORE TRUSTING THE 2026-11-08 FIGURES: the registry file is 2298 bytes and its shape is an OBJECT keyed by absolute path, `{"repos": {"<abs-path>": {"last_seen": "<iso8601>", "extensions": [...]}}}`, not a flat array. It holds 15 entries and ZERO /tmp or scratchpad paths, so the 311-entry /tmp residue described above is no longer present. The enumeration defect is nevertheless REAL and still blocking, for different reasons that research must treat as the current ground truth: (a) UNDER-COVERAGE -- 15 registered entries against a true population of 23 (below), missing BimodalHarness, cslib, Literature, Logos/Hardware, Logos/ModelChecker, ModelChecker, PersonalWebsite, protocol and SPSDemo; (b) NON-REPOSITORY ENTRIES -- it registers /home/benjamin/.config/nvim/agent-system/extensions/core, a source-store subdirectory that holds no specs/state.json and is not a repository, while the nvim repository root /home/benjamin/.config/nvim itself is ABSENT; (c) PARENT-AND-CHILD DOUBLE REGISTRATION -- /home/benjamin/Projects/Sapience is registered alongside its three real children (sapience-app, sapience-pitch, sf1-engine); and (d) OUT-OF-ROOT ENTRIES -- it includes /home/benjamin/.dotfiles, /home/benjamin/Documents/Personal/Wedding and /home/benjamin/Philosophy/Papers/PossibleWorlds, outside the two roots the population below names. A registry that is registered-on-deploy rather than derived from presence of specs/state.json produces exactly this drift, which is the same root cause the /tmp residue had.

WHY THIS IS NOW BLOCKING RATHER THAN A NUISANCE: the operator has ruled that the Sapience app dashboard reaches repository data by PULLING -- walking a registry and reading each repository's prepared export. The registry is therefore the dashboard's index. An index that neither covers nor correctly identifies the real repositories makes the dashboard impossible, so this record blocks the dashboard view and the SF-1 preparer alike.

WHAT TO BUILD: a registry a consumer can trust. Research must settle the mechanism on stated grounds, evaluating at least: a write-time filter rejecting a path under /tmp or a scratchpad root; a liveness predicate applied at read time rather than write time (a registered path that no longer exists, or holds no specs/state.json, is not returned); repositories self-announcing on orchestration rather than being discovered by deploy; and a bounded filesystem scan as the registry's source of truth with the stored file as a cache. The closed ruling measured a bounded `find $HOME` scan as a working comparison and that measurement should be read before choosing. Note that the re-measurement above makes the read-time liveness predicate and the is-this-actually-a-repository predicate load-bearing in their own right, independent of /tmp filtering: a source-store subdirectory and a parent directory are both live paths that are not repositories.

MEASURED TODAY, THE TRUE POPULATION: the closed ruling recorded 18 directories under /home/benjamin/Projects and /home/benjamin/.config/nvim holding a specs/state.json, carrying 476 active tasks between them. Re-measured 2026-12-05 by `find` at maxdepth 4 over those same two roots: 23 paths hold a specs/state.json, of which 4 are OpenCode trees (Frame/.opencode, ModelBuilder/.opencode, OpenAgents/.opencode, .opencode_OLD) leaving 19 Claude-Code repositories, and the 23 carry 764 active tasks between them. The discrepancy against 18/476 is itself a finding: research must settle whether OpenCode trees and nested repositories (Sapience/sapience-app, Sapience/sapience-pitch, Sapience/sf1-engine, Logos/*) belong in the returned set before pinning any number as a fixture, and must re-enumerate at implementation time rather than trusting either figure in this record.

THE CONTRACT IS PART OF THE DELIVERABLE: the registry is consumed by a reader outside this repository, so its shape, its liveness guarantee and its staleness semantics must be written down where that reader can read them, not left implicit in Lua.

DONE WHEN: the registry returns exactly the real repositories as settled by research, and zero /tmp, scratchpad, source-store-subdirectory or parent-of-repository paths; a registered path that has gone away is not returned; a fixture pins a known-bad population (the 2026-11-08 313-entry /tmp shape and the 2026-12-05 15-entry drifted shape are both worth pinning) and shows each reduced correctly; the contract is recorded; and the existing test-fixture write path can no longer poison it.

---

### 761. Extend the review handoff from mature milestones to mature goals
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 759, Task 760
- **Research**: [761_slice_invitation_on_mature_goal/reports/01_slice-invitation-mature-goal.md]
- **Plan**: [761_slice_invitation_on_mature_goal/plans/01_slice-invitation-mature-goal.md]
- **Summary**: [761_slice_invitation_on_mature_goal/summaries/01_slice-invitation-mature-goal-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: edit agent-system/extensions/core/** and never a deployed .claude/** tree (see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in specs/**.

WHAT IS ALREADY BUILT AND MUST NOT BE REBUILT: milestone-review-handoff.sh's whole mechanism -- the monotonic `none -> prepared` transition that fires once when a milestone's derived batch-done count reaches its batch count, the integration-branch resolution with its three fallbacks and its detached-HEAD warning, the per-task landing-proof listing (attributed commit count plus end commit, as appended by scripts/task-landing-verify.sh to the batch record), the drafted specs/milestones/<id>-review-handoff.md, the printed `/slice` line, and the R8 ruling it honors (prepares only; never pushes, never opens a PR/MR, never mints a push grant). The second scoped commit that lands its output is owned by orchestrate-conclusion-roadmap.sh parsing its `PREPARED:` stdout lines. None of this changes.

THE GAP: that mechanism is keyed to a milestone. With goals structured and goal maturity derivable, a GOAL reaching maturity is equally a moment to invite a slice -- and is the coarser, more valuable one, since a goal spans several milestones and is what the operator actually ranks by. Nothing fires on it.

WHAT TO BUILD: the same prepare-and-invite behaviour on a goal's own maturity transition, reusing the existing script rather than adding a second one. Research must settle: whether a goal handoff supersedes or coexists with its member milestones' own handoffs (a goal maturing means every member milestone already matured, so the operator would otherwise receive several invitations for one body of work); where a goal's drafted handoff lands; and whether the goal transition needs its own `review` object or derives from its members'.

CARRY THE GATE VERDICT, DO NOT GATE ON IT: the handoff must RENDER the maturity-gate check's verdict for the goal and each member milestone, so the operator sees "every batch done, gate reports unmet, here is the evidence" before running `/slice`. It must not refuse to prepare on an unmet or cannot-determine verdict -- that check is advisory by its own record and this consumer must not quietly promote it to blocking.

DONE WHEN: a goal's maturity transition prepares exactly one invitation carrying its own and its members' gate verdicts; duplicate invitations for one body of work are prevented by a stated rule; the R8 prepare-only posture is intact and the test suite's no-push assertion still passes; and fixtures pin a goal maturing with all gates met, with a gate unmet, with a gate cannot-determine, and a milestone maturing alone with no goal naming it.

---

### 760. A mechanical check that a goal or milestone gate is met by named evidence
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 759
- **Research**: [760_maturity_gate_evidence_check/reports/01_gate-evidence-check-model.md]
- **Plan**: [760_maturity_gate_evidence_check/plans/01_gate-evidence-advisory-checker.md]
- **Summary**: [760_maturity_gate_evidence_check/summaries/01_gate-evidence-advisory-checker-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: edit agent-system/extensions/core/** and never a deployed .claude/** tree (see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in specs/**.

THE PROBLEM THIS EXISTS TO SOLVE: derived done-ness counts batches, and a `gate` states in prose what closing the milestone actually requires. These can disagree. A milestone whose every batch is terminal can still have an unmet gate -- the batches were dispatched and completed, but the gate names a condition no task actually established. Today nothing tests that disagreement, so `review.state: none -> prepared` can fire, and a slice be invited, on a count alone.

WHAT TO BUILD: a checker that, for each goal and milestone, tests its `gate` prose against NAMED EVIDENCE and reports agreement, disagreement, or inability to tell. Research MUST settle the evidence model first and state it before any code: a gate is prose today and mechanising prose is the research problem, not an implementation detail. Candidate evidence sources already in the repository, to be evaluated rather than assumed: a member task's landing proof (attributed commit count and end commit, appended by scripts/task-landing-verify.sh to the batch record); a member task's own summary artifact existence; a declared `derived_artifact_probes` check_command; a named test suite's pass; and an explicitly authored `gate_evidence[]` field the roadmap-agent writes alongside the gate. Choose one on stated grounds and keep the rejected alternatives on their own merits.

ADVISORY, NOT BLOCKING, IN ITS FIRST FORM: this check must NOT gate `review.state`'s transition or refuse anything on its first landing. It reports. The reason is stated and load-bearing: a false "gate unmet" verdict on a genuinely closed milestone would block the slice path that currently works, which is a worse failure than the one being fixed. Whether it ever becomes blocking is a later, separate decision this record does not pre-empt.

MUST REPORT INABILITY HONESTLY: a gate whose prose names no checkable condition must report "cannot determine" and say why -- never a pass. This is the same fail-loud-not-silent posture `skipped_no_command` already takes elsewhere in this system.

DEPENDS ON STRUCTURED GOALS: this checker runs over goals as well as milestones, so it requires the goal shape (id/title/gate/milestone_ids) that the structured-goals record establishes. A goal with no gate and no members cannot be checked.

DONE WHEN: the checker runs over every goal and milestone in a repository and emits one verdict per entry from {met, unmet, cannot-determine} with the evidence it used named; a cannot-determine never renders as met; the evidence model is recorded with its rejected alternatives; it is wired as an advisory surface that affects no exit code and no status; and fixtures pin a met gate, an unmet gate on an all-batches-done milestone, a gate naming no checkable condition, and a goal with no milestones.

---

### 759. Structured primary_goals with maturity derived from member milestones
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [759_structured_goals_with_derived_maturity/reports/01_structured-goals-derived-maturity.md]
- **Plan**: [759_structured_goals_with_derived_maturity/plans/01_structured-goals-derived-maturity.md]
- **Summary**: [759_structured_goals_with_derived_maturity/summaries/01_structured-goals-derived-maturity-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: edit agent-system/extensions/core/** and never a deployed .claude/** tree (see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted in specs/**.

THE GAP, MEASURED 2026-12-05: `primary_goals` in specs/state.json is a flat JSON array of prose strings. Measured in this repository: 4 entries, each a paragraph, carrying no id, no title, no gate, no member milestones and no state. `roadmap_milestones[]` by contrast carries id, title, aim, gate, batches[], progress and review. So a milestone's maturity is derivable and a goal's is not: there is no mechanism by which "a goal is fully met" can be computed, asserted or monitored, and nothing can slice or act on a met goal.

WHAT TO BUILD: give each goal the same shape class a milestone already has -- `id`, `title`, `gate` (the prose completion criterion, the same role it plays on a milestone), and `milestone_ids[]` naming its member milestones. Derive goal maturity from its members' OWN already-derived done-ness, reusing roadmap-integration.sh's MS_RENDER_JQ derivation rule rather than writing a second copy: a goal is mature when every milestone it names is done by that same rule. This is one new layer over an existing derivation, never a parallel mechanism.

PRESERVE: the existing prose. A goal's paragraph is the operator's own ranking and reasoning and must survive the migration as a field, not be discarded in favour of a terse title. Research must decide whether it becomes `aim` (the name a milestone already uses for the same role) or a new field, and state the choice.

MIGRATION IS THE HARD PART, NOT THE SCHEMA: 18 repositories hold a specs/state.json with a `primary_goals` array. Research must establish and the plan must state: whether the reader tolerates both shapes during rollout or whether a one-shot migration script converts each repo; what `validate-state.sh` does with an unmigrated repo, which must not newly fail one, since a repo that has not been regenerated yet is not defective; and whether the roadmap-agent authors the new fields or a migration derives `milestone_ids[]` from existing membership. Fail-open on absence, consistent with every other repo-level declaration.

EXISTING MACHINERY THAT MUST NOT BE REBUILT: `roadmap_milestones[]` already carries `gate` (prose completion criterion), `progress.status` and `review.state`. `roadmap-integration.sh --regenerate` renders specs/ROADMAP.md from state and its MS_RENDER_JQ owns the done-ness derivation rule. `validate-state.sh` validates the schema. Extend these; do not duplicate them.

DONE WHEN: a goal carries id/title/gate/milestone_ids plus its preserved prose; goal maturity is computed from member milestones by the single shared derivation rule with no second copy; specs/ROADMAP.md renders goal maturity; validate-state.sh accepts both the migrated and unmigrated shapes without failing either; and test-roadmap-integration.sh pins a mature goal, a partially-met goal, a goal naming a milestone that does not exist, and an unmigrated prose-only array.

---

### 758. SF-1 picker: choose release or dev when launching SF-1
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: sapience
- **Dependencies**: None
- **Research**: [758_sf1_picker_choose_release_or_dev_on_launch/reports/01_sf1-release-dev-picker.md]
- **Plan**: [758_sf1_picker_choose_release_or_dev_on_launch/plans/01_sf1-release-dev-picker.md]
- **Summary**: [758_sf1_picker_choose_release_or_dev_on_launch/summaries/01_sf1-release-dev-picker-summary.md]

**Description**: Give the SF-1 launch in Neovim a picker between the release and the dev SF-1, in the manner of the Claude Code / OpenCode tool picker.

Today `:Sf1` (`<leader>as`, `lua/neotex/plugins/ai/sapience-plugin.lua`, `lua/neotex/plugins/ai/sapience/init.lua`) toggles one terminal running `sf1`, wrapped in `sf1_proxy.py`. Two different programs now exist on this machine and they share no code path:
- release: `sf1`, the vendor's line-based chat with the hosted vault (`~/.sapience/sf1.py`, a readline REPL), scoped with `--project <name>`.
- dev: `sf1-dev`, the OpenCode TUI with the SF-1 plugin and the task engine loaded, run from the mutable sf1-engine checkout on the Anthropic key and the local store. It is provided by `~/.dotfiles/packages/sf1-dev.nix` and takes its project from the working directory.

What:
1. Launching SF-1 with nothing running shows a `vim.ui.select` picker, in the style of stage one of `lua/neotex/plugins/ai/shared/picker/ai-tool-picker.lua`, with "SF-1 release" and "SF-1 dev". With one variant's terminal alive the same key toggles that terminal with no picker (the `smart_toggle` behaviour), and there is a stated way to reach the picker again to start the other one.
2. The dev variant runs `sf1-dev` in the project's working directory, never through `sf1_proxy.py` (the proxy inserts turn separators into the line REPL's output and has no meaning for a full-screen TUI). Whether it should pass any argument is settled by reading `sf1-v2/bin/sf1.ts` in `~/Projects/Sapience/sf1-engine`, not assumed.
3. Terminal keymaps (`lua/neotex/config/keymaps.lua`, `set_terminal_keymaps`): `is_sf1` is `cmd_str:match("^sf1")`, which also matches `sf1-dev` and would apply the readline rules to a TUI. The dev terminal needs the OpenCode-style handling (`<C-j>`/`<C-k>` as menu arrows, `<Esc>` behaviour checked against the TUI). While there, establish whether `^sf1` matches the styled release command at all, since that command begins with `python3 .../sf1_proxy.py`, and fix the classification if it does not.
4. The dev entry is absent, or says why it cannot start, when `sf1-dev` is not executable.
5. The `on_open` hook that hides a visible coding agent applies to both variants, and the two variants never share the sidebar at once.
6. `lua/neotex/plugins/ai/sapience/` stays free of any `neotex.*` require beyond the one backend line, so the directory remains liftable; host wiring stays in `sapience-plugin.lua`. `init_spec.lua`, the directory's `README.md`, the which-key description and the keymap table in `keymaps.lua` are brought up to date.

Acceptance: headless specs cover the command built for each variant (release proxied and project-scoped, dev unproxied) and the keymap classification of both terminals; by hand, the picker appears, each variant opens in the 40 percent right sidebar, toggling hides and re-shows a live session without restarting it, and `<C-h>` leaves either terminal to the left.

---

### 757. Fix backlog prompt filter arg strlen
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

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

### 756. Report per-slice gate greenness at /slice proposal time, before any ref is built
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 748, Task 750

**Description**: /slice evaluates greenness only AFTER each build: STEP 5 runs slice-greenness.sh per built slice. Nothing at proposal time tells the operator which slices will be red, so a division that cannot be green is approved and built before anyone learns it. TWO PARTS. (a) STEP 3/STEP 4 must state explicitly when greenness is UNVERIFIABLE in the current repository because `verification_scope.project_gates`/`closing_gate` is undeclared, instead of that surfacing later as a post-build exit-20 skipped-no-command report. (b) STEP 4's proposal table must report, per proposed slice, which declared gates would be red given `coupled_generated_surfaces` trigger matches, so the division can be revised BEFORE any ref is built -- the existing STEP 4 prompt family already offers approve / adjust bar / revise / cancel, and the report belongs beside the table those arms act on.

MEASURED EVIDENCE, from the proof-mode series in repository BimodalLogic (7 slices, pull requests 13-19, branch dev/m7-ladder-continuation against origin/main): every slice was approved and built with slice-greenness.sh skipped for want of a declared closing gate. The coupling that was never declared: module moves invalidate FormalSystem.lean (gate `lake exe mk_all --lib FormalSystem --check`), typst/generated/*.typ (gate typst-sync-check.sh, measured MISMATCH_COUNT=4), scripts/module-invariants-manifest.txt (gate check-module-invariants.sh C6, measured 11 unreachable live modules absent from the manifest; C5 separately measured 5 unresolved module paths in non-specs markdown plus 7 allowlist entries no longer occurring), and README `Last verified:` stamps (gate readme-lint.sh, measured 21 new stale dates on pull request 14 and 22 at the series tip). CONSEQUENCE: the repository-level slice at the top of the series ended up owning every regeneration, so pull requests 13-18 are red BY CONSTRUCTION; making them individually green would require all seven slices to each carry current copies of those same generated files, which guarantees conflicts on every future cascade and spreads each slice's ownership into its siblings' territory -- observed concretely as the top slice's own diff going from 31 to 52 files once the README restamps landed there.

MEASURED ABSENT 2026-12-03: zero occurrences of "greenness", "verification_scope" or "coupled_generated" among the project_name values in the global specs/state.json active_projects, so the proposal-time reporting surface is NEW SURFACE, not a repair of existing reporting.

WHAT IS ALREADY BUILT AND MUST NOT BE REBUILT: slice-greenness.sh itself, its per-slice `check --only <id>` form, its exit-20 skipped-no-command report, the `verification_scope`/`coupled_generated_surfaces` declaration schema in context/standards/repo-level-declarations.md, and the STEP 4 approve / adjust bar / revise / cancel prompt family. This record adds proposal-time REPORTING over those existing mechanisms; it does not add a new gate, a new refusal, or a new declaration schema.

RELATIONSHIP TO TASK 748, WHICH MUST NOT BE RESTATED: 748 owns the "offer to create a preparation task" prompt arm and explicitly leaves "the trigger conditions for 'preparation required'" to be defined. A division that leaves derived artifacts stale in every slice but the last IS such a trigger condition, so this record's part (b) output is the natural feed into 748's trigger definition. Do not re-implement 748's prompt arm here; do not define 748's trigger set here beyond supplying this one condition's signal.

NOT IN SCOPE, DELIBERATELY: declaring `verification_scope.project_gates` or `coupled_generated_surfaces` in any consumer repository. BimodalLogic declares neither, and context/formats/plan-format.md records `coupled_generated_surfaces` as declared by NO repository at all -- hence "provably inert everywhere it runs today". The BimodalLogic declaration is a separate, repo-local record the operator files from that repository with `/meta --local`, since a declaration's edit target is that repo's own project-root .claude-extensions.json.

MUST NOT RE-LITIGATE: task 749 (coherence governs slice boundaries, size is descriptive). This record is about gate greenness, never about slice size; an over-bar slice remains not a defect and the size bar remains descriptive reporting.

DONE WHEN: STEP 3/STEP 4 state the unverifiable-greenness condition explicitly at proposal time when the repository declares no closing gate; STEP 4's proposal table carries a per-slice predicted-gate-status column derived from `coupled_generated_surfaces` trigger matches; the existing STEP 4 prompt arms are unchanged in count and meaning; and scripts/tests/test-slice-series.sh covers both the undeclared-repository path and the declared-with-predicted-red path.

SOURCE STORE IS THE EDIT TARGET: resolve `.extensions.git.source_dir` and edit there; never hand-author under any `.claude/**` deploy tree, and redeploy afterwards under the bounded-wait idiom.

BATCH NOTE: this record shares write territory (commands/slice.md, scripts/slice-series.sh, scripts/tests/test-slice-series.sh) with tasks 748, 750 and 752. The backlog audit classed 750 and 752 as path-exact matches and 748 as a superset, with semantic scores of 0.043, 0.036 and 0.028 respectively -- path-identical, semantically distinct. All four are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

AUDIT DISPOSITION, ALREADY DECIDED AT THE CONFIRMATION GATE -- DO NOT RE-OPEN: the backlog audit returned `superset-of-open` 748 slice_preparation_task_offer (shared: commands/slice.md, scripts/tests/test-slice-series.sh), `duplicate-of-open` 750 slice_recut_with_open_pull_request (exact, all three paths), and `duplicate-of-open` 752 slice_next_series_order_fallback (exact, all three paths); corroboration counts corroborated 3, weakly_corroborated 4, uncorroborated 45; passes.mechanical true, passes.semantic true. The user reviewed these and chose "new record, serialized with 748" over folding into 748.

ADDITIONAL, INDEPENDENT DELIVERABLE -- STEP 4a COMMITS THE PLAN IT WRITES. This part is deliberately NOT part of the greenness-reporting work above; it shares only the file. Do not blend the two narratives, and do not let either block the other.

THE LEAK (measured, repository sapience-app, session sess_1796445130_a3a940): STEP 4a of /slice --plan allocates a series_id, writes the approved candidate document to <plan_dir>/<series_id>.json, and STOPS, printing "next: commit and review the plan". The commit is left to the operator. plan_dir resolves via batch_admission_slice_plan_dir to the declared slice_plan_dir or the documented default .slice-plans -- which context/standards/repo-level-declarations.md defines as a TRACKED, repo-root-relative directory, deliberately never under specs/.orchestration/. The orchestrator's own state territory is exactly (specs, .claude-extensions.json, .memory), so a written-but-uncommitted slice plan sits outside it by construction.

THE CONSEQUENCE, MEASURED TWICE: the next /orchestrate invocation in that repository refused batch-wide at its first cycle-plan call. Second incident, the one that produced this record: a single dirty path, .slice-plans/release-line-1.json (+4/-185, a re-plan against a newly merged target), cost a one-task invocation its entire run -- pre-dispatch review reported 0 findings across all eleven classes, queue-check exited 0, and the refusal landed only after session mint, session-register and queue-register, so Move 4 and Move 5 both had to run for a run that could never dispatch. Note that the same two writers sit in one library: batch-admission-lib.sh resolves slice_plan_dir AND owns the state-territory constant that excludes it.

THE FIX: STEP 4a commits the plan file it just wrote, as its own scoped commit, via scripts/git-commit-scoped.sh with an explicit single-file pathspec -- never a directory or glob pathspec, per rules/git-workflow.md's over-staging prohibitions. The printed next-step line must then stop telling the operator to commit something that is already committed; it keeps the "review the plan, or edit it and re-run /slice --plan" guidance and drops the commit instruction. Research must settle three things before implementation: (i) whether the commit belongs on both the fresh-plan and the overwrite-an-already-matched-plan paths that STEP 4a names, or only the former; (ii) what the commit message convention is for a non-task-scoped artifact under rules/git-workflow.md's System Operations table, which has no slice row today; and (iii) whether a commit failure must leave STEP 4a's own "plan written" success line intact (the plan file is on disk either way) or must be reported as a partial outcome.

ALTERNATIVE CONSIDERED AND REJECTED, DO NOT REOPEN: moving slice_plan_dir inside the orchestrator state territory, so an uncommitted plan is exempt rather than committed. Rejected because repo-level-declarations.md defines slice_plan_dir as a tracked repo-root directory ON PURPOSE -- a division plan is a reviewable deliverable the operator reads and edits, not orchestrator runtime state -- and because the exemption would hide every future uncommitted plan rather than commit it.

NOT THIS RECORD'S CONCERN: how admission RESPONDS to a dirty tree it finds. That is owned separately and is being changed to a non-blocking warning with a cause guess; this record removes one cause, it does not touch the response. The two are independent -- closing this leak is worth doing even once the response is a warning, because a committed plan is the correct end state regardless.

AUDIT DISPOSITION FOR THIS ADDITION, ALREADY DECIDED AT THE CONFIRMATION GATE -- DO NOT RE-OPEN: proposed as its own record slice_plan_write_commits_itself, the backlog audit returned four subset-of-open verdicts all sharing exactly agent-system/extensions/git/commands/slice.md -- 748 slice_preparation_task_offer (0.028), 750 slice_recut_with_open_pull_request (0.044), 752 slice_next_series_order_fallback (0.033) and this record (0.026) -- with corroborated 4, weakly_corroborated 4, uncorroborated 47, passes.mechanical true, passes.semantic true. Path-identical, semantically distinct. The user reviewed these and chose to fold the fix into this record rather than file a fifth slice.md task.

DONE WHEN, FOR THIS PART: /slice --plan leaves no uncommitted file behind in slice_plan_dir on either of STEP 4a's write paths; the printed next-step line no longer instructs a commit that already happened; the commit uses an explicit single-file pathspec through git-commit-scoped.sh; and a fixture pins that a /slice --plan run followed immediately by a dirty-tree check finds slice_plan_dir clean.

---

### 755. State merging explicitly in pr-prohibition.md instead of leaving it inferable from rationale
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system-git-surface
- **Dependencies**: None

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

### 753. Make every batch-presenting surface agree with live admission, so a presented /orchestrate command is never refused wholesale
- **Status**: [PLANNING]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: None
- **Research**: [753_pre_dispatch_surfaces_share_dirty_tree_admission_verdict/reports/01_shared-admission-verdict-and-dirty-tree-warning.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree; see rules/source-store-deploy-boundary.md), then redeploy via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/**; both are permitted here in specs/**.

ORIGIN: operator request after two /orchestrate invocations ended ZERO DISPATCH on an unrelated dirty tree. Operator's requirements, both standing: a batch the system presents as runnable must never turn out to be un-runnable; and uncommitted work elsewhere in the tree must not cost an operator a whole invocation.

WHAT HAPPENED, FIRST INCIDENT (measured, session sess_1796254398_0fc6bc, 3 tasks, 0 cycles, status partial):
1. The batch came from the authored roadmap (roadmap_milestones M4, batch 1, task_ids [501,513,717,524,688]). The batch itself was sound: 717 and 688 were ready, 524 is ordered behind 717 by an in-batch dependency edge.
2. Every surface that runs before dispatch passed it: orchestrate-predispatch-review.sh reported 0 findings in Class J (dirty-worktree advisory) because Class J only intersects each candidate's file_scope with the dirty tree; task-lock.sh queue-check exited 0; orchestrate-suggest-next-batch.sh --next-batch, run while the tree was still dirty, printed "task 717: admit", "task 688: admit" and "verified admissible when suggested".
3. The first orchestrate-cycle-plan.sh call then refused batch-wide: stop.reason = dirty_primary_tree, "6 tracked path(s) outside the state territory (specs, .claude-extensions.json, .memory) differ from HEAD". By then the session had been minted, session-registered and queue-registered, and Move 4/Move 5 had to run to completion for a run that could never dispatch.
4. The dirty paths were unrelated uncommitted work under agent-system/extensions/core and agent-system/extensions/git; none was in any batch member's file_scope, which is why the file_scope-keyed advisory was silent.
5. Separately, the authored batch still lists 501 (completed) and 513 alongside the live members; the suggester renders "omitting not-ready member(s): 501,513,524 -- rendering only the ready subset", so the command the roadmap shows differs from the command that can run.

WHAT HAPPENED, SECOND INCIDENT (measured, session sess_1796445130_a3a940, repository sapience-app, 1 task, 0 cycles, status partial): identical shape, single dirty path .slice-plans/release-line-1.json. Pre-dispatch review reported 0 findings across all eleven classes and queue-check exited 0; the first cycle-plan call refused dirty_primary_tree. The attributable writer was identified by hand afterwards: /slice --plan's STEP 4a writes the division plan to the tracked slice_plan_dir, prints "next: commit and review the plan", and leaves the commit to the operator -- so the command that creates the dirt is an agent-system command, and nothing told the operator that this was the cause. The leak itself is owned elsewhere (the slice_plan_dir writer's own record); this record owns only how admission responds to dirt it finds.

THE DEFECT, TWO HALVES:
(i) AGREEMENT. The dirty_primary_tree and off_integration_branch verdicts live in lib/batch-admission-lib.sh's whole-invocation gate (BATCH_ADMISSION_REASON) but are only consulted on the live cycle-plan path. The surfaces that PRESENT a batch as runnable -- the next-batch suggester, the roadmap batch-proposal lint, the pre-dispatch review, queue-check, and (to be verified in research) --dry-run -- do not consult them, so "admit" from those surfaces does not mean the invocation will be admitted.
(ii) PROPORTION. For a dirty tree specifically, a whole-invocation REFUSAL is the wrong response. Pre-existing dirt outside the state territory does not make a dispatch incorrect; it makes a dispatch's commit scoping hazardous. The proportionate response is to proceed and tell the dispatch what it must not touch, not to refuse the invocation.

DELIVERABLE:
(a) One shared verdict: every batch-presenting surface reads the same whole-invocation admission verdict the live cycle uses (reuse the existing predicate in batch-admission-lib.sh; do not add a second copy). When that verdict is a REFUSAL, the surface must say so up front, naming the reason and the remedy, instead of printing "admit"/"verified admissible". When it is the dirty-tree WARNING defined in (b), the surface must render the warning alongside the admit rather than suppressing either.

(b) Dirty tree becomes a NON-BLOCKING WARNING, carried into the dispatch. batch_admission_evaluate must stop returning verdict=refuse/reason=dirty_primary_tree. It returns admit, plus a structured warning object that orchestrate-cycle-plan.sh threads through orchestrate-build-dispatch.sh into every dispatch file composed for that invocation. The invocation dispatches normally. Three required properties:
  - SAFETY, the reason the gate existed: the warning text handed to the dispatched agent must name every pre-existing dirty path and state that those paths were already modified before this dispatch began, that the dispatch did not create them, and that they must never be staged by this dispatch's own commits. This is the warn-and-proceed replacement for the refusal's protection, and it composes with the existing under-stage-not-over-stage direction in context/standards/git-staging-scope.md and the git add -A / glob-pathspec prohibitions in rules/git-workflow.md. Research must confirm whether git-commit-scoped.sh already refuses an out-of-pathspec path strongly enough that this is belt-and-braces rather than the sole protection, and say which it is.
  - The first-cycle-only scoping of the existing dirty test is PRESERVED: the warning is computed once per invocation, on the first cycle, for the same reason the refusal was -- from the second cycle on, the invocation's own dispatches legitimately leave uncommitted work in the tree. A later cycle must not re-derive the warning and must not inherit a stale one as if it were fresh.
  - State-territory dirt (specs, .claude-extensions.json, .memory) stays exempt and produces no warning at all, exactly as it produced no refusal.

(c) CAUSE GUESS, fast and guaranteed-terminating. The warning carries a best-effort attribution per dirty path, built in a strict cost order, each layer optional and each falling back to empty rather than spending time:
  - LAYER 1, always runs, never fails: a path-shape heuristic classifying each dirty path into a small fixed set -- source store (resolvable against a source_dir in .claude-extensions.json), declared slice_plan_dir, repo declaration file, deliverable/source, test, unknown -- and stating the generic remedy for that shape. This layer is the guaranteed floor: it is pure string work against already-loaded declarations, needs no subprocess beyond what admission already runs, and must always produce a classification, "unknown" included.
  - LAYER 2, cheap attributions only: a known-writer lookup mapping a path shape to the agent-system surface that writes it and does not commit it -- the declared slice_plan_dir to /slice --plan's STEP 4a being the one measured instance. A static table consulted by lookup, never a scan.
  - LAYER 3, strictly bounded and strictly optional: whatever git provenance can be had in one bounded call (for instance the last commit touching each dirty path) to guess which command or session left it. This layer MUST be hard-bounded and MUST fail fast to empty -- no retry, no unbounded git walk, no per-path fan-out that grows with the dirty-path count. An empty layer-3 result is a normal outcome and renders as nothing, never as an error.
  The composed guess renders as a short line per dirty path. An unattributed path says so plainly; the warning never invents an attribution to fill the slot.

(d) META-TASK SUGGESTIONS. When layer 2 attributes a dirty path to a known agent-system writer that leaves its own output uncommitted, the warning additionally prints a suggested follow-up naming the writer and its source-store path, phrased so the operator can file it in the global source store ($CLAUDE_AGENT_GLOBAL_ROOT, default ~/.config/nvim) with /meta. SUGGESTS ONLY: this record creates no task, writes no specs/state.json entry, and dispatches nothing -- the same posture as the conclusion stage's channels (b) and (c). A path with no layer-2 attribution produces no suggestion.

(e) Refuse early, for the SURVIVING refusal only. off_integration_branch REMAINS A REFUSAL and is not weakened by (b): a tree on the wrong branch makes every commit land in the wrong place, which is not a scoping hazard but a correctness one. That refusal must be hit before session mint, session-register and queue-register, at the same site as the blocking queue-check, so a doomed invocation costs one line rather than a full Move 4/Move 5 pass. Research must establish whether --dry-run already reports it and close the gap if not.

(f) Presented command equals runnable command: an authored roadmap batch must not be rendered with terminal members or with members silently dropped; either the lint flags terminal/not-ready members in an authored batch as a finding that names them, or the render states the exact command that will run and why each omitted member is omitted (terminal vs. waiting on which predecessor). An in-batch-ordered member such as 524-behind-717 is legitimate and must remain includable in the command.

(g) Fixtures pinning every direction: dirty tree outside the state territory -> admission ADMITS, the warning is emitted once, it names every dirty path, it carries a layer-1 classification for each, and the dispatch file composed for that invocation contains the do-not-stage instruction; the same fixture with layers 2 and 3 yielding nothing -> still admits, warning still renders, no suggestion block, no error; a path matching the known-writer table -> the suggestion block names that writer; second cycle of the same invocation -> no re-derivation and no stale warning; state-territory-only dirt -> no warning at all; clean tree -> output unchanged; wrong branch -> still refuses, and now before session mint; authored batch with a terminal member -> flagged by name.

WHAT MUST NOT CHANGE: the state-territory exemption (specs, .claude-extensions.json, .memory); the first-cycle-only computation window; the Class J file_scope advisory's own narrower meaning, which stays as it is and is not merged into the new warning; off_integration_branch's refusal; and the under-stage-not-over-stage commit direction, which this record leans on rather than relaxes.

MUST NOT RE-LITIGATE: the dirty-tree gate's response is settled as warn-and-proceed by operator decision; do not restore a dirty-tree refusal, and do not add a flag to opt back into one. The cause guess is settled as layer-1-guaranteed plus cheap-only layers 2 and 3 with empty fallback; do not propose an expensive attribution pass.

RELATED CLOSED WORK (context, not dependencies): 409 advise_on_dirty_file_scope_at_admission (Class J), 669 integration_branch_admission_and_batch_worktree (origin of the whole-invocation gate), 739 authored_batch_preempts_next_batch_selection and 643 next_batch_suggestion_ignores_roadmap_ordering (authored-batch rendering in the suggester).

DONE WHEN: a dirty tree outside the state territory admits and dispatches, with one warning carrying per-path layer-1 classifications and whatever layers 2-3 cheaply yielded; every dispatch file from that invocation carries the named do-not-stage paths; an attributed writer produces a /meta suggestion naming its source-store path; off_integration_branch still refuses and now refuses before session mint; every batch-presenting surface agrees with the live verdict; an authored batch's rendered command equals its runnable command; and test-batch-admission-lib.sh plus test-orchestrate-cycle-plan.sh pin every fixture in (g).

WRITER SWEEP, MEASURED 2026-12-04 -- LAYER 2'S TABLE HAS EXACTLY ONE ENTRY TODAY. The sweep that established this, so the implementer neither re-runs it nor over-builds for it: (i) repo-level-declarations.md's declaration table carries exactly one key naming a tracked output directory outside the state territory -- slice_plan_dir; every other declaration is a read-only probe, gate, branch or mode. (ii) batch_admission_slice_plan_dir has exactly one producing consumer, git/commands/slice.md; its other three references are the resolver itself, its test, and the declaration doc. (iii) Every other agent-system write lands in one of three exempt places: under specs/ (inside the state territory), under .claude/ (a deploy artifact, excluded from git -- measured here via .git/info/exclude, not a repository .gitignore, which is itself worth noting since a per-repo check must not assume .gitignore), or committed by its own writer. git-snapshot.sh is the near-miss worth naming: its working-progress-{ts}.patch is deliberately NOT gitignored, per that script's own header, but it is written to specs/{NNN}_{SLUG}/ and is therefore exempt by location; its .git-snapshot-marker is separately gitignored.

CONSEQUENCE FOR (c) LAYER 2 AND (d): the known-writer table is a one-row static lookup, not a registry needing a maintenance process. Build it as such. It must still fail soft -- an unmatched path classifies at layer 1 and produces no suggestion -- because the table's value is that it stays correct when empty, not that it stays complete. Do not build a discovery mechanism, a writer-registration convention, or a lint that requires every writer to register.

---

### 752. Give ss_cmd_next a series-order fallback when no slice id matches a milestone id
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 750

**Description**: THE GAP. /slice STEP 4 explicitly admits a hand-authored plan whose slices are not one-per-milestone, in its own words, "whenever check passes". But ss_cmd_next (agent-system/extensions/git/scripts/slice-series.sh; the deployed copy reads at lines 1103-1135) walks roadmap_milestones in array order and tests `.slices[] | select(.id == $id)` against the milestone id LITERALLY. A plan whose slice ids are content names therefore passes check and then cannot be driven: next reports `NEXT <mid> declared=no state=-`, and /slice STEP 5's declared=no branch instructs the operator to stop without building. check passes; next cannot drive it. MEASURED ABSENT 2026-12-01: zero occurrences of "ss_cmd_next", "declared=no" or "milestone id" in the global TODO, so this is new surface, not a repair.

THE RESOLVED DESIGN DECISION, ruled by the operator 2026-12-01: the fallback triggers at DOCUMENT LEVEL -- only when NO slice id in the series document matches ANY open roadmap_milestones id. A milestone-keyed plan therefore keeps today's selection behaviour byte-identical; only a wholly content-keyed plan takes the new path. The per-milestone alternative (fall back whenever the specific milestone next would name has no matching slice) was considered and REJECTED, because it silently changes selection for a plan that mixes milestone-keyed and content-keyed ids. Do not implement the rejected reading.

MEASURED OBSERVATION that motivated it, from repository BimodalLogic on branch dev/m7-ladder-continuation against origin/main: 465 commits, 789 diff paths, 296 assignable after the standing specs/** holdback. A hand-authored 8-slice plan passed check clean (assigned=296 unassigned=0 in_two_slices=0) and then stalled at `NEXT M4 declared=no`. The milestone-derivation route was measured and is NOT a workaround for this case: of the eight open milestones (M4, M7, M12, M8, M9, M1, M10, M11) only M4 evaluates ready -- the rest refuse with member_partial_or_blocked or member_not_done -- so STEP 4's drafter would emit exactly ONE slice; M4's member file_scope union is 182 paths of which only 156 are on the branch, leaving 137 branch paths unassigned and 26 scope paths absent from the branch. The branch shape that forces the fallback (an accumulation spanning two CLOSED milestones plus two active ones) is ordinary, not pathological.

DONE WHEN: ss_cmd_next selects the first non-merged slice in series order when no slice id in the document matches any open roadmap_milestones id, leaving milestone-keyed selection byte-identical otherwise; /slice STEP 5's declared=no branch text is corrected, since it currently tells the operator that "a fresh STEP 4 draft is what continuing needs" -- an instruction that becomes wrong once the fallback exists; and scripts/tests/test-slice-series.sh covers BOTH the fallback path and the unchanged milestone-keyed path.

SCOPE DISCIPLINE -- MUST NOT: do not re-litigate the size bar, the over-bar advisory demotion, or the STEP 4 prompt arms. Those are owned by open records slice_coherence_governs_amendment and slice_preparation_task_offer respectively. This record owns one thing: the next-selection fallback and the STEP 5 text that documents it.

SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== BATCH NOTE ==

The declared dependency edge onto slice_recut_with_open_pull_request is a territory-serialization edge over an IDENTICAL file_scope, not a logical prerequisite. That record already carries exactly this kind of edge onto slice_preparation_task_offer, so the resulting chain serializes all three /slice code records on one write territory. They are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

---

### 751. Adaptive task orchestration in the core extension, for comparison with the SF-1 task engine
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 655

**Description**: Give the Claude Code agent system the counterpart of the adaptive task management being built into the SF-1 task engine, so the two can be compared on the same tasks. It is for comparison only: orchestration is moving to SF-1, so this is the smallest change that makes the comparison fair, not a product line. SPECIFICATION: `vision/decisions/adaptive-tasks.md` in the sf1-engine repository (/home/benjamin/Projects/Sapience/sf1-engine), written by that repository's task `adaptive_tasks_design_record`; this task does not start before that record exists, and no dependency edge can express that across repositories. WHAT, each as that record rules it: (1) the next phase of a task chosen by one policy function in `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`, linear by default, with an adaptive policy selected by one named switch that is off by default; (2) the postflight in `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` reading an optional `next` proposal from the return metadata and the plan disposing of it against a budget and a depth bound, generalising the existing `needs_research` verdict; (3) `done_when` on a task and a deliver transition in `agent-system/extensions/core/scripts/update-task-status.sh`, with the fields added to `agent-system/extensions/core/context/schemas/state-schema.json`; (4) a split that leaves the parent live, with dependency edges onto its children, in place of what `agent-system/extensions/core/context/patterns/task-expand-mode.md` and `agent-system/extensions/core/skills/skill-spawn/SKILL.md` do to a parent, nothing new writing `expanded`; (5) the status values, the state fields and the task-directory formats staying as the shared contract of the sf1-engine record requires, so a task started on either harness finishes on the other. Edits go to the source store only; `.claude/` is regenerated. DONE WHEN: with the switch off every existing orchestration suite passes unchanged; with it on, a task that researches twice before planning, a task that delivers a report with no implement dispatch, and a split parent that delivers after its children each run end to end; a task that depends on a split parent waits instead of being handed to a person; and a state file written here under the switch is read and rewritten by the SF-1 kernel with no field lost.

---

### 750. Define re-cutting a slice that already has an open pull request
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 748

**Description**: Reslicing is often in order while pull requests are still open. MOST OF THIS IS ALREADY BUILT AND MUST NOT BE REBUILT: slices[].state covers proposed/built/pushed/open/merged; a content-based merged test recognises a squash merge; ss_resolve_unmerged_base resolves a base among unmerged declared dependencies; the derived base is re-derived when a dependency merges; a "continue <series_id>: n of m merged" resume path exists; and a stale plan already prints "Stale plan: re-run /slice --plan to update it before continuing." THE GAP is the open-pull-request case: what happens to a slice already in state "open" when --plan re-cuts the series so that slice's path set changes or it ceases to exist. DONE WHEN: the disposition is defined and implemented -- whether an open slice can be re-cut at all, what the operator is told when a re-cut would invalidate an open pull request, and how the already-merged prefix stays excluded from a fresh cut without being re-reviewed; and the suite covers it. CONSTRAINT: /slice must not close, reopen, or push to a pull request itself; every forge action remains the operator's, per the push and PR prohibition. SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== GROUNDING ALREADY ESTABLISHED -- DO NOT RE-DERIVE ==

The three originally reported defects (hub-file fusion, order_cycle misdiagnosis, closed-milestone selection) were all properties of review-stack-prepare.sh, which has been DELETED OUTRIGHT from the source store; the copy that produced those measurements is a stale deploy artifact in another repository dated 2026-11-25. The current builder (agent-system/extensions/git/scripts/slice-series.sh) has ZERO occurrences of union-find or shared_paths grouping. Do not reintroduce or repair any of that.

== BATCH NOTE ==

This record shares write territory with the sibling record slice_preparation_task_offer (agent-system/extensions/git/commands/slice.md and scripts/tests/test-slice-series.sh). The declared dependency edge onto it is a territory-serialization edge, not a logical prerequisite: the two are batch candidates for a single /orchestrate invocation, serialized rather than excluded.

---

### 749. Record that coherence governs slice boundaries and size is descriptive
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: Task 747

**Description**: The operator ruled 2026-12-01 that slice boundaries are governed by natural coherence boundaries, and that the size bar is descriptive reporting only, never a gate: a coherent unit is never split to get under it, and an over-bar slice is not a defect. THE MECHANISM IS ALREADY ADVISORY AND THIS RECORD MUST NOT RE-LITIGATE IT: the over-bar-without-reason condition has already been demoted from a refusal to an advisory, commands/slice.md line 325 states that an over-bar slice is never a reason check or build refuses, and the interactive approve / adjust bar / revise / cancel sign-off is already built at STEP 4 recording a replaced bar as "chosen at prompt". What is unrecorded is the CRITERION: the decision record still frames the bar as the governing test with a recorded-reason escape, rather than as a report subordinate to coherence. DONE WHEN: a dated cross-document amendment note is applied to the size-bar decision in specs/decisions/slice-command-one-path-to-review.md stating the coherence-governs criterion -- an amendment note on the decision the record OWNS, never a competing record and never page-level version language; and task 655 (branch_aware_orchestration_and_squash_landing), which consumes the bar-as-refusal semantics, is reconciled with the amended criterion. The separate requirement that no slice absorb unrelated work still binds in full: relaxing size is not a licence to fuse.

NOTE FOR THE PLANNER: task 655 should gain a dependency edge onto THIS task rather than the reverse, since the criterion must land before 655 consumes it. That edge is therefore NOT declared as a dependency of this record.

---

### 748. Offer to create a preparation task from /slice
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None
- **Research**: [748_slice_preparation_task_offer/reports/01_slice-preparation-task-offer.md]
- **Plan**: [748_slice_preparation_task_offer/plans/01_slice-preparation-task-offer.md]
- **Summary**: [748_slice_preparation_task_offer/summaries/01_slice-preparation-task-offer-summary.md]

**Description**: When /slice determines that preparation is required before a reviewable series can be cut, it must OFFER to create a task for the user to research and prepare the slice, rather than stopping at a refusal or emitting a series the user then has to repair by hand. MEASURED ABSENT 2026-12-01: agent-system/extensions/git/commands/slice.md has zero occurrences of any create-a-task path (searched for "create a task", "/task", "preparation", "prepare"), so this is new surface, not a repair. The offer belongs in the existing STEP 4 prompt family, which already offers approve / adjust bar / revise / cancel and already records a replaced bar as "chosen at prompt"; add the task-creation arm alongside those rather than introducing a separate prompt. /slice is user-only, so the offer is always a prompt and the created task is an ordinary task: /slice never creates one on its own initiative and never dispatches work. DONE WHEN: the trigger conditions for "preparation required" are defined and implemented; the new prompt arm exists alongside the four existing arms; the created task's description is specified to carry enough series state that the preparation work is actionable without re-deriving it; and the suite covers the new arm. SOURCE STORE IS THE EDIT TARGET: resolve .extensions.git.source_dir and edit there; never hand-author under any .claude/** deploy tree, and redeploy afterwards under the bounded-wait idiom.

== WHY THIS SET AND NOT MORE (GROUNDING ALREADY ESTABLISHED -- DO NOT RE-DERIVE) ==

The originating request was to redesign /slice to fix hub-file fusion, order_cycle misdiagnosis and closed-milestone selection. Grounding established that ALL THREE were properties of review-stack-prepare.sh, which the closed record git_extension_extraction's successor work DELETED OUTRIGHT from the source store; the copy that produced those measurements is a stale deploy artifact in another repository dated 2026-11-25. The current builder (agent-system/extensions/git/scripts/slice-series.sh) has ZERO occurrences of union-find or shared_paths grouping. The over-bar refusal is already demoted to an advisory, and the interactive size sign-off already exists at STEP 4. Partly-merged-stack handling already exists (slices[].state, content-based merged test, ss_resolve_unmerged_base, base re-derivation on dependency merge, the continue-series resume path, the stale-plan prompt). None of that is to be rebuilt.

---

### 747. Bash-to-TypeScript port pipeline: study the sf1-engine port, design the translation extension, emit the work as a task batch
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: extensions
- **Dependencies**: None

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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None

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

### 731. Add a which-key keymap under the `<leader>a` Sapience group that toggles the current repository's Sapience capture on or off.
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: sapience
- **Dependencies**: Task 730
- **Research**: [731_sapience_capture_toggle_keymap/reports/01_sapience-capture-toggle-keymap.md]
- **Plan**: [731_sapience_capture_toggle_keymap/plans/01_sapience-capture-toggle-keymap.md]
- **Summary**: [lua/neotex/plugins/ai/sapience/init.lua]

**Description**: Edit target: `lua/neotex/` in this repository.

OWNER DECISIONS (settled, not open for research): (a) build the confirmation on the existing shared picker layer at `lua/neotex/plugins/ai/shared/picker/` — the layer `<C-CR>` drives via `ai-tool-picker.smart_toggle()` at `lua/neotex/config/keymaps.lua:294-316` — not a bare `vim.ui.select`; find the right entry point in that layer rather than assuming one. (b) Site it in the which-key `<leader>a` Sapience group, not as a top-level chord; leave `<C-CR>` unchanged. (c) It is a toggle, not an enable-only action: its purpose is re-enabling a repository that was added and later turned off, which only behaves predictably once the seed-if-absent change has landed — hence the dependency.

Requirements: (1) Resolve the repository root from the current buffer rather than the cwd (`vim.fs.root` or `git rev-parse --show-toplevel`); a buffer outside any repository is reported with no change made. (2) Read the exact-path entry for that root from `~/.sapience/config.json`'s `capture.projects` to show current state before prompting, distinguishing absent, disabled and enabled, and offer the opposite action. Use exact-path matching, matching the writer's own idempotence key, not the longest-prefix rule the read path uses. (3) Perform the change by shelling out to `sapience projects on|off <root>` asynchronously (`vim.system` or equivalent; never block the UI). Lua must never edit `~/.sapience/config.json` directly — the vendor CLI is the sole sanctioned writer, because that file is under a two-way sync with the app. (4) Surface exit status and output through the config's existing notification path, not `print()`; report plainly when the `sapience` binary is absent from PATH. (5) Surface, rather than work around, the hazard that the command must not run while an extraction holds `.run.lock`. (6) Pick a which-key letter that does not collide with an existing binding, with a descriptive label. (7) Carry test coverage in whatever pattern `lua/neotex/plugins/ai/sapience/` already uses (`init_spec.lua` exists there).

Done when the keymap reports the current state, toggles it via the vendor CLI on confirmation, reports the outcome, and does not fight the SessionStart hook.

---

### 730. Make the Sapience capture/activation coupling seed once instead of asserting forever, so the app panel and the local CLI become a genuine two-way pair.
- **Status**: [PARTIAL]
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Dependencies**: Task 669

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
- **Status**: [HOLD]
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

### 663. Resolve the extension loader's project_dir to the git toplevel and refuse a load rooted in a source store
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 583
- **Research**: [663_loader_project_dir_root_resolution/reports/01_project-dir-root-resolution.md]
- **Plan**: [663_loader_project_dir_root_resolution/plans/01_project-dir-root-resolution.md]
- **Summary**: [663_loader_project_dir_root_resolution/summaries/01_project-dir-root-resolution-summary.md]

**Description**: Resolve the extension loader's project_dir to the git toplevel instead of vim.fn.getcwd(), and refuse a load whose cwd resolves under an agent-system source store.

EDIT TARGET: lua/neotex/plugins/ai/shared/extensions/ (Neovim Lua, NOT .claude/** and NOT a source store -- the source-store/deploy boundary rule does not apply to this task).

THE DEFECT, MEASURED 2026-11-19. lua/neotex/plugins/ai/shared/extensions/init.lua resolves the load target as `project_dir = opts.project_dir or vim.fn.getcwd()` at four separate call sites (the load, unload, reload and resync-all entry points). lua/.../state.lua then appends config.root_state_file to it, so the load ledger is written to whatever directory Neovim happened to be sitting in. There is no git-root resolution and no guard that the cwd is a project root rather than a directory inside a source store.

THE OBSERVED CONSEQUENCE. A load run on 2026-11-12 at 01:03 local, one minute after a commit to the core manifest, wrote a 68KB ledger to agent-system/extensions/core/.claude-extensions.json -- a phantom recording 691 installed files at .claude/... paths relative to itself, with installed_dirs empty and no .claude/ tree ever created there. It sat untracked for a week. Its disposition is owned elsewhere and the file has since been deleted; what this task owns is the writer, so the next mis-rooted load does not recreate it.

WHY IT IS NOT MERELY UNTIDY. Two consumers resolve a ledger by a route that a nested copy can win. scripts/validate-artifact.sh's _cgs_find_repo_root walks UPWARD from the artifact's own directory to the first .claude-extensions.json, so for any path under agent-system/extensions/core/** it stops at the nested copy rather than the root. scripts/skill-base.sh's skill_get_extension_dir reads a bare cwd-relative ".claude-extensions.json", so anything invoked with cwd inside a source store sees only the extensions that copy lists. Both are fail-open and both were silent in this instance -- the upward walk because neither ledger carries a coupled_generated_surfaces key today, and the cwd-relative read because extension hooks are non-blocking by contract. Neither silence is a property to rely on: the first becomes a wrong answer the day that key is added to the root ledger, and the second already means every non-core extension's lifecycle hooks skip without a trace.

WHAT TO SETTLE IN RESEARCH, NOT HERE. (a) Whether project_dir should resolve via `git rev-parse --show-toplevel` from the cwd, or whether a refusal is the better behaviour when cwd is not already a project root -- the criterion is that a load must never write a ledger to a directory that is not the root of the tree being deployed into. (b) Whether a load into a legitimately non-git directory is a case that must keep working, which decides whether a git-toplevel resolution can be unconditional. (c) Whether the guard belongs in the four init.lua call sites or once inside state.lua's path construction, where every writer necessarily passes. (d) Whether unload and resync-all need the same treatment as load, given that an unload resolving to the wrong root would remove files from a tree it never deployed into.

VERIFICATION. A load invoked with cwd set to a directory inside agent-system/extensions/ either writes its ledger to the repository root or refuses outright, asserted against the filesystem rather than inferred from a return value; and a load invoked normally from the project root behaves exactly as it does today, with its ledger landing at the root and the same extension set recorded. The second half is the negative control and is required.

DONE WHEN. No load, unload, reload or resync path can write .claude-extensions.json to a directory that is not the root of the tree being deployed into; a mis-rooted invocation is visibly refused or correctly redirected rather than silently honoured; and a normal root-cwd load is demonstrably unchanged.

---

### 655. Declare generated paths so they collapse in review
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: orchestrator
- **Dependencies**: Task 513, Task 517, Task 553, Task 598, Task 654, Task 657, Task 688, Task 701, Task 717

**Description**: RE-GROUNDED 2026-11-24 ON THE /slice RULING. specs/decisions/slice-command-one-path-to-review.md gives this record's generated-path declaration a second consumer and overturns the ground it was last given ("Verdict on each open record", this record's row). A slice is a declared set of paths cut from the work-branch tip, and it is refused when it is over a size bar ("The size bar"). That bar counts added lines over the slice's paths, and "What is counted" in the same section excludes paths declared generated from the line count while still listing them. The declaration of generated paths is this record's. Until it exists every path counts toward the bar and the /slice proposal prompt says so, which makes the bar wrong, on the high side, in any repository that commits generated files: the ruling calls this a hard edge from the accuracy of the bar onto this record, not from the bar's existence.

So this record now serves two readers of one declaration: the review surface, where declared paths collapse, and the /slice line count, where they are excluded. Design the declaration so both read the same list. The count lives in the /slice script, in the place slice_bar_measurement_and_declaration leaves for an exclusion list; this record is ordered after that record and wires its declaration into that place, touching nothing else in the script. That edge is to be written by the foreground step in specs/698_slice_build_task_set/records/01_creation-runbook.md; until it has been run the predecessor may not exist, and the wiring half of this record waits on it while the declaration half does not.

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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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

---

### 640. Add a derived-percentage bug class to the census methodology standard
- **Effort**: 30 minutes
- **Status**: [NOT STARTED]
- **Task Type**: markdown
- **Topic**: agent-system
- **Dependencies**: None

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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476, Task 523, Task 586, Task 604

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

### 598. Provide a sanctioned in-dispatch remedy for a mechanically coupled pair path dropped by git-commit-scoped.sh's V10 containment guard
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 548, Task 553, Task 597

**Description**: META TASK. Source store resolved from .claude-extensions.json: /home/benjamin/.config/nvim/agent-system/extensions. All edits land there, never under .claude/**.

Measured in task 853 (citations: 853:iss_1794306406773_b3PFRR, 853:iss_1794306480665_1NQyk3). scripts/git-commit-scoped.sh's V10 containment guard drops any positive pathspec lying outside the dispatching task's declared file_scope and reports exit 7 when the commit otherwise succeeded. There is no sanctioned in-dispatch remedy for a MECHANICALLY COUPLED pair file - a path whose edit is REQUIRED by another edit the phase is making.

Concrete instance: a @[nolint unusedArguments] attribute requires a paired entry in scripts/nolint-attribute-allowlist.txt (enforced by scripts/check-module-invariants.sh C26), but that path was not in task 853's file_scope, so the guard dropped it. git-commit-scoped.sh has no --allow-out-of-scope flag (that flag belongs to scripts/git-snapshot.sh). The implementing agent landed the pair in a separate commit invoked WITHOUT --task rather than mutating state.json's file_scope from an implementation dispatch - a defensible workaround, but the required pairing then lands outside the task-scoped commit, so the commit no longer records the coupled change as part of the phase that necessitated it.

The structural reason no in-dispatch remedy exists: scripts/update-task-status.sh's --file-scope-add is RESTRICTED to operation=postflight with target_status in {research, plan, implement}, i.e. it fires AFTER the phase's commits. The widening surface and the moment the widening is needed are on opposite sides of the commit.

Design the remedy and state the rejected alternatives. Candidate shapes: (a) a narrow, audited coupled-path allowance in git-commit-scoped.sh keyed on a repo-declared pairing manifest (attribute -> allowlist, generated-artifact -> source), so V10 never drops a path the repository itself declares as coupled - this keeps the guard's refusal semantics intact for genuinely unrelated paths; (b) a pre-commit, in-dispatch file_scope widening path narrower than the full --file-scope-add surface, with its own stderr announcement in the shape of emit_file_scope_notice(); (c) leave the mechanism alone and discharge the problem entirely at plan-authoring time via the coupled-surface declaration obligation (the sibling task this one depends on), accepting a residual failure mode for pairings a plan could not foresee. Whichever is chosen, the no-sanctioned-remedy state must end: the dispatch-time guidance must name one procedure an implementing agent can follow without either widening the commit pathspec or mutating state.json mid-dispatch.

Coordinate with the plan-authoring declaration obligation landed by the task this one depends on: if that obligation makes coupled paths a plan-time declaration, remedy (a)'s manifest may be derivable from the plan's own Files to modify harvest (scripts/plan-file-scope-harvest.sh) rather than a second hand-maintained list.

PRIOR RECORDS -- decide explicitly, do not silently resurrect. `plan_contingency_file_scope_and_containment_drop` (#839, ABANDONED) owned the same V10-plus-harvest mechanism from a different trigger: a plan's declared Scope Hypothesis CONTINGENCY file, never harvested because `plan-file-scope-harvest.sh` deliberately reads only the `Files to modify` block (its own header states the exclusion outright). `git_commit_scoped_gate_refusal_diagnostic` (#845, ABANDONED) owned a narrow, message-only diagnostic defect in the same script and is NOT this record's subject. The coupled-PAIR-path trigger measured in task 853 is new residue on the mechanism #839 left unsettled; if that record's design question was abandoned as policy, settle this one the same way explicitly rather than by implementation.

EDIT TARGET, binding. Re-derive the source store rather than trusting any path quoted here: `source_dir` lives PER-EXTENSION at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level key -- a top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being absent. All seven loaded extensions resolve under /home/benjamin/.config/nvim/agent-system/extensions/<name>. Edit at the path mirroring the deployed one; a hand-authored file under .claude/** is silently wiped by the next regeneration.

NOT a repair of this repository's own gates. `.githooks/pre-commit`, `scripts/typst-sync-check.sh`, `scripts/check-module-invariants.sh`, `scripts/nolint-attribute-allowlist.txt`, `typst/generated/status.typ` and the generated README inventory blocks are correct as they stand; do not edit them. The subject is agent-system guidance and mechanism only.
=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository on 2026-11-11, under the ruling that all meta records
live in this repository, following context/patterns/cross-repo-task-migration.md. The description
above was copied programmatically, not retyped: every iss_* id, line number and enumerated
sub-fault is as authored.

CITATION RESOLVABILITY (procedure step 3). Approach used uniformly across this migration:
REPOSITORY-QUALIFIED ABSOLUTE PATHS. Every citation of the form NNN:iss_* above resolves in the
source repository only, at:
  /home/benjamin/Projects/BimodalLogic/specs/{NNN}_{slug}/issues.jsonl
Read any bare task number in the text above as a pointer into that repository's numbering space,
never this one's. The cited logs were verified present at migration time.

FILE SCOPE (procedure step 7). The scope declares source-store paths only, matching this
repository's house style. The source record declared them as absolute ~/.config/nvim/agent-system
paths; they are relativized here because agent-system/** is a real path in this repository's tree,
which is what this repository's own overlap gate runs over. A consequence of the move, not a
correction.

DEPENDENCY EDGES (procedure step 8), AND A STALE PREMISE CORRECTED. The source record's edge on
coupled_generated_surfaces_in_plan_authoring is a both-ends-move edge: that record migrated in the
same sweep and the edge is remapped to its new number here.

A PREMISE IN THE TEXT ABOVE IS STALE, AND THE CORRECTION CHANGES WHAT THIS RECORD OWES. The text
names plan_contingency_file_scope_and_containment_drop as "(#839, ABANDONED)" and
git_commit_scoped_gate_refusal_diagnostic as "(#845, ABANDONED)". Both statements were true of the
SOURCE repository and are FALSE here: both records were themselves migrated into this repository
earlier and are LIVE, status not_started. The first is the serious one. This record reasons that
the V10-plus-harvest mechanism was "left unsettled" by an abandoned record and that its own
coupled-pair trigger is "new residue" on it -- but that record is open here, owns the same
git-commit-scoped.sh V10 containment guard and the same plan-file-scope-harvest.sh contract, and
its own item 2 is "the same drop firing on a file class no plan phase would ever name," which is
arguably the general form of this record's coupled-pair trigger. An edge onto it has therefore been
added, and the two must be planned together rather than separately: do not settle this record's
design question without reading that one, and do not implement either as though the mechanism had
no live owner. Whether this record should be absorbed into it outright is left open deliberately
and is the first thing to decide at planning time; it was NOT settled during migration, because the
migration procedure forbids amending an absorbing record mid-dispatch. The second reference needs
no action beyond the status correction: this record already rules that record out as "NOT this
record's subject," and that ruling stands independently of its status.

---

### 596. Separate generator-written files from hand-edited read-only scope declarations
- **Effort**: medium
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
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
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 476, Task 776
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

### 583. Add a settings-defaults surface to the agent system loader picker
- **Status**: [COMPLETED]
- **Task Type**: neovim
- **Topic**: neovim
- **Dependencies**: Task 369, Task 563
- **Research**: [583_loader_settings_defaults_surface/reports/02_governed-defaults-picker-decisions.md]
- **Plan**: [583_loader_settings_defaults_surface/plans/02_governed-defaults-picker.md]
- **Summary**: [583_loader_settings_defaults_surface/summaries/02_governed-defaults-picker-summary.md]

**Description**: GOAL. Extend the `<leader>al` agent system loader picker so it is the single control surface for
agent-system-governed session defaults -- not only which extensions are loaded, but the default
model, the output style, and any other settings key where a single correct value exists. The
source store in this repository stays the authoritative definition; the picker becomes the way to
read and change it, and a load/resync is what applies it.

INTENT, in the operator's words: keep all agent system maintenance consolidated in this
repository rather than split between here and a separately-maintained global settings file.

EDIT TARGETS SPAN TWO TREES, and the boundary rule differs between them:
- `lua/neotex/plugins/ai/**` is ordinary tracked Neovim configuration in this repository. Edit it
  directly; `rules/source-store-deploy-boundary.md` does NOT apply to it.
- `agent-system/extensions/core/**` IS the source store. Never hand-author under a deployed
  `.claude/**` tree, which is a gitignored disposable artifact regenerated from it. Resolve with
  `jq -r '.extensions.core.source_dir' .claude-extensions.json`. REDEPLOY afterwards.

=== WHAT ALREADY EXISTS (verified; do not rebuild it) ===

The enforcement half of this feature has already landed and is working. A per-key carve-out from
the install-once guard re-asserts declared keys from the source-store template into an existing
deployed settings file on every load:
- `AUTHORITATIVE_ROOT_FILE_KEYS` in `lua/neotex/plugins/ai/shared/extensions/loader.lua`,
  currently `{["settings.local.json"] = {"outputStyle"}}`.
- `reconcile_authoritative_keys()` in the same file, wired into the install-once skip branch of
  `copy_category` and declared on the `root_files` descriptor as `authoritative_keys`.
- `outputStyle` is `"Concise"` in `agent-system/extensions/core/root-files/settings.local.json`
  and in all 11 deployed repos that carry the file.

So the mechanism to APPLY a governed default exists. What does not exist is a UI to see or change
one, and a considered answer to which keys belong under governance.

=== WHAT THIS RECORD OWES ===

1. A picker surface for governed defaults. Model it on the existing special-entry pattern in
   `display/entries.lua` (`[Reload All]`, `[Regenerate]`, `[Global Update]`: `entry_type =
   "special"`, an `is_*` flag, a `display` line, and a `detail` block whose first line states
   destructiveness), with its action wired in `picker/init.lua` beside those entries' handlers.
   Research owns the shape: one `[Defaults]` entry opening a submenu, one entry per governed key,
   or a heading-grouped section listing each key with its current value.

2. A decision on where the governed-key list lives. It is currently a hardcoded Lua table. For
   the picker to present keys with labels, allowed values and help text, that table likely needs
   to become data -- a manifest block in `agent-system/extensions/core/manifest.json`, or a
   dedicated source-store file -- so adding a governed key does not require editing Lua. Weigh
   that against the existing precedent that `INSTALL_ONCE_ROOT_FILES` is also a hardcoded table.

3. Per-key allowed values and validation. `outputStyle` and `model` are closed sets in practice;
   an invalid value fails silently at session start, which is the failure mode to prevent. Decide
   whether the picker offers a fixed choice list per key and where that list is declared.

4. A ruling on which keys to govern. This is the load-bearing judgement, because every key added
   removes protection the install-once guard exists to provide. Evidence is in this record's seed
   report; the short version:
   - `model` -- RECOMMENDED. Measured drift: `protocol` pins a stale
     `claude-opus-4-5-20251101`, two repos have no key, the rest say `opus`.
   - `enableAllProjectMcpServers` -- RECOMMENDED. Binary policy, absent in one repo.
   - `enabledMcpjsonServers` -- optional; already uniform, so no drift to repair.
   - `permissions` -- MUST NOT be governed. Per-repo accumulated approvals range from 1 to 68
     entries against a 46-entry template; governing it would delete real grants. This is the
     single most important non-goal in this record.

5. Propagation scope, and its honest limits. `[Reload All]` and `[Regenerate]` are current-repo
   only; `[Global Update]` iterates the repo registry. A defaults change therefore reaches other
   repos only on their next load, or through `[Global Update]`. Note the open
   registry-enumeration record this one declares an edge on: that registry is measured unusable
   as a deploy-enumeration source, so do not promise reliable cross-repo propagation until it is
   repaired. State the limitation in the picker's `detail` text rather than implying global reach.

6. Interaction with `manager.wipe`. `[Regenerate]` snapshots and restores `settings.local.json`
   across the wipe. Confirm a governed key is reconciled rather than restored to its pre-wipe
   value, or the destructive path will silently undo a defaults change.

=== EXPLICIT NON-GOALS ===

- Governing anything in the user-global `~/.claude/settings.json`. That file is declaratively
  owned by Home Manager (`~/.dotfiles/config/claude/settings.json`), which force-restores `env`,
  `hooks`, `model`, `permissions` and `statusLine` on every switch. Writing those keys from this
  picker would be reverted on the next rebuild, and the keys that genuinely must stay global --
  process-level `env`, the systemd sleep-inhibitor and Sapience hooks, `statusLine`, `editorMode`
  -- are out of scope by design, not by omission. See the seed report's layer analysis.
- Removing the non-enforced global keys' live-editability. `editorMode`, the voice and
  notification toggles and similar are deliberately left editable via `/config` so interactive
  changes survive rebuilds; do not move them under source-store governance.
- Changing `permissions` handling anywhere.
- Any change to the `--dangerously-skip-permissions` flag in the loader's command string.

=== RELATIONSHIP TO THE OPEN OUTPUT-STYLE RECORD ===

The backlog audit returned `superset-of-open` against the concise-output-style record on the
shared template path, and that verdict is correct: this record subsumes it. That record's
concrete deliverable (a concise output style applied by default) has already landed via the
mechanism described above, and its original research questions about authoring a custom style
are moot because `Concise` turned out to be a valid built-in. Dispose of it -- abandon it citing
this record, or narrow it to the one piece still outstanding -- rather than running both.

=== VERIFICATION ===

- Changing a governed key in the source store and invoking the picker's reload applies it to the
  current repo, with no other key in the target settings file altered.
- A hand-edited non-governed key in a deployed `settings.local.json` survives the operation.
- An invalid value is rejected at selection time rather than written and failing at session start.
- The destructive regenerate path leaves a governed key at the governed value.
- Existing loader behavior for extensions is unchanged; the extension toggle path is untouched.

---

### 576. Record the Lean verification-tier gate-naming rule, the Constraints-consumed marker duty, and the build-guard replay window
- **Status**: [NOT STARTED]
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
- **Topic**: core-agent-system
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
- **Status**: [NOT STARTED]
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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 492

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

### 553. Name the typst-sync gate as the cause when git-commit-scoped.sh reports a refused commit
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 536, Task 548

**Description**: META TASK. ONE defect, ONE record: when `git-commit-scoped.sh`'s commit attempt is refused by
this repository's typst-sync pre-commit gate, the script's own caller-facing verdict misnames the
cause as the V8 silent-staging-drop defect and calls the refusal "non-blocking", naming neither
the gate that refused nor the remedy that clears it. The deliverable is the DIAGNOSTIC MESSAGE
ONLY.

EDIT TARGET, binding. Per `rules/source-store-deploy-boundary.md` this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file landing under `.claude/**` is silently wiped by the next regeneration -- the edit appears to
succeed and has no lasting effect. Make every edit under the source store at the path mirroring
the deployed `.claude/scripts/git-commit-scoped.sh`. RE-DERIVE the store rather than trusting
this note, but know what re-derivation currently yields: `source_dir` lives PER-EXTENSION at
`.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a top-level
key. A top-level `jq -r '.source_dir'` returns null and must NOT be read as the key being
absent. Re-derive with:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`, so the edit
target is `agent-system/extensions/core/scripts/git-commit-scoped.sh`. The owning extension is
`core`, not `typst` and not `lean`: the file to change is the commit wrapper, not the gate. If
`source_dir` is absent or its path does not exist when this task runs, record that as an
observation of its own rather than silently hand-authoring under `.claude/**`.

=== THE DEFECT AS OBSERVED ===

MEASURED {task 838, entry_id iss_1793728724405_1fBgOG} (class `gate collision`, severity
`costly`, resolution open). A commit touching `FormalSystem/**/*.lean` is refused by the
typst-sync pre-commit gate unless the same commit also carries a regenerated
`typst/generated/status.typ`, whose theorem and line counts are derived from the Lean tree.
`git-commit-scoped.sh` surfaced this as a "PARTIAL commit" report rather than naming the gate as
the cause.

COST, which is why this is filed rather than absorbed. It recurred at EVERY phase of that
implementation run, and each recurrence cost a diagnosis cycle -- the operator had to re-derive
the same cause from the same misleading text repeatedly. One recurrence additionally provoked a
reproduction probe that committed `README.md` under the placeholder message `x` (commit
`947dd9e8d`); the amend that would have folded it into the phase commit was refused by the
history-rewrite guard because a concurrent writer was live, so that commit remains in history.
That stray commit is a consequence of the misdiagnosis, not a separate defect, and it is NOT in
scope here: do not attempt to rewrite history to remove it.

THE REMEDY THAT ACTUALLY WORKED, each time, and the text the new message must carry:

  bash scripts/typst-sync-check.sh --fix
  # then add typst/generated/status.typ to the commit pathspec

=== MECHANISM -- VERIFIED BY SOURCE READING, NOT YET REPRODUCED END-TO-END ===

The following is a reading of the deployed script at the time this record was written. Confirm it
against the source store before acting, and confirm the end-to-end shape by actually driving a
refusal; the claims below are code-path reasoning plus the measured symptom, not a reproduction.

(1) `commit_output=$(git commit -m "$full_message" -- "${pathspecs[@]}" 2>&1)` captures the
    hook's stderr, and `echo "$commit_output"` later emits it on STDOUT. The gate's own text is
    therefore present but buried mid-stream, below the script's own authoritative-sounding
    stderr lines.

(2) The V8 post-commit integrity gate runs UNCONDITIONALLY, regardless of `commit_exit` -- its
    own header comment says so. When the hook refuses, no commit is created, so every
    V8-snapshotted path compares as `absent from HEAD` (or as differing content), V8's mismatch
    array is non-empty, and it prints on stderr: "ERROR: git-commit-scoped.sh detected a PARTIAL
    commit -- one or more named positive pathspecs did not land in HEAD as intended (Verified
    Finding V8). This is the silent-staging-drop defect: ...". That attribution is WRONG for this
    shape. Nothing was silently dropped; a gate refused the whole commit.

(3) `if [ "$commit_exit" -ne 0 ]; then echo "NOTE: Nothing to commit or git commit failed
    (non-blocking)" >&2; fi` then characterizes a HARD gate refusal as non-blocking, which
    invites exactly the wrong response -- proceeding as though nothing is owed.

(4) THE EXIT CODE IS ALREADY CORRECT AND MUST NOT CHANGE. V8's dedicated `exit 5` is guarded by
    `[ "$commit_exit" -eq 0 ]`, so it does NOT fire on a refusal; the script falls through to
    `exit "$commit_exit"`, which is git's own nonzero code. The defect is PURELY TEXTUAL. A fix
    that alters exit codes has exceeded its scope.

WHERE THE GATE LIVES, as durable anchors the new message may name. `core.hooksPath` is
`.githooks`, so the gate is `.githooks/pre-commit`; it invokes
`scripts/typst-sync-check.sh --counts-only`, fires only when the staged set touches a `.lean`
path, and is blocking rather than auto-regenerating. Its own text already names the remedy
(`lake build && bash scripts/typst-sync-check.sh --fix && git add typst/generated/status.typ`).
The gate is NOT broken and must not be edited by this task -- the hook's diagnosis is correct; it
is the wrapper's verdict on top of it that is wrong.

=== THE DESIGN QUESTION TO SETTLE, NOT A PARSER TO PATCH ===

`git-commit-scoped.sh` is deployed into repositories that do not have a typst gate, so the fix
must NOT hard-code one repository's hook. Research must settle which of these the change is, and
say why:

  (a) Detect the refusal class generically -- a nonzero `commit_exit` whose `commit_output`
      indicates a pre-commit hook refusal rather than an empty diff -- and reframe BOTH the V8
      ERROR and the "non-blocking" NOTE for that shape, re-emitting the hook's own captured text
      as the authoritative cause instead of burying it. This generalizes to every hook in every
      deploy and names no repository-specific path in the script.
  (b) Additionally pattern-match the typst-sync gate specifically to name `--fix` and the
      `status.typ` pathspec in the wrapper's own words.

(a) is the structurally sound half and is likely sufficient on its own, since the hook already
prints the remedy and (a) promotes that text rather than paraphrasing it. Prefer (a); adopt (b)
only if research shows the hook's text does not in fact reach the caller, and if it does, keep
any repository-specific knowledge out of the script body. The minimum acceptable outcome is that
a reader of the script's output can tell a gate refusal from a staging drop WITHOUT re-reading
the script.

=== TERRITORY -- WHY THIS DEPENDS ON THE CONTINGENCY/CONTAINMENT RECORD ===

Open record #839 (`plan_contingency_file_scope_and_containment_drop`, not_started) already claims
`agent-system/extensions/core/scripts/git-commit-scoped.sh` AND
`agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` in its `file_scope` --
both of this record's files. The two changes are INDEPENDENT in substance: #839 settles the V10
containment guard and the `plan-file-scope-harvest.sh` contract, which is a different code path
from the post-commit reporting block changed here. Neither subsumes the other and neither should
be closed as a duplicate of the other.

They are nonetheless the same file with no mechanism to serialize them, which `.claude/CLAUDE.md`'s
batching guardrail names as a reason to sequence rather than exclude. The edge runs #839 -> this
record, with #839 first, because #839 is the structural change that may itself move the reporting
block this record edits, and because #839 must settle a design question before its own code lands.
Applying the smaller message change on top of the settled structure is strictly cheaper than the
reverse. If #839 is abandoned or descoped away from `git-commit-scoped.sh`, this record becomes
independent and the edge may be dropped.

=== SCOPE BOUNDARY -- THREE THINGS DELIBERATELY EXCLUDED ===

(1) THE PLAN-AUTHORING HALF IS ALREADY OWNED ELSEWHERE. Open record #785
    (`lean_plan_gate_collision_authoring_guidance`, not_started) owns the gate-collision facts a
    Lean implementation plan must anticipate BEFORE a criterion is written -- including this
    exact typst-sync surface, its `--fix` remedy, and the pre-commit-versus-later-verification
    asymmetry. Its `file_scope` is entirely within the lean extension and does not overlap this
    record. DO NOT write plan-authoring guidance here and DO NOT duplicate #785. It is named as
    related context only: a reader who wants "how should a plan have avoided this" goes there,
    while this record answers only "what should the script have said when it happened".

(2) The stray `947dd9e8d` commit and the history-rewrite guard refusal described above are
    consequences, not deliverables. No history rewrite.

(3) Two further findings from the same run were considered for this channel and DELIBERATELY
    EXCLUDED by the user's choice. They are NOT in scope and no task is to be created for them:
    the Scope-Hypothesis inventory-consumer miscount, and the non-importable prototype file under
    `specs/**`.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its contents -- including any new message string --
must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and
no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The
script names (`typst-sync-check.sh`, `git-commit-scoped.sh`), the flag spellings
(`--counts-only`, `--fix`), the generated path `typst/generated/status.typ`, the hook path
`.githooks/pre-commit` and the existing finding labels (V6, V8, V10) are durable anchors and may
be cited freely. The originating task number, the issue entry_id, the adjacent record numbers
above and the `947dd9e8d` sha may NOT appear in the script or in any deliverable prose -- they
live in this record only.

=== ACCEPTANCE ===

(1) A pre-commit-hook refusal no longer produces the V8 "PARTIAL commit ... silent-staging-drop
    defect" ERROR as its cause attribution, and the V8 ERROR still fires unchanged for the shape
    it genuinely owns (a commit that WAS created and still dropped a named path).
(2) The "non-blocking" characterization no longer applies to a hard gate refusal.
(3) The hook's own text reaches the caller as the authoritative cause, not buried below the
    script's own stderr lines.
(4) The remedy is recoverable from the output without re-reading the script.
(5) No exit code changes: a hook refusal still exits with git's own nonzero code via
    `exit "$commit_exit"`, and the dedicated codes 4/5/6/7 keep their existing guards and
    precedence.
(6) No repository-specific hook knowledge is hard-coded into the script, or if any is, the
    research record states why (a) alone was insufficient.
(7) `scripts/tests/test-git-commit-scoped.sh` covers the refusal shape, asserting on the new text
    AND on the preserved exit code.
(8) The typst gate itself (`.githooks/pre-commit`, `scripts/typst-sync-check.sh`,
    `typst/generated/status.typ`) is unmodified.
(9) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.

=== PROVENANCE ===

Raised during orchestration of the two-sided open-core pin-free pigeonhole record (task 838) and
approved at the orchestrate-lead level as an agent-system change request, dispatched through the
conclusion stage's agent-system channel. Originating entry:
`specs/838_two_sided_open_core_pin_free_pigeonhole/issues.jsonl`, entry_id
`iss_1793728724405_1fBgOG`. The user was shown this finding with its citation, together with the
two findings listed as excluded above, and chose this one alone for this channel.

CROSS-REPO SITING NOTE. This record is filed in the BimodalLogic task space while its edit target
resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate,
previously-approved condition #785 carries and documents at length: the record sits beside the run
that measured it. A migrator should treat it as a deliberate choice rather than an authoring slip,
and should read #785's own cross-repo siting note for the three adjacent source-store records that
bear on it. No dependency edge can express that coordination, because those records live in a
different repository's task space.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #845 (project_name `git_commit_scoped_gate_refusal_diagnostic`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #838 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.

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

### 548. Harvest a plan's declared contingency files into file_scope, and stop the containment drop from losing a legitimately-modified file
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 536

**Description**: META TASK. TWO defects, ONE record, because they are one mechanism: `git-commit-scoped.sh`'s
V10 containment guard drops any pathspec the dispatching task's declared `file_scope` does not
contain, and `file_scope` is computed by `plan-file-scope-harvest.sh` from the per-phase
`Files to modify` lists and nothing else. Item 1 is the harvesting gap that produced an
uncontained path; item 2 is the same drop firing on a file class no plan phase would ever name.
They share the V10 effective-scope computation and the harvest contract, which the batching
guardrail in `.claude/CLAUDE.md` names as a reason to batch rather than separate.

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

=== ITEM 1 -- A PLAN'S DECLARED CONTINGENCY FILE IS NEVER HARVESTED ===

MEASURED {task 836, entry_id iss_1793680230317_j91ffI}. A plan declared a Scope Hypothesis
contingency -- move the type lemmas to `LadderPumpType.lean` once `LadderPump.lean` passes 1,000
lines. The implementation took that contingency. `git-commit-scoped.sh` then dropped
`FormalSystem/Metalogic/Decidability/RaySummary/LadderPumpType.lean` from the commit pathspec as
not contained in that task's declared `file_scope`, and the split had to be reverted (commit
`54ba68cc4`). That is real rework caused by a harvesting gap, not by a bad implementation
decision.

THE EXCLUSION IS DELIBERATE AND DOCUMENTED, NOT AN OVERSIGHT. `plan-file-scope-harvest.sh`'s own
header grammar states it outright: "`**Scope Hypothesis**:` is deliberately never treated as a
second harvest source (see plan-format.md's 'Counts-are-hypotheses obligation'
cross-reference) -- only the `Files to modify` block above is read." So this record must SETTLE a
design question, not patch a parser. The two candidate resolutions:

  (a) Scope Hypothesis contingency paths become a second harvest source, and the
      counts-are-hypotheses rationale is amended to say why a contingency PATH is not a
      contingency COUNT.
  (b) `plan-format.md` gains an authoring obligation: a Scope Hypothesis that names a file must
      also list that file in the owning phase's `Files to modify`. The harvester already supports
      this with no code change -- the same header records that it "never stats, resolves, or
      filesystem-validates a harvested path" precisely so that "a path a plan names for a file it
      will CREATE is exactly what must be harvested, not filtered out."

Pick one, implement it, and record the rejected alternative on its own merits.

=== ITEM 2 -- THE SAME DROP, ON A FILE NO PHASE WOULD NAME ===

MEASURED {task 836, entry_id iss_1793678719709_NIgfxx} and {task 836, entry_id
iss_1793679130246_5z9d25}. `git-commit-scoped.sh` dropped `scripts/nolints.json` from a commit
pathspec twice in the same session, for the same containment reason. That file holds four
`unusedArguments` exemption rows for hypotheses the task's pinned Goal signatures carry but their
proofs do not read -- a legitimate, intended modification that no per-phase `Files to modify`
list would plausibly have anticipated.

CURRENT STATE, verify before acting: the file was still uncommitted in the working tree at
`/home/benjamin/Projects/BimodalLogic/scripts/nolints.json` when this record was created
(`git status --short scripts/nolints.json` reported ` M`). Committing it is NOT this record's
deliverable and must not be done under a record scoped as a source-store change. If it is still
uncommitted when this task runs, raise it rather than committing it.

=== THE TWO DECISIONS THIS RECORD OWES ===

Both were named explicitly in the originating change request and both must be answered, with the
rejected option recorded:

  1. Should V10's drop-and-warn posture additionally surface an explicit `proposed_file_scope`
     follow-up rather than only warning? Today a V10 drop produces a WARN textually distinct from
     the other drop classes, an entry in the dedicated `containment_dropped` ledger, and one
     non-fatal `issue-record.sh --class "scope excursion"` call -- which is exactly how the three
     citations above exist at all. The warning is therefore working as designed; the question is
     whether a warning is a sufficient terminus for a drop that silently changes what a commit
     contains.
  2. Should a lint-ledger file like `scripts/nolints.json` belong in a default-permitted scope?
     Note that V10's effective scope is ALREADY wider than the bare declared array: it admits the
     task's own resolved directory, the two fixed literals `specs/TODO.md` and `specs/state.json`,
     and every declared derived-output prefix from `lib/derived-artifact-probe-lib.sh`'s
     `derived_probe_output_prefixes`. So this is a question about extending an existing widening
     mechanism, not about inventing one.

=== CONSTRAINTS ===

NOT a data-repair record. V10's unconditional fail-open posture (on a missing `--task`, a missing
state entry, a malformed `file_scope`, or any internal resolution error), its `issue-record.sh`
call, and the derived-output widening are all correct as they stand. Do NOT weaken V10 into a
refusal: its documented posture is drop-and-warn, never refuse, and the exit-7 observability path
depends on the commit still succeeding. Do not disturb V6's partial-drop gate or V9's
out-of-repository classification; both share the `dropped_pathspecs` ledger with V10 by design and
the header explains why each keeps its own separate array.

VERIFICATION: extend `tests/test-plan-file-scope-harvest.sh` and `tests/test-git-commit-scoped.sh`
rather than replacing them. A regression case reproducing the LadderPumpType drop from a plan
fixture is the minimum bar for item 1.

=== ADDED EVIDENCE (2026-11-05): SEVEN MORE DROPS, PLUS A NAMED REMEDY FOR ITEM 2 ===

ITEM 2 CONFIRMED AT SCALE, WITH A CONSEQUENCE. In one task's implement phase,
`git-commit-scoped.sh --task 856` dropped FIVE pathspecs as not contained in that task's declared
`file_scope`, in a single commit attempt:
  - `scripts/module-invariants-allowlist.txt` -- the C5 gate repair, WITHOUT WHICH THE BARE
    `check-module-invariants.sh` GATE STAYS RED. This is the one that matters: the dropped path
    was not cosmetic, it was the fix for a gate the repository depends on.
  - `FormalSystem/Semantics/README.md`, `FormalSystem/StarLanguage/README.md`,
    `docs/ARCHITECTURE.md`, `docs/development/MODULE_ORGANIZATION.md` -- four semantic-only prose
    corrections produced by a grep the plan itself mandated re-running.
Individually logged as iss_1793896677444_Gi5Aya, iss_1793903419765_Hn0bP8,
iss_1793903419848_o9cxpo, iss_1793903419933_PKigiI, iss_1793903420012_frFQG8,
iss_1793903420105_WeIWvR and summarized in iss_1793903473205_8SeEjU, all in
specs/856_open_language_proof_system_and_soundness/issues.jsonl.

WHAT THE IMPLEMENTER DID INSTEAD, and why it is the wrong shape. Because the deployed script has
NO `--allow-out-of-scope` flag, and because the V10 containment guard is `--task` opt-in and
FAIL-OPEN when the scope array is empty, the five paths were committed in a SECOND commit with
`--task` omitted -- i.e. untagged, outside the containment contract entirely. The documented
fail-open path is being used as the routine escape hatch for legitimately-out-of-scope work. That
is strictly worse than an explicit, recorded override: the commit loses its task attribution and
the excursion leaves no trace in the commit itself.

NAMED REMEDY FOR ITEM 2, to be weighed rather than adopted uncritically: add an explicit
`--allow-out-of-scope` flag to `git-commit-scoped.sh` that keeps `--task` attribution, stages the
out-of-scope paths, and records the excursion (the issue log already has a `scope excursion`
class, and `--honest-index-rows` is precedent for a flag that changes what a commit asserts about
itself). The point is to make the honest path cheaper than the fail-open path.

ITEM 1 EXTENDED: TWO GENERATED SURFACES NO PLAN PHASE WILL EVER NAME. Every new `.lean` file in
this repository forces two generated surfaces, and the pre-commit gate stays red until both are
regenerated:
  - `typst/generated/status.typ`, regenerated by `scripts/typst-sync-check.sh --fix`;
  - the library root `FormalSystem.lean`, regenerated by `lake exe mk_all --lib FormalSystem`.
The second was absent from the task's declared `file_scope` and was silently dropped by the V10
containment guard on the first attempt; `file_scope` was patched by hand afterwards. Because
`plan-file-scope-harvest.sh` ALREADY auto-appends some companion paths, the fix is most likely an
EXTENSION of that existing mechanism -- a companion-surface rule keyed on "the phase touches any
`.lean` file" -- rather than a new mechanism. Confirm the existing auto-append set at research
time before designing a second one. Provenance: iss_1793896751357_yvMFdq in the same log.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #839 (project_name `plan_contingency_file_scope_and_containment_drop`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 11 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #836 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


=== ADDED EVIDENCE (2026-11-10): THREE MORE DROPS, IN THE CORE REPOSITORY, FROM A SEMANTIC OBLIGATION NO FILE-TYPE RULE CAN DERIVE ===

Source: conclusion stage (channel b) of an /orchestrate invocation, session sess_1794367153_fe56ab, user-approved at the lead level. The originating change request was audited against this backlog at creation time; NO separate record was created, because every direction it named is already owned (ownership map at the end of this block). The evidence is filed here instead.

CITATIONS -- specs/587_error_logging_contract_and_central_log/issues.jsonl, class "scope excursion", three firings in ONE task's implement phase:
  iss_1794370223132_3sfBaB -- agent-system/extensions/core/context/standards/orchestrator-runtime-files.md dropped from a phase commit pathspec (a runtime-file-pattern doc row the change obliged).
  iss_1794375709818_V6uFbt -- agent-system/extensions/core/context/config/orchestrator-context-budget.json dropped (an eager-load budget a new context file pushed over threshold).
  iss_1794375710170_CXRtB9 -- agent-system/extensions/core/scripts/tests/test-runtime-file-tracking.sh dropped (a suite count the same change invalidated).
Each was a legitimate, necessary edit, not straying work. Three commits shipped missing files and had to be noticed and recovered by hand.

WHY THIS SHARPENS ITEM 1 EXTENDED RATHER THAN REPEATING IT. The two generated surfaces already recorded under ITEM 1 EXTENDED are derivable from the touched path's TYPE -- a phase touches any .lean file, therefore two named companion surfaces follow, which is why a companion-surface auto-append rule keyed on file type is the plausible remedy there. These three are NOT derivable that way. The obligation is SEMANTIC: adding a context file obliges a budget edit only when it crosses a threshold; changing a pattern set obliges a doc row and a suite-count assertion whose paths share no type relationship with the file that was touched. A type-keyed companion rule cannot reach this class. Weigh that when ruling on the harvest-closure direction: the honest options for this class may be the implementer-duty route or an in-window declaration extension rather than a harvest extension, and saying so explicitly is a legitimate outcome for this record.

DO NOT READ THE LATE WIDENING AS A SECOND MECHANISM DISAGREEING WITH THE DROP. The change request observed that the implement postflight's --file-scope-add widening fired for these same paths at the END of the run, after the drops. Verified in the source store at filing time (re-derive; line numbers move): git-commit-phase.sh's propose_file_scope_addition() deposits a dropped path into the task directory's .return-meta.json proposed_file_scope, and the implement postflight (orchestrator-postflight.sh, and skill-base.sh on the skill path) unions that deposit into state.json's file_scope. That is one designed loop completing, not two mechanisms in conflict. What the evidence does show is that the loop closes too late to save the commit the drop just emptied, and too late for a later phase in the same run.

OWNERSHIP MAP ESTABLISHED AT FILING TIME -- the reason no new record exists:
- The harvest-closure direction (pre-empt the obliged-path class at harvest time): THIS record, items 1 and 2 plus ITEM 1 EXTENDED. Closed close_the_plan_to_file_scope_reconciliation_gap landed the plan-to-file_scope reconciliation this builds on.
- The in-dispatch / in-window extension channel: closed feed_undeclared_implement_paths_into_file_scope settled whether and how a dispatch proposes an addition to its own file_scope, and landed the deposit channel described above. Open cycle_postflight_containment_parity owns what a dispatch may legitimately COMMIT in the window before that proposal has merged (its outcome 3, a guarded recovery route), and carries its own added evidence note for these three firings.
- A consolidated drop record instead of per-path warnings: open collapse_perpath_scope_excursion_issue_rows_into_o.
- The implementer's duty to regenerate and stage the derived surfaces a phase stales: open stage_regenerated_derived_files_in_phase_commits.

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

### 542. Record the launch-side PID-fidelity condition on the bounded-waiter detach form
- **Effort**: low
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 439, Task 538

**Description**: Record, in the core extension's bounded-waiter guidance, the launch-side condition that Rule 2 currently assumes but never states: the detach form must be one whose `$!` is the writer process itself. Rule 2 ("Writer liveness by captured PID, never by name") governs how liveness is TESTED and is explicit that a name-matching test is forbidden; it says nothing about how the writer is LAUNCHED, and therefore nothing about whether the PID it tells the caller to capture is in fact the writer's. A wrapper that forks between the shell and the writer satisfies Rule 2 to the letter and still produces a waiter that resolves immediately against a live writer.

NOTHING IN ANY SCRIPT IS BROKEN AND THIS IS NOT A DATA-REPAIR RECORD. The deliverable is guidance prose in the core extension's source store plus its index wiring. The canonical idiom at `## The Canonical Idiom` is already the correct direct form (`cmd >log 2>&1 & pid=$!`) and must not be rewritten; this record adds an explicit condition naming what that form is doing, so that a caller who substitutes a wrapper knows it is a substantive change rather than a cosmetic one.

=== THE MEASURED FAILURE ===

An implementation round detached `scripts/check-evidence-probes.sh` via a `setsid nohup ... &` form. Because `setsid` forks, `$!` captured the setsid wrapper rather than the guard, so the `kill -0` liveness loop saw its target exit almost immediately and reported the build finished while the guard was still running. The round recovered by polling the log for the guard's own terminal verdict line, and the guard did ultimately print its `PASS` verdict for all wired probes. Later detachments in the same round used a direct `bash script &` so that `$!` is the writer's own PID.

WHY IT MATTERS, AND WHY IT IS WORTH GUIDANCE AT ALL. This is a silent degradation of the idiom, not a loud failure. The waiter returns early, reports success, and whatever reads the log next sees a truncated or empty result that then gets interpreted as a real outcome. Every visible signal is a success signal. Contrast the name-matching failure already recorded in this file as symptom 3, which fails loudly by spinning forever and eventually drew an operator: that one announces itself, this one does not. A waiter that cannot tell "the writer finished" from "the wrapper I was watching exited" has lost the one property the idiom exists to provide.

=== THE DISCRIMINATION THE GUIDANCE MUST GET RIGHT, MEASURED ON THIS MACHINE ===

READ THIS BEFORE WRITING ANY PROSE. It is tempting to state the rule as "`setsid`/`nohup`-wrapped forms break PID capture." That is WRONG for `nohup`, and writing it would make the file contradict its own two correct examples. Measured directly, four detach forms of the same 4-second writer script, comparing the captured `$!` against the PID the writer printed for itself:

  (a) `bash ./w.sh >log 2>&1 & pid=$!`              -- captured PID == writer PID. `kill -0` correctly reports alive.
  (b) `nohup bash ./w.sh >log 2>&1 & pid=$!`        -- captured PID == writer PID. `kill -0` correctly reports alive.
  (c) `setsid nohup bash ./w.sh >log 2>&1 & pid=$!` -- captured PID is NOT the writer PID. `kill -0` fails within 1s while the writer runs on for 4 more seconds, then completes normally and writes its full output to the log.
  (d) `setsid bash ./w.sh >log 2>&1 & pid=$!`       -- captured PID is NOT the writer PID. Same early-exit failure as (c).

The mechanism, which the guidance should state rather than merely asserting a list of banned words: `nohup` `exec`s into the command and so is PID-transparent, while `setsid` forks a child to become a process-group leader and so interposes a process between the shell and the writer. `setsid` is the breaking wrapper in the measured incident; the `nohup` in that same command line was incidental. The rule to write is therefore a POSITIVE property with a test, not a blocklist: the detach form must be one whose `$!` is the writer itself, and any wrapper that forks rather than `exec`s violates it. State `setsid` as the known concrete instance and `nohup` as the known-safe contrast, because a reader who has just been told "wrappers are dangerous" will otherwise go looking for the `nohup` forms in this very file and break them.

=== TWO PASSAGES THAT MUST NOT BE EDITED ===

Both are measured-correct under (b) above, and an implementer who reads the new rule as anti-`nohup` will be drawn to both. They stay exactly as they are:

  1. In `## The Defect`, symptom 3's quoted incident command, which begins `nohup timeout 3000 ... check.sh > log 2>&1 & disown`. This is a verbatim quote of a historical non-conforming command, non-conforming for its name-matching poll, NOT for its `nohup`. Rewriting a quoted incident to match a later rule destroys the evidence the passage exists to carry.
  2. In `## Conforming Examples`, the generic gate-script entry `nohup timeout 3000 bash gate.sh >log 2>&1 & pid=$!`. This remains conforming. If the new condition were written as anti-`nohup`, this example would have to be edited to stay consistent -- and that pressure is the signal the rule was written wrong, not that the example is wrong.

=== HARD SCOPE BOUNDARY: DO NOT TOUCH THE GENERATED-COPY CONTRACT BULLET ===

The file's `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section is the single authoritative source for a MUST / MUST NOT bullet pair whose MUST half reads in part "a captured `pid=$!`, a `kill -0` liveness loop, and an outer `timeout N`". MEASURED: that bullet text appears verbatim in 27 agent files across 14 extensions, and `lint-agent-contracts.sh` Check H keeps every copy byte-identical by comparing against this file. Verify with a grep for the literal string `bounded-build-waiter.md's canonical idiom VERBATIM` across the source store.

Consequently: adding the detach-form condition to that bullet converts a one-file prose change into a 28-file synchronized edit gated by a lint check. DO NOT DO IT. The bullet already binds its carriers to the canonical idiom "VERBATIM" and so already inherits whatever the idiom section says; the new condition belongs in the Required Rules prose, where a reader who follows the bullet's own pointer will meet it. If research concludes the bullet genuinely must change, RAISE IT rather than executing a 28-file edit under a record scoped and sized as a single-file guidance change.

=== THE SECOND NAMED FILE IS A CROSS-REFERENCE, NOT A SECOND HOME ===

The change request named `context/patterns/external-process-wait.md` as a place that "states the same idiom." MEASURED: it does not. That file contains ZERO detach-launch forms -- no `& pid=$!` line anywhere in it -- and mentions `kill -0` exactly twice, both times as a cross-reference pointing at the bounded-waiter file (once in its sub-case 3b remedy, once in its `## Local vs. Remote Waits` section, which states explicitly that it covers the case where "there is no local writer to probe" and directs the local detached case to the other file). Its subject is a polled remote status with no local PID at all, so a launch-side PID-fidelity rule has no work to do there.

The correct action for that file is therefore NOTHING, or at most leaving its existing cross-references untouched because they already resolve to the amended rule. DO NOT restate the condition there: the bounded-waiter file's own `### Item 1 Ruling: One Shared Home, Rejected Candidates Recorded` section establishes the single-home principle for exactly this idiom, and a second copy in a file whose scope excludes local writers would be both redundant and wrong in its own context. If the implementer judges a pointer sentence genuinely adds navigational value, it may be added as one sentence that points, never one that restates -- and `external-process-wait.md`'s `line_count` in `index-entries.json` must then be updated with it.

=== AN ADJACENCY RAISED, DELIBERATELY NOT FOLDED IN ===

`hooks/validate-bounded-waiter.sh` is a PreToolUse hook that BLOCKS the name-matching waiter shape via a three-leg conjunction (a loop keyword, a delay call, and a process-name-matching liveness test). It does not detect the forking-wrapper shape, and cannot: the shape has no name-matching leg. That hook's own header argues that for this family "documentation-as-prohibition had already failed for this exact command shape, which is why this hook exists: mechanical teeth, not a sixth restatement."

That argument plainly bears on the present record, which IS a documentation change for a sibling failure in the same family. It is named here so a future reader does not mistake its absence for an oversight. It is NOT in scope: the approved change request is guidance-only, a hook leg for this shape is a separate design question (what is the safe conjunction? a bare `setsid` is legitimate in other contexts, so a one-leg match would be a false-positive machine of exactly the kind that hook's header forbids), and the two have different blast radii. Whoever executes this record should state in its completion summary whether the mechanical backstop is worth proposing as a follow-up, rather than quietly adding a hook leg.

A FURTHER MEASURED PROPERTY OF THAT HOOK, RECORDED HERE AS EVIDENCE RATHER THAN AS SCOPE. The hook matches the raw command TEXT, which includes heredoc payloads. During the creation of this record, an attempt to write this very description into a file via a `cat <<'EOF'` heredoc was BLOCKED by the hook, because the description's own prose about the forbidden shape supplied all three legs of the conjunction. Writing documentation about the banned shape is therefore itself blocked by the guard protecting that shape, and the workaround was to write the file with a non-Bash file-writing tool. This is a real false-positive class, it will recur for anyone editing this family of guidance, and it is NOT part of this record's deliverable -- it is reported separately to the dispatching lead for triage. It is noted here only because a future implementer of THIS record will very likely hit it while editing these same files, and should reach for a non-Bash write rather than concluding their edit is malformed.

=== SOURCE-STORE BOUNDARY ===

`.claude/**` is a gitignored, regenerated deploy artifact; a hand edit there is wiped by the next deploy and will appear to succeed while having no lasting effect. The owning extension is `core`: its `source_dir`, resolved from `<project-root>/.claude-extensions.json`, is `/home/benjamin/.config/nvim/agent-system/extensions/core`, so every edit target is `agent-system/extensions/core/**` and never a deployed `.claude/**` path, per `.claude/rules/source-store-deploy-boundary.md`. Redeploy afterwards via `bash .claude/scripts/deploy-headless.sh` and confirm `RESULT=landed_verify_clean`.

=== CROSS-REPO SITING NOTE -- A KNOWN AND ACCEPTED CONDITION ===

This record is filed in the BimodalLogic task space while its edit target resolves only under `/home/benjamin/.config/nvim/`. That mismatch is the same deliberate, previously approved condition carried by the sibling record `lean_plan_gate_collision_authoring_guidance`: the record sits beside the run that measured it. A migrator should treat it as a deliberate choice, not an authoring slip. Three records in the source-store repository's own task space bear on it and are named so a future reader finds them without a search: `migrate_mis_sited_agent_system_tasks` (the migration record for this class), `cross_repo_source_store_gate_blindness` (a prior conclusion-stage dispatch from this repository colliding with records filed in the source-store repository from identical issue entries), and `agent_system_task_siting_and_target_root` (which owns the authoring hole permitting this siting and the question of how a cross-repo record should declare file_scope). NO DEPENDENCY EDGE CAN EXPRESS ANY OF THIS -- those records live in a different repository's task space, so no dependency edge and no file_scope overlap gate spans the two systems. The coordination is a manual read.

=== DEPENDENCY EDGE, AND WHY IT IS AN EDGE RATHER THAN AN EXCLUSION ===

`agent-system/extensions/core/index-entries.json` is claimed by two other open records in this task space: `jq_rewrite_reserializes_json_record_files` and `bounded_block_edit_index_and_assert`, which already form a chain (the latter depends on the former). This record's `line_count` update lands in that same file, an unordered overlap. Per this repository's batching discipline, shared file territory is serialized by an explicit edge rather than excluded: this record therefore depends on `bounded_block_edit_index_and_assert`, extending the existing chain to three rather than racing a third writer into the same JSON file. Note that `jq_rewrite_reserializes_json_record_files` concerns `jq` rewrites RESERIALIZING whole JSON record files -- directly relevant to how this record's own `line_count` edit should be performed, which is a further reason to let it land first rather than to exclude it.

=== DELIVERABLE HYGIENE ===

Every edited file lies outside `specs/**`, so its prose must carry no task-number references (`.claude/rules/no-task-references-in-deliverables.md`) and no record-versioning language (`.claude/rules/no-record-versioning-in-deliverables.md`). The script names (`check-evidence-probes.sh`, `validate-bounded-waiter.sh`, `lint-agent-contracts.sh`), the shell tokens (`setsid`, `nohup`, `exec`, `$!`, `kill -0`, `disown`), the rule numbers and the section headings of the edited file are durable anchors and may be cited freely. The originating task number, the issue entry_id, the measured PID values and the specific probe count from the measured run may NOT appear in the guidance prose -- they live in this record only. State the condition as what a caller does and what the shell does, never as a narration of a past run.

=== ACCEPTANCE ===

(1) The guidance states the detach-form condition as a positive property of the launch -- that `$!` must be the writer itself -- rather than as a list of banned wrapper names, and it is reachable from Rule 2, whose assumption it makes explicit.
(2) It names `setsid` as a concrete breaking instance WITH its mechanism (it forks to lead a new process group), and names `nohup` as PID-transparent WITH its mechanism (it `exec`s), so the two are not conflated.
(3) It states the failure's observable signature: the waiter resolves almost immediately against a still-running writer, and the early read looks like a real, successful outcome.
(4) Both `nohup`-bearing passages identified above are byte-identical to their current text in the landed result.
(5) The generated-copy contract bullet is byte-identical to its current text, and the 27 agent-file copies are untouched; `lint-agent-contracts.sh` Check H still passes.
(6) `external-process-wait.md` carries no restatement of the condition.
(7) `index-entries.json` reflects the landed file: `line_count` for every file whose length changed agrees with the file as landed, and the file remains valid JSON parseable by `jq`.
(8) The guidance carries no task-number references, no record-versioning language, and no measured PID or probe-count values from the originating run.
(9) `bash .claude/scripts/deploy-headless.sh` reports `RESULT=landed_verify_clean` afterwards.
(10) The completion summary states whether a mechanical hook backstop for the forking-wrapper shape is worth proposing as a follow-up.

=== PROVENANCE ===

Raised during orchestration of the ladder-cell presentation design-decision record and approved at the orchestrate-lead level as an agent-system change request, dispatched through the conclusion stage's agent-system channel. The originating entry is `specs/819_ladder_cell_presentation_design_decision/issues.jsonl`, entry_id `iss_1792337390065_iAkAgQ` (class `tooling`, severity minor, resolution `worked_around`). The four-form PID measurement in this record was performed fresh during task creation, not copied from the originating run, which measured only the failing form.

=== FOLDED-IN CHANGE REQUEST: THE PID MUST CROSS THE BASH-CALL BOUNDARY ===

Folded into this record by /orchestrate's conclusion stage (agent-system channel) during session
`sess_1793842874_bc66e8`, originating task 855, issue entry_id `iss_1793844057182_bHlVYf`, class
`tooling-friction`, severity `minor`. Folded here rather than filed as a fourth claimant because
this record already owns both edit targets in its `file_scope`
(`agent-system/extensions/core/context/patterns/bounded-build-waiter.md` and
`agent-system/extensions/core/index-entries.json`), is unstarted, and its subject IS the
launch-side fidelity of the captured PID. The addition below is the same `$!` capture followed one
step further: across a Bash-call boundary.

THE GAP, MEASURED BY READING THE FILE. `bounded-build-waiter.md`'s
`### Sizing a Wait Near the Per-Call Ceiling` section already prescribes the multi-call form in
full -- "launch once, capturing `pid`, then issue a *sequence* of separate bounded calls, each
gated on `kill -0 "$pid"` and sized safely under the ceiling" -- and `external-process-wait.md`
Rule 1's sub-case 3b already redirects to it by name. So the SEQUENCE rule is not missing and must
not be re-derived or restated. What is missing is the one mechanical step that makes the sequence
executable: HOW `$pid` reaches the second call. Bash-tool shell state does not persist across
calls, so a `pid=$!` captured in the launching call is simply gone by the next one, and the
section's own `kill -0 "$pid"` is unresolvable as literally written for any caller who follows it
across a real call boundary. The fix is to state the persistence step: redirect the writer's
stdout to a log, write `$!` to a PID file in the same command, and in each following call re-read
the PID from that file before the `kill -0` loop.

THE PRECEDENT IS ALREADY IN-TREE AND IS THE MODEL TO CITE. `skills/skill-orchestrate/SKILL.md`
Move 1 already implements exactly this, conformingly:

  nohup bash .claude/scripts/orchestrate-cycle-plan.sh ... >"$cycle_log" & echo $! > "$cycle_log.pid"
  pid=$(cat "$cycle_log.pid")
  timeout 540 bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 10; done' _ "$pid"

and that file's Move 3 names it a reusable idiom ("Same nohup/pid-capture/bounded-kill-0 idiom").
Note for consistency with this record's own four-form measurement: that form's `nohup` is
PID-transparent (form (b)), so `echo $!` writes the writer's own PID to the file and the form is
correct. This is also why the two subjects belong in one record -- a PID file is only as good as
the `$!` that fed it, and a forking wrapper (form (c)/(d)) poisons the file just as it poisons an
in-shell `pid` variable, except that the PID file makes the wrong value durable and re-read on
every subsequent call.

=== A CLAIM IN THE CHANGE REQUEST THAT MUST NOT BE PROPAGATED: THERE IS NO 180s THRESHOLD ===

READ THIS BEFORE WRITING ANY PROSE. The originating issue entry states the gate "exceeds the Bash
tool's 180s auto-background threshold." MEASURED: that threshold does not exist. `grep` for
`180s` across the entire source store returns NOTHING, and the documented contract -- stated in
`external-process-wait.md` Rule 1 step (2) and again in this file's own canonical-idiom section --
is a Bash-tool `timeout` parameter DEFAULTING to `120000`ms (120s) with a CEILING of `600000`ms
(600s). The harness auto-backgrounds at whatever that parameter is set to, so the operative number
is 120s when the caller leaves the default alone and 600s when the caller raises it. 180 is
neither.

THE CONSEQUENCE IS SUBSTANTIVE, NOT PEDANTIC. The originating gate runs roughly 5 minutes (~300s).
That FITS under the 600s ceiling, so it is sub-case 3a in `external-process-wait.md` Rule 1's
terms -- "raising the parameter is sufficient" -- and is correctly resolved by ONE bounded
foreground call with the tool `timeout` parameter raised to `600000`, not by the two-call form at
all. The friction recorded in the originating entry is therefore best explained as the tool
`timeout` parameter being left at its `120000` default, which is precisely the failure step (2) of
that rule exists to prevent. The two-call sequence genuinely IS required only for a job that
cannot fit under 600s even once sized (sub-case 3b).

SO DO NOT WRITE THIS AS A THRESHOLD RULE. Specifically, the guidance MUST NOT say, in any phrasing,
that a gate exceeding some fixed number of seconds needs the multi-call form. That would (i)
enshrine a number the harness does not implement, (ii) contradict this file's and
`external-process-wait.md`'s own 120/600 arithmetic, and (iii) push callers toward the strictly
more complex detached form for jobs a single raised-parameter call handles correctly, which
inverts the canonical-idiom section's standing preference for the simpler foreground form. State
the PID-persistence step as a property of the multi-call sequence WHEREVER that sequence is
already warranted -- i.e. governed by the existing 3a/3b split -- and let the existing sub-case
split keep deciding when it is warranted.

=== THE "GATES VERSUS BUILDS" FRAMING IS ALSO NOT A REAL GAP ===

The change request argued the sequence rule is stated for long-running BUILDS but not for
long-running GATES. MEASURED: the section is already job-generic -- it opens on "A job whose
expected duration approaches the Bash tool's own per-call ceiling," and its second paragraph
explicitly names "a local verification/gate/build/test process." Gates are already inside its
scope. Do NOT add a gates-specific carve-out, a parallel gate paragraph, or a restatement scoped
to gates; that would create exactly the kind of second home this file's
`### Item 1 Ruling: One Shared Home, Rejected Candidates Recorded` section forbids. The addition
is one mechanism (PID persistence), not a new audience.

=== SCOPE BOUNDARIES INHERITED UNCHANGED ===

Every DO-NOT already in this record continues to bind this addition, and two bear on it directly:
  - The `## Canonical Agent-Contract Bullet (Generated-Copy Source)` section stays byte-identical.
    Its MUST half already names "a captured `pid=$!`, a `kill -0` liveness loop, and an outer
    `timeout N`" and binds its 27 carrier copies VERBATIM under `lint-agent-contracts.sh` Check H.
    Adding a PID-file clause there converts this into a 28-file synchronized edit. DO NOT.
  - `external-process-wait.md` carries no restatement. Its sub-case 3b already points here by
    name, so it inherits this addition automatically.
Edit target is the source store, never the deployed tree: `.claude/**` is a gitignored, disposable
deploy artifact regenerated from the store, so a hand edit there appears to succeed and is wiped
by the next regeneration (`.claude/rules/source-store-deploy-boundary.md`). `source_dir` resolves
per-extension from `<project-root>/.claude-extensions.json` at `.extensions.core.source_dir` --
re-derive with `jq -r '.extensions.core.source_dir' .claude-extensions.json`, currently
`/home/benjamin/.config/nvim/agent-system/extensions/core` -- so every edit lands under
`agent-system/extensions/core/**`.

=== ADDITIONAL ACCEPTANCE CRITERIA (joining this record's existing list) ===

(11) `bounded-build-waiter.md`'s `### Sizing a Wait Near the Per-Call Ceiling` section states the
     PID-persistence step for the multi-call sequence: stdout to a log, `$!` written to a PID file
     in the same command, and the PID re-read from that file in each following call before its
     `kill -0` loop -- with the reason stated (Bash-tool shell state does not survive a call
     boundary, so an in-shell `pid` variable is unavailable to the next call).
(12) The guidance names NO fixed auto-background threshold in seconds, and in particular does not
     mention 180s. Any number it cites for the tool `timeout` parameter is `120000`ms (default) or
     `600000`ms (ceiling), consistent with `external-process-wait.md` Rule 1 step (2).
(13) The existing 3a/3b sub-case split remains the sole arbiter of WHEN the multi-call sequence is
     warranted; the addition changes only HOW it is executed. No gates-specific carve-out is
     added.
(14) The interaction with this record's primary subject is stated once: the PID written to the
     file must be the writer's own, since a forking detach wrapper makes a wrong PID durable
     across every subsequent call.
(15) Guidance prose carries no task numbers, no entry ids, and no record-versioning language
     (`.claude/rules/no-task-references-in-deliverables.md`,
     `.claude/rules/no-record-versioning-in-deliverables.md`). Durable anchors -- section
     headings, `skill-orchestrate/SKILL.md`, the shell tokens, the rule numbers -- may be cited
     freely.

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #822 (project_name `bounded_waiter_detach_form_pid_fidelity`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 2 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 7): deployed .claude/** mirror entries were stripped as a consequence of the move,
not as a correction -- they were declared so the source repository overlap gate could see a collision
surface, and that rationale does not survive into this repository.
PARENT: source-repository parent #819 did not migrate; recorded as provenance rather than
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

### 536. Source-store-aware commit path and plan-time registration-description review
- **Effort**: medium
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: Task 524

**Description**: Two gaps surfaced when a lean implementation task edited the agent-system source store (~/.config/nvim) from this repository. (1) COMMIT SCOPING: git-commit-scoped.sh (source: agent-system/extensions/core/scripts/git-commit-scoped.sh) resolves PROJECT_ROOT from its own BASH_SOURCE location (SCRIPT_DIR/common_repo_root, near line 233) and cd's there before staging, so it can only commit in the repository whose deploy tree it lives in; it also stages whole files. A task editing agent-system/extensions/lean/index-entries.json and context/project/lean4/domain/ladder-counter-observables.md in the source store hit a pre-existing uncommitted FOREIGN hunk in the same JSON file (an unrelated line_count bump), and had to hand-stage a HEAD-derived blob carrying only its own edits (git hash-object + git update-index --cacheinfo) and then run plain `git commit` with the session trailer by hand -- bypassing the whole scoped-commit contract (commit-lock mutex serialization, ephemeral-exclusion injection, the V3 degenerate-pathspec gate, the session-trailer convention). Deliverable: EITHER a source-store-aware commit path (e.g. an opt-in --repo-root parameter whose default remains today's BASH_SOURCE-derived resolution so every existing caller is byte-identical, which also forces a decision on where the commit-lock mutex and claim leases live when the committed repo is not the calling repo), OR -- if a second repository root is judged out of scope for that script -- a hunk-scoped staging procedure documented verbatim in the source-store/deploy boundary narrative (.claude/context/standards/source-store-deploy-boundary-narrative.md, source under agent-system/extensions/core/context/standards/) so an agent follows a sanctioned recipe instead of improvising git plumbing. (2) REGISTRATION-DESCRIPTION REVIEW: when the CONTENT of a registered context note is rewritten, two registration DESCRIPTIONS of that note -- the extension's source-store README.md row and the index-entries.json summary -- can still assert claims the rewrite overturns. In the observed case both carried a sentence the task's result refuted, and the plan's explicit 'no registration change required' item did not anticipate it. Deliverable: a plan-time check (planner-agent and/or the plan-format standard) that whenever a plan rewrites the content of a registered context note, that note's registration descriptions are enumerated as review targets rather than assumed stable. Originating observation: specs/775_residue_index_factorization_lemma/issues.jsonl entry iss_1791841137268_YNCuUv (class: cross-task ownership/territory, severity minor, resolution worked_around). SCOPE NOTE: all edits land in the source store under ~/.config/nvim/agent-system/, never in a deployed .claude/ tree (see .claude/rules/source-store-deploy-boundary.md).

=== MIGRATION PROVENANCE (appended on migration; every line above this marker is the record verbatim) ===
Migrated from the BimodalLogic repository, where this record was #779 (project_name `source_store_commit_and_registration_review`), on 2026-11-08, under the ruling that all meta records live in this repository, following
context/patterns/cross-repo-task-migration.md.

CITATION RESOLVABILITY (procedure step 3, discharged by repo-qualified absolute path): the 1 iss_* id(s) cited above resolve ONLY in the source repository. Resolve with:
  grep -l '<iss_id>' /home/benjamin/Projects/BimodalLogic/specs/*/issues.jsonl
Read every bare specs/... path above as repo-qualified to /home/benjamin/Projects/BimodalLogic/.
FILE SCOPE (procedure step 6, DERIVED): this record declared none, or declared only deployed paths. The scope
above was derived from the edit targets its own text names, and each path was verified to exist in this
repository before being written.
PARENT: source-repository parent #775 did not migrate; recorded as provenance rather than
as a number resolving to an unrelated record here.


RE-MEASURED AND RULED (commit-layer cluster ordering, specs/decisions/commit-layer-cluster-ordering.md): Ruling: NEEDS REVISION. Part (1) of this description predates scripts/commit-source-store-path.sh, which already commits a source-store path in its own repository and is called from git-commit-phase.sh at phase closure. A --repo-root option on git-commit-scoped.sh is therefore not the default candidate. OPEN REMAINDER OF PART (1): the foreign-hunk case (the helper stages a whole file, so a co-located foreign edit rides along) and any commit made outside phase closure. Decide both only after scoped_commit_staged_vs_worktree_divergence (524) has ruled on sub-file staging; this task now depends on it. Part (2), the registration-description review, is unchanged. RULING ON THE BRANCH FEATURE: source-store commit scoping is not a prerequisite for branch-aware orchestration. The branch a commit lands on is fixed by HEAD in the repository where git commit runs, and this task changes neither. git_commit_scoped_gate_refusal_diagnostic (553) now depends on this task.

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

### 523. Make Gate 27 MISSING_DECLARATION count call sites, not whole-file substring mentions
- **Status**: [PLANNING]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 448, Task 511
- **Parent**: Task 418
- **Research**: [523_gate27_missing_declaration_call_site_counting/reports/01_gate27-call-site-counting-predicate.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system changes) of an /orchestrate invocation, session sess_1794023900_f4ac5a. User-approved at the lead level and dispatched to the meta builder for task creation only.

CITATION: #418:iss_1794024837652_7HqnmR. The entry carried no suggested_channel hint; routing it to the agent-system channel is the orchestrator's own classification, on the grounds that the defect is in a lint this system owns rather than in any task's work product. Severity: recurring minor -- a workaround exists and nothing is blocked, but it fired three separate times inside a single migration phase, each time costing a diagnosis pass.

PROVENANCE: every file, line number, and quoted string below was re-derived by direct read of the source store at creation time (2026-11-06), not copied from the cited entry. Line numbers move -- re-derive before editing.

LIVE SYMPTOM. Gate 27's MISSING_DECLARATION check reports a violation against a suite that is in fact fully compliant, whenever a header comment or explanatory prose in that suite names the resolver helper by its literal identifier without an equal number of mentions of the declarer helper. Observed three times inside one migration phase, on scripts/tests/test-force-phases.sh, scripts/tests/test-lint-json-channel-discipline.sh, and scripts/tests/test-orchestrate-build-dispatch.sh.

ROOT CAUSE, VERIFIED AGAINST THE SCRIPT. scripts/lint/lint-subject-resolution-declaration.sh's classify_file(), around lines 232-239:

    resolve_subject_count="$(grep -c 'common_test_resolve_subject' "$f" 2>/dev/null || true)"
    declare_subject_count="$(grep -c 'common_test_declare_subject' "$f" 2>/dev/null || true)"
    ...
    if [[ "$resolve_subject_count" -gt "$declare_subject_count" ]]; then
        hits="$hits MISSING_DECLARATION"
    fi

Both figures are whole-file, unanchored `grep -c` SUBSTRING counts over every line of the file -- comments, heredoc bodies, and string literals included, with no call-shape anchoring and no comment stripping. Any line that names the resolver identifier without also naming the declarer identifier adds one to the resolve side only, and a single such line is enough to make a compliant file count resolve > declare.

LATENT FRAGILITY, VERIFIED LIVE -- cited because it shows the trap is not confined to the three files already reworded. scripts/tests/test-dispatch-metrics.sh has four genuine common_test_resolve_subject call sites (lines 47, 51, 55, 59) and four genuine common_test_declare_subject call sites (lines 50, 54, 58, 62), yet the lint counts 5 and 5 -- balanced only because its line 43 comment happens to name BOTH identifiers on one line. Had that comment named only the resolver, which is the natural phrasing for explaining why lib/common.sh is sourced, the file would count 5 against 4 and the lint would flag a suite that is entirely correct. The same accidental balance holds in scripts/tests/test-common-lib.sh, test-lint-test-harness-adoption.sh, and test-validate-state.sh, each of which also carries a comment mentioning the identifiers.

THE WORKAROUND IN PLACE IS THE DEFECT BEING REPORTED. The fix applied at the time was to reword prose so it says "the shared resolve-subject helper" rather than naming the function. Five suites now carry such de-identified prose: test-force-phases.sh (lines 25, 50, 90), test-lint-json-channel-discipline.sh (line 18), test-orchestrate-build-dispatch.sh (line 9, hyphenated as "resolve-subject-helper"), test-orchestrate-suggest-next-batch.sh (line 68), and test-reconcile-demote-stranded.sh (line 33). The cited entry attributes three of these to this workaround; the other two may predate it for unrelated reasons, so re-derive the set by grep rather than trusting this enumeration. Either way the standing cost is the same: the next author who writes the identifier in a comment, which is the natural thing to do, trips a gate for no reason.

SCOPE -- rule on the counting predicate explicitly and record the reasoning. Candidate directions, offered as starting points and NOT as a prescription:
  (1) Strip comment lines before counting. Cheap and closes the observed cases, but a heredoc-embedded fixture or a string literal naming the identifier still counts.
  (2) Anchor on a call-shaped pattern (the identifier at a command or command-substitution position, followed by whitespace or a quote) rather than a bare substring. This closes the heredoc and string-literal cases too.
  (3) Both: count only lines that are neither comments nor inside a quoted fixture body AND that match a call shape.
Whichever is chosen, the KNOWN LIMITATION header block (around lines 42-51) MUST be rewritten to state what the new predicate can and cannot see. It currently claims file-level regex matching as its precedent and names the limitations that follow from that; it must not keep claiming a limitation it no longer has, nor quietly retain one it still does.

DO NOT RE-LITIGATE any of the following -- they are settled and out of scope: the three bad shapes themselves (HAND_DUP, INLINE_LOOP, UNMIGRATED_IMPLICIT_ORDER); the Layer-2 file allowlist mechanism and its existing permanent entries; the deliberately narrow scripts/tests/ scan corpus and the documented reason it does not use lint_corpus_scan_collect_files's shared-corpus path; and the mandatory-declaration contract itself. Only check 3's counting predicate is in question.

VERIFICATION OBLIGATION.
  - scripts/tests/test-lint-subject-resolution-declaration.sh Case 3 (around lines 110-133) already seeds a genuine missing-declaration file and asserts a non-zero exit whose message names the seeded file. That case MUST stay green: the fix must not blind the check to the real defect it exists to catch.
  - Add a new case that is RED before the fix and GREEN after: a fully compliant suite whose comment names the resolver identifier without naming the declarer. This is the regression anchor for the false positive.
  - Gate 27 in scripts/verify-deploy.sh (around line 1980) runs this lint with --verbose over the source store and must stay green.
  - Restoring the de-identified prose in the five suites above to name the identifier directly is the natural end-to-end confirmation, and is what actually removes the standing trap for the next author. Decide whether to do that here or to leave it as follow-up, and say which.

DOCUMENTATION. context/standards/shell-script-testing.md (around lines 153-168) states the mandatory-declaration contract and describes this lint as detecting "a common_test_resolve_subject call with no paired common_test_declare_subject". That description is currently aspirational rather than accurate -- the implementation counts mentions, not calls. If the predicate becomes call-shaped, the description becomes true as written; if it stays count-based, the doc must say so plainly. Either way the doc must not leave a reader believing comments are exempt from the count when they are not.

DEPENDENCY RATIONALE (file territory, not a sequencing preference). Task 448 declares agent-system/extensions/core/scripts/lint/ and agent-system/extensions/core/scripts/tests/ as whole directories in its file_scope, plus context/standards/shell-script-testing.md -- every file this record edits falls inside that declaration. This repository runs concurrent writers in one shared working tree, so an unordered overlap is sequenced by a dependency edge rather than left to chance.

PRIOR ART -- DISPOSED OF EXPLICITLY AT CREATION TIME, DO NOT REDISCOVER OR RE-LITIGATE.
  - Task 418 (completed) is this record's parent. It created this lint, the explicit common_test_resolve_subject/common_test_declare_subject pair, the mandatory-declaration contract, and Gate 27 itself -- and it applied the prose-rewording workaround described above. The defect reported here is in what that work shipped, not a gap it left unexplored. The relationship is parent_task, not duplication.
  - Task 448 (open) declares scripts/lint/ and scripts/tests/ as whole directories plus context/standards/shell-script-testing.md. Its subject is containing a test harness's deliberate-break mutation of the shared source store -- a different defect in overlapping territory. Sequenced here by dependency edge; nothing in its scope is re-litigated.
  - Task 445 (open) and task 511 (open) both declare context/standards/shell-script-testing.md. 445 is the Gate 8 expected-versus-new failure distinction; 511 is an enumeration grep sweeping a gitignored venv. Both are documentation-only overlaps on one shared file and are deliberately left unsequenced rather than chained, to avoid over-constraining the backlog.
  - Task 435 (open) declares agent-system/extensions/core/scripts/ and agent-system/extensions/core/context/ as whole directories, for a repo-wide per-class prose reword of three deleted lifecycle command names. That declaration overlaps essentially every agent-system record and is deliberately left unsequenced on the same grounds the rest of the backlog leaves it unsequenced.
  - The creation-time backlog audit returned a cluster of roughly 0.5-scored duplicate-of-open and covered-by-closed verdicts carrying mechanical_class=none against unrelated records. Those are uncorroborated Pass-2 shortlist entries, inflated by this description's length -- the exact condition task 491 (open) exists to fix. They were checked, not accepted, and are not evidence of duplication.

---

### 521. Fix the agent glob to match the -implement-agent.md variant
- **Effort**: low
- **Status**: [PARTIAL]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Parent**: Task 478
- **Research**: [521_check_n_completeness_net_glob_misses_implement_variant/reports/01_check-n-glob-implement-variant.md]
- **Plan**: [521_check_n_completeness_net_glob_misses_implement_variant/plans/01_check-n-implement-glob.md]
- **Summary**: [521_check_n_completeness_net_glob_misses_implement_variant/summaries/01_check-n-implement-glob-summary.md]

**Description**: lint-agent-contracts.sh Check N completeness-net glob does not match the -implement-agent.md naming variant.

Check N (Net 1/Net 2) enumerates the agents its completeness net must cover with the glob '*implementation*agent.md'. That pattern does not match the '*-implement-agent.md' variant, so epi-implement-agent.md and founder-implement-agent.md fall outside the net entirely. One consequence is already observable: CHECK_G_EXCLUDED_RELATIVE_PATHS lists epi-implement-agent.md, but because the glob never reaches that file, the exclusion entry is dead code that can never fire.

Found mechanically while redesigning Check J as fail-closed, and deliberately left unfixed there because it falls outside that work's declared file_scope.

Deciding between widening the glob, sourcing Net 1/Net 2 from enumerate_dispatchable_agents(), and normalising the agent filename convention is the substance of this task. Prefer the enumerate_dispatchable_agents() route if it holds up: the Check J fix established that sourcing a check's universe from a filename glob is itself the trap, and Check J now iterates that function directly.

CHANNEL: /orchestrate conclusion channel (c), follow-up task, session sess_1793993117_98582a.
CITATIONS: {task 478, iss_1793993679918_nAiaZ8}, class COVERAGE_GAP, severity minor.

BACKLOG RECONCILIATION: three open records name lint-agent-contracts.sh in their own file_scope (audit_cross_extension_bounded_wait_duplication, durable_record_for_gate_enforced_verbatim_fragments, rebase_bounded_wait_guidance_on_180s_ceiling), but all three concern bounded-wait prose and verbatim-fragment enforcement, not Check N's enumeration source. No intent overlap, so no dependency edge is asserted. Every duplicate-of-open verdict the audit returned for this proposal carries shared_paths null and mechanical_class none, i.e. semantic threshold noise rather than real territory overlap.

---

### 511. Require git grep, not plain grep, for scope-hypothesis counts
- **Effort**: small
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: agent-system
- **Dependencies**: None
- **Parent**: Task 419
- **Research**: [511_enumeration_grep_sweeps_gitignored_venv/reports/01_git-grep-enumeration-standard.md]
- **Plan**: [511_enumeration_grep_sweeps_gitignored_venv/plans/01_git-grep-enumeration-standard.md]

**Description**: A plain recursive grep used to enumerate a corpus transiently swept in 24+ vendored third-party package files from the literature extension's gitignored, environment-local venv, inflating a measured scope hypothesis from 3 expected files to a count including files nothing tracks. The measurement was corrected by re-running under git grep, which respects gitignore. Establish the enumeration standard so the next measurement does not repeat it: prefer git grep, or an explicit prune of gitignored and vendored paths, wherever a count or file set is measured for a scope hypothesis, an audit-result table, or a verification criterion; and record where that rule lives so it is discoverable from the testing standard. Evidence: specs/419_enforce_state_write_convention_python_channel/issues.jsonl entry iss_1793956472656_kB4iUI.

---

### 506. Stop the bounded-waiter hook refusing a write whose prose documents the anti-pattern the hook enforces
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 502, Task 511, Task 767
- **Research**: [506_bounded_waiter_hook_fires_on_documenting_prose/reports/01_heredoc-aware-hook-detector.md]
- **Plan**: [506_bounded_waiter_hook_fires_on_documenting_prose/plans/01_heredoc-aware-waiter-detector.md]
- **Summary**: [506_bounded_waiter_hook_fires_on_documenting_prose/summaries/01_heredoc-aware-waiter-detector-summary.md]

**Description**: SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/** (never a deployed .claude/** tree, which is a gitignored, disposable deploy artifact regenerated from the source store -- see rules/source-store-deploy-boundary.md). Edit at the path mirroring the deployed one, then REDEPLOY via deploy-headless.sh. No task-number references and no record-versioning language in any file landing under agent-system/** (rules/no-task-references-in-deliverables.md, rules/no-record-versioning-in-deliverables.md); both are permitted in this description and elsewhere in specs/**.

ORIGIN: Conclusion stage (channel b, agent-system change request) of an /orchestrate invocation that drove seven tasks to completion, session sess_1793947646_0784d9. User-approved at the lead level and dispatched to the meta builder for task creation only.

CITATIONS -- {task 415, iss_1793949006050_VDJRUK} in specs/415_exact_pid_process_check_standard/issues.jsonl (class "tooling friction", severity minor, plan phase, suggested_channel null).

SEVERITY: minor per the entry, but self-reinforcing: the content class that trips the hook is exactly the content class that teaches the rule the hook enforces, so the obstruction recurs every time the standard is extended or restated.

LIVE SYMPTOM, as recorded: writing a plan file via a Bash heredoc was refused by the PreToolUse hook hooks/validate-bounded-waiter.sh. The plan's PROSE quoted the process-name-match anti-pattern it was documenting, and the hook's textual shape detection fired on the heredoc command text. Worked around by using the Write tool instead. The same dispatch's implement phase -- authoring a standard whose whole subject is this anti-pattern -- had to be warned in advance to author with Write/Edit rather than a shell heredoc, and that hazard was carried as a risk row in the plan. The hook's own header already concedes the governing principle: "A false positive here is treated as worse than no hook."

ROOT CAUSE (verified by direct read of the source store at creation time; line numbers move, re-derive before editing): the hook blocks on a three-leg conjunction over the raw Bash command text -- (a) an `until` or `while` keyword, (b) a `sleep` call, (c) a name-match liveness test. A heredoc that writes a document ABOUT the forbidden shape puts all three legs into the command text as data, not as a command the shell will run as control flow. A grep of the hook for heredoc, here-doc, prose, or comment handling returns nothing: there is no redirection-aware or quoted-data-aware exclusion anywhere in it, so the detector cannot presently distinguish a live waiter from a file being written that describes one.

THE ASK -- close the false-positive surface without weakening the block on a live waiter. Decide and implement ONE coherent rule, recording the reasoning:
(1) Make the detector heredoc-aware: strip heredoc bodies (and other data-only regions the hook can identify reliably, such as a single-quoted argument to a file-writing redirection) from the text the three-leg conjunction is tested against, then apply the existing conjunction unchanged to what remains. Weigh honestly: shell heredoc quoting has enough variants (<<, <<-, quoted vs unquoted delimiters, nested cases) that a parser pretending to be complete is its own hazard; a deliberately conservative stripper that bails to today's behaviour on anything it cannot parse confidently is the safer shape.
(2) Narrow leg (a) or leg (b) so a data-bearing command cannot satisfy the conjunction -- for instance, requiring the loop keyword to appear in command position rather than anywhere in the text. Weigh against the hook's existing bare-word ruling, which is deliberately stricter than a flag-narrowed match and must not be silently relaxed.
(3) Neither: declare that authoring documentation about this anti-pattern must use Write/Edit, and site that instruction where an agent reads it BEFORE it writes such a file rather than discovering it from a refusal. If this is the ruling, record it in the hook's own header AND in the pattern document the hook enforces, and make the refusal message say so explicitly, so the next author is redirected in one step instead of debugging the block.

HARD CONSTRAINTS:
- The hook must keep blocking a genuine live self-match waiter, pinned by a test. The motivating incident (a name-matching wait loop that matched its own command line and never resolved) must stay refused.
- Keep the fail-OPEN posture on every internal error: a broken guard that blocks every Bash call in the repo is worse than no guard.
- Keep blocking via exit code 2 plus a stderr message; never switch to permissionDecision deny, which is documented-buggy for allow-listed Bash tool calls.
- Keep the hook registered BARE in settings.json: a `2>/dev/null || echo '{}'` wrapper converts exit 2 into exit 0 and silently disables the block.
- Do not introduce a shared library between this hook and its pattern document; the header records that the drift path there is deliberately closed by duplication.

VERIFY: extend agent-system/extensions/core/scripts/tests/test-validate-bounded-waiter.sh with fixtures pinning (a) a heredoc writing prose that quotes all three legs -- ALLOWED, (b) the motivating live waiter -- still BLOCKED, (c) a one-shot name-match conditional outside a loop -- still allowed, (d) a bare name-match and a bare process-list-pipe-grep -- still allowed, and (e) malformed or truncated heredoc input -- fails open to today's verdict rather than erroring.

TERRITORY: hooks/validate-bounded-waiter.sh and tests/test-validate-bounded-waiter.sh are declared by no other open record -- this task holds them alone.

ORDERING NOTE, NOT A DEPENDENCY: the open record same_turn_gate_runs_foreground delivers guidance prose into context/patterns/bounded-build-waiter.md and context/patterns/external-process-wait.md -- precisely the documentation class that trips this hook. No file overlap exists, so no dependency edge is filed; if both are admitted to one batch, land this one first, and until it lands, author that prose with Write/Edit.

MECHANICAL OVERLAP FROM BROAD-PREFIX DECLARATIONS, no edge filed: reword_dead_lifecycle_command_prose_per_class declares whole directory prefixes (core/agents/, core/commands/, core/context/, core/hooks/, core/index-entries.json, core/manifest.json) and contain_deliberate_break_source_mutations declares core/scripts/tests/ and core/scripts/lint/ as prefixes, so the directory-prefix overlap predicate reports both against most agent-system records, including every record created in this batch. No dependency edge is filed, matching how the rest of this backlog treats those two blanket declarations. Re-check at admission time and file an edge if either has narrowed to a concrete file this record also touches.

---

### 502. Require research reports to enumerate generated doc-sync surfaces
- **Effort**: medium
- **Status**: [COMPLETED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: None
- **Research**: [502_research_phase_doc_sync_companion_surface/reports/01_doc-sync-companion-surface-obligation.md]
- **Plan**: [502_research_phase_doc_sync_companion_surface/plans/01_research-companion-surface-obligation.md]
- **Summary**: [502_research_phase_doc_sync_companion_surface/summaries/01_research-companion-surface-obligation-summary.md]

**Description**: MIGRATED FROM BimodalLogic 2026-11-05. This record was filed into ~/Projects/BimodalLogic/specs/
by an /orchestrate conclusion-stage channel-(b) dispatch, which files into the repository it runs
in. Its edit targets resolve only under this repository's agent-system/** source store, so it
could neither be read nor committed where it was filed. Moved here under the migrate-mis-sited
record's nine numbered constraints; description body below is preserved verbatim, every iss_*
citation id intact. file_scope has been rewritten to source-store-only paths, which is constraint
(7) and NOT a defect repair.

CROSS-REPO REFERENCE MAP, required by constraint (3). The body below cites BimodalLogic record
numbers, which do not resolve in this repository. Read them as: BimodalLogic #839 ->
plan_contingency_file_scope_and_containment_drop; #785 -> lean_plan_gate_collision_authoring_guidance;
#840 -> lean_unusedarguments_narrow_remedy_route; #847 -> file_scope_external_source_store_containment
-- all four still sited in BimodalLogic and themselves pending the same migration ruling. The
{task, entry_id} citations resolve against ~/Projects/BimodalLogic/specs/{NNN}_{SLUG}/issues.jsonl
and remain readable cross-repo with: jq -c 'select(.entry_id=="<id>")' <that path>.

Its "NOTE ON file_scope AND THE EXTERNAL STORE" paragraph below is now INVERTED and must be read
as history, not instruction: sited here, the agent-system/** paths resolve natively and a phase
commit CAN carry them. Expect no containment drops on those paths from this repository.

========================================================================
META TASK. ONE gap, ONE record: the research phase has no obligation to enumerate the GENERATED
doc-sync companion surface a `.lean` edit forces, so that surface is discovered at plan time -- by
running the file-scope harvester against a draft plan -- or later, by a gate firing
mid-implementation. Two entries from the same task record the same cause.

MEASURED {871, iss_1793913951546_jLdhm5} (class `scope-discovery`, phase `plan`): "The research
report did not cover the generated doc-sync surface at all." Running
`plan-file-scope-harvest.sh` against the DRAFT plan surfaced four companion paths the harvester
augments for any `.lean` edit -- `typst/generated/status.typ` plus three registered README
inventory blocks -- each separately gated by `typst-sync-check.sh` and
`check-module-invariants.sh --emit-inventory --check`. They had to be retrofitted into a late
phase as explicit regeneration tasks, declared files, verification criteria, and two Risks rows.

MEASURED {871, iss_1793927811619_YMJoHw} (class `scope-delta`, phase `implement`): a phase's Scope
Hypothesis predicted zero mentions of a renamed construct in any README; grep found a fourth
surface inside a GENERATED inventory block. Inspection of
`scripts/check-module-invariants.sh`'s `render_block` established that the Description column is
PRESERVED from the existing block (only Lines are refreshed), so that cell is hand-authored and a
hand edit SURVIVES regeneration. That is a non-obvious fact about a generated surface, and the
scope hypothesis predicted its opposite.

WHY THESE ARE ONE GAP. The harvester's own header (`scripts/plan-file-scope-harvest.sh`,
"Generated-surface appending") already documents the augmentation, its `.lean` trigger, its
capability guard (both generator scripts must exist under the resolved repo root, else the whole
addition is inert), and the fact that a plan omitting these "either blocks on the pre-commit
`typst-sync-check.sh` gate or fails `check-module-invariants.sh`'s INV check mid-implementation --
this has happened twice independently." The capability probe that decides whether the augmentation
applies is therefore ALREADY mechanized and already repo-agnostic. Nothing in the research-phase
contract consults it, so the research report can be complete on its own terms and still hand the
planner a surface inventory that is short by four paths.

THE DELIVERABLE is the research-phase contract: `context/processes/research-workflow.md` and the
research agent's own instructions should require a report whose scope inventory names the
generated/derived companion surface for every source file class it expects to be edited, together
with which generator owns each surface and whether any column or region of it is hand-authored
rather than regenerated. Decide deliberately whether the obligation is discharged by prose, by
invoking the existing harvester capability probe at research time, or by both; record the rejected
alternative on its own merits. A research phase cannot be asked to enumerate a repository-specific
generator set from nothing -- so weigh resolving it from the repository's own declarations
(`context/standards/repo-level-declarations.md` is the existing surface) against reusing the
harvester's probe directly.

SCOPE BOUNDARIES, binding. This record does NOT own the harvester's augmentation SET, nor the
containment behavior of a path it fails to augment: open record #839 owns both (its Item 1 settles
whether Scope Hypothesis contingency paths become a second harvest source, and its Item 1 Extended
owns the companion-surface rule keyed on "the phase touches any `.lean` file"). Do not change
`plan-file-scope-harvest.sh`'s augmentation set here. This record also does not own the LEAN
extension's plan-authoring prose record (#785) or its `plan-authoring-gate-collisions.md`
(#785, #840) -- if the `render_block` Description-preservation fact needs a durable home in a
lean-specific pattern note rather than in the core research contract, say so and propose adding it
to that record instead of writing into its declared files.

NOT a repair of this repository's generators. `scripts/check-module-invariants.sh`,
`scripts/typst-sync-check.sh`, `typst/generated/status.typ` and every inventory block are correct
as they stand; the Description-column preservation is deliberate behavior to be DOCUMENTED, not
changed.

EDIT TARGET, binding. Per `rules/source-store-deploy-boundary.md` this repository's `.claude/`
tree is a gitignored, disposable deploy artifact regenerated from a source store; a hand-authored
file under `.claude/**` is silently wiped by the next regeneration -- the edit appears to succeed
and has no lasting effect. Make every edit under the source store at the path mirroring the
deployed one. RE-DERIVE the store rather than trusting this note: `source_dir` lives PER-EXTENSION
at `.extensions.<name>.source_dir` in `<project-root>/.claude-extensions.json`, not as a
top-level key, so a top-level `jq -r '.source_dir'` returning null must NOT be read as the key
being absent. Re-derive with, for example:

  jq -r '.extensions.core.source_dir' .claude-extensions.json

which currently yields `/home/benjamin/.config/nvim/agent-system/extensions/core`. If `source_dir`
is absent or its path does not exist when this task runs, record that as an observation of its own
rather than silently hand-authoring under `.claude/**`.

NOTE ON file_scope AND THE EXTERNAL STORE. The store is a DIFFERENT git repository
(`/home/benjamin/.config/nvim/agent-system`), so the `agent-system/extensions/**` entries in this
task's declared `file_scope` do not resolve inside this repository and a phase commit here cannot
carry them. That mismatch is a known, separately-recorded defect (open backlog record #847) --
expect containment drops on those paths and do not treat them as this task's own defect.

PROVENANCE. The citations below are {task number, entry_id} pairs into
`specs/{NNN}_{SLUG}/issues.jsonl`, readable by `entry_id`; each is reproducible with
`jq -c 'select(.entry_id=="<id>")' specs/{NNN}_{SLUG}/issues.jsonl`. These defects were derived
from the aggregated issue logs of a five-task `/orchestrate` batch run and grouped by class across
tasks. The orchestrator's conclusion stage classified this record to channel (b) (agent-system
change); NO cited entry carries a contrary `suggested_channel` hint -- every one records
`suggested_channel: null`, verified directly.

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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 479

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
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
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

### 439. Rule on the propagation model for the bounded-wait agent contract
- **Status**: [NOT STARTED]
- **Task Type**: meta
- **Topic**: core-agent-system
- **Dependencies**: Task 431, Task 515

**Description**: # Proposed task: audit cross-extension duplication of the bounded-wait agent contract

## GOAL

Rule on whether the bounded-wait MUST/MUST NOT bullet pair (the agent-contract prohibition
against ending a turn to await a harness completion notification for a backgrounded local
verification/gate/build/test process) should be inherited from one canonical place instead of
restated as a literal copy in every carrying implementation agent file, and -- separately --
confirm whether any carrying agent's own surrounding prose contradicts the bullet pair the way
the lean extension's two implementation agents previously did.

## CORRECTED FRAMING (settled by a prior task; do not re-litigate the premise)

A prior task fixed the lean extension's two implementation agents
(lean-implementation-agent.md, lean-implementation-hard-agent.md), which had instructed the
forbidden detach-then-await-a-notification shape in direct contradiction to
core/agents/general-implementation-agent.md's Local Long-Running Command Discipline. That task's
own research found the OTHER ~14 implementation agents already carry the canonical bounded-wait
bullet pair correctly and already PASS both of lint-agent-contracts.sh's relevant checks (Check H
for bullet-pair presence, Check K for absence of the forbidden shape in surrounding prose). So
the open question for THIS task is **propagation architecture** -- one canonical source kept in
sync by a lint versus 14+ independently-maintained literal copies -- not an unfixed defect
requiring per-file repair. Do not frame this task's starting point as "~18 files may each carry a
divergent copy of the wait rule"; that framing was the prior task's own starting assumption and
was falsified by its research.

## STANDING CONSTRAINT (why literal copies exist at all)

An `@`-reference inside an agent body does NOT auto-resolve when Claude Code spawns a subagent.
This is why `agent-system/extensions/core/context/patterns/bounded-build-waiter.md`'s own
"Canonical Agent-Contract Bullet (Generated-Copy Source)" section is a generated-copy source
read by a human or a lint script, not an `@`-import: each in-scope agent body must carry a
literal copy of the bullet text, and `lint-agent-contracts.sh` Check H keeps every copy in sync
by comparing it against that source file. Any inheritance design this task proposes must either
work within this constraint (e.g. a build/deploy-time text-injection step that still leaves a
literal copy in the file the subagent actually reads) or justify overriding it with evidence that
subagent spawning now resolves `@`-references (it does not, as of this writing).

## TWO DECISIONS THE PRIOR TASK ALREADY MADE (binding on this task)

- The two lean implementation agents now carry the canonical bullet pair verbatim and are listed
  in lint-agent-contracts.sh's `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS` (Check H) like every other
  in-scope agent. Do not propose removing them from that array.
- `lint-agent-contracts.sh`'s `CHECK_K_EXCLUDED_RELATIVE_PATHS` array is now EMPTY (previously
  held the two lean paths as a time-boxed, now-discharged exclusion). The
  `is_excluded_from_await_notification` helper and the empty array remain in place so a future,
  differently-reasoned exclusion has a home -- this task may add a new exclusion to it if it
  finds a genuine case, but must not treat the empty array itself as unfinished work.

## REPRODUCE COMMANDS (carried forward so this task never re-derives them)

Check H's own re-audit command (from its comment block (c) in lint-agent-contracts.sh):
```
cd agent-system/extensions && for f in $(find . -name '*implementation*agent.md' | sort); do
  echo "$(grep -c run_in_background "$f") $(grep -c bounded-build-waiter "$f") $f"; done
```

Check K's own occurrence-set command (from its comment block in lint-agent-contracts.sh):
```
grep -rc 'completion notification' agent-system/extensions/*/agents/*.md
```

## WHAT THIS TASK SHOULD PRODUCE

- A ruling, recorded as a decision with rationale, on whether to keep the literal-copy-plus-lint
  model as-is, add a build/deploy-time generation step that still lands a literal copy, or some
  other mechanism -- not a vague "investigate" outcome.
- If the ruling changes the propagation mechanism: an implementation plan is a separate,
  subsequent step; this task's own scope is the ruling plus whatever minimal demonstration proves
  the chosen mechanism works for at least one agent file, not a full ~14-file migration in one
  pass.
- Confirmation (via the reproduce commands above, re-run fresh rather than trusted from this
  description) of which agents currently carry the bullet pair and which do not, since the set
  may have drifted since this description was written.

## NON-GOALS

- Re-litigating the lean extension's own fix (already completed, already verified green via
  lint-agent-contracts.sh and the regression suite `test-lint-agent-contracts-await-notification.sh`).
- Extending this contract to research agents -- `bounded-build-waiter.md`'s own "Item 4 Ruling:
  Research Agents Are Out of Scope Here, Not Dismissed" already rules that out of THIS
  mechanism's scope as a separate, explicitly deferred follow-up; this task may note it but
  should not fold it in.

## FILE SCOPE (expected; confirm and set precisely at plan time)

- agent-system/extensions/core/context/patterns/bounded-build-waiter.md
- agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh
- Whichever agent file(s) are chosen for the minimal demonstration, if the ruling changes the
  propagation mechanism.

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
