# Implementation Summary: Task #730

- **Task**: 730 - sapience capture coupling: seed-if-absent
- **Status**: [COMPLETED]
- **Started**: 2026-12-05
- **Completed**: 2026-12-05
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_capture-coupling-seed-if-absent.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`process_capture_set()`'s `on` branch in the sapience extension's capture writer
(`scripts/setup-sapience-mcp.sh`) is changed from re-asserting `enabled` whenever an exact-path
`capture.projects[]` entry was not already `enabled`, to seed-if-absent: it now skips whenever an
exact-path entry exists at all (`enabled` or `disabled`), seeding a fresh `enabled` entry only
when none exists. This stops session-start re-assertion (driven by extension load/reload) from
silently overriding a deliberately `disabled` entry made via the app panel or CLI. All four
phases of the plan completed: the writer fix, two new pinning test cases plus a full walk of the
dispatch-named existing cases, a dated amendment to the reconciliation ruling with the
`index-entries.json` line-count reconciled, and a durable owner handover record for the
cross-repository doc correction this change makes necessary.

## What Changed

- `agent-system/extensions/sapience/scripts/setup-sapience-mcp.sh` — `process_capture_set()`'s
  `on`-branch steady-state condition changed from `[ "$before" = "enabled" ]` to
  `[ "$before" != "absent" ]`; its `log` text and the function's header comment updated to state
  the seed-if-absent asymmetry and owner decision (b)'s consequence. The `off` branch and
  `capture_state_for_path`'s exact-path lookup are untouched.
- `agent-system/extensions/sapience/scripts/tests/test-sapience-mcp-registration.sh` — new
  writer-level Case 73 (a `disabled` exact entry under `--capture-set on` is left untouched) and
  new hook-level Case 74 (an active repo with an already-`disabled` exact-path capture entry
  stays disabled across a session start). Suite: 75 -> 77 passing cases.
- `agent-system/extensions/sapience/context/project/sapience/domain/per-repo-scoping.md` — dated
  amendment note (2026-12-05) added to the `### Capture/Activation Reconciliation` subsection,
  stating the new intent-level precedence while leaving the existing "no second writer exists to
  disagree with it" sentence intact.
- `agent-system/extensions/sapience/index-entries.json` — `line_count` for
  `project/sapience/domain/per-repo-scoping.md` reconciled from 656 to 671 via
  `generate-context-line-counts.sh --write`.
- `specs/730_sapience_capture_coupling_seed_if_absent/records/dotfiles-capture-precedence-handover.md`
  — new owner handover record naming the falsified sentence in `~/.dotfiles/docs/sapience.md`'s
  "Adding a repository" section, the replacement statement, and the durable behavioral anchor.

## Decisions

- Case 74's assertion is against a SECOND hook invocation, not the first: a cold fixture's first
  invocation also triggers the hook's own MCP-registration-half "registered/repaired" notice,
  unrelated to capture state, which would otherwise produce a spurious output mismatch. This
  mirrors the existing two-invocation idiom already used by Case 69.
- The amendment note in `per-repo-scoping.md` is placed immediately after the existing "no
  second writer" paragraph, inside the same subsection, rather than replacing or reframing any
  existing sentence — the amendment states an additional, intent-level fact, not a correction to
  the existing byte-level-serialization claim.
- No source-store edit required a corresponding `.claude/**` deploy run in this dispatch: the
  plan's Non-Goals explicitly exclude whole-tree regeneration, deferring the deployed-mirror
  staleness question to postflight's own completion-deploy gate.

## Per-Case Walk (Phase 2 Task List Obligation)

Cases 56, 57, 58, 59, 60, 61, 66, 67, 68, 69, 70, 71 were each re-examined against the changed
`on`-branch condition. None sets up `before=disabled` with `value=on`, so none required editing
— confirming the plan's Scope Hypothesis:

