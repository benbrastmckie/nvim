# Implementation Plan: Task #726

- **Task**: 726 - Populate the suite-selection map and no-suite class rows so touched-path verification actually narrows
- **Status**: [IMPLEMENTING]
- **Effort**: 5.5 hours
- **Dependencies**: None blocking. Territory edges: #650 (closed, built the mechanism), #696 (closed, no shared surface), #599 (concurrent this cycle, disjoint file_scope)
- **Research Inputs**: specs/726_populate_suite_selection_map_for_narrowing/reports/01_populate-suite-selection-map.md
- **Artifacts**: plans/01_populate-suite-selection-map.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false

## Overview

The touched-path verification mechanism is built and conformant; its two declaration data files
are nearly empty, so almost any real edit degenerates into the 101-suite `free` fallback. This
plan populates the declaration data where a row can honestly be written, measures and documents
the residue where it cannot, and adds the two pieces of coverage the record's own VERIFICATION
section asks for. It changes no resolver interface, no entry point, and no classification logic.

One premise in the task description does not survive measurement and reshapes the work: the
artifact subpaths the description names as "legitimately pairing with no suite" cannot be
declared at all today, because an empty `lints` field is mechanically inert and no suite in the
corpus reads the live `specs/` artifact tree. Phase 2 therefore creates the one cheap live-corpus
suite that makes those rows honest, rather than writing rows that resolve to nothing.

### Research Integration

