# Implementation Summary: Reviewer Selection for /slice

- **Task**: 725 - Reviewer selection sourced from the forge, recorded in the series document
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T14:13:51Z
- **Completed**: 2026-11-29T15:31:00Z
- **Effort**: ~1.25 hours
- **Dependencies**: None
- **Artifacts**: plans/01_slice-reviewer-selection.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`/slice` previously opened a pull/merge request with nobody assigned to review it, and the series
document had no field to record a reviewer attached by hand afterward. This implementation adds a
per-slice reviewer-offering question at STEP 6's named extension point in `commands/slice.md`,
assembles its candidate set live from three forge sources (collaborators/members, recent request
authors, recent commit authorship) with the invoking user excluded, attaches the chosen reviewer
as a new sub-step of STEP 7's Open action on both GitHub and GitLab, and records the attached
login as a new optional `reviewer` field beside `request_url` in the series-document schema. A new
single-pick selection shape was documented once in `context/standards/interactive-selection.md` so
the question respects the real four-option ceiling without re-deriving the shape inline, and
`lint-option-rendering.sh`'s default scan corpus now mechanically enforces `slice.md`'s continued
compliance. All six planned phases are closed; all edits landed in the source store
(`agent-system/extensions/core/**`) and were redeployed.

## What Changed

- `agent-system/extensions/core/context/standards/interactive-selection.md` — added
  `### Single-Pick From an Open-Ended Candidate Set` under `## Threshold Guidelines` (473 -> 520
  lines): the shape (at most 3 ranked candidates + 1 decline option), why the existing `>4`
  inclusion-selection triage gate does not apply, the free-entry/overflow/zero-candidate/ranking
  rules, and the Option Rendering Helper citation.
- `agent-system/extensions/core/index-entries.json` — reconciled the
  `standards/interactive-selection.md` entry's `line_count` (473 -> 520).
- `agent-system/extensions/core/scripts/slice-series.sh` — added a `reviewer` schema-header
  comment entry to the `slices` object, immediately after `request_url`; comment-only, no code
  change.
