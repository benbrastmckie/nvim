# Implementation Summary: Clear the Standing verify-deploy Findings

- **Task**: 560 - nvim deploy standing verify findings
- **Status**: [COMPLETED]
- **Started**: 2026-11-29T16:00:00Z
- **Completed**: 2026-11-29T19:50:00Z
- **Effort**: ~4 hours
- **Dependencies**: None
- **Artifacts**: plans/01_deploy-standing-verify-findings.md, gate24-triage-ledger.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The task record's three named findings (gate 22 SC2155, gate 24's two `/ide` recommendations,
gate 20's 296 B overage) were all already closed by the time this dispatch ran. The real blocker
to `RESULT=landed_verify_clean` was a single gate the record never named: gate 24
(dead-command-recommendation lint) was killed at its declared 30s timeout, and once that was
fixed the lint independently reported 98 violations across 29 files. All 7 plan phases closed
this: gate 24 now completes in 18.87-26.84s (well inside a raised 90s timeout), the lint reports
zero violations across the full corpus, the durable records asserting the old state are
corrected, and `deploy-headless.sh` now reaches `RESULT=landed_verify_clean` (42 checks, 0
failures).

## What Changed

- `agent-system/extensions/core/scripts/lint/lint-dead-command-recommendations.sh` — fork-eliminated
  normalization (bash parameter expansion replacing `printf|tr`); self-scan basename exclusion;
  colon-chain consumption-bug fix; new `RATE_DENOMINATOR_RE` shape rule; `GENERIC_PLACEHOLDER_WORDS["Run"]`
  plus narrowed (categorical-only) Layer 2a exclusion access; case-insensitive `WIDENED_NEGATIVE_RE`
  widened with `historical|superseded|since been`; measured-runtime justification recorded in the
  header.
- `agent-system/extensions/core/scripts/gate-registry.data` — gate 24: `timeout_s` 30→90,
  `cost_class` free→moderate.
- `agent-system/extensions/core/scripts/tests/test-lint-dead-command-recommendations.sh` — Case
  12 (a)-(e): one positive + one no-false-positive negative fixture per new Phase 3 mechanism.
- `agent-system/extensions/core/scripts/tests/known-failures.txt` — removed the
  `test-verify-deploy-context-budget.sh` row (its own stated removal criterion was met).
- 26 prose/comment files across `core`, `books`, `founder`, `lean`, `literature`, `memory`, and
  `nvim` extensions — each site reworded, repointed onto `/orchestrate`, historically marked, or
  de-slashed per the per-site ledger verdict; zero executable-logic changes in any `.sh` file
  touched outside the lint script itself (`validate-context-budgets.sh`'s change is a
  string-literal-only route-table-key rename, confirmed via direct `jq` query that the old keys
  never match live data).
- `specs/560_nvim_deploy_standing_verify_findings/gate24-triage-ledger.md` — new: 98-row per-site
  ledger with four remedy verdicts, composition reconciliation, and exclusion-mechanism naming.

## Decisions

- Gate 24's `cost_class` moved to `moderate` (not left at `free`, never `slow` per D1): the
  measured runtime genuinely exceeds `free`'s 2000ms ceiling, and `moderate` keeps the gate
  selected under `--max-cost moderate`, preserving `test-verify-deploy-context-budget.sh:212`'s
  assertion.
- `command-flag-declaration-conventions.md`'s two `fakecmd-434` fixture reproductions were
  exempted via an inline `builtin-cmd-ok` marker rather than de-slashed, to preserve the
  document's own "used verbatim as Case 6" fidelity claim.
- `/web` (a genuine third-party Zotero translation-server endpoint, same register as the lint's
  existing `KNOWN_EXTERNAL_API_ENDPOINTS` set) was resolved by prose de-slashing rather than a
  lint registry addition, since it surfaced only in two files outside Phase 3's declared
  lint-script scope.

## Plan Deviations

