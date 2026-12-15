# Implementation Plan: Task #745

- **Task**: 745 - Rule on the agent-system / core-agent-system topic boundary and document it or fold the split
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: None
- **Research Inputs**: specs/745_topic_boundary_ruling_and_roster_docs/reports/01_topic-boundary-ruling.md
- **Artifacts**: plans/01_topic-boundary-fold.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

The research report rules disposition (b): the `agent-system` / `core-agent-system` split is
stale, carrying no documented and no mechanically-producible distinction, so the roster folds to
a single `agent-system` topic. This plan executes that fold in `specs/state.json`, reconciles the
rest of `active_topics` against the topics live entries actually carry (criterion 3 demands exact
agreement), records the rule and its grounds in the two source-store doc targets, and redeploys.
Done when a grep for each topic name under `agent-system/**` resolves to a stated rule, the
roster agrees both directions, and `deploy-headless.sh` verifies clean.

### Research Integration

The ruling and its four grounds come from the report unchanged (zero documentation under
`agent-system/**` or `.claude/context/**` — re-confirmed at plan time, grep still returns zero
hits; a file-scope-identical duplicate task pair spanning the boundary; interleaved creation
dates; a Mode C heuristic structurally unable to emit `core-agent-system`). `manage-topics.sh`
needs **no behavioural change** — `set`/`add`/`remove` are exactly the primitives the fold
requires. Stated explicitly per the dispatch's instruction not to widen silently.

## Goals & Non-Goals

**Goals**: fold every live `core-agent-system` entry to `agent-system` and drop the value from
`active_topics`; make `active_topics` and the live-topic set agree exactly; record the
flat-roster rule in `task-order-format.md`'s Topic Taxonomy section; record Mode C as
deliberately path-only and already consistent with a flat roster.

**Non-Goals**: milestone division of the undivided roadmap bucket (owned by `/roadmap`);
re-deciding `task-order-format.md`'s no-global-taxonomy rule, which stays unmodified; fixing Mode
C's stale `.claude/` / `specs/` path-prefix row, which does not match `agent-system/extensions/**`
(file as its own task); any change to `manage-topics.sh`.

## Decisions

- **The documented roster is `active_topics` itself**, not a second enumeration copied into a
  cross-project template. `task-order-format.md` is shared source-store content, so a hardcoded
  roster there goes stale within days; the doc instead states that `active_topics` *is* the
  canonical roster and must agree exactly with the topics task entries carry. Criterion 3 is then
  discharged by Phase 1's reconciliation, not by a duplicate list.
- **`agent-system-quality` folds to `agent-system` by the same rule this task rules** — one
  `not_started` entry, absent from `active_topics`, no mechanical discriminator. Applying the
  ruling to the roster that exists, not only the pair the description names, is what owning the
  roster's coherence means.
- **`nix extension` normalizes to `nix-extension`, not Mode C's `nix-config`** — kebab-case is the
  stated convention, and this matches the surviving sibling naming (`solver-extension`). Mode C's
  `nix-config` row belongs to the out-of-scope staleness finding.
- **`completed`-status entries carrying off-roster topics are left alone** — archival removes
  them from `active_projects`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases 1 and 2 hold disjoint file territory (`specs/**` vs `agent-system/**`) and can run in
parallel.

### Phase 1: Fold the topic and reconcile the roster [COMPLETED]

**Goal**: `specs/state.json` carries no `core-agent-system` reference, and `active_topics` agrees
exactly with the topics live task entries carry.

