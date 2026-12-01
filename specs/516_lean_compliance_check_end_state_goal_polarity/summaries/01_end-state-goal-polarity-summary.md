# Implementation Summary: Task #516

- **Task**: 516 - lean_compliance_check_end_state_goal_polarity
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T20:47:00Z
- **Completed**: 2026-12-01T22:05:00Z
- **Effort**: ~1.25 hours
- **Dependencies**: 493, 504, 515, 579 (all four resolved -- confirmed archived/completed at plan time)
- **Artifacts**: plans/01_end-state-goal-polarity.md, summaries/01_end-state-goal-polarity-summary.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`lean-plan-compliance-check.sh`'s MUST-EXIST branch used to fail the whole compliance spot-check
whenever a plan's MISSING list consisted of end-state deliverables that only the plan's final
phases produce -- the check had no way to distinguish a genuinely diverged plan from one that
simply had not reached the phase that would satisfy the goal yet. This task adds a
plan-completion gate, entirely inside that one script, that withholds (never weakens) the
MUST-EXIST verdict while the plan's own `### Phase N: {name} [STATUS]` headings say work
remains, and restores full-strength enforcement automatically the moment every phase closes.
All four plan phases completed: fixture preparation, the gate plus regression coverage, the
`plan-format.md` documentation correction, and the redeploy.

## What Changed

- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh` -- added a four-rung
  resolution ladder for `scripts/lib/phase-heading-patterns.sh` (env override ->
  `$pcc_self_dir/lib/` -> repo-relative -> source-store sibling-extension rung), mirroring the
  existing harvester ladder's terminal-override semantics. Inserted a three-branch
  plan-completion gate at the top of the pre-existing must-exist (`else`) branch, conditioned on
  `$goal_polarity` so the refutation branch is provably untouched: a non-conforming phase heading
  or zero conforming headings yields a named INCONCLUSIVE pass-through with one stderr NOTE;
  `DONE < TOTAL` yields `COMPLIANCE_CHECK: skipped (plan not yet complete: <done>/<total> phases
  closed; ...)` and exits 0 before the per-name loop or the `replacement_targets` integrity sweep
  run; `DONE == TOTAL` falls through to the existing, unchanged MUST-EXIST loop. Documented the
  change as a new `PLAN-COMPLETION GATING (must-exist polarity only)` header paragraph in the
  script's established style.
- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` -- changed the
  four existing fixture cases (C23, C25, C27, C28) whose inline heredoc plans carried a
  `### Phase 1: Fixture [NOT STARTED]` heading to `[COMPLETED]`, each with a one-line comment
  explaining why (so the new gate does not silently flip their pinned verdicts to `skipped`), and
  added six new regression cases (C29-C34) covering: the inverted regression for the originating
  symptom (`skipped`, not `failed`, at a non-final phase), the required diverged-at-completion
  companion (still `failed`), the `TOTAL == 0` inconclusive fallback, a non-conforming phase
  heading reaching the MUST-EXIST branch rather than silently skipping, refutation polarity's
  provable non-involvement, and the library-unresolvable fail-soft degradation.
- `agent-system/extensions/core/context/formats/plan-format.md` -- amended the `## Goal Polarity`
  section's `**Default (field absent)**` paragraph to document the completion-gated must-exist
  default accurately: the verdict is asserted once every conforming phase heading reads
  `COMPLETED`/`COMPLETED WITH EXCLUSIONS`; before that, an end-state-only name is `skipped` with
  a stated done/total count; a plan with no conforming phase heading at all stays unconditional.
  States explicitly that this adds no new field and no new authoring obligation.
- `agent-system/extensions/core/index-entries.json` -- regenerated `line_count` for
  `formats/plan-format.md` (1488 -> 1497) to stay in sync with the prose edit above.
- A regenerated `.claude/**` deploy tree carrying all of the above, confirmed byte-identical to
  the source store by direct `diff`.

## Decisions

- Placed the gate at the top of the existing must-exist `else` branch (rather than as a
  standalone top-level block) so it is lexically scoped to must-exist polarity only, matching
  the instruction to condition it exactly as the existing `search_roots` assignment conditions
  its own widening.
- The `TOTAL == 0` branch emits its own stderr NOTE (sharing the same INCONCLUSIVE code path as
  the non-conforming-heading branch, with different wording) rather than staying silent,
  mirroring `update-task-status.sh`'s own phase-check precedent for both of its INCONCLUSIVE
  sub-cases.
- Adopted option (c) from the research report (gate the MUST-EXIST verdict on plan completion)
  over per-phase reachability attribution (needs a new plan-format authoring obligation) and a
  third `end-state` polarity value (discards the divergence signal for a plan's whole remaining
  life).