- **Task 3.2** altered: Layer 2a was given access to only the four CATEGORICAL, cmd-only
  false-positive exclusion sets (`CLAUDE_CODE_BUILTINS`, `FS_PATH_PREFIXES`,
  `GENERIC_PLACEHOLDER_WORDS`, `KNOWN_EXTERNAL_API_ENDPOINTS`), not the full
  `is_false_positive_exclusion` the task's literal wording suggested. A measured regression
  showed the full function's `WIDENED_NEGATIVE_RE` check falsely exempts a genuine violation
  whenever the candidate's own flag name happens to contain a Q4 keyword (`--retired`), which
  broke the pre-existing Case 6 fixture. `Run` was added to `GENERIC_PLACEHOLDER_WORDS` to close
  the one measured `/Run` false positive via the categorical path instead.
- **`validate-context-budgets.sh`**: the three retired-command route-table keys were renamed
  (string-literal only) rather than deleted outright, since the plan's "Files to modify" verb was
  "retire the labels" and this is the form that preserves the surrounding degraded-route
  diagnostic machinery unchanged.

## Verification

- Build: N/A (no build step for this task type)
- Tests:
  - `test-lint-dead-command-recommendations.sh`: 52/52 pass (source-store; 10 new Case 12
    assertions added this task).
  - `lint-gate-registry.sh`: 7/7 pass.
  - `test-verify-deploy-context-budget.sh`: 15/15 pass (post-deploy; was 14/15 pre-deploy due to
    expected gate5 deployed-vs-source staleness).
  - `test-double-loading-check.sh`: 16/16 pass (unaffected by the `validate-context-budgets.sh`
    string-literal rename).
  - Full-corpus `lint-dead-command-recommendations.sh --quiet`: exit 0, 0 violations, 0 files.
  - `timeout 900 bash .claude/scripts/deploy-headless.sh`: **`RESULT=landed_verify_clean`**, 42
    checks, 0 failures. Gate 24 PASS (not SKIP/TIMEOUT/cost-class-excluded). Gate 20 PASS
    (71910/72000 B, unchanged).
- Files verified: Yes (all 31 touched files confirmed present and non-empty; the 26 prose/comment
  files individually re-verified at 0 violations before moving to the next file).

## Impacts

- `deploy-headless.sh` reaches the clean acceptance bar this task's record demanded, unblocking
  any subsequent deploy that was gated on it.
- Gate 24's timeout headroom (90s vs 30s) reduces future flakiness under concurrent-sibling host
  load, which this dispatch's own measurements (loadavg 4.39-6.63 across repeated runs) showed
  was a real, not theoretical, risk.
- The self-scan exclusion and widened Q4/colon-chain/rate-expression rules generalize beyond this
  task's specific 98 measured violations -- they close entire false-positive CLASSES, not
  exact-name allowlist entries, so future similarly-shaped prose should not re-trip the lint.

## Follow-ups

- `test-gate-slow-bucket-split.sh`'s deployed-mode case(a) failure (real-discovered-suite-total
  computed as 0 instead of 237) is a standing, pre-existing, structural defect in that test's own
  `SRC_DIR`-relative path derivation, confirmed unrelated to this task and NOT resolved by this
  task's deploy (re-confirmed post-deploy). A future task should correct its `EXT_ROOT`
  derivation to be depth-aware between source-store and deployed invocation.
- `test-issue-record.sh`'s two failing cases (mistyped-flag-non-fatal, refusal-mode-not-derailed)
  are a standing, reproducible, pre-existing defect unrelated to this task's edited files.
- `test-gate-cache-equivalence.sh`'s 600s TIMEOUT remains the pre-existing, already-documented
  `known-failures.txt` EXPECTED entry, unrelated to this task.

## References

- Plan: `specs/560_nvim_deploy_standing_verify_findings/plans/01_deploy-standing-verify-findings.md`
- Ledger: `specs/560_nvim_deploy_standing_verify_findings/gate24-triage-ledger.md`
- Progress files: `specs/560_nvim_deploy_standing_verify_findings/progress/phase-{1..7}-progress.json`
- Handoffs: `specs/560_nvim_deploy_standing_verify_findings/handoffs/phase-{1..7}-handoff-*.md`
- Issue log: `specs/560_nvim_deploy_standing_verify_findings/issues.jsonl`
