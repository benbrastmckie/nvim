# Implementation Plan: Task #480

- **Task**: 480 - Advisory detector for research tasks stranded at RESEARCHED with artifacts but no named landing target
- **Status**: [IMPLEMENTING]
- **Effort**: 3 hours
- **Dependencies**: 479 (`task_landing_target_requirement`) — completed/archived, confirmed at plan time
- **Research Inputs**: specs/480_stranded_research_task_detector/reports/01_stranded-research-task-detector.md
- **Artifacts**: plans/01_stranded-research-task-detector.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Build `check-stranded-research.sh`, an advisory-only, never-blocking detector flagging every task
resting at `[RESEARCHED]` whose only artifacts are vehicle-only (report/probe) and which names no
landing target, listing the concrete paths archival would discard. Wire it to exactly one surface
— `scripts/assess-repo-health.sh` — adding two `repository_health` sub-fields, and record the
ruling at the landing-target definition site. Done when the detector exists, is shellcheck-clean,
has a fixture test proving exit-code independence in both directions, is wired to one surface
only, has run against the real backlog with the count reported, and the tree is redeployed fresh.

### Research Integration (adopted; re-verified against the source store at plan time)

1. **Wiring: `assess-repo-health.sh`, not `validate-state.sh`.** `validate-state.sh --strict`
   folds its entire `WARNINGS` counter into the exit-blocking total with no per-check carve-out
   (`scripts/validate-state.sh:1937-1940`) — incompatible with the dispatch's unconditional
   never-change-an-exit-code constraint. `assess-repo-health.sh` exits 0 regardless of content
   findings, by construction. **`validate-state.sh` is dropped from file scope**: it only checks
   that the top-level key `repository_health` is known (line 879), never that object's sub-shape.
2. **A new field, never the reserved `manageable`/`concerning` members**; `status` stays derived
   solely from `build_errors`.
3. **Detection reads each task's own `.return-meta.json` `landing_target`**, not mirrored in
   `state.json`.
4. **The archival-loss claim is repository-conditional** and must be computed live — this
   repository's `specs/archive/` is not gitignored, so an unconditional claim would be false here.

### Rulings

- **R1 — A complete located obstruction is NOT flagged.** `task-creation-standard.md:100-101`
  says a located obstruction is "a complete outcome, not a failure and not a stranding"; that
  standard, not this task's description, is the definition source the dispatch defers to. Flag
  only (a) `landing_target` absent, or (b) `resolved: false` whose `obstruction` is null/absent
  or missing any of the four required parts — malformed, not located. Resolves the research
  report's Decision 4, which it left open for the planner.
- **R2 — Honor the declared-abandonment hatch.** `declared_abandon_on_completion: true` is never
  flagged, matching `commands/todo.md:185` and the standard's Escape Hatch section — the
  consistency the dispatch asks for rather than duplication.
- **R3 — Two fields.** `stranded_research_count` (integer, always measured) and
  `stranded_research_tasks` (array of `{project_number, project_name, vehicle_artifact_paths}`).
  A bare count does not discharge the make-the-loss-concrete mandate; the array is empty in the
  healthy case and its staleness is bounded by `repository_health.last_assessed`.
- **R4 — Promotion to blocking is out of scope**, stated as such in the script header and the
  standard's new section. Criterion, for a future record only: promote only once R5's gap closes
  and a default-mode sweep shows zero findings.
- **R5 — The producer gap is a non-goal.** No research-agent definition emits `landing_target`
  yet, so the first run flags nearly the whole `[RESEARCHED]` population. No agent definition is
  touched; the detector's own output names this cause so a high count is not read as a defect.

**Further non-goals**: no change to `validate-state.sh`; no change to `commands/todo.md`,
including rendering the new array in the `/todo` report (acceptance is met by the detector's own
invocation). Noted without acting on it: `commands/todo.md:189` asserts "archiving will remove
from version control" unconditionally, false for this repository — separate ground.

**Risks**: an unconditional loss claim would be false here (mitigated by item 4 above); the new
sub-fields would be rejected by `repository_health`'s `"additionalProperties": false`, and
`index-entries.json` `line_count` drift would fail verify-deploy Gate 3 (both mitigated by
landing those edits inside Phase 2); `assess-repo-health.sh`'s fixtures are `mktemp -d` trees
with no `specs/state.json`, so the detector must degrade to `0`/`[]` and exit 0 there.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

