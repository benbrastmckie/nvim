# Implementation Plan: Task #472

- **Task**: 472 - Stop validate-handoff.sh aborting on a string-shaped blockers array, and stop the defect recorder refusing every consumer-repo attribution
- **Status**: [IMPLEMENTING]
- **Effort**: 2 hours
- **Dependencies**: 328, 378, 428, 435 (serializing-only, shared file territory — no logical dependency in either direction)
- **Research Inputs**: specs/472_handoff_validator_crash_and_defect_record_gap/reports/01_validator_crash_and_defect_record_gap.md
- **Artifacts**: plans/01_validator-crash-and-defect-record-gap.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: e4a6fc6ac (every baseline figure below was measured against this commit)

## Overview

Both mechanisms this task was filed against are already repaired in the current source store, and
both repairs were re-verified by direct execution at plan time rather than taken on trust. What
remains open is narrow: the validator's non-conforming-blocker `[FAIL]` reports counts and kinds
but never the offending array index, and no test pins the consumer-repo durable-recording path for
the `HANDOFF_VALIDATION_FAILED` defect class specifically. This plan closes those two gaps, records
an explicit verdict for the two acceptance items that need no code change, and redeploys. It
deliberately does not re-derive, re-implement, or re-touch either already-correct mechanism.

### Research Integration

The research report's two central claims were re-derived at plan time against commit e4a6fc6ac,
not carried:

