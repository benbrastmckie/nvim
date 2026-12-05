# Implementation Summary: Task #759

- **Task**: 759 - Structured primary_goals with maturity derived from member milestones
- **Status**: [COMPLETED]
- **Started**: 2026-12-05T09:30:00Z
- **Completed**: 2026-12-05T12:10:00Z
- **Effort**: ~2.7 hours across two dispatches (a prior dispatch closed Phases 1-3 before its turn ended on an API rate-limit error; this re-prompt closed Phases 4-6 and the wrap-up)
- **Dependencies**: None
- **Artifacts**: plans/01_structured-goals-derived-maturity.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Each `primary_goals` entry can now carry the same shape class a `roadmap_milestones[]` entry
already has — `id`, `title`, `gate` and `milestone_ids[]` — with the operator's existing
paragraph preserved as `aim`. Goal maturity is computed at render time from the member
milestones' own already-bound done-ness inside `roadmap-integration.sh`'s `MS_RENDER_JQ`, one
added expression over the existing `$ms` array rather than a second derivation. `primary_goals`
remains one array whose items accept either a bare string or a goal object, so no repository that
has not been regenerated is newly broken or newly failed. This repository's own four goals were
migrated with their prose preserved byte-for-byte, and `specs/ROADMAP.md` now renders their
derived maturity.

## What Changed

- `agent-system/extensions/core/context/schemas/state-schema.json` — added the
  `roadmapGoalEntry` definition (`id`/`title`/`aim` required, `gate`/`milestone_ids` optional,
  `additionalProperties: false`) and made `primary_goals.items` a `oneOf` union of a bounded
  string and that definition
- `agent-system/extensions/core/scripts/roadmap-integration.sh` — goal maturity derived over the
  already-bound `$ms` and rendered into the intro bullets
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` — five renderer
  fixtures (mature, partially met, dangling member id, unmigrated prose-only array, empty
  `milestone_ids`)
- `agent-system/extensions/core/scripts/validate-state.sh` — Check 13 goal-shape sub-checks,
  WARN-only, every clause gated on `select(type == "object")`
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` — five validator fixtures
- `agent-system/extensions/core/context/reference/state-management-schema.md` — `primary_goals`
  field-reference row rewritten to document both item shapes, every field bound, the
  derived-at-render-time rule, the vacuity guard, the dangling-id behaviour and the Check 13
  pointer
- `agent-system/extensions/core/context/formats/roadmap-format.md` — Part 1 source column, intro
  bullet illustration, one-bullet-per-entry prose, and the field-bound table
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` — a Goal Entry Shape
  section with a field table and a compliant/non-compliant worked example pair; `title`/`gate`/
  `aim` brought under the Anti-Fluff Rule enumeration
- `agent-system/extensions/core/agents/roadmap-agent.md` — goal authoring guidance replacing the
  single `primary_goals` bullet: how to choose `id` and `title`, that `gate` states the criterion
  and never a dated measurement, that `milestone_ids[]` is a membership judgment this agent owns
  and no mechanism derives, that maturity is never stored, and that a bare string stays valid
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` values for the
  three files whose length changed
- `specs/state.json` — this repository's four `primary_goals` strings converted to goal objects
  `G1`..`G4`, prose preserved verbatim as `aim`
- `specs/ROADMAP.md` — regenerated; the intro now renders each goal's derived maturity

## Decisions

- **The preserved prose became `aim`**, with its own 500-character property rather than a `$ref`
  onto `roadmap_milestones[].aim`, whose 300 bound would truncate roughly half the live corpus.
- **The done-ness rule is `roadmap_milestones[].progress.status == "closed"`**, read through the
  already-bound `$ms[].status`. `scripts/lib/milestone-maturity-lib.sh` was deliberately not
  used: its predicate answers "is this milestone ready to be cut into a slice" and is documented
  as deliberately weaker than closed, so it would have made a goal mature while its milestones
  were merely dispatched-and-done. The rendered annotation also carries the member milestones'
  derived task fraction, summed from `$ms[].t_done`/`$ms[].t`, so nothing is traded away.
- **G4 carries neither `milestone_ids` nor `gate`.** Its prose is a standing prioritisation
  rubric, not a work programme: no milestone completes it and no criterion marks it met. It
  therefore renders with no maturity annotation, exercising the vacuity guard on live data.
- **Membership was deliberately under-claimed.** M11, M22 and M18 were each weighed against a
  goal's prose and left out, because omitting a member under-reports maturity (fail-open) while a
  wrong member can report a goal mature when it is not.
