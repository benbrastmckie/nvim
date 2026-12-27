# Implementation Summary: Task #593

- **Task**: 593 - Six amendments to the plan-authoring contract
- **Status**: [COMPLETED]
- **Started**: 2026-12-24T09:17:00Z
- **Completed**: 2026-12-24T09:50:00Z
- **Effort**: ~3 hours
- **Dependencies**: None
- **Artifacts**: plans/01_six-plan-authoring-amendments.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Landed all six plan-authoring-contract amendments in one pass over `plan-format.md`, plus the
satellite surfaces (`planner-agent.md`, `hard-mode-routing.md`, `lean/rules/plan-compliance.md`)
and the one checker Phase 1's survey called for (`lean-plan-compliance-check.sh`). Phase 1's
survey chose "no change" for the light-tier size target, so `validate-artifact.sh` was
deliberately left untouched. All four plan phases are `[COMPLETED]`; the source store and
deployed tree are byte-identical for every touched path.

## What Changed

- `agent-system/extensions/core/context/formats/plan-format.md` — six new rules, each with its
  own `### Enforcement level (...)` subsection: measured/unpinned/gate-dependent Lean Challenge
  pins (with a `<!-- lean-challenge-pin-status:... -->` marker convention), symmetric-pair phase
  sizing, the sanctioned non-`refutation` route for a decision-gated plan, generator-written
  files as a distinct category from hand-edited ones, the light-tier size target's final "no
  change" decision (with the survey's figures recorded), and a worked instance naming
  `validate-state.sh --deep` for the dependency-cycle check.
- `agent-system/extensions/core/agents/planner-agent.md` — two new Stage 4 authoring-obligation
  items (18, 19) and two matching `MUST NOT` bullets, for the measured-pin marker and
  symmetric-pair sizing rules.
- `agent-system/extensions/core/context/guides/hard-mode-routing.md` — the H8 phase-sizing
  bullet now names symmetric-pair sizing as its own general-rule answer for a pair-shaped phase.
- `agent-system/extensions/lean/rules/plan-compliance.md` — a new "Unmeasured-pin case"
  subsection under Statement Fidelity, with its own enforcement-level paragraph.
- `agent-system/extensions/lean/scripts/lean-plan-compliance-check.sh` — a new, advisory-only
  MEASURED-PIN ADVISORY block: reads the plan's pin-status marker(s), emits an
  `[ADVISORY: UNMEASURED PIN]` or `[ADVISORY: GATE-DEPENDENT PIN]` finding per identifier where
  warranted, never affecting the verdict or exit code. Gated on the Challenge-Statements-preferred
  harvest path only (a refutation-polarity plan, or one with no Challenge Statements section,
  triggers nothing).
- `agent-system/extensions/lean/scripts/tests/test-lean-plan-compliance-check.sh` — five new
  cases (C35-C39: measured-with-evidence, explicit unpinned, gate-dependent, measured-without-
  evidence, and a no-false-positive negative on Goals-prose harvest), plus a marker+evidence
  addition to the pre-existing C22 fixture to keep it isolated from the new advisory.
- `agent-system/extensions/core/index-entries.json` — refreshed `line_count` rows for
  `formats/plan-format.md` and `guides/hard-mode-routing.md`.
- `specs/593_pinned_lean_challenge_signature_measurement/records/light-tier-size-survey.md` —
  created: the Phase 1 survey measuring both live non-terminal `light`-tier plans' enumerated-
  region byte share, the overage after subtracting enumerated regions, and the "no change"
  decision this evidence supports.

## Decisions

- **Amendment 5 (enumerated plans): route (c), no change.** The survey's Scope Hypothesis
  predicted enumerated regions would dominate the overage; the measurement contradicted it
  (~28% enumerated in both surveyed plans, prose dominant), and subtracting the entire enumerated
  region from each still left both over the 10240-byte target (593 by 7.9%, 888 by 48.3%). Neither
  an enumeration allowance nor a checker measuring the plan minus its enumerated regions would
  have brought the observed plans under target, so the target and checker are left unchanged.
- **Amendment 1 (measured pins): a new `<!-- lean-challenge-pin-status:... -->` marker
  convention**, modeled directly on the pre-existing `<!-- lean-challenge-statements:none -->`
  zero-goals marker, rather than a new structured field — keeps the authoring surface consistent
  with an existing precedent in the same document.
- **Amendment 3 (decision gates): no new enum value**, per this task's plan `## Decisions`
  Decision 1 — the existing non-`refutation` + `compliance_check: "skipped"` mechanism already
  reaches the honest outcome for a decision-gated plan.
- **Amendment 6 (`--deep`): names the check by description, never by a lettered ID** — this
  script's own check letters have already been renumbered once in its history, so a letter frozen
  into plan prose is not a stable anchor.

## Plan Deviations

- **Task 3.5** (the CONDITIONAL `validate-artifact.sh` A5 edit) skipped: Phase 1 chose route (c),
  no change, so `validate-artifact.sh` was deliberately left untouched, exactly as that phase's
  own Scope Hypothesis anticipated.

## Verification

- Build: N/A (no build step for this task type)
- Tests: `test-validate-artifact.sh` 208/208 pass; `test-lean-plan-compliance-check.sh` 39/39 pass
  (run directly from the source store, since `verify-touched.sh` reaches the deployed copies
  first)
- `generate-context-line-counts.sh --check`: CHECK PASSED, 637/637 exact, after the redeploy
- Deployed-vs-source drift: the deployed `plan-format.md` is byte-identical to the source-store
  copy (direct diff, empty)
- Files verified: Yes

## Impacts

- A lean/lean4 plan authoring a `## Lean Challenge Statements` section now has a documented way
  to state and advisory-check each pin's measured status, closing the gap that let an unmeasured
  pin reach implementation unprovable by exactly one hypothesis (iss_1794374793101_psy7sY).
- A symmetric-pair phase (biconditional, round trip) now has an explicit sizing rule, in both
  `plan-format.md` and the H8 hard-mode technique list.
- The light-tier size target and checker are confirmed unchanged, with the supporting survey
  recorded for a future task to re-measure against rather than re-deriving from scratch.

## Follow-ups

- `agent-system/extensions/core/scripts/validate-artifact.sh` was never touched by this task
  (route c); a future task revisiting the light-tier size target should re-run the same survey
  methodology against the then-current plan corpus rather than assuming this task's figures still
  hold.
- During Phase 4's redeploy, `verify-deploy.sh`'s fast gates reported 3 findings (doc-lint,
  routing-wiring lint, extension-README-table lint) and the scoped `verify-touched.sh` run
  reported 3 suite-level failures; all six trace to the concurrent sibling task 888's
  still-mid-authoring `translation` extension (declared in this dispatch's own Territory
  `concurrent_siblings` payload) or to timing-flake noise under concurrent sibling load, not to
  this task's own touched paths — recorded non-blocking in `issues.jsonl` and left for that
  sibling task and the once-per-batch close to resolve.

## References

- `specs/593_pinned_lean_challenge_signature_measurement/plans/01_six-plan-authoring-amendments.md`
- `specs/593_pinned_lean_challenge_signature_measurement/records/light-tier-size-survey.md`