- `agent-system/extensions/core/commands/slice.md` — STEP 6 gained a once-per-invocation
  candidate-pool assembly bullet (collaborators/members, recent request authors, recent commit
  authorship via the forge's commits endpoint, unioned/deduplicated/ranked) and the reviewer
  question itself, replacing the prior `**Extension point**` placeholder sentence. STEP 7's Open
  action gained a reviewer-attach sub-step after the create call's own success handling, recording
  `reviewer` on attach success and degrading (printing the CLI error plus the exact typed line,
  leaving `reviewer` unset, never rolling back the open) on failure. STEP 7's closing invariant
  sentence now names the reviewer attach as a third forge action.
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` — added
  `commands/slice.md` to `DEFAULT_FILES`; corrected five corpus-size prose sites from "six" to
  "seven" (three named by the plan, two more surfaced by re-running the plan's own grep).
- `agent-system/extensions/core/scripts/tests/test-lint-option-rendering.sh` — corrected its Case
  7 comment and `common_test_info` line from "six-file" to "seven-file".
- The deployed `.claude/` tree — regenerated via `deploy-headless.sh` to carry every edit above.

## Decisions

- The single-pick shape is new, documented once, rather than bending the existing `>4`
  inclusion-selection triage gate (whose "Select all N items" arm is meaningless for choosing
  exactly one reviewer).
- Free entry is never an authored option — `AskUserQuestion`'s own schema already supplies an
  "Other" option automatically, so all four authored slots go to ranked candidates plus a decline
  option, and the question text names free entry as the route for an unlisted login.
- The candidate union is assembled once per invocation, before the first slice's question, and
  reused for every slice that round.
- `reviewer` is recorded only on attach success — the only evidence the forge actually accepted
  it — leaving the field unset (never a guessed or pre-recorded value) on any failure.
- GitLab's commits endpoint carries no username field at all (only `author_name`/`author_email`),
  a genuine asymmetry with GitHub's endpoint beyond the plan's anticipated flag-surface mismatch.
  Resolved by cross-matching each commit's `author_email` against the members list's own
  `public_email` field, dropping any commit author whose email matches no member rather than
  guessing a username from a name — a direct application of the plan's own "drop an unresolved
  login" mitigation, triggered by a different cause.
- `glab mr update --reviewer` without a leading `+` replaces existing reviewers rather than adding
  to them; the attach command uses `--reviewer "+<login>"` to stay additive.

## Plan Deviations

- None structural. Two documented, non-blocking clarifications are recorded in `issues.jsonl` and
  in each phase's own progress/handoff notes:
  - The plan's Phase 4 verification bullet asserting no `gh pr |glab mr ` match exists outside
    STEP 7 does not hold literally, because STEP 2's pre-existing `gh pr list --author @me` /
    `glab mr list --author=@me` (predates this task) and Phase 3's new read-only list/api calls in
    STEP 6 both match that broad pattern. Narrowed to mutating calls only
    (`create|edit|update`): confirmed every mutating forge call is confined to STEP 7, the real
    intent behind the step's own closing invariant.
  - Phase 6's `deploy-headless.sh` run did not exit 0 on either of its two bounded-wait runs; both
    hit the batch-wide, pre-existing gate-24 (`lint-dead-command-recommendations.sh`) load-
    contention timeout named in advance by the orchestrator's cross-task note. Closed
    `[COMPLETED WITH EXCLUSIONS]` with a full Reasoned Exclusions record (evidence: two
    reproducible `[CONTENTION]` lines, and a standalone run confirming the gate's 98 pre-existing
    violations touch none of this task's six source-store paths).

## Verification

- Build: N/A (markdown/shell source-store edits, no compiled artifact)
- Tests: `test-slice-series.sh` and `test-lint-option-rendering.sh` both green against the
  deployed, real edited content (confirmed post-redeploy); the Phase 6 whole-battery
  `verify-touched.sh` sweep over all six touched paths reported 100 passed, 1 failed
  (`test-issue-record.sh`, matching the recorded pre-existing baseline exactly;
  `test-stall-reprompt-wiring.sh`, the other baseline name, passed clean every time it was run in
  this task)
- Files verified: Yes — every deployed file grep-confirmed to carry the new content;
  `index-entries.json` `line_count` reconciled (520 == 520); `reviewer` field empirically
  confirmed to survive `check`, `build`, `defer`, and `defer --clear` against a throwaway fixture
  repo; every authored `AskUserQuestion` option list in `commands/slice.md` confirmed at most 4
  entries with no authored free-entry option

## Impacts

- A future `/slice` invocation that opens a request now offers a reviewer, sourced live from
  whichever forge (GitHub or GitLab) the repository targets, and records the attached login
  durably in the series document — closing the exact gap the task was opened to fix (PR #60 in
  sf1-engine opened with no reviewer, attached by hand afterward with no durable record).
- `lint-option-rendering.sh`'s default corpus now mechanically covers `commands/slice.md`, so a
  future edit to its reviewer question that drifts from the Option Rendering Helper's conventions
  is caught by the gate rather than relying on review discipline.
- The new `### Single-Pick From an Open-Ended Candidate Set` subsection is available for any
  future single-pick-from-an-open-ended-set question elsewhere in the system to cite, rather than
  re-deriving the shape.

## Follow-ups

- None. The task's defined scope (reviewer offering, attach, and recording for `/slice`) is fully
  implemented; the gate-24 exclusion is a pre-existing, batch-wide, out-of-territory condition
  with no residual work for this task.

## References

- `specs/725_slice_reviewer_selection/plans/01_slice-reviewer-selection.md`
- `specs/725_slice_reviewer_selection/reports/01_slice-reviewer-selection.md`
- `specs/725_slice_reviewer_selection/progress/phase-{1..6}-progress.json`
- `specs/725_slice_reviewer_selection/handoffs/phase-{1..6}-handoff-*.md`
- `agent-system/extensions/core/context/standards/interactive-selection.md`
- `agent-system/extensions/core/scripts/slice-series.sh`
- `agent-system/extensions/core/commands/slice.md`
- `agent-system/extensions/core/scripts/lint/lint-option-rendering.sh`