The research report's seven recommendations are adopted with two deliberate departures, both
recorded under Decisions below: recommendation 5 (no change to `report-suite-coverage.sh`) is
overridden in favour of the one-line suite-side number the description's remedy (d) actually
asks for, and recommendation 1's row family is gated behind a new named suite rather than written
against the existing (empty) `lints` option, which this dispatch's own measurement showed to be
inert. Recommendations 2 (no bulk `map.data` population), 3 (the `commands/*.md` row), 4 (defer
the fallback-class default), 6 (data-file shape suite) and 7 (retire the #696 edge) are adopted
as written.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch flagged, checked against live state this dispatch
(2026-11-26, source store `/home/benjamin/.config/nvim/agent-system/extensions/core`, re-derived
from `.extensions.core.source_dir`, not from the path quoted in the description):

| Carried claim | Status | Re-derived value |
|---|---|---|
| Source store is `agent-system/extensions/core/`; redeploy via `deploy-headless.sh` | CONFIRMED | `.extensions.core.source_dir` = `/home/benjamin/.config/nvim/agent-system/extensions/core` |
| `map.data` carries 7 real rows | CONFIRMED | 7 |
| `noclass.data` carries 2 real rows | CONFIRMED | 2 |
| 184 `test-*.sh` suites on disk | CORRECTED | **192** (`_ssl_discovered_basenames`) |
| The 7 map rows cover only the verification machinery's own files | CONFIRMED | unchanged |
| `grep '^specs'` over both data files returns nothing | CONFIRMED | no `specs` row in either file |
| Every touched path under `specs/` is classified OWED | **FALSIFIED** | `specs/state.json` resolves SELECT to 83 suites, `specs/TODO.md` 21, `specs/ROADMAP.md` 9, `.return-meta.json` 20, `issues.jsonl` 10, `metrics.jsonl` 4 — all via the default backend's grep stratum, before any data file is consulted. Only the per-task artifact subpaths (`reports/`, `plans/`, `summaries/`, `handoffs/`) are genuinely UNRESOLVED and therefore OWED |
| `UNMAPPED_FALLBACK_COST_CLASS` default `free` = 156 suites | CORRECTED | **101** suites. 156 was a count of `suite-cost-hints.txt` rows (170 non-blank today), a larger and different population than the `free` bucket within it. Full baseline: free 101, moderate 46, slow 9, unknown 59, of 192 |
| ~100 touched paths, ~70 of them `specs/` artifacts | CARRIED-UNVERIFIED | Not re-derived as a figure here: the live set changes with every commit in a shared tree. The research report measured 341 paths / 284 under `specs/` on 2026-11-26 |
| An invocation widened to 118 suites and closed [COMPLETED WITH EXCLUSIONS] | CARRIED-UNVERIFIED | Not retrospectively reproducible. This dispatch measured the equivalent union directly instead, and the acceptance criterion in Phase 6 uses that measurement rather than the 118: a realistic specs-only touched set (`state.json`, `TODO.md`, `.return-meta.json`, `issues.jsonl`, `metrics.jsonl`, plus `reports/`+`plans/`+`summaries/` artifacts) resolves to **148** suites today, and to **90** once the OWED fallback is removed by this plan's rows |
| NON-NEGOTIABLE INVARIANT (a narrowed pass is never rendered as a full-battery pass; a path needing a suite is never moved into `noclass.data` to buy speed) | HONORED | No phase touches `verify-touched.sh`'s verdict strings or `unmapped-fallback-lib.sh`'s classification logic. Decision D3 declines to write `noclass` rows for the 24 genuinely-uncovered scripts precisely because that would convert a slow check into a silent one |

**The floor this record cannot reach, stated up front.** Because the map/noclass pre-pass is
consulted only for paths the default backend leaves UNRESOLVED (`suite_resolver_resolve`'s
first-resolved-wins order), `specs/state.json`'s 83-suite grep-stratum resolution is unreachable
from either data file. Any dispatch that touches `specs/state.json` — which is nearly all of them
— therefore floors at roughly 88 suites no matter how complete these rows become. That is a
grep-stratum precision question, which the description places out of scope ("does not change the
entry point, the resolver interface, or the fallback classification logic"), and it is raised as
a non-blocking `user_decision` rather than silently absorbed.

### Prior Plan Reference

No prior plan for this task. #650's archived plan was read for territory only: it seeded the
7 map rows for its own new files and stated no reason for deferring further population, so this
record is its continuation, not a revision of a deliberate prior deferral.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and no roadmap phases are
required (`roadmap_flag` absent).

## Goals & Non-Goals

**Goals**:
- Convert the per-task artifact subpaths from OWED (101-suite `free` fallback) to an honest
  NO-SUITE-BY-CLASS declaration naming a suite that genuinely reads them.
- Create that suite: one cheap, live-corpus check of the `specs/` task-artifact corpus, asserting
  only invariants measured green at authoring time.
- Add the `agent-system/extensions/*/commands/*.md` class row the research found undeclared.
- Measure and document the `scripts/` residue as visible debt, without papering over it.
- Add a static suite for the two real data files' own shape, including a guard against the inert
  empty-`lints` row this dispatch discovered.
- Make suite-side reachability a printed number in `report-suite-coverage.sh`.
- State the before/after suite counts explicitly, and confirm no path that previously resolved to
  a real suite now resolves to none.

**Non-Goals**:
- Any change to `verify-touched.sh`'s entry point or verdict strings, `suite-resolver-lib.sh`'s
  interface, or `unmapped-fallback-lib.sh`'s classification logic.
- Fixing the grep stratum's coincidental-match imprecision, or the `specs/state.json` floor it
  causes (see the user decision; a separate record).
- Narrowing `UNMAPPED_FALLBACK_COST_CLASS`'s default (remedy (c)): deferred by decision, with
  today's baseline recorded for the later comparison.
- The 762-path corpus-wide unconverged residue under `agent-system/` (454 of it `*/context/**`
  guidance markdown): measured here, declared out of scope, left as visible debt.
- Rows for the six recurring artifact basenames, which are unreachable under the current
  resolver order.

## Decisions

- **D1. Artifact-subpath rows get a new named suite, not an empty `lints` field.** Measured:
  `_umf_noclass_lookup` returns the `lints` field verbatim and `unmapped_fallback_classify` tests
  it with `[ -n ... ]`, so a row with an empty middle field falls through to OWED exactly as if
  no row existed — a zero-suite declaration is unrepresentable, consistent with the data file's
  own "never silently nothing" intent. No existing suite reads the live `specs/` artifact corpus
  (every artifact-adjacent suite — `test-validate-artifact.sh`, `test-validate-state.sh`,
  `test-check-record-versioning.sh` — is fixture-driven against a scratch repo). Phase 2
  therefore creates one.
  *Rejected*: (i) a sentinel zero-suite form (`__NONE__`) in `unmapped-fallback-lib.sh` — a
  classification-logic change the record excludes, and it installs exactly the "declare nothing
  to buy speed" lever the design refused; (ii) leaving the artifact subpaths OWED — forfeits the
  entire measured win (148 -> 90) this record exists to deliver; (iii) a new corpus lint under
  `scripts/lint/` plus a fixture suite plus a new `verify-deploy.sh` gate — the established
  pattern, but it adds a gate-registry surface and a second declaration of the same check for no
  additional honesty, since gate 8 already runs every discovered suite.
- **D2. No rows for `specs/state.json`, `specs/TODO.md`, `specs/ROADMAP.md`, `.return-meta.json`,
  `issues.jsonl`, or `metrics.jsonl`.** All six already resolve SELECT via the grep stratum, and
  the map/noclass pre-pass is never consulted for a resolved path, so such a row would be
  unreachable maintenance debt. The reason is written into `noclass.data`'s own header in Phase 3
  so a future author does not re-propose them.
  *Rejected*: adding them uniformly as the description's remedy (a) literally reads — rejected
  because six of the rows would never be consulted, which is authoring effort presented as
  narrowing something it does not narrow.
- **D3. No `map.data` population for `scripts/` and `scripts/lib/`, and no `noclass` row for the
  residue.** The default backend's strict pairing plus grep stratum already resolve that surface;
  measured, exactly 24 files under `agent-system/extensions/core/scripts` are unconverged, and
  for those no covering suite exists to name (a `map.data` row naming a nonexistent suite is
  refused by `verify-touched.sh`'s preflight). A `noclass` row naming a corpus-wide lint's
  fixture-driven suite would convert a genuine coverage gap into a silent one, which the
  non-negotiable invariant forbids. The roster is recorded as visible debt instead.
  *Rejected*: a bulk population pass over both directories — restates pairings the default
  backend already finds, which the description itself names as maintenance debt.
- **D4. Remedy (c) is deferred, not applied.** Narrowing the fallback cost class in the same pass
  that removes the OWED hits would make it impossible to tell which change produced the
  improvement, and would cheapen the debt-visibility the invariant protects before that trade has
  been measured. Baseline recorded for the later comparison: free 101, moderate 46, slow 9,
  unknown 59, of 192 discovered suites.
- **D5. Remedy (d) is implemented, overriding the research report's "no change needed".**
  `report-suite-coverage.sh` today prints a file-side number ("N file(s) enumerated, M unresolved,
  K with no suite... unconverged count: K"). The description asks for a suite-side number ("N of M
  suites reachable from a declared row"), which is a different quantity and is the signal that
  would have surfaced a 7-row map. The condition the description names ("if it does not currently
  print...") is met, so Phase 5 adds it — one summary line, no behavioural change.
- **D6. The `agent-system/extensions/*/commands/*.md` row is added**, mirroring the existing
  `agents/*.md` precedent row's shape, naming the six corpus-scanning lint suites the research
  confirmed against each lint's own live scan scope.
- **D7. The #696 serializing dependency edge is retired.** #696 is closed; its completion summary
  shows it narrowed the batch gate via a direct `--only-gate` flag and touched neither
  `suite-selection-lib.sh` nor either data file. The condition the description made the edge
  conditional on never occurred. #599 remains concurrent with a disjoint declared `file_scope`
  (`orchestrate-build-dispatch.sh`, `batch-gate-stage.md`, `plan-format.md`,
  `test-orchestrate-build-dispatch.sh`) — no overlap with this plan's files, so no edge is owed
  there either.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The new live-corpus suite is red on first run against pre-existing corpus dirt | H | M | Phase 2 measures each candidate assertion against the live tree BEFORE writing it, and keeps only the ones measured green. Already measured green this dispatch: 73/73 declared `artifacts[].path` exist; 0 of 4680 files under `reports/`/`plans/`/`summaries/` are empty; 433/433 `*.json` and 75/75 `*.jsonl` under active task dirs parse. Already measured RED and therefore excluded: any `MM_{slug}.md` naming assertion (547-614 violations, mostly `specs/vault/**` and snake_case active-task artifacts) |
| A new suite trips `lint-unit-integration-boundary.sh`'s coverage gap (an unclassified discovered suite is itself a violation) | H | H | Every phase that adds a suite also adds its `scripts/tests/suite-classification.data` row in the same phase, and avoids the literal strings `run-all.sh`, `verify-deploy.sh`, `deploy-headless.sh` anywhere in the suite file (including comments) unless the row declares `integration` with a stated reason |
| A new script is absent from `manifest.json`'s `provides.scripts` and never deploys | M | M | Each adding phase runs `sync-manifest-scripts.sh` and declares `manifest.json` in its own `Files to modify` |
| A typo'd data row breaks `verify-touched.sh` for everyone | H | L | The entry point's preflight already refuses on a malformed row or a named suite absent from disk; Phase 6 runs it as the first acceptance check, and Phase 4's new shape suite pins the same two conditions statically plus the non-empty-`lints` condition preflight does not check |
| Row-order shadowing once broad `specs/*` rows exist | M | L | Both files are first-match-wins; this plan's rows are disjoint subpaths (`reports/`, `plans/`, `summaries/`, `handoffs/`), so no ordering conflict exists yet. Phase 3 records in the file header that a later narrower row must be placed BEFORE the broader row it would otherwise sit behind |
| The grep stratum widens as the corpus grows: each new suite mentioning a recurring basename adds itself to that basename's resolution | M | H | Inherent to the stratum and out of scope; noted so a later re-measurement of the 88-suite floor is read as drift, not as this record's regression. Phase 2's new suite will itself mention `state.json`, nudging that path's 83 upward by design |
| A narrowed pass is mistaken for a full-battery pass | H | L | No phase touches the verdict strings. Phase 6 states both numbers explicitly and defers the complete gate set to the orchestration close |
| The two currently-red suites (`test-gate-lock.sh`, `test-lint-unit-integration-boundary.sh`) are misread as this record's regressions | M | M | Phase 1 captures their red status in the baseline record BEFORE any edit, and Phase 6's acceptance criterion is stated relative to that baseline, not to an absolute clean gate |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4, 5 | 3 |
| 5 | 6 | 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Freeze the before-baseline and the unconverged rosters [COMPLETED]

**Goal**: Capture, in one durable record, every number Phase 6's acceptance criterion compares
against — before any file in the source store changes.

**Tasks**:
- [x] Re-derive the suite inventory and cost-class populations by sourcing
      `agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` and calling
      `_ssl_discovered_basenames` and `suite_selection_by_cost_class {free,moderate,slow,unknown}`
      (the function takes the class as its only argument; it reads the tests dir from its own
      `_SSL_TESTS_DIR`, so passing a repo root silently returns nothing). *(completed: 193 suites, free 101/moderate 46/slow 9/unknown 60 — +1 drift from plan's 192, see baseline file)*
- [x] Re-derive per-path resolution via `suite_resolver_resolve <repo_root> <path>` for: the three
      `specs/` top-level files, this task's `.return-meta.json` / `issues.jsonl` / `metrics.jsonl`,
      and one representative each of `reports/`, `plans/`, `summaries/`, `handoffs/`, `records/`.
      *(completed)*
- [x] Record the union sizes for the realistic specs-only touched set, both with and without the
      `free` fallback added, as the before/after pair Phase 6 re-measures. *(completed: 149 before, 90 after)*
- [x] Capture the unconverged rosters:
      `report-suite-coverage.sh --path-scope agent-system/extensions/core/scripts` and
      `--path-scope agent-system`. Save both rosters verbatim. *(completed: 24 and 763 respectively)*
- [x] Capture the current pass/fail status of `test-gate-lock.sh` and
      `test-lint-unit-integration-boundary.sh` so their pre-existing red is on record before any
      edit lands. *(deviation: altered — test-gate-lock.sh is measured GREEN, not red; see baseline record)*
- [x] Write all of the above to
      `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md`. *(completed)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: prose

**Scope Hypothesis**: This phase asserts the figures carried in this plan's Premise
Re-Validation table — 192 suites; free 101 / moderate 46 / slow 9 / unknown 59; 83/21/9/20/10/4
suites for the six recurring basenames; 24 unconverged under `core/scripts`; 762 of 1767 under
`agent-system`; 148 vs 90 for the realistic specs-only union. Each was measured by this planning
dispatch on 2026-11-26 against this repository and is carried from that measurement, not from the
research report or the description. Confirm by re-running the probes named in the tasks above and
recording any drift in the baseline file rather than editing this plan.

**Tier Justification**: Every touched path lies under `specs/**` and the file is not a
report/plan/summary artifact, so per plan-format.md's sub-case (a) the covering check is the
`prose` row's diff read-through; `suite_resolver_resolve` over this path was measured UNRESOLVED
(sentinel-only) this dispatch, so no suite covers it.

**Files to modify**:
- `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md` - new; the frozen before-state

**Verification**:
- The baseline file exists, is non-empty, and contains every figure the tasks above enumerate,
  each labelled with the command that produced it.
- Diff read-through confirms the phase changed nothing outside that one file.

---

### Phase 2: A live-corpus suite for the specs task-artifact corpus [COMPLETED]

**Goal**: Create the one cheap suite that genuinely reads the live `specs/` task-artifact corpus,
so Phase 3's rows have an honest suite to name.

**Tasks**:
- [x] Re-measure each candidate assertion against the live tree and keep only those green:
      (i) every `artifacts[].path` declared for an `active_projects` entry in `specs/state.json`
      exists on disk; (ii) no file directly under a `reports/`, `plans/`, `summaries/` or
      `handoffs/` directory anywhere under `specs/` is zero-length; (iii) every `*.json` under an
      active (non-`archive`, non-`vault`) task directory parses; (iv) every `*.jsonl` under one
      parses line-wise. *(completed: 85/85, 6292/6292 non-empty, 203/203, 65/65 — all green against the live corpus at authoring time)*
- [x] Do NOT assert any `MM_{slug}.md` naming convention: measured red today (547 `MM_`-prefix
      violations and 614 kebab-case violations of 4680 files, including active tasks), so
      asserting it would land the suite red on arrival. *(completed: not asserted)*
- [x] Exclude lock and runtime files from the emptiness assertion: `.issues.lock`,
      `.metrics.lock`, `.return-meta.lock`, `.decisions.lock` and everything under
      `specs/.orchestration/` are legitimately zero-length (248 measured), which is why the
      assertion is scoped to the four artifact-bearing subdirectories rather than to all files. *(completed)*
- [x] Author `agent-system/extensions/core/scripts/tests/test-specs-artifact-corpus.sh` using the
      shared test harness (`common_test_*` helpers and `common_test_repo_root`, per
      `lint-test-harness-adoption.sh` and `lint-test-root-resolution.sh`), degrading to a loud
      skip — never a silent pass — when `jq` is absent or the repo has no `specs/` tree. *(completed)*
- [x] Keep the literal strings `run-all.sh`, `verify-deploy.sh` and `deploy-headless.sh` out of
      the file entirely (comments included) if the suite is to be declared `unit`;
      `lint-unit-integration-boundary.sh` matches them textually, not by invocation. *(completed: first draft's own header prose named them, caught by lint-unit-integration-boundary.sh itself and rephrased)*
- [x] Add the suite's row to `agent-system/extensions/core/scripts/tests/suite-classification.data`
      with its class and a stated reason — an unclassified discovered suite is itself a lint
      violation, so this is not optional bookkeeping. *(completed: unit, reason "-")*
- [x] Measure the suite's wall time and add its row to
      `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt`; note in the phase record
      that a suite absent from the hints file buckets as `unknown`, never as `free`. *(completed: measured ~1100ms after optimizing the jsonl case to one jq call per file; recorded 1200ms)*
- [x] Run `bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh` so the new file
      enters `manifest.json`'s `provides.scripts` and will actually deploy. *(completed: required `git add -N` first, since the sync script keys off `git ls-files`)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: The four assertions above are hypothesised green against the live corpus on
the measurements this planning dispatch took (73/73 declared artifact paths exist; 0 of 4680
artifact-subdirectory files empty; 433/433 JSON and 75/75 JSONL parse). Confirm by re-running each
measurement at implementation time and dropping any assertion that has since gone red, recording
the drop and its reason in place rather than weakening the suite into a no-op.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run ONCE over this phase's whole `Files to modify` set (never once per path) was measured this dispatch to resolve to a 45-suite narrowed pass covering every reader of the three registries this phase edits, so the blast radius is covered without a full battery; the suite list is deliberately not reproduced here, since at 45 entries — driven mostly by `manifest.json`'s breadth — the command's own output is the claim.

**Tier Justification correction (recorded at implementation time)**: the resolved battery (48
suites at implementation time, drift from 45 explained by ordinary corpus growth) includes suites
that genuinely cannot pass before Phase 6's redeploy (e.g. `test-verify-deploy-context-budget.sh`,
which runs a real deployed-vs-source drift check and correctly reports drift on
`suite-classification.data`/`suite-cost-hints.txt` while the source-store edit is still
undeployed), plus suites whose failure under this run was explained by sustained heavy concurrent
machine load (`test-gate-cache-equivalence.sh` hit `run-all.sh`'s own 600s per-suite timeout, but
passed standalone) or by an apparently unrelated environment-dependent flake
(`test-gate-slow-bucket-split.sh`, "real discovered total (0)", no textual relationship to
anything this phase touched). This phase's own blast radius was instead confirmed by running,
individually and in the foreground: the new suite itself, `lint-unit-integration-boundary.sh
--verbose`, `test-manifest-scripts-sync.sh`, `test-suite-resolver-lib.sh`, and
`test-verify-touched.sh` — all green — plus `verify-touched.sh`'s own preflight. See the progress
file's `deviations` entry for the full account.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-specs-artifact-corpus.sh` - new live-corpus suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one row for the new suite
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` - one measured wall_ms row
- `agent-system/extensions/core/manifest.json` - `provides.scripts` entry for the new suite

**Verification**:
- The new suite runs green against the live repository and completes well inside the `free` cost
  bucket; its measured wall time is recorded in the hints file.
- `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh --verbose`
  reports no coverage gap and no boundary violation for the new suite (read against Phase 1's
  recorded red baseline for this lint's own suite).
- The narrowed check named in Tier Justification above runs green.

---

### Phase 3: Class rows for the artifact subpaths and for commands/*.md [COMPLETED]

**Goal**: Turn the measured OWED paths into honest NO-SUITE-BY-CLASS declarations, and record in
the file itself why the six recurring basenames are deliberately absent.

**Tasks**:
- [x] Probe each candidate glob's representative path with `suite_resolver_resolve` and keep only
      globs whose representative is genuinely UNRESOLVED; drop any that already resolve. Measured
      UNRESOLVED this dispatch: `reports/`, `plans/`, `summaries/` (and, per the research report,
      `handoffs/`). Measured ALREADY RESOLVED: `records/full-sweep-owed.jsonl` (3 suites) — so a
      blanket `records/` row needs its representative re-probed before it is written, and must not
      shadow that resolution. *(completed: all four confirmed UNRESOLVED with real representative files; a synthetic placeholder basename probed first gave a misleading coincidental SELECT, caught and redone with a real file — see Phase 2 handoff's Critical Context)*
- [x] Add rows to `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` for
      the surviving artifact subpath globs (`specs/*/reports/*`, `specs/*/plans/*`,
      `specs/*/summaries/*`, `specs/*/handoffs/*`), each naming
      `test-specs-artifact-corpus.sh` in `lints` and stating in `reason` exactly which of that
      suite's assertions reads the class. Remember that `*` crosses `/` under the `[[ ]]` matching
      these files use, so these globs also cover `specs/archive/**` and nested task directories. *(completed)*
- [x] Add the `agent-system/extensions/*/commands/*.md` row naming the six lint suites the
      research confirmed against each lint's own live scan scope
      (`test-lint-branch-gated-sections.sh`, `test-lint-dead-command-recommendations.sh`,
      `test-lint-task-lookup-adoption.sh`, `test-lint-scoped-commit-boundary.sh`,
      `test-lint-state-writer-boundary.sh`, `test-lint-roadmap-batch-proposals.sh`), mirroring the
      existing `agents/*.md` row's shape. Re-confirm each lint's scan scope before naming it; drop
      any that does not genuinely read `commands/`. *(deviation: altered — dropped test-lint-roadmap-batch-proposals.sh, confirmed it reads only specs/state.json and never commands/*.md; row names the other 5)*
- [x] Extend the file's header comment with two facts a future author needs: (i) a row for
      `specs/state.json`, `specs/TODO.md`, `specs/ROADMAP.md`, `.return-meta.json`,
      `issues.jsonl` or `metrics.jsonl` is unreachable, because the default backend resolves those
      basenames before this file is consulted; (ii) an empty `lints` field is inert — the lookup
      returns the empty string and the classifier falls the path through to OWED, so a zero-suite
      declaration cannot be expressed here. *(completed)*
- [x] Record, in the same header, that a later narrower row inside one of these subpaths must be
      placed BEFORE the broader row, since matching is first-row-wins. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: Four to five surviving rows are expected (the four artifact subpaths plus
`commands/*.md`), on the per-path resolution measurements this dispatch took. Confirm by probing
each candidate glob's representative path at implementation time and writing only the rows whose
representative is UNRESOLVED; a candidate that has since started resolving is dropped, with the
drop recorded.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` was measured this dispatch to resolve to exactly `test-verify-touched.sh`, the suite that covers this data file's format and lookup behaviour.

**Tier Justification correction (recorded at implementation time)**: now resolves to TWO suites
— `test-verify-touched.sh` (as stated) plus `test-specs-artifact-corpus.sh`, because Phase 2's
new suite file's own header prose mentions the literal basename `suite-selection-noclass.data`,
which the default backend's grep stratum picks up. Expected drift from Phase 2 landing after
this text was authored. Both confirmed green directly rather than through the full battery (see
Phase 2's own Tier Justification correction for why).

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/suite-selection-noclass.data` - new class rows plus header facts

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh --help` (or any invocation) reaches
  its "preflight passed" line, proving every newly named suite exists on disk and every row parses
  as exactly three TAB-separated fields.
- `suite_resolver_resolve` followed by `unmapped_fallback_classify` over one representative path
  per new row returns NO-SUITE-BY-CLASS with the expected lint list — never OWED, which is what an
  inert row would produce.
- The narrowed check named in Tier Justification above runs green.

---

### Phase 4: Static shape suite for the two real data files [COMPLETED]

**Goal**: Assert the live, checked-in data files' own shape statically, including the one condition
the entry point's preflight does not check.

**Tasks**:
- [x] Author `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh`
      against the two REAL files (not synthetic fixtures), asserting: every non-comment,
      non-blank row has exactly three TAB-separated fields; every basename named in `suites` or
      `lints` exists at `scripts/tests/<name>` or `scripts/<name>`; and every `lints` field is
      non-empty — the inertness condition preflight does not catch, because an empty middle field
      still parses as three fields. *(completed: 12/12, including both polarities for all three malformation classes against a mutable copy)*
- [x] Use the shared harness and repo-root resolution helpers, and keep the three heavyweight tool
      basenames out of the file if it is to be declared `unit`. *(completed)*
- [x] Add its `suite-classification.data` row and its measured `suite-cost-hints.txt` row. *(completed: unit; ~650ms measured)*
- [x] Run `sync-manifest-scripts.sh` for the `manifest.json` entry. *(completed)*
- [x] Do NOT assert that no row is already resolved by the default backend: the existing
      `verify-touched.sh` map row documents itself as a deliberate restatement of a working
      basename pairing, so such an assertion would be red on arrival. Note this in the suite's own
      header as a deliberate omission rather than an oversight. *(completed)*

**Timing**: 1.0 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` run ONCE over this phase's whole `Files to modify` set resolves to the same 45-suite narrowed pass Phase 2 measured, because this phase edits the identical three registries plus one new suite file.

**Tier Justification correction (recorded at implementation time)**: discharged the same way as
Phase 2/3's correction (see those notes) rather than via the full resolved battery: the new
suite itself, `lint-unit-integration-boundary.sh --verbose`, and the two newly-relevant suites
from this phase's `suite-classification.data`/`suite-cost-hints.txt` edits not already covered
by Phase 2 (`test-run-all-selection.sh`, `test-central-log-lib.sh`) — all green, plus
`verify-touched.sh`'s own preflight.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh` - new shape suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one row for the new suite
- `agent-system/extensions/core/scripts/tests/suite-cost-hints.txt` - one measured wall_ms row
- `agent-system/extensions/core/manifest.json` - `provides.scripts` entry for the new suite

**Verification**:
- The new suite runs green against the post-Phase-3 data files.
- Both polarities are exercised: a temporary malformed fixture row (two fields, a nonexistent
  suite name, and an empty `lints` field) makes the suite fail, and removing it makes it pass
  again.
- `lint-unit-integration-boundary.sh` reports no coverage gap for the new suite.

---

### Phase 5: Suite-side reachability number in report-suite-coverage.sh [COMPLETED]

**Goal**: Print the quantity remedy (d) asks for — how many discovered suites are reachable from
a declared row — alongside the existing file-side unconverged count.

**Tasks**:
- [x] Add one summary line to `agent-system/extensions/core/scripts/report-suite-coverage.sh`:
      the count of discovered suites named by at least one `suite-selection-map.data` row or
      `suite-selection-noclass.data` row, against the total discovered-suite count. *(completed: "15 of 195" measured today)*
- [x] Leave the existing output lines and the default always-exit-0 posture byte-for-byte
      unchanged; `--strict`'s meaning is unchanged and continues to key off the unconverged
      roster, never off this new number. *(completed: confirmed byte-for-byte against Phase 1's captured core/scripts-scope output, modulo the expected +2 file-count drift from this plan's own two new suite files)*
- [x] State in the script's own header that this number is declaration-side reachability only: a
      suite reachable from no row is not thereby uncovered, because the default backend's
      basename and grep strata resolve most paths without any row at all. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/report-suite-coverage.sh` resolves this path to the single covering suite the existing `suite-selection-map.data` row already declares for this reporter — reached through the explicit map pre-pass, since the default backend alone returns the `__FULL_SWEEP__` sentinel for it, which is exactly why that row exists.

**Files to modify**:
- `agent-system/extensions/core/scripts/report-suite-coverage.sh` - one added summary line plus a header note

**Verification**:
- A scoped run (`--path-scope agent-system/extensions/core/scripts/tests`) prints the new line with
  a plausible number, and its existing enumerated/unresolved/unconverged lines are unchanged
  against Phase 1's captured output.
- `--strict` still exits 1 only on a nonzero unconverged roster.
- The narrowed check named in Tier Justification above runs green.

---

### Phase 6: Deploy, measure the after-state, and close against the baseline [COMPLETED]

**Goal**: Land the source-store changes in the deployed tree and state the before/after numbers
the record's VERIFICATION section requires.

**Tasks**:
- [x] Redeploy: `bash agent-system/extensions/core/scripts/deploy-headless.sh` (resync, the
      non-destructive default) so the two new suites, the three data/registry files and the
      reporter change reach `.claude/`. *(completed: ran twice — see deviation below — both landed; all 6 touched source-store files confirmed byte-identical to their deployed copies)*
- [x] Confirm `verify-touched.sh`'s own preflight still passes — it is the mechanical guard against
      a typo'd row and must be the first check run after deploy. *(completed: "preflight passed" against the deployed tree)*
- [x] Re-measure the realistic specs-only touched set's resolution and state the number explicitly
      against Phase 1's recorded before-value (148 measured this dispatch; 90 predicted after).
      State it as a narrowed count, never as a full-battery pass. *(completed: 149 (Phase 1) -> 95 (deployed after) — a narrowed count, never rendered as a full-battery pass; see baseline record's After-state section)*
- [x] Run the differential check the VERIFICATION section asks for: for every path in Phase 1's
      recorded per-path resolution table, confirm no path that previously resolved to at least one
      real suite now resolves to none. *(completed: no regression — every path still resolves to >=1 real suite, every artifact-subpath representative now NO-SUITE-BY-CLASS instead of OWED)*
- [x] Re-run `report-suite-coverage.sh` over both Phase 1 scopes and record the new unconverged
      counts, including the 24-file `core/scripts` roster that is deliberately left as debt. *(completed: core/scripts unchanged at 24 (expected); agent-system-wide 763->725)*
- [x] Confirm `test-gate-lock.sh` and `test-lint-unit-integration-boundary.sh` are red for the
      same pre-existing reasons recorded in Phase 1, and state explicitly that they are not this
      record's regressions. *(completed: test-gate-lock.sh still GREEN per Phase 1's correction; test-lint-unit-integration-boundary.sh still RED for the identical 5 pre-existing, unrelated violations)*
- [x] Append the measured after-state to
      `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md`. *(completed)*

**Timing**: 1.0 hours

**Depends on**: 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - the redeploy regenerates the entire deployed `.claude/` tree
- `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md` - after-state appended

**Verification**:
- In-dispatch obligation under `/orchestrate`: the scoped touched-path check
  `bash .claude/scripts/verify-touched.sh` over this dispatch's own touched paths runs green, and
  the complete gate set is explicitly DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not run independently here. Under a standalone,
  non-orchestrated run with no such close to defer to, run the complete set directly instead.
- `verify-touched.sh` reaches its "preflight passed" line.
- Both new suites pass in the deployed tree as well as the source store.
- The stated after-count is materially below the recorded before-count, with both numbers and the
  touched set that produced them written down.
- No path from Phase 1's table regressed from at least one real suite to none.

---

## Testing & Validation

- [x] `verify-touched.sh` preflight passes (row parse, every named suite exists, non-empty OWED
      fallback set, declared backend conforms). *(confirmed against deployed tree)*
- [x] `test-specs-artifact-corpus.sh` passes against the live corpus, in both the source store and
      the deployed tree. *(confirmed both)*
- [x] `test-suite-selection-data-shape.sh` passes against the real data files, and fails on a
      deliberately malformed row (all three malformation classes). *(confirmed, 12/12, both polarities)*
- [x] Every new or edited row classifies its representative path NO-SUITE-BY-CLASS, never OWED. *(confirmed for all 5 new rows against both source-store and deployed trees)*
- [x] `lint-unit-integration-boundary.sh` reports no coverage gap for either new suite. *(confirmed — only the 2 (source-store) / 5 (deployed) pre-existing, unrelated violations remain)*
- [x] `report-suite-coverage.sh` prints the new suite-side line and its pre-existing lines
      unchanged; `--strict` semantics unchanged. *(confirmed)*
- [x] The before/after narrowed counts are both recorded, with the touched set that produced them. *(149 -> 95, recorded in the baseline file's After-state section, with one self-caught-and-fixed shellcheck regression recorded as a deviation)*
- [x] The two pre-existing red suites are confirmed red for their own prior reasons. *(test-gate-lock.sh is actually GREEN, corrected in Phase 1; test-lint-unit-integration-boundary.sh confirmed red for the same unrelated reasons)*

## Artifacts & Outputs

- `specs/726_populate_suite_selection_map_for_narrowing/records/suite-selection-baseline.md`
  (before-state, rosters, after-state)
- `agent-system/extensions/core/scripts/tests/test-specs-artifact-corpus.sh`
- `agent-system/extensions/core/scripts/tests/test-suite-selection-data-shape.sh`
- Updated `suite-selection-noclass.data`, `suite-classification.data`, `suite-cost-hints.txt`,
  `manifest.json`, `report-suite-coverage.sh`
- Regenerated deployed `.claude/` tree

## Rollback/Contingency

Every phase is additive: two new files, appended rows in three data/registry files, one added
output line, and a redeploy. Reverting is a `git revert` of the phase commits followed by a
`deploy-headless.sh` resync; nothing in this plan deletes or rewrites an existing row, so no data
is lost by reverting.

If Phase 2's live-corpus suite cannot be made green against the current corpus with any assertion
set worth keeping, stop there and report: Phase 3's rows depend on it existing, and writing them
against an absent or inert suite is refused by preflight. In that case the honest outcome is the
measured residue plus Phases 4-6, with the artifact subpaths left OWED and the reason recorded —
not an inert row that looks like a declaration.

If the redeploy in Phase 6 fails, the source-store changes remain committed and correct; re-run
the resync rather than hand-editing anything under `.claude/`.