| Case | Layer | `before` | `value` | Outcome under new condition |
|---|---|---|---|---|
| 56 | writer | absent | on | unchanged — entry seeded |
| 57 | writer | enabled | off | unchanged — `off` branch untouched |
| 58 | writer | enabled | on | unchanged — still skipped (enabled != absent, same as before) |
| 59 | writer | absent (no `sapience` binary) | on | unchanged — exits 0 silently |
| 60 | writer | absent (child, parent enabled) | on | unchanged — child entry seeded |
| 61 | writer | absent | on (`--dry-run`) | unchanged — dry-run, no mutation |
| 66 | hook | absent | on | unchanged — entry seeded, notice emitted |
| 67 | hook | enabled | off | unchanged — `off` branch untouched |
| 68 | hook | enabled (settled by case 66) | on | unchanged — still skipped |
| 69 | hook | absent then enabled (two invocations) | on | unchanged — second invocation still skipped |
| 70 | hook | absent (worktree, keyed on checkout) | on | unchanged — checkout entry seeded |
| 71 | hook | absent (active repo) / enabled (vanished entry, reap) | on / off | unchanged |

## Plan Deviations

- None (implementation followed plan)

## Verification

- Build: N/A
- Tests: Passed — `test-sapience-mcp-registration.sh` direct run: 77 passed, 0 failed, exit 0.
  Source-store `run-all.sh --only test-sapience-mcp-registration.sh,test-sapience-publish.sh`:
  2 passed, 0 failed. The 8-suite doc/index selector
  (`test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,
  test-generate-context-line-counts.sh,test-index-entries-schema.sh,
  test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,
  test-roadmap-command-registration.sh`): 8 passed, 0 failed. Phase 4's scoped
  `verify-touched.sh --task-dir` run: 102 passed, 0 failed (2 touched paths recorded as OWED in
  `records/full-sweep-owed.jsonl`, deferred to the once-per-batch close per this cycle's Batch
  Gate Deferral directive — never forgiven).
- Falsification check: Cases 73 and 74 were confirmed to FAIL against the pre-Phase-1 condition
  in a scratch copy of the extension (never the tracked file), and to PASS against the real
  Phase 1 writer — proving the new cases actually pin the semantics rather than passing
  unconditionally.
- Files verified: Yes.

## Impacts

- Session-start re-assertion in any repository loading the sapience extension no longer
  overrides a capture state deliberately set via the app panel or the CLI; only a never-before-
  seen (`absent`) exact-path entry is seeded. This closes the intent-level precedence conflict
  diagnosed in this task's research, without touching the vendor client's own bidirectional,
  timestamp-arbitrated `capture_sync()`.
- A repository whose capture entry was deliberately turned `off` now stays off across every
  later reload of the extension (owner decision (b)); re-enabling capture for such a repository
  is an explicit act (the CLI, the app panel, or the companion keymap task), not something a
  session start does automatically. This is a documented, intended behavior change, not a defect.
- `~/.dotfiles/docs/sapience.md`'s "Adding a repository" section now carries a stale claim (that
  turning capture off for a loaded repository "does not hold") which this task could not correct
  directly, being a different repository; the owner handover record names the needed correction.

## Follow-ups

- The owner should apply the correction described in
  `specs/730_sapience_capture_coupling_seed_if_absent/records/dotfiles-capture-precedence-handover.md`
  to `~/.dotfiles/docs/sapience.md` directly.
- The fix does not take effect in any already-running session until that repository's next
  session start (the documented one-session-start lag, unchanged by this task).
- The deployed `.claude/**` mirror is stale relative to this task's source-store edits until an
  independent redeploy runs; this task's plan deliberately declared no `__WHOLE_TREE__` phase,
  deferring that question to postflight's own completion-deploy gate.

## References

- Report: specs/730_sapience_capture_coupling_seed_if_absent/reports/01_capture-coupling-seed-if-absent.md
- Plan: specs/730_sapience_capture_coupling_seed_if_absent/plans/01_capture-coupling-seed-if-absent.md
- Handover: specs/730_sapience_capture_coupling_seed_if_absent/records/dotfiles-capture-precedence-handover.md
