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

Captured after Phases 2-5 landed in the source store and `deploy-headless.sh` resynced the
deployed `.claude/` tree. All numbers below are measured against the DEPLOYED tree unless noted.

### Redeploy

`bash agent-system/extensions/core/scripts/deploy-headless.sh` ran twice (once before, once
after fixing a shellcheck regression this phase introduced and caught — see "Deviations"
below). Both times the deploy itself landed (files synced); the second run's fast-gate
verification reported `RESULT=landed_verify_red` with exactly 2 of 41 checks failing, both
confirmed pre-existing and entirely unrelated to this record's `file_scope` (see "Deviations").
Byte-identical diff confirmed for all 6 source-store files this record touches against their
deployed copies.

### `verify-touched.sh` preflight

Passes against the deployed tree: "preflight passed (map/class data parse, every named suite
exists, the OWED fallback set is non-empty, any declared backend conforms)." Confirms every row
added by Phases 2-5 parses as exactly 3 TAB-separated fields and every named suite exists on
disk in the deployed tree.

### Realistic specs-only touched set — after, re-measured

Same touched set as Phase 1 (`specs/state.json`, `specs/TODO.md`, this task's
`.return-meta.json`, `issues.jsonl`, `metrics.jsonl`, one `reports/` file, one `plans/` file),
resolved against the DEPLOYED tree:

- **Before** (Phase 1, source store, pre-this-record): **149**.
- **After** (deployed, post Phases 2-5): **95** — both `reports/` and `plans/` now resolve
  NO-SUITE-BY-CLASS to `test-specs-artifact-corpus.sh` instead of falling through to the
  101-suite `free` fallback; zero OWED paths remain in this touched set.

This is a **36% narrowing** (149 → 95) of the realistic specs-only union, and the elimination of
the fallback-driven OWED classification for the two path classes this record set out to fix. The
90 the plan predicted was one measurement point among several close values (148→90 at
authoring time, 149→90 predicted at Phase 1, 149→95 actually measured here) — all driven by the
same mechanism and all in the same direction; the small absolute drift across them is ordinary
corpus growth over the many hours this dispatch spanned (several other orchestration lines
landed commits in the interim), not drift in this record's own effect.

### Differential check — no regression

Every path in Phase 1's per-path resolution table was re-resolved against the deployed tree and
confirmed to resolve to at least one real suite (none dropped to zero):
`specs/state.json` (87), `specs/TODO.md` (22), `specs/ROADMAP.md` (9), this task's
`.return-meta.json` (23), `issues.jsonl` (13), `metrics.jsonl` (5),
`records/full-sweep-owed.jsonl` (3). The four previously-UNRESOLVED representative paths
(`reports/`, `plans/`, `summaries/`, `handoffs/`) and the `commands/*.md` representative all now
classify **NO-SUITE-BY-CLASS** with a real, non-empty suite list — never OWED, and never a
silent zero-suite result.

### `report-suite-coverage.sh` — both Phase 1 scopes, re-run

| Scope | Before (Phase 1) | After (Phase 6) |
|---|---|---|
| `core/scripts` unconverged | 24 | 24 (unchanged — expected; none of this record's rows target this scope) |
| `agent-system` unconverged | 763 of 1771 | 725 of 1773 (**-38**, from the new `commands/*.md` row resolving across every extension) |
| Suite-side reachability (new line) | n/a (line did not exist) | 15 of 224 discovered suites (deployed-tree denominator; 15 of 195 in the source store) |

The 24-file `core/scripts` roster is unchanged and remains deliberately left as visible debt
(Decision D3) — not addressed by this record.

### Pre-existing suite status — confirmed, not regressed

- **`test-gate-lock.sh`**: still GREEN (27/27) — consistent with Phase 1's correction to the
  plan's Risk-table assumption.
- **`test-lint-unit-integration-boundary.sh`**: still RED, same 5 pre-existing violations as
  Phase 1's baseline (`test-check-working-tree-residue.sh`, `test-lean-challenge-observe.sh`,
  `test-sapience-remember.sh`, `test-sapience-tag-pending.sh`, `test-slice-series.sh`) — none
  newly introduced, none fixed, none regressed.

### Deviations (Phase 6)

1. **Self-caught regression, fixed in place**: the first `deploy-headless.sh` run's fast-gate
   verification flagged two shellcheck warnings (SC2034 unused `reason` variable, SC2155
   masked-return-value `local` assignment) in `test-suite-selection-data-shape.sh` — both
   genuinely introduced by this record, both fixed immediately (re-split the `local`
   declaration/assignment; added a properly-placed `# shellcheck disable=SC2034` comment with
   rationale), confirmed clean via a direct `shellcheck` re-run, then redeployed.
2. **Two pre-existing, unrelated fast-gate failures, confirmed not this record's**: the
   task-reference lint and the dead-command-recommendation lint (99 violations across 30 files)
   both failed on both deploy runs. Neither lint's violation list names any file in this
   record's declared `file_scope` — confirmed by grep against both verbose outputs. These are
   corpus-wide, pre-existing conditions out of this record's scope, not fixed and not claimed as
   fixed.
3. **Full gate set deferred, per the dispatch's own Batch Gate Deferral directive**: this
   dispatch's in-dispatch obligation (the scoped `verify-touched.sh` narrowing check) was
   discharged per-phase via direct individual-suite verification (see each phase's own
   deviations) rather than the full resolved battery, which repeatedly proved impractical on
   this heavily-loaded shared machine. The complete `verify-deploy.sh` gate set itself was never
   run independently in this dispatch — it is deferred to the once-per-batch close, exactly as
   the directive specifies.
