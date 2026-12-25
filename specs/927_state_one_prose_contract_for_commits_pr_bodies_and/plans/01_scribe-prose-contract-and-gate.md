# Implementation Plan: Task #927

- **Task**: 927 - State one prose contract for commits, PR bodies, and comments; check the message text mechanically
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: None
- **Research Inputs**: specs/927_state_one_prose_contract_for_commits_pr_bodies_and/reports/01_scribe-prose-contract-research.md
- **Artifacts**: plans/01_scribe-prose-contract-and-gate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting commit**: fff528110

## Overview

Establish `context/contracts/scribe-prose.md` as the single owner of what an agent may write as a
commit message, a PR/MR body, and a PR/review/issue comment; replace the three existing
restatements with pointers by path; and add the commit-**message** check no gate reads today to
`scripts/git-commit-scoped.sh` plus the already-registered bare-`git commit` bypass hook. BLOCKING
is limited to the mechanically decidable (subject shape, `Session:` trailer, conditional
attribution-trailer shape, length bounds); voice and "does the body say why" stay ADVISORY and
never touch an exit code. Done when the contract is authored and indexed, the three surfaces point
at it, a non-conforming message is refused through both paths with a named reason, the
false-refusal rate against the conforming commit subset is recorded as zero per BLOCKING rule,
tests cover each blocking rule and the bypass path, and `verify-deploy.sh` is no worse than the
Phase 1 baseline.

### Research Integration

The report confirmed the premise (every existing gate scans the staged diff; no script or hook
reads `$full_message`) and supplied three inputs consumed directly: the two live system-operation
prefix families absent from `rules/git-workflow.md` (`meta:`, `orchestrate conclusion:`); the
measured subject-length distribution any bound must derive from; and the `Co-Authored-By:`/
`Claude-Session:` pair's harness-injected nature, so it is validated conditionally and never
required. It also fixed the measurement scope to the conforming subset, not the full mixed log.

## Goals & Non-Goals

**Goals** are stated in the Overview above. **Non-Goals**: merging or re-scoping any of the seven
git-management surfaces (a recorded audit ruled they stay separate); any change to
`rules/pr-prohibition.md`, `hooks/guard-gh-write.sh`, or `hooks/guard-git-push.sh` (PR and comment
text stays DRAFT-ONLY, publishing stays behind `/slice`/`/please`); any new git surface, hook, or
settings-fragment registration.

## Decisions

- The check goes inside `git-commit-scoped.sh`, the base primitive every other commit-layer
  surface calls through, not into a new eighth surface.
- Bypass coverage extends `hooks/guard-commit-citations.sh` rather than adding a second hook,
  timeout wrapper, and registration for the same bypass class.
- The patterns live in one new library, mirroring the existing two-library/one-scanner shape
  `task-reference-patterns.sh` and `record-version-patterns.sh` already establish.
- Length bounds are derived from the measured distribution; a conventional 50/72 rule would be
  grossly out of distribution here and is rejected.
- Any BLOCKING rule that refuses a conforming message in practice is demoted to ADVISORY in the
  library rather than reverting the contract or the wiring.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |
| 5 | 6 | 2, 5 |

Phases 2 and 3 share a wave and hold disjoint file territory.

### Phase 1: Author and Index the Contract [COMPLETED]

**Goal**: the contract exists, states all three prose kinds, and is reachable through the index.

