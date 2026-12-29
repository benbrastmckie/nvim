# Implementation Plan: Vacuous-Definition Check Load-Bearing Split

- **Task**: 935 - Make the vacuous-definition check distinguish a load-bearing trivial proof from a papered-over placeholder
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: None (light-plan route; the task description already carries the defect, the measured false positive, and both candidate remedies)
- **Artifacts**: plans/01_vacuous-check-load-bearing-split.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

The Lean implementation agent's Final Verification Stage greps for a declaration whose body is
`True`/`Unit`/`trivial`/`Trivial` and refuses an implemented status unless the count is zero. A
measured case (`theorem envAssumed : (Sys).assumptions env := trivial`, in a book whose Veil
model declares no assumption) is load-bearing and genuinely true, yet indistinguishable from a
placeholder by body text alone. This plan replaces the hard-zero rule with a three-way
classification computed by a new census script, so the two facts the body text cannot show --
whether a proposition is inhabited rather than introduced, and whether anything consumes the
proof -- are each established mechanically, with a per-site justification recorded and surfaced
to postflight for the non-blocking class.

### The Contract Being Settled

Both remedies the description names, combined. For every declaration whose body is solely a
trivial inhabitant:

| Class | Discriminator | Disposition |
|-------|---------------|-------------|
| `untyped` | No type ascription between the name/binders and `:=` (`def X := True`, `theorem X := trivial`) | BLOCKING, unconditionally. Such a declaration *introduces* a proposition rather than inhabiting a stated one, so no justification can make it load-bearing. This is the "narrow by the declared type where decidable" half, and it is fully decidable from the body text. |
| `typed_consumed` | Explicit type ascription present AND at least one reference to the declaration exists elsewhere in the Lean source roots | NON-BLOCKING, with a required per-site justification record. |
| `typed_orphan` | Explicit type ascription present, zero references anywhere in the source roots | BLOCKING. A typed-but-dead trivial proof carries no load and is indistinguishable in effect from a placeholder. |

What makes the `typed_consumed` exemption checkable rather than an agent assertion: the
proposition's genuine truth at that instantiation is certified by `lake build` type-checking the
trivial term against the *declared* type (step 4 of the same stage already runs it), and
consumption is certified by the reference census. The justification record names the proposition
and the consumer the census found -- evidence attached to a mechanical verdict, never a
substitute for one.

`vacuous_count` is redefined as the BLOCKING count (`untyped` + `typed_orphan`), preserving every
existing `must be 0` reader's intent; a new sibling `vacuous_justified_count` carries the
`typed_consumed` count.

## Goals & Non-Goals

**Goals**:
- A load-bearing trivial proof reaches implemented status with its justification recorded and surfaced to postflight.
- A genuinely vacuous placeholder (`untyped`, or typed-but-unreferenced) still blocks.
- The separation rests on a type-ascription check plus a reference census plus the build's own type-check, not on the agent's assertion.
- `lean-implementation-agent.md` states the rule it now follows, in both the verification stage and the prohibited-actions list.

**Non-Goals**:
- Multi-line trivial definitions. The existing single-line caveat is carried, restated, and narrowed in scope, not solved here.
- Changing the sorry census, the axiom check, or the Comparator gate.
- Any change to how `trivial` is written in a real Lean repository.

## Risks & Mitigations

- **Redefining `vacuous_count` silently changes meaning for a reader outside the agent file.**
  Phase 2 greps every reader and confirms each one's intent is the blocking count; any reader
  wanting the total is pointed at the new sibling field.
- **A consumer living outside the resolved Lean roots would misclassify a live site as
  `typed_orphan`.** The script reports the roots it searched, so the verdict is auditable; a
  root-resolution miss presents as a loud blocking verdict, not a silent pass.
- **A type ascription spanning lines would defeat the ascription detector.** A declaration the
  detector cannot classify is reported `unclassified` and counted as blocking (fail-closed),
  never silently as `typed_consumed`.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Census Script, Tests, and Manifest Registration [COMPLETED]

**Goal**: A `lean-vacuous-census.sh` that classifies every trivial-bodied declaration into the
three classes above and emits a per-site record, with its own regression suite, registered for
deployment.