### Phase 1: Build the detector and its fixture test [COMPLETED]

**Goal**: A standalone, shellcheck-clean detector with a fixture test proving exit-code
independence in the fires and does-not-fire directions alike.

**Tasks**:
- [x] Write `scripts/check-stranded-research.sh`: Class B (`set -uo pipefail`, no `-e`), modeled
      structurally on `check-deploy-freshness.sh`'s always-exit-0 invariant. Accept `--root`
      (matching `assess-repo-health.sh`'s own flag) and `--json`. *(completed)*
- [x] Eligibility predicate: `status == "researched"`, NOT `declared_abandon_on_completion` (R2),
      at least one artifact of type `report` or `probe`, zero artifacts of any other type, and
      `landing_target` absent or malformed per R1. *(completed)*
- [x] Resolve each candidate's `.return-meta.json` from `project_number`/`project_name` using the
      codebase's zero-padding idiom; a malformed or unreadable file is accumulated as a finding,
      never aborting the sweep. *(completed)*
- [x] Compute the archival-loss condition live (`git check-ignore -q specs/archive` or
      equivalent) and phrase the advisory conditionally; never assert the loss unconditionally.
      *(completed)*
- [x] Return `0`/`[]` and exit 0 when `specs/state.json` is absent, so a `mktemp -d` fixture tree
      works — a prerequisite for Phase 2's fixtures. *(completed)*
- [x] Header states the always-exit-0 invariant, R4 and R5. *(completed)*
- [x] Write `scripts/tests/test-check-stranded-research.sh` (auto-discovered by `run-all.sh`, no
      registration needed): a clean control, a fires-direction fixture, a located-obstruction
      fixture that must NOT fire (R1), a declared-abandonment fixture that must NOT fire (R2), a
      non-`researched`-status fixture, and an explicit assertion that `$?` is 0 in every one.
      *(completed: 19 assertions, all passing; also added malformed-obstruction, non-vehicle-only,
      and named-target fixtures beyond the minimum set)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: two new files, no edits to existing ones. Confirm at HEAD that both paths
under `Files to modify` are still absent (they were at plan time) before starting.

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set
returns `__FULL_SWEEP__` as its entire output — both paths are genuinely unmapped because neither
file exists yet — so no existing suite covers them and none is claimed; the covering check is the
new fixture test this phase itself creates (second entry under `Files to modify`), executed
directly from the source store, plus the shellcheck lint below.

**Files to modify**:
- `agent-system/extensions/core/scripts/check-stranded-research.sh` - new: the detector
- `agent-system/extensions/core/scripts/tests/test-check-stranded-research.sh` - new: fixture test

**Verification**:
- The new fixture test passes, run directly against the source-store copy — a deployed-tree run
  proves nothing about an un-redeployed source-store edit.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh --verbose` exits 0.
- Every fixture asserts exit 0, fires and does-not-fire alike.
- Deploy-freshness and the Gate 8 doc-sync pins are NOT discharged here; both are deferred by
  name to Phase 3, which declares `__WHOLE_TREE__`.

---

### Phase 2: Wire to one surface, extend the schema, record the ruling [COMPLETED]

**Goal**: `assess-repo-health.sh` emits the two new fields; the schema and both documentation
surfaces admit them; the ruling, R1 and R4 are recorded at the definition site.

Authored as two candidate phases and merged: both must edit `index-entries.json` (the
commit-blocking `line_count` coupling below), so they share territory and no concurrent-wave
boundary is available between them.

**Tasks**:
- [x] `scripts/assess-repo-health.sh`: call the detector in `--json` mode (resolved via the
      existing `SCRIPT_DIR`) and merge both fields into the final `jq -n` object. Do not touch
      `status`'s derivation. Update its header field documentation; keep its exit-code invariant.
      *(completed)*
- [x] `context/schemas/state-schema.json`: add both properties beside `phantom_paths` inside
      `repository_health` — required, since that object carries `"additionalProperties": false`.
      *(completed)*
- [x] `context/reference/state-management-schema.md`: matching rows in the Repository Health
      Fields table, beside the `phantom_paths` row. *(completed)*
- [x] `context/standards/task-creation-standard.md`: one short additive section — not a
      restatement of the four kinds or the gate, per that file's own "one definition, many
      pointers" principle — naming `check-stranded-research.sh` by path, recording the
      one-surface wiring ruling with its reasoning, anchoring R1 against the file's own
      "not a stranding" language, and stating R4 explicitly. *(completed)*
- [x] `scripts/tests/test-assess-repo-health.sh`: assert both new fields are present and
      well-typed in the emitted object, including in the no-`state.json` fixture case.
      *(completed: added to the clean and Bar 2 fixtures, plus a new Bar 7 end-to-end
      integration fixture proving a nonzero count/array through the real merge)*
- [x] Regenerate the coupled surface:
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      (a source-store writer by construction, per its own header). *(completed: 3 line_count
      rows corrected for the three edited context files; run via the deployed copy with
      PATH_SCOPE unaffected, since the tool resolves the source store by its own construction
      regardless of which copy of itself executes)*
- [x] *(unplanned, discovered during this phase's own `verify-touched.sh` run)*
      `agent-system/extensions/core/manifest.json`: registered Phase 1's two new scripts
      (`check-stranded-research.sh`, `tests/test-check-stranded-research.sh`) in
      `provides.scripts`, via `sync-manifest-scripts.sh --write`, after `test-manifest-scripts-sync.sh`
      caught them as a real gap. *(completed; see Phase 2 progress file deviations)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Scope Hypothesis**: six files — five edits to existing files plus `index-entries.json` as the
coupled generated surface. Re-derive every line number and quoted clause at HEAD before citing
it in any deliverable; plan-time figures are deliberately not carried forward here.

**Tier Justification**: `suite_selection_select` over this phase's whole declared path set
returns a mixed output, so the honest claim names its real suites and omits the sentinel:
`test-assess-repo-health.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-plan.sh`, `test-roadmap-command-registration.sh`,
`test-script-inventory.sh`, `test-status-vocabulary.sh`, `test-todo-move-pair-staging.sh`,
`test-validate-state.sh` — invoked as
`bash agent-system/extensions/core/scripts/verify-touched.sh <this phase's declared paths>`,
never a hand-assembled `--only` list.

**Registration-description review**: `task-creation-standard.md`, `state-management-schema.md`
and `state-schema.json` each carry an `index-entries.json` row whose `summary` must be read
against the new content and either updated or explicitly concluded stable; none of the three has
a `README.md` row (confirmed at plan time), so no README row is owed. Record the conclusion for
each either way.

**Conclusion (recorded at implementation time)**: all three `summary` rows concluded STABLE,
unchanged. `task-creation-standard.md`'s summary ("Defines landing target (four admissible
kinds) and the creation-time gate plus research-close contract that reference it") still
accurately describes the file's primary subject; the new additive section is a pointer
consistent with, not a change to, that subject. `state-management-schema.md`'s ("Schema for
state.json and TODO.md") and `state-schema.json`'s ("Draft-07 JSON Schema for specs/state.json,
and the single machine-readable anchor for the closed 13-value task-status enum") are both
already generic enough to cover two new table rows / schema properties without becoming
inaccurate. No README.md row exists for any of the three (re-confirmed live), so none is owed.