## Plan Deviations

- **Phase 1 task 1**: the plan's task narrative named the four conforming phase headings as
  living inside the C23, C25, C26, and C28 heredocs. Direct measurement showed they actually
  live in C23, C25, C27, and C28 -- C26 has no heredoc of its own (it reuses plan_c23's fixture
  via an env-var override). The hit COUNT (4) matched the plan's Scope Hypothesis exactly, so no
  re-plan was triggered; only the case-identity label was off by one. Edited the correct four
  sites.
- **Phase 3 task 2 and task 5**: `generate-context-line-counts.sh --check`/`--write` cannot be
  invoked from its source-store path as the plan's literal command names (it refuses to run
  there, since its own repo-root derivation resolves to a bogus root from that location). Used
  the deployed invocation (`.claude/scripts/generate-context-line-counts.sh`) instead, which is
  the intended entry point and succeeded in both modes.
- **Phase 3 verification**: the plan's criterion "`check-extension-docs.sh` reports `PASS: all
  extensions OK`" could not be satisfied unqualified at Phase 3 -- it reported `FAIL: 2
  issue(s)`, both `[lean]` extension deployed-vs-source content drift for Phase 2's
  already-committed, correct, not-yet-redeployed edits. This is exactly the scenario
  `plan-format.md`'s own "Pre-redeploy criteria for a deployed-vs-source drift gate" subsection
  names (it explicitly anticipates a criterion invoking `check-extension-docs.sh` directly for
  this reason); per that subsection's own "Not a deviation" clause, deferring the drift report
  by name to Phase 4 is the correct discharge, not a deviation from the plan's intent. Phase 4's
  redeploy resolved it: `check-extension-docs.sh` now reports `PASS: all extensions OK`.

## Verification

- Build: N/A (bash scripts, no build step)
- Tests: `test-lean-plan-compliance-check.sh` (deployed copy, authoritative after Phase 4) --
  `34 passed, 0 failed` (28 original cases + 6 new: C29-C34)
- `lint-shellcheck.sh --verbose`: 0 findings across 554 files at `-S warning`
- `check-extension-docs.sh`: `PASS: all extensions OK` (post-redeploy)
- `generate-context-line-counts.sh --check`: 613/613 exact
- `verify-deploy.sh --only-gate 3 .`: `PASS -- 2 check(s), 0 failure(s)` (matches starting-commit shape)
- `verify-touched.sh` scoped to all four source-store paths: 13/13 suites green, 0 owed
- Files verified: Yes -- both `diff agent-system/.../lean-plan-compliance-check.sh
  .claude/scripts/lean-plan-compliance-check.sh` and the suite's equivalent are empty

## Impacts

- Any Lean implementation plan whose MISSING list consists entirely of goals its own final
  phase(s) will produce no longer fails the Final Verification Stage's compliance spot-check
  before those phases run; it now correctly reports `skipped` with a stated done/total count,
  and the check regains full MUST-EXIST strength automatically once every phase closes.
- No invocation-site change was needed or made: `lean-implementation-agent.md`'s
  `grep -oP '^COMPLIANCE_CHECK: \K\w+'` already extracts `skipped` from a parenthetical-reason
  skip line, exactly as it does for the pre-existing non-refutation skip.
- No new plan-level field or authoring obligation: the gate reads the `### Phase N: {name}
  [STATUS]` grammar every conforming plan already carries.

## Follow-ups

- Operator may clear the four dependency edges on this task (#493, #504, #515, #579) with
  `update-task-status.sh ... --depends-on-remove` at their convenience, since all four are
  already resolved (three archived, one completed) and none gates this work.
- A stray repo-root `/home/benjamin/.config/nvim/.return-meta.json`, left over from an unrelated
  earlier dispatch (session `sess_1796135934_68d4b4`, tasks 748/749/750), is tripping
  `check-task-references.sh` inside `deploy-headless.sh`'s own full verification pass. It is
  outside this task's scope and was not touched; an operator or a future `/refresh` pass should
  clean it up.

## References

- Plan: `specs/516_lean_compliance_check_end_state_goal_polarity/plans/01_end-state-goal-polarity.md`
- Research report: `specs/516_lean_compliance_check_end_state_goal_polarity/reports/01_end-state-goal-polarity.md`
- Progress files: `specs/516_lean_compliance_check_end_state_goal_polarity/progress/phase-{1,2,3,4}-progress.json`
- Handoffs: `specs/516_lean_compliance_check_end_state_goal_polarity/handoffs/`
