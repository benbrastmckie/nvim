# Implementation Plan: Task #794

- **Task**: 794 - Reduce orchestrate per phase overhead
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: Task 795, Task 796, Task 809
- **Research Inputs**: specs/794_reduce_orchestrate_per_phase_overhead/reports/01_phase-overhead-and-sizing.md
- **Artifacts**: plans/01_phase-overhead-and-sizing.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

The measured 9-phase/7-wave outcome traces to one confirmed root cause: `planner-agent.md` and
`context/workflows/task-breakdown.md` gate phase boundaries on nothing but a time ceiling
(`1-2 hours max`) and thematic cohesion (`Organize by feature or component`), never on a real
ordering or file-territory constraint. The second lever is `general-implementation-agent.md`
Stage 4D-iii, which writes a phase-end handoff after every phase close even when the same
dispatch continues straight on and no successor exists to read it. This plan changes the first,
narrows the second, and leaves `phase-closure.md` and `orchestrate-cycle-plan.sh` alone — the
research established that multi-phase dispatch is already permitted by contract and that the
per-cycle cost is derived from phase count, not an independent defect. Done when the three
source-store files carry the new rules, the deployed tree reflects them, and a record states a
disposition per investigation target with the projected reduction against the measured figures.

**Research integration**: all five executive-summary dispositions adopted as written. The
report's negative findings bound the scope: the phase heading marker,
`progress/phase-{P}-progress.json`, and the phase commit / `--no-revert` snapshot are each
mechanically read by a resuming dispatch or a script, so none is touched.

**Premise re-validation**: the dispatch flagged the description's `EVIDENCE ALREADY RECORDED AND
CITABLE` line (14 channel (b) proposals, the ~180s foreground-Bash backgrounding, the `setsid
nohup ... & pid=$!` trap, the consumer-repo fallback set). It was NOT re-verified and is NOT
acted on: the description declares those items separately actionable and out of subject, and no
phase, file target, or criterion below rests on any of them. Of the remaining carried figures,
research split them: the sizing-guidance cause is **confirmed** against the two named files, while
"prediction record" and `records/phaseN-logs/` are **refuted** as core-mandated artifacts (zero
repository-wide matches), so nothing is proposed for them. The 186k-294k token / 32-82 tool-call
/ 11-cycle figures are carried as the measured baseline the projection is stated against, never
re-derived.

## Goals & Non-Goals

**Goals**: gate a phase boundary on a stated ordering or territory constraint, with the negative
form stated explicitly; fire the phase-end handoff only when the dispatch is actually ending;
record a per-target disposition with the projected reduction.

**Non-Goals**: no change to `phase-closure.md` or `orchestrate-cycle-plan.sh`; no removal or
narrowing of the heading marker, progress file, or phase commit/snapshot; no change to the
postflight boundary, context flatness, or handoff validation.

## Risks & Mitigations

- New wording re-read as permitting thematic boundaries (M/M) — state the rule as an explicit
  negative, not only as a positive requirement.
- A conditional 4D-iii leaves a crash-prone dispatch without a handoff (M/L) — Stage 4C and
  CHECKPOINT-BEFORE-OVERFLOW already cover the mid-phase crash path; only the redundant
  healthy-and-continuing write is removed.
- Larger phases raise blast radius (L/M) — the per-phase `**Verification Tier**:` mechanism
  already scales the covering check to the actual edit set regardless of phase size.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

One real edge, the only one present: the deployed tree cannot be regenerated until the
source-store edits exist. The three content files are mutually disjoint in territory with no
ordering edge between them, so they stay in one phase rather than three thematically-named ones —
this plan is authored to the rule it installs.

---

### Phase 1: Install the Ordering/Territory Boundary Rule and Narrow the Phase-End Handoff [COMPLETED]

**Goal**: all three source-store guidance files carry the new rules, and the one coupled
generated surface the edits stale is reconciled in this same phase.

**Tasks**:
- [x] In `planner-agent.md` Stage 4, replace step 2's `What are the logical groupings?` framing
      and step 3's `1-2 hours max` ceiling with a requirement that each boundary name either a
      real ordering constraint (a later step genuinely cannot start or be verified until an
      earlier one lands) or a real file-territory constraint (non-overlapping ownership
      permitting concurrent dispatch in one wave). Include the explicit negative: a thematic or
      feature-based grouping alone is not sufficient grounds. *(completed)*
- [ ] Reconcile the same file's two other restatements of the old ceiling — the Stage 3
      complexity table's `Phase Count` column (1-2 / 2-4 / 4-6 phases by complexity) and MUST NOT
      item 2 (`Create phases longer than 2 hours`) — so neither continues prescribing a count or
      a duration cap contradicting Stage 4.
- [x] In `task-breakdown.md`, make the same change at its four sites: the `Identify Major Phases`
      / `Break Into Small Tasks` block, the `1-2 hours maximum per task` bullet, the
      `Group Related Work` / `Organize by feature or component` guidance, and the
      `Small, focused tasks (1-2 hours)` bullet. Add a worked contrast showing one ordering edge
      yielding a small phase count against the same work split thematically.
      *(completed: also edited a fifth, unenumerated occurrence in the top Quick Reference block
      — see deviation 1.2 in phase-1-progress.json)*
- [x] In `general-implementation-agent.md` Stage 4D-iii, make the phase-end handoff conditional
      on the dispatch actually ending (the final phase, or an imminent Stage 4C context-pressure
      stop) and state that it is skipped when the same dispatch continues directly into the next
      phase. Preserve verbatim the staged-into-the-phase-commit / no-separate-commit constraint
      and the `handoff_count` non-increment rule. *(completed)*
- [x] Reconcile that file's Stage 4D step-4 restatement (`write a progressive handoff (Stage
      4D-iii)`, currently unconditional) so it does not contradict the narrowed 4D-iii.
      *(completed)*
- [x] Regenerate the coupled line count:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/workflows/task-breakdown.md`
      (the full repo-root-relative path is required; the bare `entry.path` form exits 2).
      *(completed: source-store invocation refuses to run from the source-store scripts/ tree —
      the deployed `.claude/scripts/generate-context-line-counts.sh` copy was run instead, which
      correctly derives repo root and updates the same `index-entries.json`; line_count 312 -> 345,
      matching `wc -l`)*