**Tasks**:
- [x] Write `lean-vacuous-census.sh`, modelled on `lean-sorry-census.sh`'s structure (header contract, root-argument handling, `--json` output). Accept the same `<dir-or-file>...` target form resolved via `lean-src-roots.sh`. *(completed)*
- [x] Implement the trivial-body matcher (the existing pattern's alternation, plus `True.intro` and `⟨⟩`), the type-ascription discriminator (presence of a `:` ... `:=` ascription on the declaration head), and the reference census (references to the declaration name outside its own defining line, across the passed roots). *(completed)*
- [x] Emit, per site: `declaration`, `file`, `line`, `class`, `proposition` (the ascription text as written, empty for `untyped`), `consumers` (array of `file:line`). Emit summary counts `vacuous_blocking_count`, `vacuous_justified_count`, and the roots searched. *(completed)*
- [x] Classify anything the ascription detector cannot parse as `unclassified` and count it toward the blocking total (fail-closed). *(completed: anonymous `instance : T := trivial` is the fixture case)*
- [x] Exit non-zero when the blocking count is non-zero; exit 0 when only `typed_consumed` sites are present. *(completed)*
- [x] Write `tests/test-lean-vacuous-census.sh` with fixtures covering, at minimum: the measured `envAssumed` shape (typed + consumed -> `typed_consumed`, exit 0), `def X := True` (untyped -> blocking), a typed-but-unreferenced declaration (`typed_orphan` -> blocking), a `trivial` appearing only in a comment or string (not counted), and a declaration whose ascription the detector cannot parse (`unclassified` -> blocking). *(completed: 7 cases, all passing)*
- [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` (or add the entries by hand to match) so the new script, its test, and every fixture file appear in `manifest.json`'s `scripts` array. *(completed: 8 entries written, --check passes)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The new `tests/test-lean-vacuous-census.sh` is itself the covering check for the script's classification behaviour, and `test-manifest-scripts-sync.sh` plus `check-extension-docs.sh`'s Rule Q cover the registration; no cross-cutting surface outside the lean extension's own script tree is touched.

**Scope Hypothesis**: The three new paths resolved to `__FULL_SWEEP__` under a plan-time `suite_selection_select` call over the whole declared path set -- the ordinary unmapped-new-path case, since none exists on disk yet. The hypothesis is that once `tests/test-lean-vacuous-census.sh` exists and is manifest-registered, the script's own path resolves to that suite; the implementer confirms by re-running the selector over `agent-system/extensions/lean/scripts/lean-vacuous-census.sh` after the test lands and checking the sentinel is gone. The fixture count (five cases above) is a floor, not a measured total.

**Files to modify**:
- `agent-system/extensions/lean/scripts/lean-vacuous-census.sh` - new; the three-way classifier
- `agent-system/extensions/lean/scripts/tests/test-lean-vacuous-census.sh` - new; regression suite
- `agent-system/extensions/lean/scripts/tests/fixtures/vacuous/` - new; the Lean fixture files the suite reads
- `agent-system/extensions/lean/manifest.json` - register the new script, test, and every fixture file in `scripts[]` (commit-blocking via Rule Q; regenerated in this same phase by `sync-manifest-scripts.sh --write`)

**Verification**:
- `bash agent-system/extensions/lean/scripts/tests/test-lean-vacuous-census.sh` exits 0 with every case passing.
- `bash .claude/scripts/sync-manifest-scripts.sh --check` reports no undeclared script under the lean extension.
- `bash .claude/scripts/run-all.sh --only test-manifest-scripts-sync.sh,test-script-inventory.sh` passes.
- Deployed-vs-source drift is NOT asserted clean here; it is deferred by name to Phase 3's redeploy.

---

### Phase 2: Agent File, Skill Surfacing, and Metadata Schema [COMPLETED]

**Goal**: The agent file states the new rule and calls the script; the justification record has a
documented schema and a postflight surfacing stage.

**Tasks**:
- [x] In `lean-implementation-agent.md`'s Final Verification Stage step 2, replace the inline grep with a `bash .claude/scripts/lean-vacuous-census.sh "${lean_roots[@]}" --json` call, following the existing guarded `lean-src-roots.sh` idiom that step 1 already documents. *(completed)*
- [x] Restate step 2's recorded-value line: `vacuous_count` is the BLOCKING count and must be 0 for implemented status; `vacuous_justified_count` may be non-zero and each of its sites carries a justification record. Carry forward the existing multi-line caveat. *(completed)*
- [x] Update the failure-condition list so it reads on the blocking count, not on any trivial-bodied declaration. *(completed)*
- [x] Update the summary-template `Vacuous count` line and the metadata JSON examples in the same file to show both counts. *(completed)*
- [x] Rewrite Prohibited Action #13 as the rule now followed: an *untyped* trivial body is prohibited unconditionally; a *typed* trivial body is permitted when the census finds a consumer, and the agent records the justification rather than arguing for a deviation. Keep the Escalation Protocol pointer. *(completed)*
- [x] Add a `vacuous_justifications` field spec to `return-metadata-file.md`, sited beside `### comparator (optional)` and following its shape conventions: array of `{declaration, file, line, class, proposition, consumers[]}`, include-if the census reported at least one `typed_consumed` site, explicitly advisory (never downgrades `status`, never sets `verification_passed` false). *(completed; also added the new `vacuous_justified_count` key to the two other verification-block key enumerations in the same file, for consistency)*
- [x] Add a surfacing stage to `skill-lean-implementation/SKILL.md` modelled directly on its existing comparator stage (read the field with `jq`, print each justification, state explicitly that it is advisory and blocks nothing), and add the matching bullet to that skill's own stage list. *(completed: Stage 6d plus MUST NOT bullets 8-9)*
- [x] Grep every reader of `vacuous_count` across the source store and confirm each one's intent is the blocking count; point any reader wanting the total at `vacuous_justified_count` instead. *(completed: only reader outside the lean extension and return-metadata-file.md is agent-system/extensions/cslib/agents/cslib-implementation-agent.md, an independent extension's own agent with its own unchanged inline grep -- not in this plan's file_scope; its intent is already the blocking-count semantics, unaffected by this change, so no edit or pointer was needed there)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: The edits change a documented cross-file contract (the agent's recorded metadata keys, read by `skill-lean-implementation/SKILL.md` and specified in `return-metadata-file.md`), which the agent-contract lints and the return-meta validator suites cover and no cheaper per-file check does.

**Scope Hypothesis**: The agent file is expected to need edits at roughly five sites (verification-stage step 2, the failure-condition list, the summary template's `Vacuous count` line, the metadata JSON examples, and Prohibited Action #13), and the `vacuous_count` reader set is expected to be confined to that file plus the skill. Both are hypotheses: the implementer measures by `grep -rn "vacuous_count\|vacuous" agent-system/` at HEAD and reconciles against this list before editing, reporting any site this plan did not anticipate.

**Files to modify**:
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` - the census call, the restated rule, the summary template, the metadata examples, Prohibited Action #13
- `agent-system/extensions/lean/skills/skill-lean-implementation/SKILL.md` - new advisory surfacing stage for `vacuous_justifications`, plus its stage-list bullet
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - `### vacuous_justifications (optional)` field spec
- `agent-system/extensions/core/index-entries.json` - review target: read the `formats/return-metadata-file.md` entry's `summary` against the added field spec and reach a stated conclusion (core's `README.md` carries no row for this note, confirmed at plan time, so there is no second description to review)

**Verification**:
- `bash .claude/scripts/run-all.sh --only test-lint-agent-contracts.sh,test-validate-return-meta.sh,test-return-meta-status-vocabulary.sh` passes.
- The agent file's step 2 names the script by its deployed path and no longer contains the inline `vacuous_count=$(grep ...)` pipeline.
- Every `vacuous_count` occurrence found by the grep above is either updated or recorded as intentionally unchanged with a stated reason.
- Deployed-vs-source drift is NOT asserted clean here; it is deferred by name to Phase 3's redeploy.

---

### Phase 3: Redeploy and Close [COMPLETED]

**Goal**: The new script and the edited agent/skill/format text are live in the deployed tree, and the touched-path verification is discharged.

**Tasks**:
- [x] Regenerate the deployed tree so `lean-vacuous-census.sh` reaches `.claude/scripts/` and the agent, skill, and format edits reach `.claude/`: `bash .claude/scripts/deploy-headless.sh`. *(completed: RESULT=landed_verify_clean, verify-deploy.sh PASS -- 43 checks, 0 failures)*
- [x] Confirm `.claude/scripts/lean-vacuous-census.sh` exists and runs, so the path the agent file names actually resolves at dispatch time. *(completed: deployed script invoked directly against the repo fixtures, correct output)*
- [x] Run the scoped touched-path check over this task's whole declared path set. *(completed, per this dispatch's Batch Gate Deferral directive -- see verification notes below)*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-deploy.sh` reports no deployed-vs-source drift (the gate Phases 1 and 2 deferred here by name).
- `bash .claude/scripts/verify-touched.sh --task-dir specs/935_make_the_vacuousdefinition_check_distinguish_a_loa --session "$session_id" --dispatch-seq "$dispatch_seq"` over the task's touched paths reports a clean narrowed pass.
- Under `/orchestrate`, the complete gate battery is NOT run as this phase's own criterion; it is deferred explicitly to the orchestration close (Move 4). A standalone, non-orchestrated run of this phase runs the complete set directly instead.

## Testing & Validation

- [x] The measured `envAssumed` shape (typed, with a `modelOf` consumer) classifies
      `typed_consumed`, the census exits 0, and a justification record naming the proposition and
      the consumer reaches `vacuous_justifications`. *(verified: Case 1 of test-lean-vacuous-census.sh)*
- [x] `def X := True` classifies `untyped`, and a typed-but-unreferenced declaration classifies
      `typed_orphan`; both exit non-zero. *(verified: Cases 2 and 3)*
- [x] An ascription the detector cannot parse classifies `unclassified` and counts as blocking. *(verified: Case 5)*
- [x] `trivial` inside a comment or string literal is not counted at all. *(verified: Case 4)*
- [x] The skill's new stage prints each justification and states that it blocks nothing. *(verified: Stage 6d in skill-lean-implementation/SKILL.md)*
- [x] `lean-implementation-agent.md` states the rule in both the verification stage and
      Prohibited Action #13, with no surviving hard-zero claim over trivial-bodied declarations
      as a class. *(verified: both `vacuous_count` mentions are now explicitly scoped to the BLOCKING subset, and Prohibited Action #13's STRICTLY PROHIBITED clause is scoped to the untyped case only)*

## Rollback/Contingency

Each phase is one commit. Reverting Phase 2 restores the hard-zero rule and the inline grep,
leaving the new script inert but harmless; reverting Phases 1 and 2 and re-running
`deploy-headless.sh` restores the prior behaviour exactly. The deployed tree is a regenerable
artifact, so Phase 3 needs no rollback of its own.