**Tasks**:
- [x] Re-measure at HEAD: the `core-agent-system` entry list, the full topic group-by, and `active_topics`. *(completed: 12 live core-agent-system entries at HEAD, not 20 -- the plan's 20 figure counted completed entries too; active_topics held 4 orphaned values, not 3)*
- [x] For each live `core-agent-system` entry except 745, `bash .claude/scripts/manage-topics.sh set <N> agent-system`. Run 745's own `set` last. *(completed: 860, 859, 849, 842, 757, 454, 480, 566, 605, 768, 769, then 745)*
- [x] Fold the live `agent-system-quality` entry with `manage-topics.sh set <N> agent-system`. *(completed: 824)*
- [x] Normalize the live `nix extension` entry: `manage-topics.sh set <N> nix-extension`, then `manage-topics.sh remove "nix extension"`. *(completed: 813)*
- [x] `manage-topics.sh remove core-agent-system` once no entry references it. *(completed)*
- [x] `manage-topics.sh remove <topic>` for each orphaned `active_topics` value (one no live entry carries). *(deviation: altered — found a 4th orphaned value, orchestrate-triage (zero live entries, 2 completed-only), beyond the plan's 3-value hypothesis; removed opencode, lean-extension, typescript-extension, orchestrate-triage)*
- [x] `bash .claude/scripts/generate-todo.sh`. *(completed)*
- [x] Confirm agreement both directions: no live topic absent from `active_topics`, no `active_topics` value unused. *(completed: 12 topics, exact match both directions via comm -23/-13)*

**Timing**: 30 minutes

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: At plan time 20 live entries carried `core-agent-system`, `active_topics`
held 3 orphaned values (`opencode`, `lean-extension`, `typescript-extension`), one `not_started`
entry carried `agent-system-quality`, one carried `nix extension`, and two `completed` entries
carried a null topic. Every figure is a hypothesis — these counts moved between the research
round and this one through intervening archival and will move again. Re-measure at HEAD with the
first task above, act on what is there, and report any entry the ruling cannot place.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md`
covers this phase — the edit changes only values of an existing optional string field through the
sanctioned `manage-topics.sh`/`state-write.sh` writer and regenerates one fully generated file,
with no schema or code change; the selector was run once over both declared paths.

**Files to modify**:
- `specs/state.json` - topic fields on the folded entries; `active_topics` reconciled
- `specs/TODO.md` - regenerated by `generate-todo.sh`

**Verification**:
- `jq` shows zero entries carrying `core-agent-system` and no such member in `active_topics`.
- The live-topic set and `active_topics` are equal as sets, both directions.
- `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md` passes.
- `bash .claude/scripts/generate-task-order.sh` emits no undeclared-topic warning.

---

### Phase 2: Record the flat-roster rule in the source store [COMPLETED]

**Goal**: Both doc targets state the rule, so a grep for either topic name under
`agent-system/**` resolves to a stated rule rather than zero hits.

**Tasks**:
- [x] In `task-order-format.md`'s `### Topic Taxonomy` section (confirmed present at plan time, line 121), add a subsection stating: `active_topics` is the project's canonical roster and must agree exactly with the topics task entries carry; and two candidate topic strings for what looks like one body of work are one topic unless a mechanical rule (a Mode C heuristic row, a per-task-type routing split, or equivalent) can tell them apart. Cite this repository's `agent-system` / `core-agent-system` case as the worked example with its grounds, and leave the existing no-global-taxonomy prose unmodified. *(completed: new "Roster Agreement and the One-Topic-Per-Concept Rule" subsection added)*
- [x] In `topic-assignment-pattern.md`, add a short note under `### Path heuristic table` recording that the heuristic is deliberately path-only, assigns by path with no topic-boundary judgment, and emits exactly one topic for agent-system-layer work by design — consistent with a flat roster, requiring no output change. *(completed)*
- [x] Authoring constraints for both edits: no task numbers (`rules/no-task-references-in-deliverables.md`) and no record-versioning phrasing — no "formerly", "no longer", "previously", "supersedes", "was folded from". State the rule and grounds as current design. *(completed: check-task-references.sh clean; added-lines grep for the forbidden phrases returned nothing)*
- [x] Review both files' registration descriptions against the new content and state a conclusion for each: the two `index-entries.json` `summary` fields, and the extension `README.md` row — confirmed at plan time that `agent-system/extensions/core/README.md` carries no row for either file, so there is none to update; record that conclusion rather than assuming it. *(completed: both summary fields remain accurate as-is; README.md confirmed to carry no row for either file at implementation time)*
- [x] Regenerate the coupled `line_count` fields: `bash .claude/scripts/generate-context-line-counts.sh --write` (writes the source `index-entries.json`, never the deployed index). *(completed: core 191/191 exact, 0 changed on final pass)*

**Timing**: 60 minutes

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`
covers this phase — the source-store form is named rather than `verify-touched.sh` because these
edits are not yet redeployed and `verify-touched.sh` resolves against the deployed mirror first;
the selector was run once over all three declared paths and its real suite names are reproduced
here (its mixed output's `__FULL_SWEEP__` sentinel, from the two pure-guidance markdown files, is
not a claimable suite name and is deliberately not reproduced).

**Files to modify**:
- `agent-system/extensions/core/context/formats/task-order-format.md` - Topic Taxonomy subsection stating the roster-agreement invariant and the flat-roster rule
- `agent-system/extensions/core/context/patterns/topic-assignment-pattern.md` - note under the Path heuristic table recording it as deliberately path-only
- `agent-system/extensions/core/index-entries.json` - `line_count` for both edited entries; `summary` fields reviewed against new content

**Verification**:
- `grep -rn "core-agent-system" agent-system/` resolves to the stated rule in
  `task-order-format.md`, not zero hits.
- `bash .claude/scripts/check-task-references.sh` reports no new occurrence under
  `agent-system/**`; neither edited file contains record-versioning phrasing.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports clean.
- The source-store suite subset named in Tier Justification passes.
- The deployed-vs-source drift gate is NOT discharged here and is deferred by name to Phase 3's
  redeploy, which declares `__WHOLE_TREE__`.

---

### Phase 3: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/**` tree carries the source-store edits and the full gate set is
discharged.

**Tasks**:
- [ ] Measure the whole-tree gate at HEAD *before* concluding anything about this task's own effect: `bash .claude/scripts/verify-deploy.sh`. If a gate is already red from unrelated commits (Gate 20's eager-load budget is the known case), confirm via `git log` that the overage predates this dispatch and close baseline-relative with a Reasoned Exclusions record. *(deviation: skipped — this dispatch's own Batch Gate Deferral directive requires discharging this phase against a scoped narrowing instead of an independent unscoped full sweep under this multi-task /orchestrate batch; the plan's own Phase 3 verification bullet 2 already anticipates this. Ran a scoped `verify-touched.sh --task-dir ... <5 explicit touched paths>` instead — see verification notes)*
- [x] `bash .claude/scripts/deploy-headless.sh`. *(completed: first attempt hit a load-correlated gate6 timeout (self-flagged CONTENTION, confirmed non-regression by an isolated re-run of lint-agent-contracts.sh: 0 failed in 22s); second deploy-headless.sh run came back RESULT=landed_verify_clean, 43/43 checks)*
- [x] Confirm `grep -rn "core-agent-system" .claude/context/` now reaches the deployed copy of the stated rule. *(completed: 3 hits in the deployed task-order-format.md)*
- [x] `bash .claude/scripts/tests/run-all.sh --only test-manage-topics-create-order.sh`. *(completed: 1 passed, 0 failed)*
- [x] Re-confirm Phase 1's roster agreement at HEAD, in case a concurrent sibling added a task carrying a new topic mid-run. *(completed: 12 topics, exact match both directions; all remaining core-agent-system references in state.json belong to completed entries, left alone per the plan's Decisions)*

**Timing**: 30 minutes

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: No gate baseline is measured at plan time (light tier). The implementer
measures `verify-deploy.sh` at HEAD as this phase's first task and phrases the pass relative to
that measured baseline if any gate is already red.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree

**Verification**:
- `deploy-headless.sh` completes and `verify-deploy.sh` is clean, or clean relative to the
  baseline measured in this phase's first task with the exclusion recorded.
- Under `/orchestrate` this phase's own in-dispatch obligation is the scoped touched-path check
  over its declared paths plus explicit deferral of the complete gate set to the orchestration
  close; it does not invoke an independent full battery as its own criterion.
- `test-manage-topics-create-order.sh` passes.

## Testing & Validation

- [x] Zero live task entries carry `core-agent-system`; the value is absent from `active_topics`.
- [x] `active_topics` and the live-topic set are equal as sets, both directions.
- [x] `grep -rn "core-agent-system" agent-system/` resolves to a stated rule, not zero hits.
- [x] No task-number reference and no record-versioning phrasing in either edited doc.
- [x] `generate-context-line-counts.sh --check` clean.
- [x] `test-manage-topics-create-order.sh` passes; `deploy-headless.sh` completes with
      verification clean, or clean relative to a measured, recorded baseline. *(second attempt: RESULT=landed_verify_clean, 43/43; first attempt's gate6 failure confirmed load-correlated on isolated retry)*

## Rollback/Contingency

Each phase's edits revert independently by `git revert` of that phase's own commit; the two
phases touch disjoint files. A `manage-topics.sh set` is idempotent and reversible by a second
`set` back to the prior value, so Phase 1 needs no snapshot-then-rollback. If a working-tree
rollback does become necessary, follow `context/contracts/recovery.md`'s rollback rung for the
exact invocation shape rather than emitting a bare precautionary snapshot.
