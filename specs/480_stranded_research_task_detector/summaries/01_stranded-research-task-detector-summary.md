# Implementation Summary: Task #480

- **Task**: 480 - Advisory detector for research tasks stranded at RESEARCHED with artifacts but no named landing target
- **Status**: [COMPLETED]
- **Started**: 2026-12-15T20:00:00Z
- **Completed**: 2026-12-15T21:05:00Z
- **Effort**: ~1 hour
- **Dependencies**: 479 (`task_landing_target_requirement`) — completed/archived
- **Artifacts**: plans/01_stranded-research-task-detector.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Built `check-stranded-research.sh`, an always-exit-0, advisory-only detector that flags any
backlog task resting at `[RESEARCHED]` whose only artifacts are vehicle-only (`report`/`probe`)
and which names no usable landing target, listing the concrete artifact paths archival would
discard. Wired it to exactly one surface (`assess-repo-health.sh`), extended the
`repository_health` schema and its two documentation surfaces with the two new fields, recorded
the wiring ruling and the located-obstruction reading at the landing-target definition site, and
redeployed. Ran against the real backlog: 2 of 2 tasks resting at `[RESEARCHED]` are flagged
(`sapience_collaborator_setup_for_plain_claude_code`, `guard_derived_percentage_claims`), a
100% rate explained by a known, out-of-scope producer gap (no research-agent definition yet
emits the `landing_target` field) rather than a defect in the detector.

## What Changed

- `agent-system/extensions/core/scripts/check-stranded-research.sh` — Created: the detector
  itself (Class B, `--root`/`--json` flags, always-exit-0).
- `agent-system/extensions/core/scripts/tests/test-check-stranded-research.sh` — Created: 19
  fixture assertions covering the fires direction, the located-obstruction (R1) and declared
  abandonment (R2) non-firing cases, a malformed-obstruction firing case, a non-vehicle-only
  non-firing case, a named-target non-firing case, and an explicit exit-0 assertion throughout.
- `agent-system/extensions/core/scripts/assess-repo-health.sh` — Calls the detector in `--json`
  mode and merges `stranded_research_count`/`stranded_research_tasks` into its emitted object,
  defensively (a missing script or bad output degrades to 0/[]); `status`'s own derivation and
  exit-code invariant are both unchanged.
- `agent-system/extensions/core/context/schemas/state-schema.json` — Two new
  `repository_health` properties (object/array shape for the per-task detail).
- `agent-system/extensions/core/context/reference/state-management-schema.md` — Matching
  Repository Health Fields table rows.
- `agent-system/extensions/core/context/standards/task-creation-standard.md` — New "Backlog-Wide
  Detection: Stranded Research" section recording the detector by path, the one-surface wiring
  ruling and its reasoning, the located-obstruction reading, and the out-of-scope promotion
  criterion.
- `agent-system/extensions/core/scripts/tests/test-assess-repo-health.sh` — Added type/shape
  assertions for the two new fields (including the no-`state.json` degrade case) and a new
  end-to-end integration fixture proving the real merge.
- `agent-system/extensions/core/index-entries.json` — Regenerated `line_count` rows for the
  three edited context files.
- `agent-system/extensions/core/manifest.json` — Registered the two new scripts in
  `provides.scripts` (a gap `test-manifest-scripts-sync.sh` caught during Phase 2's own
  verification; see Plan Deviations).
- `.claude-extensions.json` — Updated by the Phase 3 redeploy.

## Decisions

- **Wiring surface**: `assess-repo-health.sh`, never `validate-state.sh` — the former's exit
  code is never a function of its own content findings (0 on success regardless), which makes
  the never-blocking contract hold structurally; the latter's `--strict` mode folds warnings into
  its exit-blocking total with no per-check carve-out, making the same guarantee hold only by
  caller convention. `validate-state.sh` needs no edit at all, confirmed live: it checks only
  that `repository_health` is a known top-level key, never that object's own sub-shape.