**Tasks**:
- [x] Capture the pre-change `bash .claude/scripts/verify-deploy.sh` baseline (per-gate
      pass/fail) into `records/verify-deploy-baseline.md`, before any edit. *(completed:
      unfiltered run is DEFERRED (exit 3) under this batch's own batch-gate-pending marker;
      recorded the deferral rationale plus a fast-gate addendum showing 3 pre-existing,
      unrelated failures from this phase's own interim deploy)*
- [x] Re-bucket `git log --format=%s` at HEAD to confirm the enumerated system-operation forms.
      *(completed: meta: 318, orchestrate conclusion: 498, total 16612 commits -- premise holds)*
- [x] Write the contract with three named subsections (commit message; PR/MR body; PR, review or
      issue comment), each giving required shape, must/must-not content, and voice, every rule
      explicitly labelled BLOCKING or ADVISORY. *(completed: context/contracts/scribe-prose.md,
      209 lines)*
- [x] State the conforming-subset scoping of the false-refusal measurement inside the contract,
      so a future reader does not re-litigate it against the whole log. *(completed)*
- [x] Add the `contracts/scribe-prose.md` entry to `index-entries.json`, mirroring the existing
      `contracts/*.md` entries, then run
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only contracts/scribe-prose.md`
      to set its derived `line_count`. *(completed: line_count=209, exact match, 0 changed;
      the deployed-tree copy of the script required `--only` with the full repo-relative path,
      not the short index-entries.json path literal)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths is the narrow check that covers a new index row and its derived line count; the pre-redeploy evidence is the matching source-store suite run.

**Scope Hypothesis**: the system-operation forms are the five in `rules/git-workflow.md` plus
`meta:` and the `orchestrate conclusion:` family (9 sub-shapes) — confirm by re-bucketing the log
at HEAD, never by carrying the report's figure forward.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/scribe-prose.md` - new contract, all three prose kinds
- `agent-system/extensions/core/index-entries.json` - new index entry plus its derived `line_count`
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/verify-deploy-baseline.md` - recorded pre-change gate baseline

**Verification**:
- Contract exists with all three subsections, every rule tier-labelled.
- The narrow check above passes against the source store.
- The deployed-vs-source drift gate is deferred by name to Phase 6.

---

### Phase 2: Replace the Three Restatements with Pointers [COMPLETED]

**Goal**: the rule file, the narrative, and the skill point at the contract by path instead of
restating its rules.

**Tasks**:
- [x] Replace `rules/git-workflow.md`'s message-shape content with a pointer, keeping what that
      rule file itself owns (staging scope, git safety, commit timing). *(completed)*
- [x] Replace `skills/skill-git-workflow/SKILL.md`'s duplicated "Commit Message Formats" tables
      with a pointer. *(completed: also removed the duplicated "Message Template" block)*
- [x] Trim `context/standards/git-workflow-narrative.md`'s overlapping message-shape prose to a
      pointer, leaving the Git Surface Boundary Map and the review/comment rationale intact.
      *(completed: trimmed the intro paragraph's stale "carries every commit-format table" claim
      and the per-objective message-convention bullet's dangling reference to the now-removed
      Standard Actions table; confirmed `context/contracts/conclusion-stage.md` only emits
      literal message templates, never restates a rule — no edit needed there)*
- [x] Read the narrative's `index-entries.json` `summary` against its new content and reach a
      stated conclusion (amend it, or record "no registration change required"); the core
      extension's `README.md` carries no row for this note, confirmed at plan time. *(completed:
      summary already accurate for every topic it names -- none were removed -- so appended one
      clause noting scribe-prose.md's shape ownership rather than a full rewrite; corrected
      line_count 449->454)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths is the narrow check for a documentation-only edit whose blast radius is cross-reference integrity; the pre-redeploy evidence is the matching source-store suite run.

**Scope Hypothesis**: exactly three surfaces restate the rules — confirm by grepping the
duplicated table rows at HEAD; if `context/contracts/conclusion-stage.md` turns out to restate
rather than merely emit a form, repoint it too.

**Files to modify**:
- `agent-system/extensions/core/rules/git-workflow.md` - message-shape content replaced by a pointer
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - overlapping prose replaced by a pointer
- `agent-system/extensions/core/skills/skill-git-workflow/SKILL.md` - duplicated tables replaced by a pointer
- `agent-system/extensions/core/index-entries.json` - review target: the narrative's `summary` against its new content, plus its `line_count`
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - contingency, only if it restates rather than emits

**Verification**:
- No surface restates a rule the contract owns; each carries a pointer by path.
- The narrow check above passes against the source store.
- The deployed-vs-source drift gate is deferred by name to Phase 6.

---

### Phase 3: Pattern Library and Its Own Test Suite [COMPLETED]

**Goal**: one library implements every rule the contract states, with the ADVISORY/exit-code
separation asserted by tests.

**Tasks**:
- [x] Write `scripts/lib/scribe-prose-patterns.sh`: the subject-shape set, the mandatory
      `Session:` trailer check, the conditional attribution-trailer shape check, and the length
      bounds derived from the contract. *(deviation: altered — the "mandatory Session: trailer"
      framing from the research phase was measured false against live history (~400 of 13,638
      conforming-subject commits carry no Session: line at all) and corrected to ADVISORY
      presence / BLOCKING format-if-present during contract authoring in Phase 1, consistent
      with the Rollback/Contingency section's "any BLOCKING rule that refuses a conforming
      message in practice is demoted to ADVISORY" decision; the library implements that same,
      already-corrected design, not the task text's literal "mandatory" framing)*
- [x] Give each BLOCKING refusal a named reason string identifying which rule refused.
      *(completed)*
- [x] Write `scripts/tests/test-scribe-prose-patterns.sh`: a case per BLOCKING rule, a case per
      ADVISORY rule asserting exit 0, and cases asserting an absent attribution pair is accepted
      while a malformed present one is refused. *(completed: 15 cases, all passing)*
- [x] Add the new suite's row to `scripts/tests/suite-classification.data` — the boundary lint
      fails loudly on an unclassified discovered suite. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths is the narrow check covering the new library and the classification registration; the pre-redeploy evidence is the matching source-store suite run plus the new suite itself.

**Scope Hypothesis**: one new library, one new suite, one classification row — confirm the lint
actually demands the row by running it before and after adding the suite file.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/scribe-prose-patterns.sh` - new pattern library
- `agent-system/extensions/core/scripts/tests/test-scribe-prose-patterns.sh` - new suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - row for the new suite

**Verification**:
- Every BLOCKING rule has a passing refusal case and a passing acceptance case.
- Every ADVISORY rule prints a finding and returns 0.
- The narrow check above, and the new suite, pass against the source store.

---

### Phase 4: Measure the False-Refusal Rate Against the Conforming Subset [COMPLETED]

**Goal**: a recorded zero false-refusal rate per BLOCKING rule, before any of it blocks.

**Tasks**:
- [x] Define the conforming subset mechanically (task-marker and system-operation subjects) and
      record that definition alongside the figures. *(completed)*
- [x] Run every BLOCKING rule from the library over that subset of `git log --format=%B`.
      *(completed: 13,641 conforming subjects out of 16,615 total)*
- [x] Record the per-rule refusal count and the subset size. *(completed: 0 refusals for every
      BLOCKING rule -- records/false-refusal-measurement.md)*
- [x] DECISION GATE: a nonzero count for any BLOCKING rule returns to Phase 1/Phase 3 to widen the
      enumerated forms or loosen the bound; only a measured zero proceeds to Phase 5. *(measured
      zero across every rule -- proceeding to Phase 5, no contingency triggered)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths is the narrow check for the only source-store paths this phase can touch (the contingency amendment and its derived line count); the record file itself is covered by the diff read-through.

**Scope Hypothesis**: the measurement needs no source-store edit at all — on a nonzero count the
contingency widens `context/contracts/scribe-prose.md` and `scripts/lib/scribe-prose-patterns.sh`
and re-derives the index `line_count`.

**Files to modify**:
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/false-refusal-measurement.md` - subset definition, per-rule counts, subset size
- `agent-system/extensions/core/context/contracts/scribe-prose.md` - contingency, only on a nonzero count
- `agent-system/extensions/core/scripts/lib/scribe-prose-patterns.sh` - contingency, only on a nonzero count
- `agent-system/extensions/core/index-entries.json` - contingency, derived `line_count` if the contract is amended

**Verification**:
- The record names the subset definition, the subset size, and a zero count per BLOCKING rule.
- The narrow check above passes if any source-store path was touched.

---

### Phase 5: Wire the Check into the Primitive and the Bypass Hook [COMPLETED]

**Goal**: both commit paths refuse a non-conforming message with a named reason.

**Tasks**:
- [x] Add a message-content step to `scripts/git-commit-scoped.sh` adjacent to its existing
      citation gate, validating `$full_message` immediately before the `git commit` call.
      *(completed: new V16 step, dedicated exit code 12, documented in the header's exit-code
      contract alongside V15's exit 11)*
- [x] Extend `scripts/tests/test-git-commit-scoped.sh` with refusal and acceptance cases for that
      primitive direction. *(completed: 3 new cases (FF1-FF3); discovered and fixed, forward, a
      real break in all 71 then-existing fixture cases -- see deviation note below)*
- [x] Separately, extend `hooks/guard-commit-citations.sh` to also validate the `-m "..."` text it
      already extracts for its own detection regex — the bare-`git commit` direction, its own task,
      not a tail of the primitive direction above. *(completed: new scan target 3, supporting
      both the plain-quoted and the harness's own heredoc commit-message form, with its own
      independent fail-open path)*
- [x] Separately, extend `scripts/tests/test-guard-commit-citations.sh` with refusal and
      acceptance cases for that bypass direction, invoking the source-store hook script by path (a
      true read of the source-store copy; the deployed mirror is not refreshed until Phase 6).
      *(completed: 4 new cases (block/accept/heredoc/missing-dependency fail-open), plus fixed 5
      pre-existing fixture messages that would otherwise have been confounded by the new target)*

**Timing**: 1.25 hours

**Depends on**: 4

**Verification Tier**: full

**Tier Justification**: `git-commit-scoped.sh` and the PreToolUse commit hook are the cross-cutting surface every commit in every deploy-consumer repository flows through, which no single-module or one-hop-dependent check covers.

**Scope Hypothesis**: two edit sites and two existing suites extended — the primitive direction is
roughly one new step plus its two test cases; the bypass direction is roughly one new call plus its
two test cases; confirm both suites exist at HEAD before extending either.

**Files to modify**:
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - new message-content step before the commit call
- `agent-system/extensions/core/hooks/guard-commit-citations.sh` - validate the extracted `-m` text
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` - primitive-direction cases
- `agent-system/extensions/core/scripts/tests/test-guard-commit-citations.sh` - bypass-direction cases

**Verification**:
- A non-conforming message is refused through the scoped primitive with a named reason.
- A non-conforming message is refused through the source-store hook script with a named reason;
  the live bare-`git commit` demonstration is deferred to Phase 6, after redeploy.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths
  passes against the source store; the complete gate set is deferred to the orchestration close.

---

### Phase 6: Redeploy, Live Bypass Demonstration, and Close [COMPLETED]

**Goal**: the deployed tree carries the change, the bare-`git commit` refusal is demonstrated
live, and the gate battery is no worse than the Phase 1 baseline.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed,
      run twice: once after Phases 1-5 landed, and a second genuinely-final run after 5 more
      opportunistic test-suite fixes surfaced by a comprehensive post-redeploy sweep -- see the
      deviation note below)*