**Files to modify**:
- `agent-system/extensions/core/scripts/assess-repo-health.sh` - call detector, merge two fields
- `agent-system/extensions/core/context/schemas/state-schema.json` - two new `repository_health` properties
- `agent-system/extensions/core/context/reference/state-management-schema.md` - two new table rows
- `agent-system/extensions/core/context/standards/task-creation-standard.md` - additive section recording the detector, the wiring ruling, R1 and R4
- `agent-system/extensions/core/scripts/tests/test-assess-repo-health.sh` - assertions for the new fields
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: regenerated `line_count` rows for the three edited context files (drift FAILS `check-extension-docs.sh` Rule R, which is verify-deploy Gate 3), plus any `summary` change the review above concludes

**Verification**:
- `verify-touched.sh` over this phase's declared paths exits 0, with the suites named above also
  run directly from the source store (the pre-redeploy evidence requirement).
- `bash agent-system/extensions/core/scripts/assess-repo-health.sh --root <repo_root> | jq -e '.stranded_research_count, .stranded_research_tasks'` succeeds, and the command's exit code is 0.
- `bash agent-system/extensions/core/scripts/check-extension-docs.sh --quiet` exits 0 with no
  Rule R `line_count` finding.
- The emitted `status` value is unchanged from its pre-edit value on the same tree.
- Deploy-freshness and the Gate 8 doc-sync pins remain deferred by name to Phase 3.