- **Located obstruction is not flagged (R1)**: resolved the research round's one open question
  by following `task-creation-standard.md`'s own word choice ("a complete outcome, not a failure
  and not a stranding") rather than the literal "resolved: false also names no landing target"
  reading. The detector tests structurally for four populated parts in the `obstruction` object,
  since the standard pins no JSON key names for them.
- **Archival-loss phrasing is repository-conditional**, computed live via `git check-ignore`,
  never asserted unconditionally — this repository's `specs/archive/` is not gitignored, so
  nothing is actually lost on archival here, unlike the dispatch description's own unconditional
  framing.

## Plan Deviations

- **Unplanned fix in Phase 2**: `agent-system/extensions/core/manifest.json` needed Phase 1's
  two new scripts registered in `provides.scripts`. This was not in either phase's declared
  "Files to modify" list; `test-manifest-scripts-sync.sh` (part of Phase 2's own
  `verify-touched.sh` suite selection) caught it as a real `FAIL`. Fixed via the sanctioned tool
  (`sync-manifest-scripts.sh --write`), confirmed clean by `--check`.
- **Staging gap, self-corrected**: the manifest.json fix above did not land in Phase 2's
  phase-closing commit (it was not listed in any objective's `files_touched`, which is what
  `git-commit-phase.sh` derives its stage list from). Caught immediately via `git status
  --porcelain`; remedied by widening `file_scope` (`update-task-status.sh preflight
  --file-scope-add`) and landing a scoped follow-up commit directly via
  `git-commit-scoped.sh`. The same widen-then-follow-up-commit pattern was used again in Phase 3
  for `.claude-extensions.json` (the redeploy's own freshness-tracking write), this time
  anticipated and included in that phase's own `files_touched` up front.

(All other work followed the plan as written.)

## Verification

- Build: N/A (shell scripts + markdown/JSON context).
- Tests: Passed. `test-check-stranded-research.sh`: 19/19. `test-assess-repo-health.sh`: 34/34
  (both run against the source store via `CORE_TEST_SUBJECT_MODE=source-store` before redeploy,
  per the pre-redeploy evidence requirement). `shellcheck -S warning`: 0 findings across all
  three touched shell scripts. `verify-touched.sh` over Phase 2's declared paths: exit 0, 15
  selected suites, 102/102 passed.
- Files verified: Yes — all nine source-store files plus `.claude-extensions.json` confirmed
  present/edited as described; `check-extension-docs.sh --quiet` exits 0 post-redeploy
  (`PASS: all extensions OK`); `check-deploy-freshness.sh` reports `core` fresh (silent, exit 0).

## Impacts

- `/todo`'s "Sync Repository Metrics" stage now additionally surfaces a
  `stranded_research_count`/`stranded_research_tasks` signal in `repository_health`, advisory
  and never-blocking, with the concrete per-task archival-loss detail an operator needs to act
  on it.
- The real-backlog run flags both currently-`[RESEARCHED]` tasks (100%), which is itself a
  finding about a separate, not-yet-scoped producer gap (no research-agent definition emits
  `landing_target` yet) rather than a defect in this change — named explicitly in the detector's
  own header and output so a future reader does not misread the count.

## Follow-ups

- The producer gap named above (updating research-agent definitions, starting with
  `general-research-agent.md`, to actually emit `landing_target`) is a separate, not-yet-scoped
  task; no agent-definition file was in this task's file scope.
- A future record could consider promoting this check to blocking once that producer gap closes
  and a default-mode sweep of the live backlog shows zero findings — explicitly not part of this
  change, per the dispatch's hard constraint.

## References

- `specs/480_stranded_research_task_detector/plans/01_stranded-research-task-detector.md`
- `specs/480_stranded_research_task_detector/reports/01_stranded-research-task-detector.md`
- `agent-system/extensions/core/context/standards/task-creation-standard.md` (`## Backlog-Wide Detection: Stranded Research`)