- **Validator no longer aborts** — a fixture reproducing the original incident shape (four plain-string
  `blockers` entries under `status: "partial"`) now produces
  `[FAIL] 4 blocker(s) are not the canonical object shape (4 bare string(s))`, reaches the
  `Validation Summary` block, and exits **1** (the validator's own code), never jq's 5. Confirmed by
  direct execution. One figure differs from the report in a non-load-bearing way: the summary showed
  `Warnings: 3`, not the report's `Warnings: 1`, because the plan-time fixture also omitted
  `dispatch_seq`. The exit code, the reached summary, and the `[FAIL]` wording — the three claims the
  plan actually rests on — all hold.
- **Index citation is genuinely absent** — a MIXED fixture
  (`[{phase,target}, "<bare string>", {phase,target}]`) produces
  `[FAIL] 1 blocker(s) are not the canonical object shape (1 bare string(s))` with no `blockers[1]`
  citation anywhere in the output. Confirmed by direct execution. The existing four
  element-shape fixtures are all uniformly-bad arrays, which structurally cannot distinguish
  "names the index" from "names the count" — hence Phase 1's mixed fixture.
- **Recorder fallback is wired** — `--attributed-path-fallback "$attributed_path"` appears at three
  `orchestrate-cycle-postflight.sh` call sites, and no `2>/dev/null` masks any
  `system-defect-record.sh` invocation in that script. Confirmed by grep.
- **Authoring sites already state the shape** — the canonical `{phase, target}` object-shape sentence is
  present in both `core/agents/general-implementation-agent.md` and
  `lean/agents/lean-implementation-agent.md`. Confirmed by grep. The dispatch's third named site,
  `lean-implementation-hard-agent.md`, does not exist: `lean/agents/` holds only
  `lean-implementation-agent.md` and `lean-research-agent.md`, which matches `CLAUDE.md`'s Hard Mode
  statement that `--hard` dispatches the same agent as standard mode. That site is moot, not a gap.
- **Both suite baselines are green at the starting commit** — `test-validate-handoff.sh` 19 passed /
  0 failed; `test-orchestrate-cycle-postflight.sh` 404 passed / 0 failed. Both measured by running
  them at plan time, so no phase below needs a baseline-relative criterion.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided to this dispatch.

## Goals & Non-Goals

**Goals**:
- A non-conforming `blockers[]` entry is reported by its own array index, in addition to the
  existing aggregate kind/count line, so a writer can find the offending entry without re-deriving
  it by hand.
- A mixed-array fixture pins that index citation — the one fixture shape capable of distinguishing
  it from count reporting.
- The consumer-repo durable-recording path is pinned for `HANDOFF_VALIDATION_FAILED` on its own
  defect class, not by inference from another class's test case.
- The schema document and the validator state the same thing about index citation.
- The two acceptance items that need no code change carry an explicit, findable verdict rather
  than being silently skipped.

**Non-Goals**:
- Relaxing, weakening, or deleting Check 7. A non-object `blockers[]` entry is a real schema
  violation and stays a blocking `[FAIL]`. This non-goal is inherited from the closed record
  `handoff_required_fields_and_dropped_failure` and is binding here.
- Re-implementing the Check 7 abort fix or the recorder's attribution-resolution precedence. Both are
  live, tested, and re-confirmed above; touching either is a regression risk with no upside.
- Re-opening the Check 5 `partial`-without-continuation question. It is settled (see Decisions).
- Widening the authoring-site sweep beyond the two files that already carry the sentence.
- Altering the `set -euo pipefail` posture of `validate-handoff.sh`, or reintroducing any
  `2>/dev/null`-masked command substitution inside Check 7's loop.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Adding per-index `log_fail` lines alongside the aggregate line double-counts the same entries in the `Failed:` figure | L | H | Phase 1 makes the retain-or-replace choice explicitly and records it in the script's own comment block; no existing fixture asserts the `Failed:` figure (`assert_accept`/`assert_reject` key on exit status only), so either choice is test-compatible — the defect would be leaving the choice incidental |
| A plan reader mistakes "already fixed" for "skip verification" | M | M | Phase 3 records the two already-met verdicts explicitly in the summary, naming the surviving mechanism and the measured evidence, so a future reader does not re-open either question |
| Editing Check 7 regresses the four existing uniformly-bad fixtures | M | L | Add the per-index lines additively inside the existing loop, mirroring the jq-probe-failure branches that already name their index; re-run the full suite and compare against the measured 19-passed baseline |
| `handoff-schema.md` is shared territory with the serializing dependency edges (378, 428) | M | M | The edit is one clause inside the `### blockers` section's existing Check 7 sentence — the smallest possible footprint; the dependency edges serialize the work, so no concurrent edit is expected |
| A deliverable under `agent-system/**` picks up a task-number reference or record-versioning language | M | M | Phase 1's schema-document edit states current behavior only, citing durable anchors (file, section heading); both prohibitions are explicit tasks in the phase |

## Decisions

- **The Check 5 `partial`-without-continuation question is settled; the contract is already
  coherent and this item closes without a change.** The dispatch asked whether the WARN is
  deliberate or a stranded ruling. It is deliberate, and recorded as such: `handoff-schema.md`'s
  `### continuation_path` section carries the ruling verbatim — "**Ruling: absence is reported only
  when `status` is `partial` or `blocked`**" — and states that the formerly unconditioned WARN was
  dropped, leaving Check 5 as the single, correctly status-conditioned reporting site.
  `validate-handoff.sh`'s own Check 5 comment block states the same status-conditioned design and
  its non-escalating posture, and `context/contracts/wrap-up.md` states the matching authoring-side
  rule (a continuation pointer is required only when `status` is `partial` or `blocked`). All three
  surfaces agree. The ruling originates in the closed record
  `handoff_required_fields_and_dropped_failure`. Per the dispatch's own "if settled, close without
  a change" branch, no code or document edit is owed; the verdict itself is the deliverable, carried
  by this section and by Phase 3's summary task.
- **The blockers element shape is already stated at every authoring site that exists.** Both
  surviving implementation-agent files carry the canonical `{phase, target}` object-shape sentence
  pointing at `handoff-schema.md`'s `### blockers` section, and the dispatch's third named site does
  not exist. This closes that acceptance item without a new edit, following the same pattern the
  closed record `pin_handoff_artifacts_element_shape` established one field over for `artifacts[]`.
- **The write-time-gate question is answered as probable, not confirmed.**
  `hooks/validate-handoff-location.sh`'s content check delegates its verdict entirely to
  `validate-handoff.sh`'s exit code, so it was never shape-blind — even the pre-fix abort's exit 5
  is non-zero and would have tripped the hook's rejection branch. The hook's own header documents it
  as structurally blind to handoff writes performed by Bash redirection rather than through the
  Write/Edit tool, which is the best-supported explanation for how the bad-shaped handoff reached
  disk. The originating session's transcript lives in another repository and is not reachable from
  here, so this stays a probable explanation and is recorded as one.
- **Phase 1 and Phase 2 are independent and share no file.** They are placed in the same wave
  rather than serialized, because serializing them would buy nothing and the two edits cannot
  collide.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Cite the Offending Index in Check 7's Non-Conforming-Blocker FAIL [COMPLETED]

**Goal**: A non-conforming `blockers[]` entry is named by its own array index, a mixed-array fixture
pins that behavior, and the schema document states it — with Check 7's verdict still blocking and
the validator's own exit code still 1.

**Tasks**:
- [x] In `validate-handoff.sh` Check 7, emit a per-entry `log_fail "blockers[$i]: ..."` for each
      non-conforming entry in the three branches that currently increment a counter silently
      (object present but missing `phase` and/or `target`; bare string; any other non-object), each
      naming the expected `{phase, target}` shape. Mirror the two existing jq-probe-failure
      branches, which already name their index this way. *(completed)*
- [x] Make the aggregate-line disposition an explicit, recorded choice: the existing aggregate
      summary `log_fail` and the new per-index lines both call `log_fail`, so retaining both
      double-counts the same entries in the `Failed:` figure. Decide retain-or-replace, and record
      the reason in Check 7's own comment block. No existing fixture asserts the `Failed:` figure
      (`assert_accept`/`assert_reject` key on exit status only), so either choice is test-compatible.
      *(completed: replaced the aggregate log_fail with log_warn; blocking verdict now carried
      entirely by the per-index log_fail calls; reason recorded in Check 7's comment block)*
- [x] Keep Check 7's verdict BLOCKING. Do not relax, soften, or delete any branch of it (inherited
      non-goal). Preserve the `set -euo pipefail` posture and every existing
      `if ! var=$(...)` failure branch exactly; do not reintroduce a `2>/dev/null`-masked command
      substitution anywhere in the loop. *(completed)*
- [x] Add an `assert_reject_with_pattern <name> <grep-pattern> <json-content>` helper to
      `test-validate-handoff.sh`, mirroring the existing `assert_accept_no_warn` helper's shape:
      write the fixture, run the validator, assert a non-zero exit AND that the pattern IS present
      in the captured output. *(completed)*
- [x] Add a MIXED fixture — `blockers` as `[{phase,target}, "<bare string>", {phase,target}]` under
      `status: "partial"` — asserting both the non-zero exit and that `blockers[1]` appears in the
      output. The array must be mixed: a uniformly-bad array cannot distinguish "names the index"
      from "names the count", which is why the four existing element-shape fixtures do not already
      cover this. *(completed: reject-blockers-mixed-shape)*
- [x] Update the `### blockers` section of `handoff-schema.md` so its existing Check 7 sentence
      states the index-citation behavior. State current behavior only — no task-number references
      and no record-versioning language ("previously", "no longer", "supersedes"), per
      `.claude/rules/no-task-references-in-deliverables.md` and
      `.claude/rules/no-record-versioning-in-deliverables.md`; cite the durable anchors (the script
      and the check name), never a record number. *(completed)*
- [x] Re-run `test-validate-handoff.sh` and compare against the baseline recorded below.
      *(completed: 20 passed / 0 failed, matching the plan's predicted delta exactly)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: three counter-only branches in Check 7's loop need a per-index `log_fail`
(object-missing-fields, bare-string, other-non-object), and the suite is expected to go from the
19 passed / 0 failed measured at commit e4a6fc6ac to 20 passed / 0 failed with the one new fixture.
Confirm at implementation time by reading Check 7's loop before editing it (the branch count is a
plan-time reading of the live script, not a carried figure) and by comparing the suite's own
printed summary against the 19-passed baseline, rather than assuming the delta.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/validate-handoff.sh agent-system/extensions/core/scripts/tests/test-validate-handoff.sh agent-system/extensions/core/docs/architecture/handoff-schema.md` covers this edit — run at plan time over that exact set, the selector maps it to `test-corroborate-phase-counts.sh`, `test-handoff-reader-parity.sh`, `test-orchestrate-cycle-postflight.sh`, `test-validate-handoff-location.sh`, `test-validate-handoff.sh`, `test-validate-return-meta.sh` and `test-validate-state.sh`, with no path left unmapped.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-handoff.sh` - Check 7: per-index `log_fail` for each non-conforming entry, plus the recorded aggregate-line disposition in its comment block
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` - new `assert_reject_with_pattern` helper and the mixed-array fixture asserting `blockers[1]`
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - `### blockers` section: its Check 7 sentence states the index-citation behavior

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` exits 0, reporting 20
  passed / 0 failed (baseline 19 / 0 at commit e4a6fc6ac plus the one new fixture).
- The mixed fixture's captured output contains `blockers[1]`, reaches the `Validation Summary`
  block, and the validator exits 1 — its own code, never jq's 5.
- The four pre-existing element-shape fixtures still reject, and the
  `accept-blockers-object-shape` fixture still accepts.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three paths
  passes, with its exit status checked.

---

### Phase 2: Pin the Consumer-Repo Durable-Recording Path for HANDOFF_VALIDATION_FAILED [COMPLETED]

**Goal**: A `HANDOFF_VALIDATION_FAILED` defect raised with only a dispatched-agent name, from a
sandbox with no `agent-system/` tree and no `.claude-extensions.json`, is proven to land a durable
row — on its own defect class, not by inference from another class's case.

**Tasks**:
- [x] Add one case to `test-orchestrate-cycle-postflight.sh` composing two cases already in the
      suite: Case 970's trigger (an `implemented`-status handoff missing `blockers`, which drives the
      handoff-validation gate) with Case 850's setup — deliberately NO `stub_agent_file` call and NO
      `.claude-extensions.json`, so neither of `system-defect-record.sh`'s agent-resolution routes
      can resolve inside the sandbox. *(completed: Case 974)*
- [x] Assert, for `HANDOFF_VALIDATION_FAILED`, the three things Case 850 asserts for its own defect
      class: no `system-defect recording failed` note on stderr; exactly one
      `HANDOFF_VALIDATION_FAILED` row in the loop guard's `detected_defects`; and a durable
      `system_defect` row carrying that `defect_class` in the sandbox's `specs/events.jsonl`.
      *(completed)*
- [x] Assert `attributed_source_path` equals the fallback path
      `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`. This is what distinguishes
      the new case from Case 970, which stubs the agent file and therefore attributes to the agent's
      own file — without this assertion the new case cannot tell the fallback route from the direct
      one. *(completed)*
- [x] Give the case a header comment in the shape Case 850's header already uses, naming what it
      proves and why the no-stub/no-extensions-json setup is deliberate rather than an oversight.
      *(completed)*
- [x] Re-run `test-orchestrate-cycle-postflight.sh` and compare against the baseline recorded below.
      *(completed: 408 passed / 0 failed, matching the baseline + 4 new assertions; both closing
      invariants PASS; Cases 970 and 850 both still PASS unchanged)*

**Timing**: 45 minutes

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: one new case, adding roughly four assertions, is expected to take the suite
from the 404 passed / 0 failed measured at commit e4a6fc6ac to at least 408 passed / 0 failed.
Confirm at implementation time against the suite's own printed `Results:` line rather than assuming
the delta — the exact assertion count depends on how the case is composed, and only the
zero-failures half of the claim is load-bearing.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` covers this edit — run at plan time over that path, the selector maps it to `test-corroborate-phase-counts.sh`, `test-handoff-dispatch-identity.sh`, `test-lint-deliberate-break-residue.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-recover-message-findings.sh` and `test-stall-reprompt-wiring.sh`, with no path left unmapped.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - one new case proving the consumer-repo durable-recording path for `HANDOFF_VALIDATION_FAILED`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` exits 0
  with 0 failed and a passed count at or above the 404 baseline measured at commit e4a6fc6ac.
- The new case's own four assertions all PASS, and the suite's two closing invariants still PASS
  (the real source-store `orchestrate-cycle-postflight.sh` byte-identical before and after the run;
  no surviving `*.anchor-bak` file).
- Case 970 and Case 850 both still PASS unchanged — the new case must not perturb either.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's one path passes,
  with its exit status checked.

---

### Phase 3: Record the Already-Met Verdicts, Redeploy, and Close [COMPLETED]

**Goal**: The two acceptance items that need no code change carry an explicit verdict a future
reader can find, the source-store edits are live in the deployed tree, and the task's own scoped
verification is discharged with the complete gate set deferred to the orchestration close.

**Tasks**:
- [x] Carry both verdicts from this plan's `## Decisions` section into the implementation summary,
      with the measured evidence attached: (i) the blockers element shape is already stated at both
      surviving authoring sites, and the dispatch's third named site does not exist because `--hard`
      dispatches the same agent as standard mode; (ii) the Check 5 `partial`-without-continuation
      question is settled and coherent across the validator's own comment block,
      `handoff-schema.md`'s `### continuation_path` ruling, and `context/contracts/wrap-up.md`'s
      authoring-side rule. *(completed: see summaries/01_validator_crash_and_defect_record_gap-summary.md's
      ## Decisions section)*
- [x] Record the write-time-gate explanation in the summary as PROBABLE, not confirmed, naming the
      hook's documented blindness to Bash-redirection writes as the mechanism and the unreachable
      consumer-repo transcript as the reason it cannot be settled from here. *(completed)*
- [x] Redeploy the source store with `bash .claude/scripts/deploy-headless.sh` (source-store form:
      `bash agent-system/extensions/core/scripts/deploy-headless.sh`). *(completed:
      RESULT=landed_verify_clean, 42 checks / 0 failures)*
- [x] Confirm `diff` is clean between the source-store and deployed copies of each file Phase 1
      touched that the deploy mirrors — at minimum `validate-handoff.sh` and
      `scripts/tests/test-validate-handoff.sh` — so a stale deploy tree is excluded as it was when
      this defect was first diagnosed. *(completed: diff clean for all four touched files)*
- [x] Run the scoped touched-path check over every path this task touched and record that the
      complete gate set is deferred to the orchestration close. *(completed: verify-touched.sh
      over all four paths selected 13 suites, 13 passed / 0 failed, 0 owed. Note: deploy-headless.sh's
      own redeploy step independently ran verify-deploy.sh's full 42-check battery as an inherent
      part of the redeploy mechanism itself, not as an extra sweep chosen by this phase -- its
      result (0 failures) is recorded here for completeness, but the complete gate set as called
      for by this task's own Batch Gate Deferral directive still defers to the once-per-invocation
      orchestration close, attributed back via this task's modified_files.)*

**Timing**: 30 minutes

**Depends on**: 1, 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the summary path named below assumes the artifact-numbering round's `01`
prefix and this task's own report slug. Confirm at implementation time against whatever summary
path the implement postflight actually writes; if it differs, the verdicts go into that file
instead — the carrier is the task's summary, not this exact filename.

**Files to modify**:
- `__WHOLE_TREE__` - the redeploy step regenerates the entire deployed tree, which no real declared path can express
- `specs/472_handoff_validator_crash_and_defect_record_gap/summaries/01_validator_crash_and_defect_record_gap-summary.md` - created by this phase: carries both already-met verdicts and the probable write-time-gate explanation

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over every path this task touched
  (`agent-system/extensions/core/scripts/validate-handoff.sh`,
  `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh`,
  `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`,
  `agent-system/extensions/core/docs/architecture/handoff-schema.md`) passes, with its exit status
  checked rather than inferred from its stdout.
- **Deferral statement**: this phase declares `full`, and under `/orchestrate` its own in-dispatch
  obligation is the scoped touched-path check above plus explicit deferral of the complete gate set
  to the once-per-invocation orchestration close (`context/contracts/batch-gate-stage.md`'s batch
  gate stage). The complete set is owed, not forgiven; this phase does not run an independent full
  battery. A standalone, non-orchestrated run of this phase — with no orchestration close to defer
  to — instead runs `bash .claude/scripts/verify-deploy.sh` directly.
- `diff` is clean between the source-store and deployed copies of the mirrored files Phase 1
  touched.
- The summary contains both verdicts and the probable (not asserted) write-time-gate explanation.

## Testing & Validation

- [ ] `test-validate-handoff.sh`: 20 passed / 0 failed (baseline 19 / 0 at commit e4a6fc6ac).
- [ ] `test-orchestrate-cycle-postflight.sh`: 0 failed, passed count at or above the 404 baseline at
      commit e4a6fc6ac.
- [ ] A mixed-array fixture's output names `blockers[1]`, reaches the `Validation Summary`, and the
      validator exits 1.
- [ ] A `HANDOFF_VALIDATION_FAILED` defect raised with an unresolvable dispatched agent lands a
      durable `specs/events.jsonl` row attributed to the fallback path.
- [ ] `verify-touched.sh` over all four touched paths passes, exit status checked.
- [ ] No file landing under `agent-system/**` carries a task-number reference or record-versioning
      language.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/validate-handoff.sh` — Check 7 cites each offending index.
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` — `assert_reject_with_pattern`
  helper plus the mixed-array fixture.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — the
  consumer-repo durable-recording case for `HANDOFF_VALIDATION_FAILED`.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — `### blockers` states index
  citation.
- The regenerated deployed tree.
- `specs/472_handoff_validator_crash_and_defect_record_gap/summaries/01_validator_crash_and_defect_record_gap-summary.md`
  — both already-met verdicts and the probable write-time-gate explanation.

## Rollback/Contingency

Every edit in this plan is additive and confined to four files, with both suites green at the
starting commit, so the ordinary contingency is to fix forward: revert the single offending hunk and
re-run the suite that caught it. If a genuine rollback of uncommitted work becomes necessary, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape, including its out-of-scope override flag — never a bare precautionary snapshot. Should the
redeploy in Phase 3 produce an unexpected deployed-tree diff, re-run
`deploy-headless.sh` rather than hand-editing anything under `.claude/**`, which is a gitignored
disposable artifact regenerated from the source store.