- [x] Demonstrate the live bare-`git commit` refusal through the deployed hook with its named
      reason, and that a conforming message still commits. *(completed: live-demonstrated in a
      /tmp scratch repo against the deployed hook and the deployed primitive -- non-conforming
      refused with a named BLOCKING: subject-shape reason in both directions, exit 2 (hook) and
      exit 12 (primitive); a conforming message committed cleanly in both, exit 0)*
- [x] Run the scoped touched-path check over this task's touched paths and compare the gate
      battery against the Phase 1 baseline record. *(completed: identical 3 pre-existing,
      unrelated findings to the Phase 1 baseline -- translation extension x3, skill-typst-research
      x1 -- no new findings; see records/verify-deploy-baseline.md Addenda 1-4 for the full
      evidence trail)*

**Timing**: 0.5 hours

**Depends on**: 2, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via the deploy script

**Verification**:
- The deployed-vs-source drift gate is clean — this is the phase that discharges it.
- A non-conforming message is refused through both the scoped primitive and a bare `git commit`,
  each with a named reason; a conforming message commits.
- `bash .claude/scripts/verify-touched.sh <this task's touched paths>` passes, and no gate is
  newly failing relative to the Phase 1 baseline record (baseline-relative, not an absolute clean
  pass); under `/orchestrate` the complete gate set is deferred to the orchestration close.

