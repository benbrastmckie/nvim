# Implementation Summary: Task #548

- **Task**: 548 - Harvest a plan's declared contingency files into file_scope, and stop the
  containment drop from losing a legitimately-modified file
- **Status**: [COMPLETED]
- **Started**: 2026-12-09T00:00:00Z
- **Completed**: 2026-12-09T00:45:00Z
- **Effort**: 2.5 hours
- **Dependencies**: 536 (completed)
- **Artifacts**: plans/01_scope-hypothesis-contingency-path-obligation.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Closed the gap where a plan's `**Scope Hypothesis**:` naming a specific contingency file path
was never harvested into `file_scope`, causing `git-commit-scoped.sh`'s V10 containment guard to
drop the path from the commit pathspec when the contingency was taken at implementation time.
The fix is an authoring obligation (option b), not a harvester change: a Scope Hypothesis naming
a specific file path must also list that path in the owning phase's `Files to modify` block. Both
decisions this record owed are recorded as documented rulings against already-shipped
mechanisms, and a behavior-pin regression fixture was added to lock in the harvester's current,
unchanged parsing behavior.

## What Changed

- `agent-system/extensions/core/context/formats/plan-format.md` — new `### Scope-Hypothesis
  contingency-path declaration obligation` subsection, immediately after `### Counts-are-
  hypotheses obligation` and before `### Scope-Hypothesis / task-list self-consistency
  obligation`. States the authoring obligation, reaffirms (does not reverse) that `**Scope
  Hypothesis**:` is never a harvest source, explains why a contingency PATH differs from a
  contingency COUNT, and declares its enforcement level as advisory prose only.
