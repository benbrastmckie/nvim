# Implementation Plan: Task #896

- **Task**: 896 - Admission reads what a dispatch will write: a subtractive `file_scope` correction (Part 1 only; Part 2 archived, out of scope)
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: 798, 877
- **Research Inputs**: specs/896_reviewed_subtractive_file_scope_correction/reports/01_reviewed-subtractive-file-scope-correction.md
- **Artifacts**: plans/01_reviewed-subtractive-file-scope-correction.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Add a reviewed, recorded, attributable removal path to `file_scope` — the one field whose
additive-only write contract means a wrong entry is honoured forever by admission collision,
commit containment and staging derivation. The mechanism: a `--file-scope-remove` /
`--file-scope-remove-reason` flag pair on `update-task-status.sh` performing a real
set-subtraction on `.file_scope` itself, plus an append-only `file_scope_removed` audit record on
the entry, mirroring `state-write.sh --audit-override`'s "never a silent bypass" shape. Because
every consumer reads `.file_scope` fresh as a flat string array with no secondary lookup, a
genuine subtraction is honoured by all six consumer call sites with zero consumer-side code
change — the whole surface is the one writer, the drift-locked schema/validator pair, and docs.
Research findings are taken as given under this `light` tier; carried counts appear as
`**Scope Hypothesis**:` lines to confirm at HEAD.

### Premise Re-Validation

The dispatch flagged the Description's defect claim. Re-checked against live source at this
round's HEAD: **confirmed unchanged**. `grep -n 'file_scope' .../update-task-status.sh` shows
exactly three mutation sites, all spelling the identical additive fragment
`((. // []) + $add | unique)` — dry-run preview (1761), status-no-op branch (1838),
real-status-transition branch (2043); `grep -rn 'file-scope-remove\|file_scope_removed'
agent-system/ .claude/` returns nothing, so no subtractive path or audit field exists today; and
`state-write.sh` takes an arbitrary jq filter plus `--arg`/`--argjson`, so the new write needs no
change to it — the writer surface really is one script.

One live observation the description does not carry: this task's own `file_scope` names three
paths, two of which (`lib/batch-admission-lib.sh`, `orchestrate-batch-admit.sh`) belong to the
archived Part 2 and are never touched here. The task exhibits the defect it corrects. Evidence
only — no phase goal turns on correcting it.

## Goals & Non-Goals

**Goals**: a wrong entry is removable through a path recording who removed it and why; a removal
without that record is refused; no consumer honours a removed entry.

**Non-Goals**: a combined add+remove on one invocation (mutually exclusive instead; two calls); a
tombstone object replacing a string entry (the live array stays flat strings at all times); a
guard refusing a removal that overlaps a live sibling's scope (duplicates overlap logic two call
sites already own); Part 2's phase-aware collision admission, archived with no artifacts.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A removal masks a still-real overlap, reintroducing the false-negative class additive-only exists to prevent | H | M | Mandatory reason + permanent `file_scope_removed` trail make every removal attributable after the fact, same posture as `audit_override`. Stated honestly: this detects, it does not prevent. |
| The new field reaches only one of `validate-state.sh` / `state-schema.json`, leaving silent `Unknown per-entry field` warnings | M | M | The existing drift test fails loud on a one-sided change; Phase 1 lands both sides together. |
| A mis-spliced jq clause breaks an existing flag's write path (the filter is shared with status/research_questions/hold/blocked_cause clauses) | H | L | `FILE_SCOPE_REMOVE_LEN` gating keeps absent/empty a byte-for-byte no-op; Phase 2's suite exercises every pre-existing path. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: Register `file_scope_removed` in the Drift-Locked Schema/Validator Pair [COMPLETED]

**Goal**: The new per-entry audit field is known to both validator and schema before any write
populates it, so a removal never produces an `Unknown per-entry field` warning.

**Tasks**:
- [x] Add `file_scope_removed` to `validate-state.sh`'s `KNOWN_ENTRY_FIELDS` (near line 955). *(completed)*
- [x] Add it to `state-schema.json`'s `definitions.projectEntry.properties` as an **array of
      objects** (`{path, reason, session_id, dispatch_seq, removed_at}`) — not an array of
      strings, unlike `file_scope` itself (whose entry near line 491 supplies the surrounding
      shape, not the element type). *(completed)*