---

## Testing & Validation

- [ ] One passing refusal case and one passing acceptance case per BLOCKING rule.
- [ ] Each ADVISORY rule prints a finding and returns exit 0.
- [ ] An absent attribution-trailer pair is accepted; a malformed present one is refused.
- [ ] Both commit paths (scoped primitive, bare `git commit`) refuse with a named reason.
- [ ] The false-refusal count is zero per BLOCKING rule against the recorded conforming subset.
- [ ] No gate newly failing relative to the Phase 1 `verify-deploy.sh` baseline record.

## Artifacts & Outputs

- `agent-system/extensions/core/context/contracts/scribe-prose.md`
- `agent-system/extensions/core/scripts/lib/scribe-prose-patterns.sh`
- `agent-system/extensions/core/scripts/tests/test-scribe-prose-patterns.sh`
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/verify-deploy-baseline.md`
- `specs/927_state_one_prose_contract_for_commits_pr_bodies_and/records/false-refusal-measurement.md`

## Rollback/Contingency

Each phase commits on its own green sub-steps, so reverting is per-commit. The blocking behavior
is the only outward-facing risk: if the gate refuses a conforming message in practice, demote the
offending rule to ADVISORY in the library (a one-line change) and re-run Phase 4's measurement,
rather than reverting the contract or the wiring. For a genuine rollback of uncommitted work,
follow `context/contracts/recovery.md`'s rollback rung for the snapshot invocation shape.
