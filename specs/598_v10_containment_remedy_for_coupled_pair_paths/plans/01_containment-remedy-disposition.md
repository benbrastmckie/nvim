# Implementation Plan: Task #598

- **Task**: 598 - Provide a sanctioned in-dispatch remedy for a mechanically coupled pair path dropped by git-commit-scoped.sh's V10 containment guard
- **Status**: [IMPLEMENTING]
- **Effort**: 1.25 hours
- **Dependencies**: 548 (completed), 553 (completed), 597 (completed, archived)
- **Research Inputs**: specs/598_v10_containment_remedy_for_coupled_pair_paths/reports/01_containment-remedy-already-landed.md
- **Artifacts**: plans/01_containment-remedy-disposition.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

This task asked for a design: a sanctioned in-dispatch remedy for a mechanically coupled pair
path that `git-commit-scoped.sh`'s V10 containment guard drops. Research established the remedy
already exists in production — a preflight-gated, no-status-transition `--file-scope-add`
widening call plus a scoped follow-up commit, documented as "the one sanctioned route" in
`context/standards/git-staging-scope.md` and as the "Mechanical follow-up-commit trigger" in
`agents/general-implementation-agent.md` — so the premise ("`--file-scope-add` is RESTRICTED to
`operation=postflight`") is false against live code. Done when a disposition record under this
task's `records/` directory settles the design question, names the rejected alternatives, credits
the records that built the mechanism, and records where the missing provenance edge can land. No
source-store code change is required.

### Research Integration

The research report refutes the premise against live code, resolves the declared dependencies'
real statuses, and identifies the un-depended-upon record that closed the gap. Its route verdict
`light_plan` selects this plan's tier; per the light-tier measurement rule this plan does not
re-verify those findings — the implementer confirms them at HEAD while writing the record.

### Prior Plan Reference

No prior plan. No `roadmap_path` in this dispatch, so no roadmap consultation.

## Goals & Non-Goals

**Goals**:
- End the "no sanctioned remedy" state: name the one procedure an implementing agent follows by
  citing where it is already documented, not by restating it.
- State the rejected alternatives and the grounds for each.
- Settle the migration note's first open question — absorption into the sibling record sharing
  this mechanism — explicitly rather than by implementation.
- Record where the missing provenance edge can actually land.

**Non-Goals**:
- Any change to `git-commit-scoped.sh`, its V10 predicate, or `tests/test-git-commit-scoped.sh`
  — all three correctly remain unchanged by design.
- Any change to this repository's own gates (`.githooks/pre-commit`,
  `check-module-invariants.sh`, `nolint-attribute-allowlist.txt`, `typst-sync-check.sh`).
- Any new mechanism, manifest, or flag.

## Risks & Mitigations

- The record could read as though this task built the remedy. Mitigated by Phase 1's citation
  task: cite the mechanism record's own summary by path and state that it predates this task.
- A future task could re-read the stale description and re-propose a rejected bypass flag.
  Mitigated by stating the refuted premise verbatim beside its live-code contradiction, so a
  grep for the stale text lands on its own refutation.

## Decisions

- **Candidate shape (a) is rejected, not deferred.** A repo-declared pairing manifest consulted
  inside the containment predicate would be a third live widening rule over a decision two
  existing, narrower mechanisms (`engine_written_state_paths`, `derived_artifact_probes`)
  already decline to absorb for articulable reasons.
- **Shapes (b) and (c) are both already landed, by separate records, and compose.** (b) is the
  preflight-gated widening call plus its `emit_file_scope_notice()` announcement; (c) is the
  plan-authoring coupled-surface declaration obligation. Prevention plus recovery is the full
  loop; this task adds nothing to either half.
- **This record is not absorbed into the sibling record sharing its mechanism.** Same conclusion,
  genuinely different triggers (an unharvested Scope Hypothesis contingency path vs. a
  mechanically-required pairing no plan phase ever named); the sibling is already complete.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |

### Phase 1: Author the disposition record [COMPLETED]

**Goal**: A durable, citable record under this task's own number settling the design question,
naming the rejected alternatives, and crediting the records that built the mechanism.

**Tasks**:
- [x] Re-derive three load-bearing claims at HEAD first: `update-task-status.sh`'s flag
      allow-list admits `operation=preflight` with `target_status=implement`;
      `emit_file_scope_notice()` exists and is called at that site; `git-staging-scope.md` names
      the two-step procedure as the one sanctioned route. Cite each by file path and section
      heading, never by line number. *(completed: confirmed live at HEAD; cited in the record
      by function name/section heading, not line number)*
