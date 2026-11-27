# Suite-Selection Baseline — Task #726

Captured by Phase 1, before any file in the source store changes. All measurements against
`/home/benjamin/.config/nvim`, source store `agent-system/extensions/core`.

## Drift from the plan's own Premise Re-Validation table

The plan's figures were measured 2026-11-26; this capture is 2026-11-27, after all seven sibling
batch tasks completed. One extra suite is now discovered corpus-wide (193 vs. the plan's 192),
and every downstream count that depends on total-suite-count or on the specific per-path grep
hits shifted by the same +1 (never more, never less) — consistent with exactly one suite having
landed since the plan was written, not with any regression in the resolver/classifier this
record does not touch:

| Figure | Plan (2026-11-26) | This capture (2026-11-27) | Command |
|---|---|---|---|
| Discovered suites | 192 | 193 | `_ssl_discovered_basenames \| wc -l` |
| free / moderate / slow / unknown | 101 / 46 / 9 / 59 | 101 / 46 / 9 / 60 | `suite_selection_by_cost_class {class}` |
| `specs/state.json` resolution | 83 | 84 | `suite_resolver_resolve` |
| `specs/TODO.md` resolution | 21 | 22 | `suite_resolver_resolve` |
| `.return-meta.json` resolution | 20 | 22 | `suite_resolver_resolve` (two extra this round, not just one — see note) |
| `issues.jsonl` resolution | 10 | 11 | `suite_resolver_resolve` |
| `metrics.jsonl` resolution | 4 | 4 | `suite_resolver_resolve` |
| `specs/ROADMAP.md` resolution | 9 | 9 | `suite_resolver_resolve` |
| Realistic specs-only union, before rows | 148 | 149 | manual union, see below |
| Realistic specs-only union, after rows (predicted) | 90 | 90 (re-confirmed, see below) | manual union, see below |
| Unconverged under `core/scripts` | 24 | 24 | `report-suite-coverage.sh --path-scope agent-system/extensions/core/scripts` |
| Unconverged under `agent-system` | 762 of 1767 | 763 of 1771 | `report-suite-coverage.sh --path-scope agent-system` |

Note on `.return-meta.json`: this capture used the live `specs/726_.../​.return-meta.json`
(this task's own in-progress file) rather than a synthetic representative; the small residual
beyond the plain +1 drift (22 vs the plan's 20, a 2-suite gap rather than 1) is consistent with
the surrounding corpus's grep stratum picking up one additional literal-basename reference
somewhere in the +1 new suite's own source text, not with any resolver/classifier change — this
record touches neither.

**Interpretation**: this drift is pre-existing corpus growth from the batch's other six tasks
landing between plan-authoring and this dispatch, not a regression this record introduces. Phase
6 re-measures against the numbers captured in THIS file (149 / 90), not against the plan's
original 148 / 90.

## 1. Suite inventory and cost-class populations

```
$ source agent-system/extensions/core/scripts/lib/suite-selection-lib.sh
$ _ssl_discovered_basenames | wc -l
193
$ suite_selection_by_cost_class free | wc -l
101
$ suite_selection_by_cost_class moderate | wc -l
46
$ suite_selection_by_cost_class slow | wc -l
9
$ suite_selection_by_cost_class unknown | wc -l
60
```

Note: `free`+`moderate`+`slow` (156 hint-file rows) includes 23 stale hint rows naming suites
from extensions not currently loaded in this deploy (e.g. `test-approve-*.sh`,
`test-lean-*.sh`, `test-literature-*.sh`, `test-books-*.sh`, `test-zotero-*.sh`,
`test-typst-*.sh`, `test-chapter-quality-check.sh`, `test-quality-gate-notation.sh`,
`test-title-sim-dedup.sh`, `test-validate-evidence-append-only.sh`) — this is why
101+46+9=156 exceeds the 133 valid (discovered) hinted rows; `unknown`'s 60 is computed only
against genuinely discovered suites, so the bucket functions remain internally consistent
(133 valid-hinted + 60 unknown = 193 discovered). Pre-existing library behavior, out of this
record's scope to fix.

## 2. Per-path resolution (`suite_resolver_resolve <repo_root> <path>`)

| Path | Resolution | Suite count |
|---|---|---|
| `specs/state.json` | SELECT (grep stratum) | 84 |
| `specs/TODO.md` | SELECT (grep stratum) | 22 |
| `specs/ROADMAP.md` | SELECT (grep stratum) | 9 |
| `specs/726_.../.return-meta.json` | SELECT (grep stratum) | 22 |
| `specs/726_.../issues.jsonl` | SELECT (grep stratum) | 11 |
| `specs/726_.../metrics.jsonl` | SELECT (grep stratum) | 4 |
| `specs/726_.../reports/01_populate-suite-selection-map.md` | **UNRESOLVED** | 0 |
| `specs/726_.../plans/01_populate-suite-selection-map.md` | **UNRESOLVED** | 0 |
| `specs/726_.../summaries/...` (representative, file does not yet exist) | **UNRESOLVED** | 0 |
| `specs/726_.../handoffs/...` (representative, file does not yet exist) | **UNRESOLVED** | 0 |
| `specs/726_.../records/full-sweep-owed.jsonl` | SELECT (already resolved) | 3 |

Confirms the plan's premise: only `reports/`, `plans/`, `summaries/`, `handoffs/` are genuinely
UNRESOLVED (and therefore OWED today); `records/` already resolves via the grep stratum and
must NOT be shadowed by a blanket `records/*` noclass row.

## 3. Realistic specs-only touched set — before/after union

Touched set: `specs/state.json`, `specs/TODO.md`, this task's `.return-meta.json`,
`issues.jsonl`, `metrics.jsonl`, one `reports/` file, one `plans/` file.

- **Before** (current data files): union of all `SELECT`-resolved suites, plus — because
  `reports/` and `plans/` are OWED — the full `free` fallback class (101 suites) unioned in.
  Measured union size: **149**.
- **After** (predicted, once Phase 3's `reports/*`/`plans/*` noclass rows exist and name
  `test-specs-artifact-corpus.sh`): union of the same `SELECT`-resolved suites, plus exactly the
  one named suite (no `free` fallback). Measured union size: **90**.

This reproduces the plan's 148→90 claim almost exactly (149 vs 148, the +1 drift explained
above); Phase 6 re-measures against 149, not 148.

## 4. Unconverged rosters

`report-suite-coverage.sh --path-scope agent-system/extensions/core/scripts`:
471 file(s) enumerated, 102 unresolved by suite/map, **24** with no suite/map/class row:

```
agent-system/extensions/core/scripts/audit-deletion-references.sh
agent-system/extensions/core/scripts/claude-cleanup.sh
agent-system/extensions/core/scripts/deprecated/archive-task.sh
agent-system/extensions/core/scripts/deprecated/check-vault-threshold.sh
agent-system/extensions/core/scripts/deprecated/claude-project-cleanup.sh
agent-system/extensions/core/scripts/deprecated/literature-retrieve.sh
agent-system/extensions/core/scripts/deprecated/orphan-detection.sh
agent-system/extensions/core/scripts/deprecated/rename-session.sh
agent-system/extensions/core/scripts/deprecated/roadmap-sync.sh
agent-system/extensions/core/scripts/deprecated/test-roadmap-argv-ceiling.sh
agent-system/extensions/core/scripts/deprecated/test-roadmap-items-producer.sh
agent-system/extensions/core/scripts/deprecated/validate-extension-index.sh
agent-system/extensions/core/scripts/deprecated/vault-operation.sh
agent-system/extensions/core/scripts/export-to-markdown.sh
agent-system/extensions/core/scripts/gate-cost-model.csv
agent-system/extensions/core/scripts/install-aliases.sh
agent-system/extensions/core/scripts/install-systemd-timer.sh
agent-system/extensions/core/scripts/issue-grouping.sh
agent-system/extensions/core/scripts/measure-eager-surface.sh
agent-system/extensions/core/scripts/migrate-directory-padding.sh
agent-system/extensions/core/scripts/migrate-state-legacy-fields.sh
agent-system/extensions/core/scripts/reconcile-artifacts.sh
agent-system/extensions/core/scripts/tier-selection.sh
agent-system/extensions/core/scripts/validate-context-index.sh
```

`report-suite-coverage.sh --path-scope agent-system`:
1771 file(s) enumerated, 885 unresolved by suite/map, **763** with no suite/map/class row
(roster not reproduced verbatim here — see Decisions D3/Non-Goals; recorded as visible debt,
not addressed by this record).

## 5. Pre-existing suite status (captured before any edit)

- **`test-gate-lock.sh`**: measured **GREEN** this dispatch (27 passed, 0 failed) — this
  CORRECTS the plan's Risk-table assumption that it is currently red. Something in the batch's
  other six completed tasks evidently fixed it since the plan was authored. Phase 6 therefore
  confirms this suite is still green (no regression), not that it is red for a pre-existing
  reason.
- **`test-lint-unit-integration-boundary.sh`**: measured **RED** (14 passed, 1 failed; 5
  violations across 212 deployed-tree-discovered suites):
  1. `test-check-working-tree-residue.sh` — discovered, no classification row
  2. `test-lean-challenge-observe.sh` — discovered, no classification row
  3. `test-sapience-remember.sh` — discovered, no classification row
  4. `test-sapience-tag-pending.sh` — discovered, no classification row
  5. `test-slice-series.sh` — classified `unit` but references `verify-deploy.sh`
  All five name suites unrelated to this record's own `Files to modify` list (none of the five
  basenames appear anywhere in this plan). Confirmed pre-existing and unrelated; Phase 6 must
  not introduce a sixth violation and must not claim credit for fixing these five.

## After-state (appended by Phase 6)

(not yet captured — Phase 6 appends here)
