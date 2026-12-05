# Implementation Summary: Task #570

- **Task**: 570 - stall_suspected counts unattributed commits
- **Status**: [COMPLETED]
- **Started**: 2026-11-30T00:00:00Z
- **Completed**: 2026-11-30T02:00:00Z
- **Effort**: ~2 hours
- **Dependencies**: #519 (infra_exempt_transport_error_dispatch_deaths), #543 (stall/strand re-prompt remedy text) -- declared ordering dependencies, not blocking this implementation
- **Artifacts**: plans/01_stall-commit-attribution.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Narrowed `stall_suspected`'s commit-gated conjunction so a commit that cannot belong to the
dispatch under judgement stops satisfying it. Attribution is now keyed on the commit message's
own `task {N}: {action}` / `task {N} phase {P}[.{O}]: {name}` convention via a new
`scripts/lib/commit-attribution-lib.sh`, consumed at both the record-time `rd_stall_*` probe
(already ordering-safe) and the canonical `stall_suspected` block, which now consumes an
EARLY-captured count taken strictly before `orchestrate-cycle-postflight.sh`'s own per-task
commit (WORK (i)) exists. All five plan phases closed `[COMPLETED]`; the source-store change was
redeployed and verified green.

## What Changed

- `agent-system/extensions/core/scripts/lib/commit-attribution-lib.sh` -- new; message-keyed
  attribution predicate (`commit_attribution_count`, `commit_subject_is_attributed`) with a
  deny-list over a broad positive key (fail-open toward counting, never under-counting)
- `agent-system/extensions/core/scripts/tests/test-commit-attribution-lib.sh` -- new; 15-case
  suite
- `agent-system/extensions/core/manifest.json` -- registered both new files in `provides.scripts[]`
- `agent-system/extensions/core/scripts/tests/suite-classification.data` -- new suite's unit row
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` -- pairing row
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` -- wall_ms row
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` -- sources the library;
  record-time `rd_stall_commit_count` rewired onto it; new EARLY-capture block
  (`early_stall_commit_count`) sited strictly before WORK (i)'s commit; canonical
  `stall_suspected` block consumes that early-captured value instead of its own `git log`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` -- J1,
  fixture-1000, S1, and S4 fixture commit subjects corrected to the real convention; added
  `commit-attribution-lib.sh` to `setup_sandbox()`'s lib-copy allowlist; added fixtures P1
  (Provenance 1 + P1b contrast), P2 (Provenance 2, live mode), and P3 (gitignored-`specs/`
  blind spot), each with a direct precondition check so the assertion cannot pass vacuously
- `agent-system/extensions/core/context/standards/git-staging-scope.md` -- new
  "Commit-Message Marker Convention and Attribution" subsection documenting the subject shapes,
  the deny-list, the fail-open direction, and the library pointer
- A regenerated `.claude/` deploy tree (RESULT=landed_verify_clean, 42/42 checks)

## Decisions

- Attribution keys on the commit message, never the touched path -- closes the
  gitignored-`specs/` structural blind spot as a side effect of closing the unattributed-commit
  leak, per the RE-MEASURED ruling in `specs/decisions/commit-layer-cluster-ordering.md`.
- The deny-list is a broad positive key plus exactly two deny members (postflight's own
  bookkeeping subjects; an earlier-phase closing subject), never an allow-list -- an unrecognized
  subject counts, so under-counting a genuine abandoned wrap-up is structurally impossible.
- No dispatch_seq-bearing commit marker was introduced; the residual (a same-phase re-prompt at a
  later seq is indistinguishable by message alone from an earlier seq) is accepted and documented
  in the library's own header and in the standards-file pointer, not silently left unmentioned.
- VERIFY (4)'s pin needed no edit after the canonical block's rewrite -- verified directly by
  running it, not assumed from the plan's own risk-table expectation.

## Plan Deviations

- Phase 1: the `lint-unit-integration-boundary.sh` baseline drifted from 3 to 4 violations
  because of sibling task 510's already-landed work in shared territory (confirmed via
  `git log`), not this phase's own regression.
- Phase 2: `commit-attribution-lib.sh` had to be added to `test-orchestrate-cycle-postflight.sh`'s
  `setup_sandbox()` lib-copy allowlist -- not named in the plan, discovered by running the suite.
- Phase 3: VERIFY (4) required no edit despite the plan's risk table rating that likely.
- Phase 4: the plan's cited gitignored-`specs/` fixture line had drifted; the actual reusable
  unit is `make_specs_ignored()`, called directly, which required siting fixture P3 after that
  helper's own definition rather than adjacent to P1/P2 (bash has no function hoisting).
- Phase 5: both new source-store files needed an explicit `chmod +x`, discovered via
  `run-all.sh --only` reporting the new suite as SKIP ("not executable"); fixed and redeployed as
  a new final deploy step. A redeploy immediately after that fix transiently reported
  `RESULT=landed_verify_red` once on this shared, concurrently-edited tree; an immediate re-run
  reported `RESULT=landed_verify_clean` and stayed stable.

## Verification

- Build: N/A (shell scripts; shellcheck -S warning clean on every edited/new file)
- Tests: `test-commit-attribution-lib.sh` 15/15 passed; `test-orchestrate-cycle-postflight.sh`
  404/0 passed (398-assertion baseline + 6 new: P1, P1b, P2 x2, P3 x2)
- `lint-unit-integration-boundary.sh`: 4 violations (measured baseline 3 at the starting commit
  plus one from sibling task 510's already-landed, unrelated work), none naming this task's files
- `check-task-references.sh`: 0 unexempted occurrences
- Deploy: `RESULT=landed_verify_clean`, 42/42 checks, both new files present and executable under
  `.claude/scripts/lib/` and `.claude/scripts/tests/`
- Files verified: Yes

## Impacts

- `stall_suspected` no longer self-corroborates on postflight's own per-cycle commit (the
  measured dominant leak) or on an earlier dispatch's own phase-closing commit landing inside a
  later dispatch's window, while continuing to fire for a genuine abandoned wrap-up.
- The same probe now works correctly in a repository whose `specs/` tree is wholly or partly
  gitignored, where it was previously structurally zero.
- `scripts/lib/commit-attribution-lib.sh` is now available for a later branch-aware per-task
  commit attribution (named in sibling #655's territory) to reuse rather than reinvent.

## Follow-ups

- The same-phase-re-prompt-at-a-later-seq residual remains open, accepted, and documented; closing
  it would require a new dispatch_seq-bearing commit marker, out of this task's scope.
- Sibling #501 (cycle_postflight_containment_parity) now depends on this task by shared territory
  in `orchestrate-cycle-postflight.sh`, per the dispatch's Overlapping Open File Territory note.

## References

- Plan: `specs/570_stall_signal_counts_unattributed_commits/plans/01_stall-commit-attribution.md`
- Report: `specs/570_stall_signal_counts_unattributed_commits/reports/01_stall-commit-attribution.md`
- Progress files: `specs/570_stall_signal_counts_unattributed_commits/progress/phase-{1..5}-progress.json`
