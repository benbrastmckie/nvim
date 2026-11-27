# Implementation Plan: Task #520

- **Task**: 520 - Emit deploy-ordering instruction in implement dispatch body
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: None blocking. Non-blocking file-territory overlap on
  `orchestrate-build-dispatch.sh` with open tasks 360, 435, 449, 450, 487 (recorded at the
  dispatch level; batch admission orders rather than parallelizes).
- **Research Inputs**: specs/520_emit_deploy_ordering_in_implement_dispatch_body/reports/01_deploy-ordering-instruction.md
- **Artifacts**: plans/01_deploy-ordering-instruction.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `3623fc246`

## Overview

Add a static, implement-phase-only `## Deploy Ordering` section to the dispatch body
`agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` composes, stating that every
source-store edit must precede the phase's final `deploy-headless.sh` run and that no
source-store edit may land after it. The instruction is built as a `deploy_ordering_instruction`
variable gated solely on `[ "$phase" = "implement" ]` — no plan-derived, territory-derived, or
description-derived input — which is what makes it invisible to the hash-stability pin the
dispatch record's addendum named as a blocking obstacle. Coverage lands as a new test group in
`scripts/tests/test-orchestrate-build-dispatch.sh`, plus a clarifying amendment to the existing
Group 18 header comment so a future reader cannot mistake that pin for a freeze on new static
sections. The completion-deploy gate is not touched.

### Premise Re-Validation (Carried-Figure Discipline)

Each line the dispatch flagged, checked against the prior artifact and live state. Results stated
explicitly, including where they only confirm the description.

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — CONFIRMED live.
   `.claude-extensions.json`'s `.extensions.core.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and both target files exist there
   (`scripts/orchestrate-build-dispatch.sh`, 1139 lines;
   `scripts/tests/test-orchestrate-build-dispatch.sh`, 2056 lines).
2. **"MEASURED: task 465 lost two full orchestration cycles ... exit 6"** — the GATE MECHANICS are
   confirmed (the research report read `update-task-status.sh`'s PHASE 0.5 refusal and
   `orchestrate-cycle-postflight.sh`'s deferral directly). The two-cycle cost itself is a record
   of a past run and is not re-measurable now; it is accepted as recorded, not re-verified, and
   nothing in this plan depends on its exact magnitude.
3. **Task 367's widened post-deploy reconcile sweep; "The gate itself is unchanged."** — accepted
   as recorded, not re-checked. Out of this plan's scope either way: no phase here touches the
   gate, the checkpoint, or the reconcile sweep.
4. **"refusing site: orchestrate-cycle-postflight.sh completion-deploy gate, exit 6"** —
   CONFIRMED via the research report's direct read. One refinement: the refusal is RAISED by
   `update-task-status.sh`'s PHASE 0.5 and HANDLED (deferred to the next cycle's Inter-Cycle
   Redeploy Checkpoint) by `orchestrate-cycle-postflight.sh`. The emitted wording below refers to
   the gate by behavior, not by script name, so this distinction does not leak into it.