- [x] Run the drift test to confirm both sides agree. *(completed: test-validate-state.sh passes)*

**Timing**: 30 minutes

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: The correctness condition spans both files and is covered by the
selector-resolved set measured over this phase's whole declared path set —
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-assess-repo-health.sh,test-deploy-baseline-lib.sh,test-init-specs.sh,test-lint-roadmap-batch-proposals.sh,test-migrate-roadmap-next-to-state.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-batch-admit.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-predispatch-review.sh,test-orchestrate-suggest-next-batch.sh,test-roadmap-command-registration.sh,test-specs-artifact-corpus.sh,test-status-vocabulary.sh,test-update-task-status.sh,test-validate-state.sh`
— run from the source store, because `verify-touched.sh` resolves the deployed mirror first and
this edit is not yet redeployed; `test-validate-state.sh`'s set-equality drift test is the member
that actually decides this phase.

**Scope Hypothesis**: Two files, one added array element and one added schema property, with
`tests/test-validate-state.sh` needing no edit (only to pass). Confirm at HEAD by grepping
`KNOWN_ENTRY_FIELDS` and the `projectEntry.properties` key set before editing.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-state.sh` - add the field to `KNOWN_ENTRY_FIELDS`
- `agent-system/extensions/core/context/schemas/state-schema.json` - model the field under `definitions.projectEntry.properties`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-state.sh`
  exits 0, its set-equality drift test included.
- `bash .claude/scripts/validate-state.sh` reports no new `Unknown entry field` warning relative
  to its pre-change output.
- The deployed-vs-source drift gate is deferred by name to Phase 3's redeploy, not asserted here.

---

### Phase 2: The `--file-scope-remove` / `--file-scope-remove-reason` Flag Pair [COMPLETED]

**Goal**: A reviewed removal genuinely shrinks `.file_scope` and appends its audit record in one
write; an unreviewed one is refused.

**Tasks**:
- [x] Parse both flags; pre-compute `FILE_SCOPE_REMOVE_LEN` so an empty/absent flag is a
      byte-for-byte no-op, mirroring `FILE_SCOPE_ADD_LEN` (line ~869). *(completed)*
- [x] Validate like `--file-scope-add` (line ~642): a malformed value is a hard `exit 1` naming
      the bad value; permitted only at `postflight {research, plan, implement}` or
      `preflight implement`. *(completed)*
- [x] Make `--file-scope-remove-reason` **mandatory** whenever `--file-scope-remove` is non-empty
      — absent or empty is a hard `exit 1`, mirroring `preflight:hold`'s `--hold-reason`
      requirement (line ~759). *(completed)*
- [x] Refuse `--file-scope-remove` combined with `--file-scope-add` on one invocation. *(completed)*
- [x] Add `-n "$FILE_SCOPE_REMOVE"` to the `--external-prereq-set`/`--external-prereq-clear`
      mutual-exclusion condition (line ~860). *(completed)*
- [x] Write both mutations in ONE `state-write.sh` call, never two: the set-subtraction
      `(.file_scope) |= ((. // []) - $remove)` and the append-only
      `file_scope_removed += [{path, reason, session_id, dispatch_seq, removed_at}]`, one record
      per removed path. Never prune or overwrite that array — append-only like `artifacts`.
      *(completed)*
- [x] Mirror every `--file-scope-add` touch point: dry-run preview (~1761), status-no-op branch
      (~1838), real-status-transition branch (~2043), a parallel
      `emit_file_scope_removal_notice()` with the same stderr-only / no-stdout /
      no-exit-code-effect contract, and usage/help text. *(completed)*
- [x] Extend `tests/test-update-task-status.sh` with a Case-11-shaped block: real removal from an
      existing array, idempotent repeat, malformed value hard error, **missing-reason hard
      error**, disqualified operation/target_status rejection, a `preflight:implement`
      status-no-op-branch pass, a `postflight:plan` pass, and an assertion that
      `file_scope_removed` is populated and visible while `file_scope` has genuinely shrunk.
      *(completed: Case 27, sub-cases 27a-27i)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: The change is additive to one script — no existing flag's semantics or
signature moves — and is covered by the selector-resolved set measured over this phase's whole
declared path set:
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-backfill-file-scope.sh,test-dependency-liveness-lib.sh,test-force-phases.sh,test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-gate-out-self-attribution.sh,test-handoff-dispatch-identity.sh,test-lean-plan-compliance-check.sh,test-lint-agent-contracts.sh,test-lint-fixture-dependency-declaration.sh,test-lint-lifecycle-status-var.sh,test-orchestrate-batch-gate.sh,test-orchestrate-close-status-bind.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-suggest-next-batch.sh,test-orchestrate-unwind-dispatch.sh,test-please-grant.sh,test-postflight-deploy-gate.sh,test-postflight-landing-gate.sh,test-reconcile-handoff-status.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-skill-base-lifecycle.sh,test-update-task-status.sh`
— run from the source store for the same not-yet-redeployed reason as Phase 1.

**Scope Hypothesis**: Three jq splice sites plus the dry-run preview, one notice helper, one
usage block and two guard conditions, in one script plus its own suite — no `state-write.sh`
change. Confirm at HEAD with `grep -n 'file_scope' agent-system/extensions/core/scripts/update-task-status.sh`;
if a fourth mutation site has appeared, mirror it too rather than treating three as the budget.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - the flag pair, its validation, two guards, three mutation sites, the notice helper, usage text
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - the Case-11-shaped removal block

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-update-task-status.sh`
  exits 0, including every pre-existing `--file-scope-add` case (Case 11, Case 19) unchanged.
- A live demonstration on a scratch state file: a removal shrinks `.file_scope`, populates
  `file_scope_removed` with the verbatim reason, and a second identical call is idempotent.
- A removal with no `--file-scope-remove-reason` exits 1 and names the requirement — the task's
  "a removal without that record is refused" bar.
- `run-all.sh --only test-validate-state.sh` still exits 0 against a state file carrying a
  populated `file_scope_removed`.
- The deployed-vs-source drift gate is deferred by name to Phase 3's redeploy, not asserted here.

---

### Phase 3: Document the Two-Directional Contract, Redeploy and Close [COMPLETED WITH EXCLUSIONS]

**Goal**: `state-management-schema.md` states the field's complete write-time contract in one
place, and every edited source-store file reaches its consumers.

**Tasks**:
- [x] Add a "Removal is subtractive, reviewed, and recorded" paragraph to
      `state-management-schema.md`'s "File Scope Field" section, immediately after the existing
      "Widening is additive and announced" paragraph, naming the flag pair, the mandatory-reason
      requirement, and the `file_scope_removed` record. *(completed)*
- [x] Review this registered note's registration descriptions against the new content and state a
      conclusion for each. Confirmed at authoring time: the `core` extension `README.md` carries
      no per-file row for `reference/state-management-schema.md` (it lists `context/` by
      directory grouping only), so the sole registration description is that path's `summary`
      field in `index-entries.json` — read it against the new paragraph and record either an
      amendment or an explicit "no registration change required". *(completed: "Schema for
      state.json and TODO.md" stays accurate at its existing file-level altitude; no amendment
      required)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh` to refresh the
      `reference/state-management-schema.md` `line_count` row the doc edit moves. *(completed:
      1016 -> 1042)*
- [x] `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed: the
      deploy landed and reached every consumer; verify-deploy.sh's fast gates reported 2 of 43
      checks failing, both attributed to task 888's pre-existing translation-extension drift —
      see Reasoned Exclusions below)*
- [x] Re-check the deployed-vs-source drift gate and `generate-context-line-counts.sh --check`.
      *(completed: CHECK PASSED; this phase's own scoped discharge via verify-touched.sh over its
      2 touched paths is 10/10 green, per the dispatch's Batch Gate Deferral directive)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `verify-deploy.sh`'s fast-gate verdict (2 of 43 checks failing) is not independently driven to green by this phase | Both failures are pre-existing breakage in the `translation` extension (missing `scripts/translation-verify.sh`/`typescript-verify.sh`/`books-observe.sh` and missing `agents/port-research-agent.md`/`port-implementation-agent.md`), entirely outside this task's declared `file_scope` (core extension only), and unrelated to the `file_scope_removed` mechanism this task built. Fixing an unrelated extension's missing agent/script files is out of this task's scope and would widen it well past the subtractive `file_scope` correction it exists to deliver. | `git log --oneline -- agent-system/extensions/translation/manifest.json` shows the offending `routing_agents.research.typescript:port`/`implement.typescript:port` entries introduced by commit `7eb0dbf92` (task 888), which predates every commit this task made; `find agent-system/extensions -iname '*port-research-agent*' -o -iname '*port-implementation-agent*'` and `git log` on `scripts/translation-verify.sh` both return nothing — these files have never existed in this repository's history. This phase's own scoped discharge (`verify-touched.sh` over its 2 touched paths: 10 suites, 10 passed, 0 failed; `generate-context-line-counts.sh --check`: CHECK PASSED) is fully green, and the full gate set is deferred by the dispatch's own Batch Gate Deferral directive to the once-per-invocation batch close rather than asserted here. |

**Timing**: 45 minutes

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: One prose paragraph, one `line_count` row refresh, and a whole-tree
regeneration; `index-entries.json`'s `summary` for this path is a declared review target that may
need no change. The row reads `line_count=1016` at this round's HEAD, matching the file — but
re-measure rather than assume, since the generator is the authority.

**Files to modify**:
- `agent-system/extensions/core/context/reference/state-management-schema.md` - the removal paragraph
- `agent-system/extensions/core/index-entries.json` - refreshed `line_count` for the `reference/state-management-schema.md` row; its `summary` reviewed against the new content
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, regenerating the entire deployed tree

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  — `bash .claude/scripts/verify-touched.sh --task-dir <task_dir> <this task's touched paths>` —
  plus an explicit deferral of the complete gate set to the orchestration close (the batch gate
  stage). It does not invoke the full battery itself. A standalone, non-orchestrated run instead
  invokes `bash .claude/scripts/verify-deploy.sh` directly.
- `bash .claude/scripts/generate-context-line-counts.sh --check` reports CHECK PASSED after the
  redeploy.
- The deployed `.claude/scripts/update-task-status.sh` carries the new flag pair, confirming the
  source edit reached its consumers.

## Testing & Validation

- [ ] A wrong entry is removable through a path recording who removed it and why
      (`file_scope_removed` populated with the verbatim reason, session id and timestamp).
- [ ] A removal with no reason is refused with exit 1.
- [ ] `.file_scope` genuinely shrinks, so no consumer honours the removed entry — demonstrated by
      re-reading the entry after a removal, not by consumer-side code change.
- [ ] `test-update-task-status.sh` and `test-validate-state.sh` both exit 0, the latter's
      set-equality drift test included.
- [ ] `generate-context-line-counts.sh --check` reports CHECK PASSED after the redeploy.

## Artifacts & Outputs

The flag pair on `update-task-status.sh` with its notice helper and usage text; a
`file_scope_removed` per-entry field modelled in `state-schema.json` and known to
`validate-state.sh`; a Case-11-shaped removal block in `tests/test-update-task-status.sh`; the
removal paragraph in `state-management-schema.md`'s "File Scope Field" section; a regenerated
deployed `.claude/` tree.

## Rollback/Contingency

Every phase is additive — a new flag, a new field, a new paragraph — so reverting is per-file and
leaves the additive-only contract exactly as it stands today. Before any rollback that would
discard uncommitted work, snapshot per `context/contracts/recovery.md`'s rollback rung, then
revert. If the mandatory-reason pairing proves too strict in practice, the flag is withdrawn whole
rather than relaxed to an optional reason: an optional-reason removal is precisely the unreviewed
`--file-scope-remove` the task's own constraint forbids.