---

### Phase 3: Redeploy, run against the real backlog, verify [COMPLETED]

**Goal**: The tree is redeployed and fresh, and the detector's real-backlog finding is reported
honestly.

**Tasks**:
- [x] Redeploy: `timeout 540 bash .claude/scripts/deploy-headless.sh` under the bounded-wait
      idiom (Bash tool timeout 600000), per `context/patterns/bounded-build-waiter.md`.
      *(completed: RESULT=landed_verify_clean, internal verify-deploy.sh pass: 43 checks, 0
      failures)*
- [x] `bash .claude/scripts/check-deploy-freshness.sh` reports `core` fresh. (It emitted nothing
      at plan time, i.e. `core` was already fresh then; this plan's own edits make it stale by
      construction, so the post-redeploy run is the one that counts.) *(completed: exit 0, no
      output at all post-redeploy -- the documented silent-on-fresh contract)*
- [x] Run the detector against the real backlog in human mode; report the flag count with R5's
      cause named alongside it. *(completed: 2 of 2 researched tasks flagged -- project_number
      679 sapience_collaborator_setup_for_plain_claude_code and 640
      guard_derived_percentage_claims, cross-checked against a direct jq count over
      specs/state.json; R5's producer-gap cause named in the detector's own output)*
- [x] Confirm no task-number reference and no record-versioning language landed under
      `agent-system/**`. *(completed: check-task-references.sh --quiet agent-system -> 0
      occurrences; check-record-versioning.sh --quiet agent-system -> 0 BLOCKING, 872 ADVISORY
      (all pre-existing, unrelated to this change))*

**Timing**: 0.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: this phase authors no file of its own; it regenerates the whole deployed
tree. Separately, the real-backlog flag count is a hypothesis, not a figure to carry forward:
re-measure with `jq -r '[.active_projects[] | select(.status=="researched")] | length' specs/state.json`
plus the detector's own output, and report what this run actually finds.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `check-deploy-freshness.sh` emits no WARN for `core`.
- The detector's real-backlog run exits 0 and its count is reported with R5's cause, per the
  dispatch's "a large count is a finding about the backlog, not a defect" framing.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  over the paths Phases 1-2 touched, plus explicit deferral of the complete gate set to the
  orchestration close — never an independent full-battery invocation as this phase's criterion.
  A standalone, non-orchestrated run of this phase runs the complete gate set directly instead.

## Testing & Validation

Acceptance-level checks, over and above each phase's own `Verification` block:

- [x] Both directions demonstrated in fixtures with exit 0 asserted in each: a fires-direction
      case reporting the task by number and name with its concrete vehicle-only artifact paths
      and conditional archival-loss phrasing; and non-firing cases for a located obstruction
      (R1), a declared abandonment (R2), and a non-`researched` status. *(completed: 19/19
      assertions pass in test-check-stranded-research.sh)*
- [x] Wired to exactly one surface: `grep -n check-stranded-research
      agent-system/extensions/core/scripts/validate-state.sh` returns nothing. *(completed:
      confirmed, no hit, exit 1)*
- [x] The real-backlog count is reported with R5's cause named. *(completed: 2/2 flagged,
      cause named in the detector's own human-mode output)*

## Rollback/Contingency

Every edit is additive and advisory. To revert: delete the two new scripts, revert the five
edits, re-run `generate-context-line-counts.sh --write`, and redeploy. Nothing consumes the new
fields, so their absence breaks no caller. Take a defensive checkpoint with
`bash .claude/scripts/git-snapshot.sh 480 --no-revert` before Phase 2 if the schema edit is
attempted on a dirty tree.
