# Implementation Summary: Task #521

- **Task**: 521 - lint-agent-contracts.sh Check N completeness-net glob does not match the
  `-implement-agent.md` naming variant
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T20:00:00Z
- **Completed**: 2026-12-02T22:15:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_check-n-implement-glob.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Check N's two implementation-side completeness nets enumerated candidate agent files with the
literal glob `*implementation*agent.md`, which never reached the `-implement-agent.md` naming
variant (`epi-implement-agent.md`, `founder-implement-agent.md`). All three plan phases landed:
the glob was widened to `*implement*agent.md` behind a single named constant
(`CHECK_N_IMPLEMENT_GLOB`), a regression fixture now guards the widening, and the deployed tree
was regenerated to carry the fix and discharge the deployed-vs-source drift gate.

## What Changed

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` — declared
  `CHECK_N_IMPLEMENT_GLOB='*implement*agent.md'` adjacent to `_check_n_enumerate`; both Net 1 and
  Net 2 enumeration call sites and both nets' FAIL messages now reference the constant instead
  of a literal, so the enumeration and the FAIL-message prose cannot drift apart again; the two
  header comments were corrected to name the widened glob. Net 3's `*research*agent.md` glob is
  untouched.
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` — updated the three
  verbatim `grep -qF` assertions and four surrounding comments that named the old glob literal;
  added a new `rogue-widget-implement-agent.md` synthetic fixture (mirroring the existing
  `rogue-widget-implementation-agent.md` fixture's shape) plus two new assertions ((a3)/(a4))
  proving Net 1 and Net 2 both FAIL for the `-implement-agent.md` naming variant specifically —
  the regression guard whose absence let the original defect go undetected.
- Regenerated deployed `.claude/` tree (`deploy-headless.sh`, `RESULT=landed_verify_clean`) so
  the widened glob reached the deployed copy; `.claude-extensions.json`'s `loaded_at` timestamps
  updated as a result.
- `specs/521_check_n_completeness_net_glob_misses_implement_variant/plans/01_check-n-implement-glob.md`
  — widened `file_scope` to admit `.claude-extensions.json`, checked off all three phases.

## Decisions

- Adopted the plan's single-constant approach unchanged: binding `CHECK_N_IMPLEMENT_GLOB` at
  both enumeration call sites and both FAIL messages, rather than a bare literal substitution,
  so the glob and the FAIL-message prose cannot diverge again.
- Treated a dropped `.claude-extensions.json` path from Phase 3's `git-commit-phase.sh` call
  (not in 521's declared `file_scope`) via the sanctioned two-step remedy: widen `file_scope`
  with `update-task-status.sh preflight ... --file-scope-add`, then land a scoped follow-up
  commit directly via `git-commit-scoped.sh` — landed as two small follow-up commits (one for
  `.claude-extensions.json`, one for the resulting `specs/state.json` diff).

## Plan Deviations

- None (implementation followed plan).

## Verification

- Build: N/A (shell scripts, no build step)
- Tests:
  - `test-lint-agent-contracts.sh` (source, direct): 73 passed, 0 failed (clean run captured;
    see Follow-ups for a recorded, unrelated test-suite flakiness finding under this session's
    heavy concurrent-sibling load).
  - `lint-agent-contracts.sh` (source, direct, real repo): 522 passed, 12 warnings, 0 failed —
    the predicted +4 PASS lines confirmed by name: `epi-implement-agent.md` via Check G's
    previously-dead recorded-exclusions branch (now live), `founder-implement-agent.md` via
    Check G's in-scope array, both against Net 1 and Net 2.
  - Deliberate-narrowing probe: reverting the glob constant to `*implementation*agent.md`
    produced the expected two new FAILs ((a3)/(a4)); restoring it reproduced the clean pass.
    `git diff` confirmed the temporary revert was never committed.
  - `verify-deploy.sh --only-gate 5 .`: measured red before the redeploy (content drift on both
    edited files), PASS (1 check, 0 failures) after.
  - Scoped `verify-touched.sh` (Phase 3, `--task-dir`): 11 passed, 1 failed (1 expected, 0 NEW),
    0 skipped, 12 total — the sole failure, `test-gate-cache-equivalence.sh`, is self-labelled
    (EXPECTED) by the tool as a 600s per-suite timeout unrelated to this task.
- Files verified: Yes

## Impacts

- `epi-implement-agent.md` and `founder-implement-agent.md` are now actually classified by
  Check N's completeness nets, rather than silently skipped.
- The `CHECK_G_EXCLUDED_RELATIVE_PATHS` entry for `epi-implement-agent.md` is now live and
  exercised (previously dead code, since Check N's glob never reached that path).
- A future narrowing of the glob back to `*implementation*agent.md` is caught immediately by the
  new regression fixture rather than silently reintroducing the same defect class.

## Follow-ups

- Recorded, not implemented: making Check N's implementation net fully filename-independent by
  reverse-enumerating `routing_agents.implement` across every extension manifest (would surface
  roughly a dozen additional agent files requiring individual classification — explicitly scoped
  out of this task as disproportionately larger).
- `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh`, run directly
  against the source tree, is non-deterministically flaky under this session's heavy
  concurrent-sibling `/orchestrate` load: across repeated runs, 0–2 unrelated pre-existing
  assertions failed per run (a different one each time — Check H, Check G, Check M, or an
  existing Check N fixture), never this task's own new (a3)/(a4) assertions. Suspected cause:
  the suite's `FRAGMENT_SRC`/`ARTIFACTS_FRAGMENT_SRC`/`STATUS_LIB_SRC` reads from the live source
  tree are not isolated from a concurrent sibling's commits to shared files. Recorded via
  `issue-record.sh` (class `test-flakiness`); worth a dedicated follow-up task to isolate those
  reads (e.g. snapshot them into the suite's own WORKDIR at setup time) if the flake rate proves
  disruptive to future verification runs.

## References

- Plan: specs/521_check_n_completeness_net_glob_misses_implement_variant/plans/01_check-n-implement-glob.md
- Research report: specs/521_check_n_completeness_net_glob_misses_implement_variant/reports/01_check-n-glob-implement-variant.md
- Progress files: specs/521_check_n_completeness_net_glob_misses_implement_variant/progress/phase-{1,2,3}-progress.json
- Handoffs: specs/521_check_n_completeness_net_glob_misses_implement_variant/handoffs/