- [x] Review that note's registration descriptions against its new content, with a stated
      conclusion for each: the `index-entries.json` `summary` field (currently `Task breakdown and
      decomposition workflow`) and the extension `README.md` row. The README row was confirmed
      ABSENT at authoring time (`grep -n task-breakdown agent-system/extensions/core/README.md`
      returns nothing) — record that absence rather than creating a row. Do not record "no
      registration change required" for `summary` without reading it against the new content.
      *(completed: `summary` re-read against the new content — still accurate, since the new
      ordering/territory rule and worked contrast are additions within the same "task breakdown
      and decomposition" scope, not a scope change, so no summary edit; README row re-confirmed
      absent, exit 1 on the same grep)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the declared set is three prose-guidance files plus one numeric
`line_count` field in a schema-validated registry, and the check covering exactly that set is
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lint-agent-contracts-heartbeat.sh,test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-plan-file-scope-harvest.sh,test-roadmap-command-registration.sh`
— the real suites `suite_selection_select` returned for this phase's whole declared path set in
one invocation (that output was mixed, so the `__FULL_SWEEP__` sentinel it also returned is
deliberately not claimed), run directly against the source store because the edits are not yet
redeployed.

**Scope Hypothesis**: the edit sites are hypothesized to be the three in `planner-agent.md`, four
in `task-breakdown.md`, and two in `general-implementation-agent.md` enumerated above. Confirm at
HEAD by re-grepping for `1-2 hour`, `logical grouping`, `Organize by feature`, and `4D-iii` across
the three files before editing; if the set differs, edit what is actually there and note the
divergence in the progress file rather than forcing the list above.

**Files to modify**:
- `agent-system/extensions/core/agents/planner-agent.md` - Stage 4 boundary rule; Stage 3 phase-count column and MUST NOT item 2 reconciled
- `agent-system/extensions/core/context/workflows/task-breakdown.md` - same rule at its four sites, plus the worked contrast
- `agent-system/extensions/core/agents/general-implementation-agent.md` - 4D-iii made conditional; Stage 4D step 4 reconciled
- `agent-system/extensions/core/index-entries.json` - regenerated line count for the edited note; its summary field reviewed against the new content

**Verification**:
- The source-store `--only` run named above passes.
- `grep` confirms no remaining unqualified `1-2 hour` phase ceiling or
  `Organize by feature or component` boundary advice in either sizing file, and that the explicit
  negative form is present.
- `git diff` confirms the staged-into-the-phase-commit constraint, the `handoff_count`
  non-increment rule, the heading marker, and the progress-file mechanics are unchanged.
- The deployed-vs-source drift gate (`verify-deploy.sh`) is NOT asserted clean at this phase; it
  is deferred by name to Phase 2, which regenerates the deployed tree.

---

### Phase 2: Redeploy and Record the Per-Target Dispositions [COMPLETED]

**Goal**: the deployed `.claude/` tree reflects the source-store edits, and a durable record
states a disposition per investigation target with the projected reduction.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree.
      *(completed: RESULT=landed_verify_clean, 43 checks, 0 failures; the deployed
      `.claude/context/index.json` entry for `workflows/task-breakdown.md` confirms
      `line_count: 345` matching source, and the deployed
      `general-implementation-agent.md`/`planner-agent.md` both carry the new text)*
- [x] Write the per-target disposition record into this task's completion summary (authored at
      Stage 5; the durable carrier for this record, not a dispatch-created sidecar). One stated
      disposition each: (a) per-phase artifacts — phase-end handoff NARROWED; progress file,
      heading marker, and commit KEPT with the evidence that each is mechanically read;
      "prediction record" and `records/phaseN-logs/` NO ACTION as unreproducible against current
      core; (b) phase-sizing guidance — CHANGED, new rule quoted; (c) single-phase-per-dispatch —
      KEPT, with `phase-closure.md`'s own text as the evidence that multi-phase dispatch was
      already permitted; (d) per-cycle admission cost — NO INDEPENDENT CHANGE, derived from phase
      count times dispatch granularity. *(completed — see summary's Decisions section)*
- [x] In that same record, state the projected per-phase reduction against the measured baseline
      (9 phases / 7 waves, 186k-294k tokens and 32-82 tool calls per dispatch, 11 cycles),
      derived from the phase count the single genuine ordering edge in that work supports
      (roughly four) and from the handoff writes removed once a dispatch closes more than one
      phase. State it as a projection; do not restate any measured figure as newly verified.
      *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- `specs/794_reduce_orchestrate_per_phase_overhead/summaries/01_phase-overhead-and-sizing-summary.md` - the per-target disposition record and the projected reduction

**Verification**:
- This phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh` over this task's touched paths, or
  `bash .claude/scripts/verify-deploy.sh --only-gate N[,M...] --skip-unchanged`), which must now
  include a clean deployed-vs-source drift result — the gate Phase 1 deferred here by name.
