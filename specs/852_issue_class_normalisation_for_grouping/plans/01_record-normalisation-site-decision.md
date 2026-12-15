# Implementation Plan: Task #852

- **Task**: 852 - Issue class normalisation for grouping
- **Status**: [IMPLEMENTING]
- **Effort**: 1.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/852_issue_class_normalisation_for_grouping/reports/01_issue-class-normalisation-grouping.md
- **Artifacts**: plans/01_record-normalisation-site-decision.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

The task's DELIVERABLE is "decide and record whether normalisation belongs at write time in
`issue-record.sh`, at group time in the aggregator, or both". Research established that the
mechanism is already live (`scripts/lib/class-fold.jq`, consumed by
`orchestrate-conclusion-aggregate.sh` and `conclusion-promotion-candidates.sh`) and that the
described fragmentation does not reproduce here. What is missing is the **record**: no durable
file states *where* normalisation lives or *why* the other two sites were rejected, so the
question is answerable only by reading three scripts — which is how it came to be re-opened.
This plan lands that record as a prose subsection in `context/formats/issue-log.md`, reconciles
the coupled `line_count`, and redeploys. It re-implements nothing and does not widen into alias
curation.

### Research Integration

- The decision is already made and is not re-litigated: group time only, write time
  non-mutating and warn-only. Grounds live in
  `specs/archive/477_normalize_issue_log_class_vocabulary/summaries/01_class-vocabulary-normalization-summary.md`
  (D1, D5) and
  `specs/archive/799_promote_conclusion_channel_b_evidence_to_tasks/summaries/01_promote-channel-b-evidence-summary.md`.
- The description's MEASURED figures (34 non-seed classes; 12 `plan deviation`; 3 `scope drift`)
  were refuted for this repository by the research round's live run; they are carried as
  refuted, not as scope, and are not re-measured here.
- Research Recommendation 2 (semantic alias curation) is a Non-Goal below.

## Goals & Non-Goals

**Goals**:
- Record in one place which site owns issue-log `class` normalisation and why the other two
  candidate sites are rejected, with the open-enum Extensibility Rule visibly intact.
- Leave the deployed tree consistent with the source store.

**Non-Goals**:
- Adding or changing any entry in `class_aliases` (the deferred semantic long tail).
- Any change to `issue-record.sh`'s warn-only posture, or any validation added to it.
- Any change to the 18-class seed enum, or to `class-fold.jq`'s executable logic.
- Re-measuring the description's refuted figures.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| New prose implies a closed enum | H | L | Phase 1 re-reads the subsection against `### Extensibility Rule` |
| Record-versioning or task-number language leaks into `agent-system/**` | M | M | Phase 1 runs both lints; the subsection names no prior record |
| Redeploy fast-gate FAILs on a sibling task's drift | M | M | Phase 2 attributes any FAIL via `git log`/`git status` before acting |

## Decisions

- **D1**: Discharge the deliverable as a documentation record, not a code change — the decision
  it records already holds in live code, so re-implementing it would create a second mechanism.
- **D2**: The record lands in `context/formats/issue-log.md`, not `class-fold.jq`'s header: the
  header documents the module, while the missing piece is the *site* decision, which belongs
  with the field's own contract where a reader asking "may I normalise this?" looks.
- **D3**: `agent-system/extensions/core/README.md` is NOT a declared review target. Verified at
  plan time (`grep -n "issue-log" README.md`): the extension README carries no row for this
  file, so the Registration-description review obligation's README clause ("where one exists")
  is not owed. The `index-entries.json` `summary` clause is owed and is declared.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Record the Normalisation-Site Decision in issue-log.md [COMPLETED]

**Goal**: `context/formats/issue-log.md` states where class normalisation lives, why the two
rejected sites are rejected, and where a curated semantic alias is added — so the question is
answerable from one file.

**Tasks**:
- [x] Add a `### Where Normalisation Lives` subsection under `## Class Value Shape`, placed
      after the existing case/separator-fold paragraph and before `### Promoting a Class`.
      *(completed)*
      Content, stated as current design only:
      - Normalisation is **group-time (read-time) only**. `scripts/lib/class-fold.jq` is the
        single jq-side home (`fold_class`, `class_aliases`, `canon_class`,
        `most_frequent_raw`), consumed by `scripts/orchestrate-conclusion-aggregate.sh` for
        cross-task grouping and `scripts/conclusion-promotion-candidates.sh` for
        cross-invocation channel-(b) grouping. A stored `class` value is byte-identical before
        and after any reader folds it.
      - Write time is **non-mutating and warn-only**: `scripts/issue-record.sh`'s
        `issue_fold_class()` folds only to choose which stderr warning to print, then appends
        the caller's `--class` value exactly as given and never refuses it.
      - Why not write time: rewriting on write would close the open enum by the back door and
        destroy the raw spelling `class_variants` audit trails carry and any later
        alias-curation decision needs as evidence.
      - Why not both: a second *mutating* site would have to stay in lockstep with the jq fold,
        whose bash twin is already a declared SHARED FRAGILITY pair, and would make a stored
        log unreproducible from its writer's input.
      - A semantic (not merely separator/case) merge is a one-line, evidenced edit to
        `class_aliases` in `class-fold.jq`, per that module's header.
- [x] Re-read the subsection against `### Extensibility Rule` and the existing fold paragraph;
      confirm no sentence implies a closed enum and nothing contradicts either. *(completed:
      re-read both sections side-by-side; new subsection reaffirms the open enum via the
      `class_aliases` one-line-edit path, no contradiction)*