- **No migration script and no cross-repository rollout.** `roadmap-agent` is the only place real
  membership can originate; the other four stores carrying a non-empty `primary_goals` adopt the
  shape through their own `/roadmap` pass, and an unmigrated store keeps rendering and validating
  exactly as today, indefinitely.

## Plan Deviations

- **Phase 4** also corrected `state-schema.json` and regenerated `index-entries.json` beyond its
  four declared doc files: a no-record-versioning scan caught two past-relative "rendered exactly
  as before" phrases this task had itself authored (both changed to "verbatim"), and the doc edits
  staled the declared `line_count` surface.
- **Phase 4's** "`--only-gate 3,4` reports 0 failures" criterion was deferred to Phase 5 rather
  than met in place: gate 3's doc-lint also checks deployed-vs-source script parity, so it carried
  the same deploy-drift class the plan had deferred to Phase 5 for gate 5 alone. It was discharged
  at Phase 5 with evidence.
- **Phase 5's** Scope Hypothesis predicted nine modified source-store files; the real figure is
  ten, the extra being the derived `index-entries.json`. Confirmed by per-commit provenance over
  this task's own commit SHAs rather than a diff against the moving branch tip.
- **Phase 5** closed `[COMPLETED WITH EXCLUSIONS]`: its "`deploy-headless.sh` exits 0" criterion
  was not met (exit 3), because the script's own post-deploy sweep flagged gate 20's eager-load
  budget. Measured attribution: every eager-load input is byte-identical to this task's starting
  commit, so the budget was already over before the first edit.
- **Phase 6's** `Edit`-tool instruction was satisfied by an equivalent targeted replacement of
  exactly the six-line `primary_goals` block, reusing the file's own bytes for each `aim` literal
  instead of retyping up to 441 characters. The plan's stated hazard — piping the whole file
  through `jq` — is avoided identically.
- **Phase 6** closed `[COMPLETED WITH EXCLUSIONS]`: its `verify-touched.sh` criterion reported 2
  failures of 94 suites, one harness-flagged EXPECTED and one whose sole assertion is a
  fixture-containment self-check over `specs/events.jsonl`, a file the concurrent sibling
  dispatches append to continuously.

## Verification

- Build: N/A
- Tests: All 17 suites the plan pinned as green are `[PASS]`. `verify-touched.sh` over
  `specs/state.json specs/ROADMAP.md` reports `91 passed, 2 failed (1 expected, 1 NEW), 1
  skipped, 94 total`; both failures are attributed away from this task with evidence in the
  per-phase Reasoned Exclusions records.
- Gates: `verify-deploy.sh --only-gate 3,4,5 .` reports `PASS -- 4 check(s), 0 failure(s)`.
  Gate 20 (orchestrator context budget) is red and was red at the starting commit; untouched.
- `validate-state.sh specs/state.json` exits 0 — 0 failures, no finding naming `primary_goals`.
- Prose preservation measured, not asserted: `cmp -s` of the pre-edit capture against the
  post-edit `aim` values exits 0.
- Roadmap regeneration is idempotent: a second `--regenerate --dry-run` reports no content change.
- Files verified: Yes

## Impacts

- The next `/roadmap` pass can author a goal object without reading the renderer: field bounds,
  the membership-judgment ownership rule and the never-store-maturity rule are all documented.
- Two milestone-sibling tasks are unblocked in shape: the gate-evidence checker consumes the
  `gate` field this work stores, and the mature-goal review handoff consumes the maturity verdict.
- Every repository the system deploys into gains the two-shape `primary_goals` tolerance, so none
  is newly failed for not having been regenerated.

## Follow-ups

- Gate 20's eager-load total (75013 B against a 72700 B baseline) is red independently of this
  task and belongs to whoever owns that budget: the baseline is documented as a
  deliberate-review-only regression ceiling, so it was left unmoved.
- `test-git-commit-scoped.sh`'s fixture-containment self-check hashes the live
  `specs/events.jsonl` and so fails spuriously under multi-task batch orchestration on a shared
  working tree. That fragility belongs to the suite, not to this task.
- `verify-touched.sh` cannot narrow an edit to `specs/state.json`: that path resolves to 94
  suites, so the directive's narrowing form costs roughly a full battery there.
- `test-check-working-tree-residue.sh` is skipped for a pre-existing exec-bit regression.

## References

- `specs/759_structured_goals_with_derived_maturity/plans/01_structured-goals-derived-maturity.md`
- `specs/759_structured_goals_with_derived_maturity/reports/01_structured-goals-derived-maturity.md`
- `specs/759_structured_goals_with_derived_maturity/handoffs/` — per-phase handoffs 1 through 6
- `specs/759_structured_goals_with_derived_maturity/issues.jsonl`
