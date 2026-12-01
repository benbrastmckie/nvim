# Implementation Summary: Task #545

- **Task**: 545 - Make `validate-artifact.sh` report an argument-order fault as an argument-order fault
- **Status**: [COMPLETED]
- **Started**: 2026-12-01T16:47:00Z
- **Completed**: 2026-12-01T17:09:00Z
- **Effort**: ~2 hours
- **Dependencies**: None
- **Artifacts**: plans/01_argument-order-fault.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`validate-artifact.sh` died on its file-existence guard before its type-dispatch `case` was ever
reached, so a reversed `<type> <artifact_path>` invocation was reported as a missing file named
after the type keyword — a filesystem problem that does not exist. This task implements design
option (b): the documented argument order stays strict, but a reversed invocation is now
diagnosed by name (`Argument order reversed: ...`), reusing exit code `4` rather than minting a
new one. All three plan phases landed: the swap guard plus a failing-first regression case, a
five-case ambiguous-case matrix pinning every enumerated edge condition, and a deploy that
carried the fix from the source store into the deployed tree.

## What Changed

- `agent-system/extensions/core/scripts/validate-artifact.sh` — added a three-conjunct
  argument-order-reversed guard, inserted strictly before the file-existence test; extended the
  exit-code comment block so exit `4` names the argument-order condition alongside unknown-type;
  added a new "ARGUMENT ORDER" header-comment block (modeled on the existing `--fix
  NON-PARTICIPATION` block) recording the chosen option and the rejected option on its own
  merits.
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — added a failing-first
  reversed-invocation case plus a five-case ambiguous-case regression matrix (both type keywords,
  neither a type keyword, a real file literally named `report` with an invalid type, the same
  real file with a valid type, and a genuinely missing path with a valid type), all driven via
  the source-store resolution mode.
- `.claude/scripts/validate-artifact.sh` and `.claude/scripts/tests/test-validate-artifact.sh` —
  deploy-generated mirrors of the two files above; confirmed byte-identical to the source store
  after deploy, never hand-authored.

## Decisions

- **Option (b), "name the real fault," reusing exit code `4`.** Every production call site
  already passes the documented order, so strictness costs nothing in practice; reusing the exit
  code introduces no new vocabulary for any consumer to learn; and a strict order keeps the
  two-argument contract unambiguous. Option (a), "accept either order," was weighed and rejected
  on its own merits — it is workable and friction-free for a hand-typed swap, but it permanently
  widens the script's contract surface (the documented order becomes advisory, two invocation
  shapes must be kept working indefinitely) to fix a defect whose entire cost is diagnostic
  misdirection. The full record, including both options' reasoning, lives in the script's own
  header comment, not in this summary alone.
- **The swap predicate carries three conjuncts, not two.** The first argument must be a type
  keyword, the second must not be, AND the first must not name an existing file. Dropping the
  third conjunct would replace one misdiagnosis (a phantom missing file) with another, one level
  deeper: a real file literally named `report`/`plan`/`summary` paired with an invalid type would
  then be misreported as a reversed invocation instead of the correct "Unknown artifact type".
  This was pinned by a dedicated regression case and a live falsification check (temporarily
  dropping the conjunct and confirming the pinned case fails).

## Plan Deviations

- None (implementation followed the plan).

## Verification

- Build: N/A (shell scripts; `bash -n` syntax check passed).
- Tests: `bash agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — PASSED:
  176, FAILED: 0. The failing-first case was demonstrated RED against the unfixed source-store
  script first (PASSED: 163, FAILED: 3, captured via a temporary scoped `git stash` of only the
  script file), then confirmed GREEN once the guard was restored.
- Files verified: Yes. `diff -q` confirms both edited files are byte-identical between the
  source store and the deployed tree after `deploy-headless.sh`.
- Scoped touched-path check (`verify-touched.sh`): 6 suite(s) selected, 0 failed, 0 owed, exit 0.
  The complete gate set is deferred to the once-per-invocation orchestration close per this
  dispatch's Batch Gate Deferral directive, not independently run here.

## Impacts

- A hand-typed reversed invocation of `validate-artifact.sh` now receives a diagnosis naming the
  actual fault (argument order) instead of a phantom missing-file report, reducing diagnostic
  misdirection for anyone invoking the script directly.
- No consumer-visible behavior change for any production call site: every known caller already
  passes the documented argument order, and the reused exit code (`4`) was confirmed indifferent
  to every known consumer before being reused.

## Follow-ups

- None owed by this task. Three unrelated, in-repo records (`redeploy_phase_declaration_and_gate_criterion`,
  `fix_ceiling_check_stopword_unit_false_positive`, `plan_deploy_tree_first_subject_rule`) also
  declare `file_scope` over the same two files; all three remained `not_started` throughout this
  task's implementation and are reported, not actioned, per the plan's Non-Goals.
- A stray, foreign, untracked `.return-meta.json` was observed at the repo root during this
  task's implementation window, belonging to an unrelated session; it was left untouched and
  reported via the issue log. It is also the sole cause of `deploy-headless.sh`'s fast-gate
  `task-reference lint` finding during this task's own deploy — unrelated to this task's edits.

## References

- Plan: `specs/545_validate_artifact_argument_order_fault/plans/01_argument-order-fault.md`
- Report: `specs/545_validate_artifact_argument_order_fault/reports/01_argument-order-fault.md`
- Edited script: `agent-system/extensions/core/scripts/validate-artifact.sh`
- Edited test suite: `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh`