- [x] Read `index-entries.json`'s `summary` for `formats/issue-log.md` against the new content
      and reach an explicit conclusion — extend it, or record why the existing wording still
      covers it. Do not write "no registration change required" before the subsection exists.
      *(completed: extended the summary with a clause naming the class-normalisation site
      decision)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile the
      source-store `line_count` (fixable in this phase; needs only the already-deployed
      `scripts/` tree, not a redeploy of this phase's own edit). *(completed: line_count
      reconciled from 397 to 420)*
- [x] Confirm the diff carries no task-number reference and no record-versioning language.
      *(completed: grep over the added lines found no hits)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: `index-entries.json`'s `line_count` for `formats/issue-log.md` is 391 at
plan time and the subsection is expected to add roughly 20-30 lines; both figures are
hypotheses — confirm the stored value at HEAD and let
`generate-context-line-counts.sh --write` compute the new one rather than hand-editing it.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/context/formats/issue-log.md agent-system/extensions/core/index-entries.json`
covers this prose-plus-`line_count` edit — selector-measured once over this phase's whole
declared path set at plan time as test-context-reachability.sh, test-deploy-orphans.sh,
test-engine-written-state-paths-lib.sh, test-generate-context-line-counts.sh,
test-index-entries-schema.sh, test-install-uninstall-extension.sh,
test-manifest-scripts-sync.sh, test-orchestrate-build-dispatch.sh and
test-roadmap-command-registration.sh — and no executable surface changes here that a wider tier
would reach.

**Files to modify**:
- `agent-system/extensions/core/context/formats/issue-log.md` - new `### Where Normalisation Lives` subsection
- `agent-system/extensions/core/index-entries.json` - `line_count` for `formats/issue-log.md` (coupled derived quantity), and the `summary` field as a review target

**Verification**:
- The nine suites above pass, run DIRECTLY against the source store
  (`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`) — this
  edit is not deployed yet, so a deployed-mirror run is not a true read of it.
- `bash <repo_root>/.claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`
  (repo root = the directory holding `.claude-extensions.json`) is green on doc-lint and the
  task-reference lint for the touched source-store markdown.
- Deployed-vs-source content drift for this phase's committed edit is NOT asserted here — it is
  deferred by name to Phase 2.

---

### Phase 2: Redeploy and Close the Gate Set [COMPLETED]

**Goal**: the deployed `.claude/` tree carries Phase 1's record, and the drift gate Phase 1
deferred is discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed:
      deploy-headless.sh's own internal verify-deploy pass ran 43 checks, 0 failures,
      RESULT=landed_verify_clean)*
- [x] Confirm the deployed `.claude/context/formats/issue-log.md` carries the subsection and
      that `.claude/context/index.json`'s `line_count` for it matches the source store.
      *(completed: both the source and deployed copies are 420 lines, the subsection is present
      at the same location in both, and `.claude/context/index.json`'s entry for
      `formats/issue-log.md` reports `line_count: 420`)*
- [x] Run the scoped touched-path check over this task's touched paths; record the verdict.
      *(completed: `bash .claude/scripts/verify-touched.sh --task-dir <task-dir> .claude-extensions.json`
      resolved 43 suites, all passed, 0 owed, 0 no-suite-by-class)*
- [ ] If a post-deploy fast gate FAILs, attribute it first via `git log`/`git status`: if the
      failing path lies outside this task's `file_scope`, record a `gate collision` issue-log
      entry rather than repairing a sibling task's drift inside this task. *(deviation: skipped
      — no post-deploy fast gate FAILed; the deploy's own internal verify-deploy pass and the
      scoped verify-touched.sh pass were both green, so this task's conditional never fires)*

**Timing**: 0.5 hours

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the deploy's post-run fast gates are assumed green at HEAD; this is a
hypothesis, not a measured baseline (light tier measures no baseline at plan time). Measure the
gate state at HEAD before this phase's edits and phrase any FAIL verdict baseline-relative —
the eager-load-context-budget check in particular is known to go FAIL through drift from
already-landed sibling commits with nothing uncommitted in the tree.

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration claim for `deploy-headless.sh`
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths is green (this
  phase's own in-dispatch obligation), and the deployed-vs-source drift gate Phase 1 deferred
  is asserted here, at or after the redeploy, against the baseline this phase measured.
- The complete gate set is deferred to the orchestration close (the once-per-invocation batch
  gate stage), not run independently as this phase's own criterion.

## Testing & Validation

- [x] The nine selector-named suites pass against the source store before redeploy, and against
      the deployed tree after. *(completed: 9/9 passed in source-store mode, then 9/9 passed
      again in deployed mode)*
- [x] `index-entries.json`'s `line_count` for `formats/issue-log.md` matches the file.
      *(completed: both report 420)*
- [x] A reader can answer "where does class normalisation live, and may I add one at write
      time?" from `context/formats/issue-log.md` alone, with no sentence there implying a
      closed enum. *(completed: `### Where Normalisation Lives` subsection answers both halves)*
- [x] No task-number reference and no record-versioning language under `agent-system/**`.
      *(completed: grep over the added lines found no hits)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/formats/issue-log.md` (new subsection)
- `agent-system/extensions/core/index-entries.json` (reconciled `line_count`; `summary`
  conclusion recorded either way)
- Regenerated `.claude/` deploy tree and `.claude-extensions.json`

## Rollback/Contingency

Both phases are additive and reversible by `git revert` of their own commits plus a redeploy;
no uncommitted-work rollback is anticipated. Should one become necessary, snapshot first per
`context/contracts/recovery.md`'s rollback rung (including its out-of-scope override flag for
the deliberate whole-tree case) before any destructive git command. If Phase 1's subsection
cannot be written without contradicting `### Extensibility Rule`, stop and return the
contradiction rather than weakening the rule.