- [x] Write `records/01_disposition.md` with: the refuted premise verbatim beside its live-code
      contradiction; the disposition (no new mechanism); the rejected alternatives and grounds
      (this plan's `## Decisions` is the source); and four provenance citations by artifact path
      (mechanism record, sibling sufficiency ruling, prevention-layer record, ruled-out record).
      *(completed)*
- [x] State the one procedure an implementing agent follows for a coupled pair path as a pointer
      to its two documented homes — never a third restatement of it. *(completed)*
- [x] Settle the absorption question explicitly in the record. *(completed: no absorption, per
      the record's own "Absorption Question, Settled" section)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier:** prose

**Scope Hypothesis**: this phase writes exactly one new file and modifies none. Confirm with
`git status --short` showing a single untracked path under this task's `records/` directory.

**Tier Justification**: `suite_selection_select` run once over this phase's whole Files to modify
set returns `__FULL_SWEEP__` as its entire output (no mapped suite) and the path lies wholly
under `specs/**` and is not a report/plan/summary artifact, so plan-format.md's sub-case (a)
makes the covering check the `prose` row's diff read-through.

**Files to modify**:
- `specs/598_v10_containment_remedy_for_coupled_pair_paths/records/01_disposition.md` - new disposition record (the phase's sole deliverable)

**Verification**:
- The file exists, is non-empty, and every provenance citation resolves to an existing file
  (check each with a read, not an assertion).
- Diff read-through confirms prose and citations only — no executable surface, no `.claude/**`
  path, no source-store edit.

---

### Phase 2: Resolve the provenance edge and close [COMPLETED]

**Goal**: Determine empirically where the missing provenance edge can land, record the result
and the limitation deciding it, and leave task state consistent.

**Tasks**:
- [x] Resolve the mechanism-building record's number from the research report and check whether
      it is in `specs/state.json`'s `active_projects`. `update-task-status.sh` refuses
      `--depends-on-add` for a predecessor absent from that array, and that record was archived,
      so the edge is expected to be mechanically unavailable. *(completed: task 740, archived —
      not present in `active_projects`)*
- [x] Confirm rather than assume: run the `--depends-on-add` call with `--dry-run` and capture
      the exact stderr. The captured output is the evidence, not the expectation above.
      *(completed: `bash .claude/scripts/update-task-status.sh preflight 598 implement
      "$session_id" --depends-on-add='[740]' --dry-run` returned exit 1 with stderr "Error:
      --depends-on-add references nonexistent task number(s): 740")*
- [x] If refused: the provenance lives in Phase 1's record and nothing is added to
      `specs/state.json`. Record the refusal via `issue-record.sh` (`--kind issue --class
      "tooling gap" --severity minor`) naming the refusal condition. *(completed: refused, as
      captured above; issue recorded in this task's issues.jsonl, class "tooling gap", severity
      minor)*
- [ ] If not refused (the predecessor is live after all): reissue without `--dry-run`, letting
      the script write `specs/state.json`, then regenerate `specs/TODO.md` via
      `generate-todo.sh`. Never hand-edit either file. *(deviation: skipped — the predecessor
      was refused, not live; this contingency branch does not apply)*
- [x] Run `bash .claude/scripts/validate-state.sh` and confirm no new finding attributable to
      this task. *(completed: PASSED WITH WARNINGS, exit 0; all 11 warnings name other,
      pre-existing task/field conditions — none attributable to task 598)*

**Timing**: 30 minutes

**Depends on**: 1

**Verification Tier:** full

**Scope Hypothesis**: on the expected (refusal) path this phase writes only this task's own
`issues.jsonl`; `specs/state.json` and `specs/TODO.md` are contingency paths taken only if the
`--dry-run` probe shows the predecessor live. Read the captured stderr before choosing the
branch; never predict it.

**Files to modify**:
- `specs/598_v10_containment_remedy_for_coupled_pair_paths/issues.jsonl` - refusal recorded via `issue-record.sh` (expected path)
- `specs/state.json` - contingency: written by `update-task-status.sh --depends-on-add` only if the predecessor is live
- `specs/TODO.md` - contingency: regenerated by `generate-todo.sh` only if the edge above lands

**Verification**:
- Under `/orchestrate`, this phase's in-dispatch obligation is the scoped touched-path check over
  the paths it actually touched — `bash .claude/scripts/verify-touched.sh <touched paths>`, or
  the `agent-system/extensions/core/scripts/verify-touched.sh` form if only that resolves — plus
  explicit deferral of the complete gate set to the orchestration close, recorded as such in the
  phase's notes. That set is still owed once per invocation, never forgiven. A standalone,
  non-orchestrated run invokes `bash .claude/scripts/verify-deploy.sh` directly instead.
- `validate-state.sh` reports no new finding attributable to this task.
- The chosen branch (refusal or edge-landed) is stated in the closing notes with its captured
  evidence, not inferred.

## Testing & Validation

- [x] `validate-artifact.sh <this plan> plan` passes at gate-out. *(completed: [PASS], one
      advisory light-tier size warning at 11864 bytes vs the ~10240-byte target — the same
      warning class the plan dispatch itself already carried)*
- [x] `validate-state.sh` shows no new finding attributable to this task. *(completed: PASSED
      WITH WARNINGS, exit 0; all warnings name other task/field numbers)*
- [x] No `.claude/**` path and no source-store file was modified by either phase
      (`git status --short` review before each commit). *(completed: both phases touched only
      specs/598_.../records/, plans/, handoffs/, progress/, issues.jsonl, and .return-meta.json)*
- [x] `agent-system/extensions/sapience/settings-fragment.json` was dirty before this invocation
      began and is never staged by any commit this task makes. *(completed: confirmed absent
      from both phase commits via `git show --stat`)*

## Artifacts & Outputs

- `records/01_disposition.md` under this task's directory - the primary deliverable
- this task's `issues.jsonl` - appended refusal/limitation entry
- Contingent, only if the predecessor proves live: a `dependencies` edge in `specs/state.json`
  and the regenerated `specs/TODO.md`

## Rollback/Contingency

Both phases are additive and confined to `specs/**`. Revert Phase 1 by deleting the record file
(untracked until committed; after commit, revert that one commit). Phase 2's expected path
appends one append-only `issues.jsonl` line, left in place rather than rewound. No destructive
git operation is required, so no snapshot is needed; if one becomes necessary, follow
`context/contracts/recovery.md`'s rollback rung for the invocation shape.
