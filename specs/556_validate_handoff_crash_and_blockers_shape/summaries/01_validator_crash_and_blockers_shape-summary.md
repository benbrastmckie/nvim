# Implementation Summary: Task #556

- **Task**: 556 - Fix validate-handoff.sh crash-as-false-negative and settle the canonical blockers shape
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T01:50:00Z
- **Effort**: ~4 hours
- **Dependencies**: None (task 472 depends on this task; the edge already existed, no new one needed)
- **Artifacts**: plans/01_validator_crash_and_blockers_shape.md, summaries/01_validator_crash_and_blockers_shape-summary.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Ruled the `blockers[]` element shape canonical (the object `{phase, target, ...}`, per
`context/schemas/orchestrator-handoff-schema.json`), escalated `validate-handoff.sh`'s Check 7
from an advisory `[WARN]` to a blocking `[FAIL]` at the already-documented exit 1 for any
non-conforming element, removed the error-swallowing `2>/dev/null` redirects that could silently
abort the script, added four additive element-shape test fixtures (demonstrated red against the
unmodified validator, green after the fix), and conformed the two non-conforming prose
authorities — `docs/architecture/handoff-schema.md` and the two in-territory writer instructions
(`general-implementation-agent.md`, `lean-implementation-agent.md`) — to the ruling.

## What Changed

- `agent-system/extensions/core/scripts/validate-handoff.sh` — Check 7 now fails a bare-string,
  `{description, resolution}`, or other non-object `blockers[]` element as a named `[FAIL]` at
  exit 1, distinguishing the non-conforming kinds in the message; the per-entry type/phase/target
  probes' `2>/dev/null` redirects were replaced with explicit failure branches so a jq error
  surfaces as a visible `[FAIL]` rather than aborting silently; the header's exit-code list was
  re-confirmed unchanged ({0, 1, 3}).
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` — added four additive
  fixtures (`accept-blockers-object-shape`, `reject-blockers-string-shape`,
  `reject-blockers-object-missing-target`, `reject-blockers-non-probeable-entry`) and updated the
  header comment; all 15 pre-existing cases are unaltered.
- `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` — added one
  sentence to `properties.blockers.description` stating a non-object element is invalid;
  `items.type`/`items.required`/all other constraints are unchanged (confirmed byte-stable).
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — the `### blockers` section
  now states the object as the only accepted element shape, names the bare-string and
  `{description, resolution}` rejections explicitly, and corrects the retired-shape sentence's
  severity to a blocking `[FAIL]` at exit 1 / write-time `exit 2`.
- `agent-system/extensions/core/agents/general-implementation-agent.md` and
  `agent-system/extensions/lean/agents/lean-implementation-agent.md` — each gained an identical
  sentence in the handoff-writing section's `summary`/`blockers` paragraph naming the canonical
  object shape and pointing at the architecture doc's `### blockers` section.
- Regenerated `.claude/` deploy tree (`deploy-headless.sh`); all six source-store files confirmed
  byte-identical to their deployed counterparts.

## Decisions

- **Shape ruling: the object is canonical**, authority `context/schemas/orchestrator-handoff-schema.json`
  (full rationale in the plan's `## The Shape Ruling` section). Three of four authorities already
  agreed; the bare-string authority the original dispatch cited no longer exists as a live file,
  and its replacement (`context/contracts/wrap-up.md`) specifies the object shape too.
- Used string concatenation rather than bash arrays to build the multi-kind `[FAIL]` message, to
  avoid any `set -u` edge case around an empty-array expansion.
- Left the `blockers | length` probe's `2>/dev/null || echo "0"` fallback untouched: the `||`
  sits inside the command substitution and cannot abort under `set -e` regardless of what
  follows it, confirmed by reading rather than assuming.
- Did not widen the writer-instruction sweep beyond the two in-territory agent files: 44 files
  carry the identical boilerplate paragraph across 20+ extensions, and no lint pins their
  cross-file identity, so a two-file edit is mechanically safe. Recorded as a follow-up
  recommendation rather than taken here.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (bash/JSON/markdown changes only)
- Tests: Passed — `test-validate-handoff.sh` 19/0 (15 pre-existing + 4 new, red-then-green
  confirmed); `test-validate-handoff-location.sh` 14/0 (baseline); `lint-agent-contracts.sh`
  407/12/0 (baseline, no new warning); deployed-tree acceptance-criteria demonstration all green.
- Files verified: Yes — all six edited source-store files byte-identical to their deployed
  counterparts after `deploy-headless.sh`.
- Scoped `verify-touched.sh` run over this task's own six touched paths: 13 suites selected, all
  PASS, 0 owed. The complete gate battery is deferred to the once-per-invocation batch close per
  this dispatch's Batch Gate Deferral directive; not run independently by this task.

## Impacts

- A standard-mode writer now has the canonical `blockers[]` shape documented in the
  always-loaded base agent instruction before it writes, not only after the write-time gate
  blocks a non-conforming write.
- A future handoff carrying a non-conforming `blockers[]` entry now fails loudly with a
  self-remediating message at a documented exit code, rather than crashing silently or passing
  with only a `[WARN]`.
- Task 472 (already dependent on this task) can now proceed against a settled shape ruling.

## Follow-ups

- A mechanical sweep adding the `blockers[]` element-shape sentence to the remaining ~42
  boilerplate-carrying agent/skill files (recorded as a Risk mitigation in the plan; deliberately
  out of this task's scope since it spans 20+ extensions' territory).
- Two foreign, uncommitted modifications surfaced mid-dispatch in this shared working tree,
  outside this task's `file_scope` — `agent-system/extensions/lean/scripts/lean-challenge-snapshot.sh`
  and `agent-system/extensions/typst/scripts/chapter-quality-check.sh` — evidently a concurrent
  sibling dispatch's in-flight work in the same multi-task batch. Observed and recorded in
  `issues.jsonl` (class `observation`); not acted on by this task, and confirmed absent from
  every one of this task's own phase commits.

## References

- Plan: `specs/556_validate_handoff_crash_and_blockers_shape/plans/01_validator_crash_and_blockers_shape.md`
- Report: `specs/556_validate_handoff_crash_and_blockers_shape/reports/01_validator_crash_and_blockers_shape.md`
- `specs/556_validate_handoff_crash_and_blockers_shape/issues.jsonl`