- `agent-system/extensions/core/agents/planner-agent.md` — Stage 4 item 17 ("Declare a
  Contingency Path Named in a Scope Hypothesis in the Same Phase's `Files to modify`") plus a
  matching `**MUST NOT**:` list entry (item 17), both pointing at the new subsection.
- `agent-system/extensions/core/scripts/plan-file-scope-harvest.sh` — one header-comment
  cross-reference sentence beside the existing "deliberately never treated as a second harvest
  source" statement, naming the new authoring obligation as where the gap is closed. No
  executable change.
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` for
  `plan-format.md` (1627 -> 1665), confirmed clean via `generate-context-line-counts.sh --check`
  (zero drift across the whole corpus).
- `agent-system/extensions/core/scripts/tests/test-plan-file-scope-harvest.sh` — added Case 34:
  a behavior-pin fixture reproducing the measured LadderPumpType shape (a Scope Hypothesis naming
  a contingent file path not present in `Files to modify`), asserting the harvester's output
  excludes the contingent path while the phase's actually-declared path survives. Suite total
  rose from 56 to 57 passing cases; no pre-existing case was modified.
- Redeployed via `deploy-headless.sh` (Phase 3) to carry all source-store edits into the deployed
  `.claude/` tree.

## Decisions

- **ITEM 1 resolves as option (b)** (authoring obligation), not option (a) (second harvest
  source). Option (a) was rejected on its merits: it would make the harvester parse free-form
  prose for structured path data, reversing a design choice stated twice in `plan-format.md` and
  a third time in the harvester's own header, and would require distinguishing a contingency PATH
  from a contingency COUNT inside one free-text field. Option (b) costs zero harvester code and
  puts the duplication burden on the author, who already knows which of the two a given line
  asserts.
- **Decision 1: the `--allow-out-of-scope` flag is rejected.** The question this record posed
  ("is a warning a sufficient terminus for a V10 drop?") is already answered in production by a
  *different* site's mechanism: `git-commit-phase.sh`'s `propose_file_scope_addition()` deposits
  every containment-dropped path into the dispatching task's own `.return-meta.json`
  `proposed_file_scope` array, and the implement postflight unions it into `state.json`.
  `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/summaries/01_close-plan-file-scope-gap-summary.md`
  added the mechanical before/after `proposed_file_scope` comparison to this agent's own
  Containment Self-Check protocol, replacing "read the WARNING output" with a structural trigger
  for a scoped follow-up commit; `specs/archive/501_cycle_postflight_containment_parity/summaries/01_containment-predicate-parity-summary.md`
  explicitly ruled this guarded recovery route "already-landed territory." A new flag would be
  strictly redundant with an already-shipped, already-cheaper honest path, so V10's drop-and-warn
  posture stands unchanged.
- **Decision 2: widening a lint-ledger file into a default-permitted scope is rejected.** Both
  existing widening mechanisms exclude this class on an articulable axis, so a third bespoke
  literal would misclassify it: `engine_written_state_paths` widens paths the orchestration
  engine itself writes, never anything an implementing agent edits; `derived_artifact_probes`'
  `derived_output_dirs` widens a path a build-free `check_command` can verify against its inputs.
  A `scripts/nolints.json`-class file is implementer-edited AND its correctness is a semantic
  judgment (which hypotheses a proof does not read) that no build-free command can verify — only
  its syntactic well-formedness. The existing deposit-and-recover loop (decision 1's mechanism)
  already covers this class without requiring a widening.
- **ITEM 1 EXTENDED's `FormalSystem.lean` residual is out of this task's reach.** The harvester's
  header directs that a genuine trigger-glob-to-path coupling be declared as a
  `coupled_generated_surfaces` / `derived_artifact_probes` entry in the owning repository's
  `.claude-extensions.json`, not hardcoded a fifth time. That repository is BimodalLogic, so per
  `rules/source-store-deploy-boundary.md`'s task-siting subsection the work belongs there, not in
  this repository's shared source store.

## Plan Deviations

- None (implementation followed plan).

## Reasoned Exclusions

- **Item**: No new case was added to `test-git-commit-scoped.sh`, despite the originating
  record's verification line naming that suite.
  **Reason**: Decision 1 (reject `--allow-out-of-scope`) changes no behavior in
  `git-commit-scoped.sh` — it is a documented ruling against an already-shipped mechanism at a
  different site, not a code change to V10 itself. That suite's existing V10 series already pins
  the exact drop-and-warn posture this ruling preserves: Z1-Z10 (the `file_scope`-Containment
  chokepoint), Z11-Z14 (deep-glob containment coverage), Z15-Z18 (the engine-written-state
  widening), and Z19 (the `.claude/`-only strip-to-empty case).
  **Evidence**: Verified at HEAD via `grep -n` for each marker in
  `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` immediately before this
  phase began — all four case ranges (Z1-Z10, Z11-Z14, Z15-Z18, Z19) are present and unchanged.

## Verification

- Build: N/A (prose plus one test fixture plus one regenerated JSON number)
- Tests: Passed — Phase 1's 17-suite set (`suite_selection_select` over the 4 touched paths)
  green via `run-all.sh --only`; Phase 2's `test-plan-file-scope-harvest.sh` (57 passed, 0
  failed, Case 34 present by name) and `test-skill-base-lifecycle.sh` green;
  `generate-context-line-counts.sh --check` reports zero drift repo-wide.
- Files verified: Yes

## Impacts

- A plan author who declares a contingency file path in a Scope Hypothesis now has an explicit,
  checked-by-convention obligation to also list it in `Files to modify`, closing the gap that
  caused a real, measured revert (the LadderPumpType split).
- `plan-file-scope-harvest.sh`'s own documented behavior is pinned by a regression fixture, so a
  future unintentional change to it (e.g. someone later deciding to parse Scope Hypothesis prose)
  will be caught rather than silently shipped.
- No change to `git-commit-scoped.sh`'s V10 drop-and-warn posture, fail-open paths, V6's
  partial-drop gate, or V9's out-of-repository classification — all confirmed unchanged by design.

## Follow-ups

- Phase 3's `deploy-headless.sh` redeploy landed (`RESULT=landed_verify_red`, exit 3): this
  task's source-store edits are now in the deployed tree, but the internal fast-gate sweep
  failed Gate 20 (orchestrator context budget lock) on
  `skills/skill-orchestrate/SKILL.md` (measured 31917 B against its 31500 B ceiling, last
  reviewed ceiling move 2026-12-07 landed at 31104 B). This drift is unrelated to this task —
  none of this task's edits touch that file, and it is not in this task's declared
  `file_scope`. Recorded as a non-blocking issue; this task's own scoped discharge is
  `verify-touched.sh` over its 6 touched paths (18 suites selected, 18 passed, 0 owed), per
  the dispatch's Batch Gate Deferral directive; the ceiling overage itself is deferred to the
  once-per-batch close, attributed to whichever sibling task's `modified_files` actually caused
  it.
- `/home/benjamin/Projects/BimodalLogic/scripts/nolints.json` was found CLEAN (not uncommitted)
  at this phase's start — `git status --short scripts/nolints.json` in that repository returned
  nothing, and `git log --oneline -1 -- scripts/nolints.json` there shows it was committed by a
  later task (`task 889 phase 2: append the unusedArguments ledger row`) since this record was
  filed. Raised per the plan's instruction; no action taken here, consistent with this being a
  source-store-scoped record.
- ITEM 1 EXTENDED's `FormalSystem.lean` residual remains open as a BimodalLogic-local
  `.claude-extensions.json` declaration gap — out of this task's `file_scope` and this
  repository's reach; a task to close it, if wanted, must be sited in that repository per
  `rules/source-store-deploy-boundary.md`'s task-siting subsection.

## References

- `specs/548_plan_contingency_file_scope_and_containment_drop/plans/01_scope-hypothesis-contingency-path-obligation.md`
- `specs/548_plan_contingency_file_scope_and_containment_drop/reports/01_contingency-file-scope-harvest-gap.md`
- `specs/archive/446_close_the_plan_to_file_scope_reconciliation_gap/summaries/01_close-plan-file-scope-gap-summary.md`
- `specs/archive/501_cycle_postflight_containment_parity/summaries/01_containment-predicate-parity-summary.md`