- The complete gate set is deferred to the orchestration close (`/orchestrate` Move 4 batch gate
  stage), never invoked independently as this phase's own criterion.
- `bash .claude/scripts/validate-artifact.sh <summary-path> summary` passes.
- The record names all four investigation targets with a disposition and evidence for each.

---

## Testing & Validation

- [ ] The source-store `--only` suite run named in Phase 1's Tier Justification passes.
- [ ] `generate-context-line-counts.sh --write --only` leaves the entry's line count matching
      `wc -l` on the edited note and leaves `summary`, `keywords`, `domain`, `subdomain`,
      `task_types`, and `commands` on that entry untouched.
- [ ] Post-redeploy, the drift gate reports no drift for the three edited files.
- [ ] Diff inspection confirms the three recovery mechanisms (heading marker, progress file,
      phase commit) are untouched, satisfying the "do not remove an artifact that crash recovery
      reads" non-goal.

## Artifacts & Outputs

- Edited: the four source-store files listed in Phase 1.
- Regenerated: the deployed `.claude/` tree.
- Written: `specs/794_reduce_orchestrate_per_phase_overhead/summaries/01_phase-overhead-and-sizing-summary.md`.

## Rollback/Contingency

All edits are text edits to four tracked source-store files plus a regenerable deployed tree, each
landing in its own phase commit. To revert, revert the phase commit(s) and re-run
`bash .claude/scripts/deploy-headless.sh`. If an intentional rollback must discard uncommitted
work, take the snapshot first per `context/contracts/recovery.md`'s rollback rung (which names the
invocation shape and its out-of-scope override flag) before running the destructive command.
