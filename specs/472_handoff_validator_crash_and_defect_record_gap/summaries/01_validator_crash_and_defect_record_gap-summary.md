# Implementation Summary: Task #472

- **Task**: 472 - Stop validate-handoff.sh aborting on a string-shaped blockers array, and stop the defect recorder refusing every consumer-repo attribution
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T04:00:00Z
- **Completed**: 2026-12-01T04:30:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: 328, 378, 428, 435 (serializing-only, shared file territory)
- **Artifacts**: plans/01_validator-crash-and-defect-record-gap.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Both mechanisms this task was filed against were already repaired in the source store at plan
time: `validate-handoff.sh` Check 7 no longer aborts on a string-shaped `blockers[]` entry, and
the consumer-repo attribution fallback for `system-defect-record.sh` was already wired at three
`orchestrate-cycle-postflight.sh` call sites. This implementation closed the two narrow gaps that
remained: Check 7's non-conforming-blocker `[FAIL]` now cites the offending array index, and a new
test case pins the consumer-repo durable-recording path for the `HANDOFF_VALIDATION_FAILED`
defect class specifically (previously only proven for `RETURN_META_SCHEMA_VIOLATION`). It also
carries two already-met verdicts that needed no code change, and redeploys the source store.

## What Changed

- `agent-system/extensions/core/scripts/validate-handoff.sh` — Check 7's three previously
  counter-only branches (object missing `phase`/`target`; bare string; other non-object) now each
  emit a per-index `log_fail "blockers[$i]: ..."` naming the expected `{phase, target}` shape,
  mirroring the two existing jq-probe-failure branches. The post-loop aggregate line was changed
  from `log_fail` to `log_warn` (recorded in Check 7's own comment block) since every non-conforming
  entry is now already counted by its own per-index `log_fail`; retaining both would have
  double-counted the `Failed:` figure. The blocking verdict is carried entirely by the per-index
  lines; the `set -euo pipefail` posture and every existing `if ! var=$(...)` branch are unchanged.
- `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` — added the
  `assert_reject_with_pattern` helper (mirrors `assert_accept_no_warn`'s shape: write fixture, run
  validator, assert non-zero exit AND that a pattern IS present in the output) and a new MIXED
  fixture `reject-blockers-mixed-shape` (`[{phase,target}, "<bare string>", {phase,target}]` under
  `status: "partial"`), asserting the output contains `blockers[1]`. Suite: 20 passed / 0 failed
  (baseline 19/0 at the starting commit).
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — added Case
  974, composing Case 970's trigger (an `implemented`-status handoff missing `blockers`) with Case
  850's setup (deliberately no `stub_agent_file` call and no `.claude-extensions.json`), proving
  the consumer-repo durable-recording path for `HANDOFF_VALIDATION_FAILED` on its own defect class.
  All four assertions pass: no "system-defect recording failed" note, exactly one
  `HANDOFF_VALIDATION_FAILED` row in the loop guard, a durable `system_defect` row in
  `specs/events.jsonl`, and `attributed_source_path` equal to the fallback path
  `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`. Suite: 408 passed / 0 failed
  (baseline 404/0 at the starting commit). Cases 970 and 850 both still pass unchanged; both
  closing invariants (source-store byte-identical, no surviving `*.anchor-bak`) still pass.
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` — the `### blockers` section's
  existing Check 7 sentence now states the index-citation behavior: each non-conforming entry is
  cited by its own array index, one `[FAIL]` line per offending entry, with the aggregate
  kind/count line demoted to a non-blocking `[WARN]`.
- The deployed tree (regenerated via `deploy-headless.sh`; `__WHOLE_TREE__`, no single declared
  path expresses this).

## Decisions

- **The blockers element shape is already stated at every authoring site that exists.** Both
  `agent-system/extensions/core/agents/general-implementation-agent.md` and
  `agent-system/extensions/lean/agents/lean-implementation-agent.md` carry the canonical
  `{phase, target}` object-shape sentence pointing at `handoff-schema.md`'s `### blockers` section
  (confirmed by grep at implementation time). The dispatch's third named site,
  `lean-implementation-hard-agent.md`, does not exist: `agent-system/extensions/lean/agents/`
  holds only `lean-implementation-agent.md` and `lean-research-agent.md`, matching the system's
  documented Hard Mode behavior that `--hard` dispatches the same agent as standard mode. This
  closes that acceptance item without a new edit, following the same pattern the closed-record
  precedent established one field over for `artifacts[]`.
- **The Check 5 `partial`-without-continuation question is settled; the contract is already
  coherent and this item closes without a change.** `handoff-schema.md`'s `### continuation_path`
  section carries the ruling verbatim ("Ruling: absence is reported only when `status` is
  `partial` or `blocked`"), `validate-handoff.sh`'s own Check 5 comment block states the same
  status-conditioned, non-escalating design, and `context/contracts/wrap-up.md` states the
  matching authoring-side rule. All three surfaces agree; no code or document edit is owed for this
  item.
- **The write-time-gate question is answered as probable, not confirmed.**
  `hooks/validate-handoff-location.sh`'s content check delegates its verdict entirely to
  `validate-handoff.sh`'s exit code, so it was never shape-blind in the sense originally asked —
  even the pre-fix abort's exit 5 is non-zero and would have tripped the hook's rejection branch.
  The hook's own header documents it as structurally blind to handoff writes performed by Bash
  redirection rather than through the Write/Edit tool, which is the best-supported explanation for
  how a bad-shaped handoff reached disk in the originating incident. The originating session's
  transcript lives in another repository and is not reachable from here, so this stays a probable
  explanation, recorded as such rather than asserted as confirmed.

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (bash/jq scripts, no build step)
- Tests: Passed — `test-validate-handoff.sh` 20 passed / 0 failed (baseline 19/0); the mixed
  fixture's output contains `blockers[1]`, reaches the Validation Summary, and the validator exits
  1 (its own code, never jq's 5); `test-orchestrate-cycle-postflight.sh` 408 passed / 0 failed
  (baseline 404/0); Case 974's four assertions all pass; both closing invariants pass; Cases 970
  and 850 both still pass unchanged.
- Files verified: Yes — `verify-touched.sh` passed over each phase's touched paths (Phase 1: 3
  paths, 7 selected suites, 0 owed; Phase 2: 1 path, 8 selected suites, 0 owed).
- `diff` between the source-store and deployed copies of `validate-handoff.sh` and
  `test-validate-handoff.sh` after redeploy: clean.

## Impacts

- A non-conforming `blockers[]` entry anywhere this validator runs (every `/orchestrate` cycle, in
  every consumer repository) now names its own offending index in the FAIL output, so a writer can
  locate and repair it without re-deriving the index by hand.
- A `HANDOFF_VALIDATION_FAILED` defect raised from a consumer repository with an unresolvable
  dispatched-agent name now has a durable, test-pinned recording path, closing the gap that
  previously left such firings unrecorded in `specs/events.jsonl` and discoverable only by manual
  reconstruction.

## Follow-ups

- None.

## References

- Report: specs/472_handoff_validator_crash_and_defect_record_gap/reports/01_validator_crash_and_defect_record_gap.md
- Plan: specs/472_handoff_validator_crash_and_defect_record_gap/plans/01_validator-crash-and-defect-record-gap.md