5. **Addendum: "this record's ask cannot land without first amending Group 18"** — CHECKED
   DIRECTLY and found NARROWER than the addendum states. Group 18 (live at lines 1392-1443, not
   1395-1443) makes exactly two assertions: (a) two implement builds hash EQUAL under
   `cycle_plan_dispatch_hash()` across an appended plan-file line, and (b) the implement body
   contains none of the literal substrings matched by `grep -nE 'mtime|sha256|date \+%s|stat '`.
   A block gated only on `$phase` — which Group 18 holds fixed at `implement` across both
   builds — is byte-identical in both bodies and contributes nothing to (a). Only (b) constrains
   this work, and it is a wording constraint, not a structural one. The addendum's prescribed
   remedy ("narrowing the existing pin to mtime/size/sha/date-derived content and adding a
   companion pin for the NEW intended sensitivity") therefore reduces to a comment-level
   clarification plus the new group's own hash re-assertion — Phase 1 and Phase 3 respectively,
   each still its own phase as the addendum directed.

### Research Integration

The report's four recommendations are adopted in full: phase-only gating (Recommendation 1), the
three-part wording with a mechanical grep check (Recommendation 2), a new test group including a
Group-18-style hash-equality re-assertion (Recommendation 3), and no change to the gate
(Recommendation 4). Two corrections and two additions to the report, all measured during this
planning pass:

- **Correction (stale figure)**: the report places the new group "after Group 19, the last
  existing group found in this pass." The live file's last group is **Group 23**
  (`sapience_notes_instruction`, at line 1980); groups 20-23 exist. The new group is **Group 24**.
- **Correction (line citation)**: Group 18 begins at line 1392, not 1395.
- **Addition (a second lexical constraint the report does not name)**: Group 19 asserts
  `assert_not_contains "$content_bgd" "agent-system/extensions/core/scripts/"` and
  `"FINAL phase"` against implement bodies built with `--batch-gate-deferral`. Any text present
  in EVERY implement body is subject to those assertions too. The new wording must therefore also
  avoid the literal `agent-system/extensions/core/scripts/` and the literal uppercase
  `FINAL phase`, on top of Group 18's four substrings. The full forbidden set is the union of
  every `assert_not_contains` target asserted against an implement-phase build in this suite —
  running the suite is the mechanical check that enforces it.
- **Addition (a lint the narrowed suite selection does not reach)**:
  `scripts/tests/test-lint-deploy-caller-wrap.sh` classifies every textual
  `deploy-headless.sh` reference under `agent-system/extensions/*/scripts/**` as GENUINE (an
  actual invocation) or MENTION, and demands a structural function wrap to true EOF for every
  GENUINE caller. Its classifier treats a line-start `bash <path>/deploy-headless.sh` token as
  GENUINE. `orchestrate-build-dispatch.sh` is currently a non-caller with no such wrap, so an
  emitted prose line that BEGINS with `bash .claude/scripts/deploy-headless.sh` would reclassify
  the whole file and fail that lint. The existing `deploy_freshness_context` block (line 508)
  shows the safe shape: the invocation sits mid-sentence, quoted. This suite is NOT in the
  measured suite selection for `orchestrate-build-dispatch.sh`, so Phase 2 names it explicitly.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` in the delegation context and no `roadmap_flag`; no roadmap phases are added.

## Goals & Non-Goals

**Goals**:
- Every implement-phase dispatch body states the deploy-ordering rule: all source-store edits
  precede the phase's final `deploy-headless.sh` run; none lands after it; if one becomes
  necessary, redeploy again as a genuinely new final step.
- The instruction states its consequence (the completion write is refused and the task deferred a
  cycle), so it reads as motivated rather than asserted.
- Research- and plan-phase dispatch bodies are unchanged.
- The emission is covered by a new test group asserting presence on implement, absence on
  research and plan, and — reusing Group 18's own extracted normalizer — continued hash-equality
  across a plan-content edit with the new block present.
- Group 18's header comment states its pin's actual scope (per-cycle-varying/derived content),
  not a reading that would forbid any new static section.
- The deployed tree is current when the task closes.

**Non-Goals**:
- No change to `update-task-status.sh`'s PHASE 0.5 completion-deploy gate or to
  `orchestrate-cycle-postflight.sh`'s deferral handling. The gate is correct; this work removes a
  cause of its firing.
- No change to Group 18's two assertions themselves (only its explanatory header comment).
- No side-channel/persisted-signal mechanism. The task's Scope names the dispatch body as the
  delivery mechanism, and the static-block design makes a side channel unnecessary here.
- No durable restatement of the sequencing rule in
  `context/standards/source-store-deploy-boundary-narrative.md`. The research report raises this
  as a worthwhile follow-on; it lies outside this task's declared `file_scope` and outside the
  Scope the description sets, so it is recorded as a follow-up rather than folded in.
- No gate on source-store presence (see Risks for the rejected alternative and why).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Final wording trips Group 18's substring assertion (`mtime`, `sha256`, `date +%s`, `stat `) | M | L | Phase 2 runs `grep -nE 'mtime\|sha256\|date \+%s\|stat '` over the exact drafted text before the suite run; the draft in Phase 2's task list is already clean under that grep |
| Final wording trips a Group 19 `assert_not_contains` (`agent-system/extensions/core/scripts/`, `FINAL phase`) or another implement-body absence assertion | M | L | Phase 2 greps the drafted text against the suite's `assert_not_contains` corpus and then runs the full suite, which enforces the union mechanically |
| An emitted line beginning with `bash .claude/scripts/deploy-headless.sh` reclassifies the composer as a GENUINE deploy caller and fails the caller-wrap lint | H | L | Keep the invocation mid-sentence and quoted, matching `deploy_freshness_context`'s shape; Phase 2 runs `test-lint-deploy-caller-wrap.sh` explicitly, since the narrowed suite selection does not include it |
| A future contributor widens the gate (to `$plan_path`, `file_scope`, or territory JSON) and reintroduces plan-content sensitivity | M | M | Phase 2 records the "no other gate" rationale in an in-code comment; Phase 3's hash-equality re-assertion catches the regression mechanically |
| A concurrent sibling edits `orchestrate-build-dispatch.sh` on this shared tree | M | L | No concurrent sibling in this cycle's territory block declares either target file; re-read each file immediately before editing and stage only this task's own hunks |
| The instruction is noise in a deploy-consumer repo with no source store | L | H | Accepted deliberately — see the rejected presence-gate alternative below |

**Rejected alternative — a source-store presence gate.** Gating additionally on
`[ -d "${SKILL_REPO_ROOT}/agent-system/extensions" ]` (the shape
`sapience_notes_instruction` uses) would keep the section out of consumer-repo dispatches. It is
rejected on its own merits: the gate can never fire usefully in such a repo anyway (its
`modified_files` cannot overlap `agent-system/extensions/**`), the cost is a few lines of
irrelevant prose, and the gate would add a second drift surface plus a fixture-construction
branch to the new test group. Phase-only gating is also what keeps the Group 18 avoidance
argument airtight.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is fully serial: Phase 2's
wording is what Phase 3 asserts on, and Phase 4 must observe both source edits before the
deploy.

### Phase 1: Adjudicate and narrow the Group 18 hash-stability premise [COMPLETED]

**Goal**: Record, against live code, what Group 18's pin actually asserts, and amend its header
comment so the pin cannot be read as a freeze on any new static implement-body section. Kept as
its own phase per the dispatch addendum's explicit direction, not folded into the emission edit.

**Tasks**:
- [x] Re-read `scripts/tests/test-orchestrate-build-dispatch.sh` lines 1392-1443 and confirm the
      two assertions are (a) `cycle_plan_dispatch_hash()` equality across an appended plan line
      and differing `dispatch_seq`/`dispatch_start_ts`, and (b) `grep -nE
      'mtime|sha256|date \+%s|stat '` finding nothing in the first body. *(completed: group
      spans lines 1393-1443, both assertions confirmed as described)*
- [x] Record the measured baseline before any edit: run
      `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` and
      confirm it reports 249 passed / 0 failed (the figure measured at starting commit
      `3623fc246`). If the count differs, record the observed figure and carry THAT forward as
      the baseline rather than this one. *(completed: confirmed 249 passed / 0 failed)*
- [x] Amend Group 18's header comment (and the two `common_test_pass`/`common_test_fail` message
      strings only if their wording actively misleads) to state that the pin forbids
      per-cycle-VARYING or plan-DERIVED content in the implement body — content whose value
      changes between two builds — and does NOT forbid adding a new section whose content is
      fixed with respect to the plan file. State the fresh justification in the comment: a
      `$phase`-only-gated block is byte-identical across both of Group 18's builds and so cannot
      move the hash. Change no assertion, no fixture, and no control flow. *(completed: header
      comment extended, no assertion/message/fixture changed)*
- [x] Re-run the suite and confirm the pass/fail counts are unchanged from the recorded baseline.
      *(completed: 249 passed / 0 failed, unchanged)*
- [x] Record an issue-log entry (`--kind issue --class "design-record defect or ambiguity"
      --severity minor`) noting that the dispatch addendum's blocking-obstacle premise was
      checked against live code and found narrower than stated, with the reason. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: the baseline is 249 passed / 0 failed for this suite, and Group 18 occupies
lines 1392-1443 — both measured at commit `3623fc246` during planning. The implementer confirms
both by running the suite and reading those lines before editing, and carries the observed values
forward if they differ.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` covers this
comment-only edit, selecting `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`, and
`test-orchestrate-cycle-plan.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - Group 18
  header comment narrowed with fresh justification; no assertion or fixture change

**Verification**:
- The suite reports the same pass/fail counts as the recorded baseline (expected 249/0).
- `git diff` over the file shows only comment lines (and, at most, assertion *message* strings)
  changed — no change to any `assert_*` call's subject or expected value, no fixture change.

---

### Phase 2: Emit the deploy-ordering instruction [COMPLETED]

**Goal**: `orchestrate-build-dispatch.sh` emits a `## Deploy Ordering` section into every
implement-phase dispatch body and into no other phase's.

**Tasks**:
- [x] Re-read `scripts/orchestrate-build-dispatch.sh` around lines 385-402 (the
      `sapience_notes_instruction` precedent) and 912-935 (the implement-only composition block,
      through the `revision_sentinel` pointer paragraph) immediately before editing.
      *(completed)*
- [x] Add a `deploy_ordering_instruction` variable alongside `sapience_notes_instruction`
      (default `""`), populated under `if [ "$phase" = "implement" ]; then` and NOTHING else —
      no `$plan_path`, no `file_scope`, no territory JSON, no flag, no filesystem probe. Carry an
      in-code comment stating that the phase-only gate is a correctness requirement, not a
      stylistic choice: any additional input would make the body sensitive to exactly what the
      hash-stability pin in `scripts/tests/test-orchestrate-build-dispatch.sh`'s Group 18 asserts
      it ignores. *(completed)*
- [x] Author the section text. Working draft, already verified clean under Group 18's grep during
      planning (the implementer may reword, then re-runs the checks below): *(completed: used
      verbatim)*

      ## Deploy Ordering

      Every edit to the source store (`agent-system/extensions/**`) must land BEFORE this
      phase's final `bash .claude/scripts/deploy-headless.sh` run. No source-store edit may land
      after that final run. If a further source-store edit becomes necessary, it is not a
      trailing fix: re-run `deploy-headless.sh` afterwards as a genuinely new final step before
      returning.

      Why: postflight's completion-deploy gate refuses the completion write when this task's
      `modified_files` overlap `agent-system/extensions/**` and the deployed tree is older than
      the newest source-store edit, deferring the task to the next cycle's Inter-Cycle Redeploy
      Checkpoint. A source edit landing after the deploy re-stales the tree and costs a whole
      cycle.

- [x] Keep every `deploy-headless.sh` reference MID-SENTENCE and quoted, never at the start of an
      emitted line, matching `deploy_freshness_context`'s shape at line 508 — a line-start
      `bash <path>/deploy-headless.sh` token is what the caller-wrap lint classifies as a GENUINE
      invocation. *(completed)*
- [x] Emit the block inside the existing `if [ "$phase" = "implement" ]` composition block via
      `if [ -n "$deploy_ordering_instruction" ]; then echo "$deploy_ordering_instruction"; echo
      ""; fi`, positioned immediately after the `revision_sentinel` pointer paragraph and before
      `## Continuation`. *(completed)*
- [x] Run `grep -nE 'mtime|sha256|date \+%s|stat '` over the exact final text and confirm no hit.
      *(completed: no hit)*
- [x] Grep the exact final text against the suite's implement-body absence assertions — at
      minimum the literals `agent-system/extensions/core/scripts/`, `FINAL phase`,
      `CHEAP PROBE:`, `NO ADDITIONAL FULL SWEEP:`, `DECLARED PROJECT GATE`, `no arguments`,
      `contradict`, `## Phase Mission`, `## Territory`, `revision_reason` — and confirm no hit.
      *(completed: no hit on any)*
- [x] Run the suite; all pre-existing groups (notably 17, 18, 19, 21, 22, 23, whose byte-identity
      and absence assertions see the new content) must stay green at the Phase 1 baseline counts.
      *(completed: 249 passed / 0 failed, unchanged)*
- [x] Run `bash agent-system/extensions/core/scripts/tests/test-lint-deploy-caller-wrap.sh` and
      confirm 7 passed / 0 failed — i.e. the composer is still classified a non-caller.
      *(completed: 7 passed / 0 failed)*
- [x] Spot-check by hand: build one implement and one plan dispatch for a scratch task (or read
      the suite's own emitted fixtures) and confirm the section is present in the first and absent
      from the second. *(completed: built implement/research/plan dispatches for a scratch
      fixture task; `## Deploy Ordering` present exactly once in implement, absent from research
      and plan)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` covers the composer edit,
selecting `test-force-phases.sh`, `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-record-decision.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-orchestrate-unwind-dispatch.sh`, and
`test-routing-resolution.sh`.

The caller-wrap lint (`test-lint-deploy-caller-wrap.sh`) is NOT part of that selection — the
selector does not map this path to it — so it is named in this phase's task list and verification
criteria as an additional, explicitly-run check, not as part of the tier's covering claim. It is
the only check covering the GENUINE-caller reclassification hazard.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - adds the phase-only-gated
  deploy-ordering instruction variable plus its conditional emission inside the implement-only
  composition block

**Verification**:
- `grep -nE 'mtime|sha256|date \+%s|stat '` over the new text: no hit.
- The suite reports the Phase 1 baseline counts, 0 failed.
- `test-lint-deploy-caller-wrap.sh`: 7 passed, 0 failed.
- An implement-phase dispatch body contains `## Deploy Ordering`; research- and plan-phase bodies
  do not.

---

### Phase 3: Cover the emission with a new test group [COMPLETED]

**Goal**: The emission is pinned by its own test group, including a regression guard proving the
hash-stability claim rather than asserting it in prose.

**Tasks**:
- [x] Confirm the last existing group's number by reading the end of the suite (measured as
      **Group 23**, `sapience_notes_instruction`, at line 1980 — not Group 19 as the research
      report states). Number the new group accordingly and append it after that group's fixture
      restore, before the Summary block. *(completed: confirmed Group 23 is last; new group is
      Group 24)*
- [x] Add the group with these cases, following Group 23's structural shape:
      (a) `phase=implement`: `## Deploy Ordering` present, and the body names both halves of the
      rule (an assertion on the "must land BEFORE" phrasing and one on the "may land after"
      phrasing, so a future reword that drops half the rule fails);
      (b) `phase=research`: section absent (phase-gated);
      (c) `phase=plan`: section absent (phase-gated);
      (d) `phase=implement --clean`: section still present (not suppressed by `--clean`, matching
      the `sapience_notes_instruction` precedent);
      (e) hash-stability companion pin: reusing Group 18's own `sed`-extracted
      `cycle_plan_dispatch_hash()` machinery, build two implement dispatches with an appended
      plan-file line between them and differing `dispatch_seq`/`dispatch_start_ts`, and assert
      the digests EQUAL with the new block present — the mechanical proof that the block is not
      plan-derived;
      (f) re-assert `grep -nE 'mtime|sha256|date \+%s|stat '` finds nothing in the implement body
      carrying the new block. *(completed: all six cases (a)-(f) added; deviation noted below on
      the --seq values used for case (e))*
- [x] Restore fixture state at the group's end (`build_fixture`), matching the convention every
      other group follows, since case (e) appends to the fixture plan file. *(completed)*
- [x] Run the suite; confirm 0 failed and that the pass count has risen above the Phase 1
      baseline by the number of cases added. *(completed: 257 passed / 0 failed, +8 over the 249
      baseline, matching Group 24's 8 assertions)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: the last existing group is Group 23 (so the new group is Group 24), measured
by reading the suite at commit `3623fc246`. The implementer confirms by reading the end of the
file before appending, and numbers from what is actually there.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` covers this
test-only edit, selecting `test-orchestrate-build-aux-dispatch.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`, and
`test-orchestrate-cycle-plan.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - new test
  group covering presence on implement, absence on research/plan, `--clean` non-suppression,
  hash-equality across a plan edit, and the substring re-assertion

**Verification**:
- The suite reports 0 failed, with a pass count above the Phase 1 baseline.
- Deliberate-break check: temporarily flip the emission gate to `research` (or delete the
  emission line), confirm the new group FAILS, then revert — the group has teeth.

---

### Phase 4: Redeploy and close [COMPLETED]

**Goal**: The deployed `.claude/` tree carries both source-store edits, with no source-store edit
landing after the deploy — the exact ordering this task exists to make agents follow.

**Tasks**:
- [x] Confirm no source-store edit remains outstanding: re-read the diff for both files and
      confirm Phases 1-3 are complete and committed. Any further source edit discovered here is
      made and committed BEFORE the deploy below, never after it. *(completed: `git status
      --porcelain` on both files was empty before the deploy)*
- [x] Run the full regeneration: `bash .claude/scripts/deploy-headless.sh`. *(completed: deploy
      landed; deploy-headless's own internal fast-gate check reported 2 pre-existing, whole-repo
      findings unrelated to either touched file — see Deviations note below)*
- [x] Confirm the two deployed copies now match their source-store counterparts
      (`.claude/scripts/orchestrate-build-dispatch.sh`,
      `.claude/scripts/tests/test-orchestrate-build-dispatch.sh`). *(completed: `diff` reports no
      difference for either file)*
- [x] Run the scoped touched-path check:
      `bash .claude/scripts/verify-touched.sh
      agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh
      agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`.
      *(completed: 9 selected suites, 9 passed / 0 failed)*
- [x] Record a follow-up note (summary prose plus an issue-log `win`/`issue` entry as fits) that
      the sequencing rule could additionally be stated durably in
      `context/standards/source-store-deploy-boundary-narrative.md` as a cross-reference target —
      out of this task's `file_scope`, raised by the research phase, not done here. *(completed)*
- [x] Emit `sapience_notes` and `modified_files` in `.return-meta.json`, then return. The complete
      gate set is deferred to the orchestration close. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - no further edit expected;
  declared because this phase re-reads and may need to correct it before the deploy
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - same

**Verification**:
- `deploy-headless.sh` exits 0 and the deployed copies of both files match the source store.
- `verify-touched.sh` over the two touched paths passes.
- Under `/orchestrate`, the complete gate set (`verify-deploy.sh` and the full suite battery) is
  explicitly DEFERRED to the orchestration close (the once-per-invocation batch gate stage), not
  invoked independently by this phase. In a standalone, non-orchestrated run with no such close,
  this phase runs `bash .claude/scripts/verify-deploy.sh` directly instead.

---

## Testing & Validation

- [x] `test-orchestrate-build-dispatch.sh`: 0 failed, pass count above the 249 baseline by the
      number of new cases. *(257 passed / 0 failed, +8)*
- [x] Group 18's two assertions still pass with the new block present. *(confirmed)*
- [x] `test-lint-deploy-caller-wrap.sh`: 7 passed, 0 failed (composer still a non-caller).
      *(confirmed)*
- [x] `grep -nE 'mtime|sha256|date \+%s|stat '` over an emitted implement dispatch body: no hit.
      *(confirmed)*
- [x] A research-phase and a plan-phase dispatch body contain no `## Deploy Ordering` section.
      *(confirmed via Group 24 (b)/(c) and the Phase 2 scratch spot-check)*
- [x] Deliberate-break check on the new group (Phase 3) confirms it fails when the emission is
      removed. *(confirmed: flipping the gate to `research` produced 4 failures; reverted)*
- [x] Deployed copies of both files match the source store after the Phase 4 deploy. *(confirmed
      via `diff`, no difference)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` — new
  `deploy_ordering_instruction` block and its implement-only emission.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — narrowed
  Group 18 header comment plus the new coverage group.
- Regenerated `.claude/` tree (gitignored deploy artifact).
- `specs/520_emit_deploy_ordering_in_implement_dispatch_body/summaries/01_*-summary.md` at
  completion.

## Rollback/Contingency

Each phase is a self-contained, committed edit to one file, so rollback is a `git revert` of that
phase's commit followed by `bash .claude/scripts/deploy-headless.sh` to bring the deployed tree
back in line. Specific contingencies:

- **Wording cannot be made to satisfy every absence assertion.** Reword rather than weaken an
  assertion. If some assertion is genuinely incompatible with stating the rule at all, that is a
  real design collision: record it in the issue log and return `partial` with the collision named,
  rather than editing the colliding assertion to pass.
- **Group 18's hash equality fails after the emission lands.** That means the block is not in fact
  static with respect to the plan file. Do not extend `cycle_plan_dispatch_hash()`'s strip
  pattern as a workaround — that is the drift-fragile path the sibling record rejected. Find and
  remove the non-static input instead.
- **The caller-wrap lint reclassifies the composer as a GENUINE caller.** Move the
  `deploy-headless.sh` reference off line-start and re-run; do not wrap the composer in a `main()`
  to satisfy the lint.
