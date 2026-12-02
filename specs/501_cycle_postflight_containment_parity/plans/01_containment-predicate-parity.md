# Implementation Plan: Task #501

- **Task**: 501 - Give the cycle-postflight containment site predicate parity and a guarded
  recovery route for a dropped path
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: 328, 430, 435, 448, 461, 472, 476, 484, 486, 570 (all settled at plan time)
- **Research Inputs**: specs/501_cycle_postflight_containment_parity/reports/01_containment-predicate-parity-and-recovery.md
- **Artifacts**: plans/01_containment-predicate-parity.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `0ab4bbdeb592ee8251679a80ea3b28400959341e` (the commit every baseline in
  this plan was measured against)

## Overview

Site 1 (the cycle-postflight containment filter in `orchestrate-cycle-postflight.sh`) tests a
candidate path with a bare `startswith` jq filter, while sites 2 and 3 run a boundary-correct,
trailing-slash-normalizing bash predicate. This plan extracts that bash predicate into one shared
library, migrates site 3 onto it, replaces site 1's jq filter with it (outcome 1), ports the
extension-manifest scope widening to site 1 (outcome 2), and corrects the standard that currently
claims all three sites already run one predicate (outcome 4). Outcome 3 (a guarded recovery route)
is ruled already-landed territory and is not implemented here — see Decisions below.

### Research Integration

The research report's four load-bearing findings were re-derived live at plan time against the
starting commit, and each is confirmed:

- Site 1's predicate is still `'[$mf[] | select(. as $p | any($fs[]; . as $f | $p == $f or ($p |
  startswith($f))) | not)]'` (`orchestrate-cycle-postflight.sh:1411-1412`) — one implementation,
  no boundary check, no trailing-slash normalization.
- `EXCURSION DROPPED` exists in exactly three files corpus-wide:
  `scripts/orchestrate-cycle-postflight.sh`, `scripts/tests/test-orchestrate-cycle-postflight.sh`,
  `context/standards/git-staging-scope.md`. The drop site itself is a single place
  (`orchestrate-cycle-postflight.sh:1470`), confirming the cited event is a site-1 event.
- The bash predicate exists at exactly two places: `git-commit-phase.sh:758` (`is_contained`,
  nested inside the Self-Check's own function body) and `git-commit-scoped.sh:685`
  (`is_contained_v10`). No shared containment-predicate library exists.
- `index-entries.json`'s entry for `standards/git-staging-scope.md` carries
  `"line_count": 1320`, and `wc -l` on that file reports exactly 1320 — so the coupled surface is
  in sync at the starting commit and this plan's own doc edit will move it.

**One correction to the research report**, found by reading both bash copies in full: sites 2 and
3 are *not* byte-equivalent in their normalization. Site 2 reduces an entry with a `while
[ "${entry%/}" != "$entry" ]` loop (so `dir//` reduces to `dir`); site 3 strips at most one
trailing slash from each side (`${1%/}`, `${entry%/}`), and additionally normalizes the candidate
path, which site 2 does not. The two therefore agree on every realistic input but are not the
same rule. Decision 3 below resolves this rather than carrying the report's "verified identical"
characterization forward.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch and no roadmap phases are required.

### Premise Re-Validation (Carried-Figure Discipline)

Each line the dispatch flagged, checked against the report and live state:

1. **Source store is the edit target.** Confirmed: `.claude-extensions.json` carries no top-level
   `source_dir`, only per-extension entries; core's resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`. Every path in this plan is a
   source-store path. Redeploy is Phase 7.
2. **"2 of 11 reported modified_files entries were dropped"** — a historical figure about a run on
   2026-11-05, not re-measurable today. Unchanged and not relied on by any criterion in this plan;
   the mechanism it evidences was re-derived directly instead (see above).
3. **Finding 3's V10 disable-switch claim.** Confirmed live: `git-commit-scoped.sh`'s V10 leaves
   `containment_scope_arr` empty on `--task` omission and on every resolution failure. The
   report's verdict (recovery was a direct `git-commit-scoped.sh` call with `--task` omitted) is
   adopted; Phase 6 records it. The "128 entries" figure for task 328's `file_scope` is historical
   and is not re-measured — no criterion depends on it.
4. **Outcome 1's "the precedent is `scripts/lib/engine-written-state-paths-lib.sh`".** Confirmed:
   that library exists and is sourced by all three sites for the allowlist. Its header conventions
   are the model Phase 1 follows.
5. **"Any state.json write goes through the mutex-guarded `state-write.sh` path".** Confirmed and
   unchanged. No phase in this plan writes `state.json` directly.
6. **Territory-edge dependency claims (#486/#430, #461/#484, #494, #435).** Confirmed settled:
   every task in this record's `dependencies` array is terminal at plan time. #486's widening is
   live at sites 2 and 3 only — re-derived by reading `git-commit-phase.sh:717-744` and by
   confirming nothing in `compute_scope_excursions` references extension/manifest splicing. The
   standard's own text still says site 1 is "deliberately NOT covered", which Phase 6 corrects.
7. **The creation-time backlog-audit scores.** Historical, unchanged, and load-bearing for nothing
   in this plan.

## Goals & Non-Goals

**Goals**:

- One shared containment predicate, boundary-correct and trailing-slash-normalizing, consumed by
  site 1 and site 3 (outcome 1).
- Site 1 carries the extension-manifest scope widening that sites 2 and 3 already carry
  (outcome 2).
- `git-staging-scope.md` describes the predicate situation truthfully and records this plan's
  rulings, including the verdict on how the cited follow-up commit reached HEAD (outcome 4).
- A fixture battery pinning: cross-site agreement, the boundary case, the newly-created-file case,
  a genuine excursion still dropped/warned, and fail-open on missing/empty/malformed `file_scope`.

**Non-Goals**:

- Outcome 3's guarded recovery route — ruled already-landed (Decision 1).
- Migrating site 2 (`git-commit-phase.sh`) onto the shared library. That file is not in this
  task's `file_scope`, and widening scope by hand is barred by the record's own Hard Constraints.
  Disclosed as a follow-up below.
- Any change to site 2's trailing-slash normalization, the shared engine-written-state allowlist,
  the derived-output-prefix splice, or site 1's detection-only/no-exit-code posture.
- Making any site fatal, or converting drop-and-warn into a refusal.

## Decisions

1. **Outcome 3 is ruled already-landed territory and is not implemented here.** The dispatch's own
   off-ramp ("if the ruling is that the two are inseparable and the recovery route is wholly
   #430's territory, record that and reduce this record to outcomes 1, 2 and 4") is taken. The
   two-step route this outcome specifies — widen via `update-task-status.sh preflight <N> implement
   <session_id> --file-scope-add='[...]'` through the mutex-guarded `state-write.sh` path, then
   commit the one path through `git-commit-scoped.sh` so the same predicate checks it — exists
   today, is documented in `git-staging-scope.md`'s "A second, mid-dispatch consumer point exists"
   section, and is mandated in `general-implementation-agent.md`'s Mechanical follow-up-commit
   trigger. The ADDED EVIDENCE recurrences are therefore an adherence gap against an existing
   mechanism, not a missing mechanism. Site 1's own analog needs nothing either:
   `commit_leftover_work()` already merges `proposed_file_scope` into the declared `file_scope`
   via `state-write.sh` *before* calling `compute_scope_excursions`, with no agent adherence
   required. Phase 6 records the ruling and makes the standard state explicitly that site 2's
   window is covered by that existing route rather than left ambiguous.
2. **The shared predicate lives in a new library, and covers sites 1 and 3 only.** The allowlist
   precedent applies: a predicate hand-copied per site is the same failure one layer down. Site 2
   is out of `file_scope`, so after this plan the corpus holds one library plus one remaining
   hand-copy at site 2 — a strictly better position than two hand-copies and a divergent jq
   filter, and the residue is disclosed rather than hidden.
3. **The library's canonical rule is site 2's normalization applied to BOTH sides.** Entry and
   candidate path are each reduced by the full `while` loop (so `dir//` and `dir/` both reduce to
   `dir`), then tested for exact match, a literal `/**`-suffix deep-glob prefix, the
   child-of-entry case, and the reverse ancestor-of-entry case. This is a superset of both
   existing bash copies' normalization and cannot disagree with either on any input where they
   currently agree. The one residual divergence from site 2 — a candidate path carrying a double
   trailing slash, which site 2 does not normalize — is unreachable from either site's real input
   (`modified_files` and `files_touched` entries are concrete file paths), and is documented in the
   library header rather than papered over.
4. **The reverse ancestor-of-entry clause is adopted at site 1 as part of parity, not dropped as a
   loosening.** Taken in isolation that clause admits a candidate that is an ancestor directory of
   a declared entry, which is marginally wider than a pure child test. Net effect at site 1 is
   still a tightening, by a wide margin: removing the bare-`startswith` over-match closes a class
   that fires on real paths, while the reverse clause is unreachable for a concrete-file candidate.
   Parity is the stated outcome, so the rule is adopted whole and the unreachability is pinned by
   a fixture rather than asserted.
5. **Outcome 2 is a data-level splice, not a library.** The extension-manifest rule is a
   derivation over paths already in hand, not a static list — `git-staging-scope.md` already
   records why it is "duplicated inline rather than factored into a shared library ... there is no
   shared list for a library to hold — only glue code". Site 1 becomes a third inline copy of that
   glue, consistent with the existing two. Deciding this explicitly rather than leaving it open:
   three copies of a ~6-line case-pattern derivation do not justify a library indirection here,
   and factoring it would also have to reach site 2, which is out of scope.
6. **The cross-site agreement fixture obtains site 2's verdict without editing site 2.** It
   `awk`-extracts the `is_contained() { ... }` block from `git-commit-phase.sh` and evaluates it
   in a subshell with `file_scope_arr` populated, guarded by an assertion that the extraction
   yielded a non-empty body — so a future rename or restructure at site 2 fails the fixture loudly
   instead of passing vacuously.
7. **The verdict on the cited follow-up commit implies no code change.** `--task` omission is the
   documented, deliberate single disable switch, and the sanctioned recovery route always supplies
   `--task` (`git-commit-phase.sh` forwards it unconditionally; the Mechanical follow-up-commit
   trigger names a `--task`-bearing call). The follow-on is therefore discharged by recording the
   verdict in the standard (Phase 6), not by arming a new refusal — arming one would make a site
   fatal, which the Hard Constraints bar.

## Measured Baselines (starting commit `0ab4bbdeb`)

Measured at plan time, held fixed as the comparison point for every criterion below. Do not
re-derive these mid-implementation and do not inherit a baseline from dispatch prose.

| Gate | Invocation | Baseline at `0ab4bbdeb` |
|------|------------|--------------------------|
| `test-orchestrate-cycle-postflight.sh` | `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` | **NOT GREEN**: exit 1, `Results: 401 passed, 13 failed` (clusters listed below) |
| `test-git-commit-scoped.sh` | `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` | **NOT GREEN**: exit 1, 92 PASS / 1 FAIL — the single FAIL is a concurrency artifact, not a durable failure (see note below) |
| Context `line_count` | `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` | **GREEN**: 604 entries, 604 exact, 0 mismatch, 0 null, 0 missing source |
| `provides.scripts` <-> `scripts/` parity | `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check` | **GREEN**: 0 missing, 0 absent, every extension exact |

The 13 pre-existing `test-orchestrate-cycle-postflight.sh` failures fall in three clusters, none
of which touches the containment predicate:

- Five of the shape `expected exit 0 / verdict=ok, got exit=0 verdict=defer` (`events.jsonl
  admission`, `fail-open`, `carve-out`, `state-file allowlist`, `case (c)`).
- Five in the `landing (A)` group (`verdict`, `landing`, `persisted_status`, the
  `LANDING-REFUSED` notice, the V1 remedy line).
- Three in the `case 997` group (the landing proof's end commit, and twice the completion commit
  body's phase/commit list).

`test-git-commit-scoped.sh`'s single FAIL is explicitly a concurrency artifact, not a predicate or
commit-path defect: `Fixture containment: this repository's own specs/events.jsonl CHANGED during
AA8/AA9/AA10`, with before/after hashes — a sibling dispatch wrote an event row mid-run. All 92
other assertions pass.

Concurrent sibling dispatches were active on this working tree throughout measurement, so some of
the 13 may likewise be a sibling's in-flight edit rather than a durable defect — which is
precisely why every criterion below is phrased baseline-relative. **Implementer obligation**:
immediately before Phase 2 and again before Phase 3, re-run the relevant suite once and record
its FAIL list; if it differs from the lists above, treat the list from that run as the operative
baseline, say so explicitly, and record an `issues.jsonl` row — never silently absorb a new
failure into "pre-existing".

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Tightening site 1 newly drops a path some task's `file_scope` matched only via the old over-match | M | M | This is the Hard Constraint's explicit intent. The boundary case is pinned by a Phase 5 fixture so the change is observable, not hoped-for. A task relying on the over-match was relying on unintended behavior. |
| The Phase 3 refactor breaks WORK (h) -> WORK (i)'s load-bearing order dependency | H | L | `excursions_json`, `modified_files_json`, `file_scope_json` and `task_dir_rel` must stay GLOBALS set unconditionally by `compute_scope_excursions`, and `excursions_json='[]'` must stay its pre-guard default. The script's own comment at the WORK (i) site documents that a functional wrap breaks it under `set -u`. Phase 3's criteria include a run of the existing order-dependency fixtures. |
| Sourcing a new library introduces a new failure mode at a site that must fail open | H | L | The library implements no fallback; each call site keeps its own fail-open posture, exactly as `engine-written-state-paths-lib.sh` does. Site 1 keeps its `length > 0` guard and its `'[]'` default; a sourcing failure must leave the site admitting at least what it admits today. Phase 3 pins missing/empty/malformed `file_scope` fail-open. |
| Phase 1's new library file is untracked, so `sync-manifest-scripts.sh --check` stays green until the commit lands and then goes red | M | H | `provides.scripts` registration in core's `manifest.json` is declared and performed in Phase 1 itself, in the same commit as the library. Site 2's extension-manifest widening admits that `manifest.json` automatically, since the phase also touches a path under the same extension's `scripts/` tree. |
| The Phase 6 doc edit moves `git-staging-scope.md`'s `line_count` and turns a currently-green gate red | M | H | `index-entries.json` is declared in Phase 6's own `Files to modify` and reconciled in that same phase via `generate-context-line-counts.sh --write`. |
| A concurrent sibling edits a file this plan touches | M | M | Seven sibling tasks are dispatched this cycle; none declares any path in this plan's `file_scope`. Re-read every file immediately before editing, stage explicit file lists only, never a directory or glob pathspec, and never `git-snapshot.sh` in its reverting default mode. |
| The Phase 5 extraction of site 2's predicate text breaks on a future restructure | L | M | The fixture asserts a non-empty extracted body before using it, so a restructure fails loudly rather than passing vacuously. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 3 |
| 4 | 5 | 4 |
| 5 | 6 | 2, 5 |
| 6 | 7 | 6 |

Phases within the same wave can execute in parallel.

### Phase 1: Shared Containment-Predicate Library and Its Own Suite [COMPLETED]

**Goal**: One sourceable, boundary-correct containment predicate exists, with its own test suite
and its `provides.scripts` registration, consumed by nothing yet.

**Tasks**:

- [x] Re-read `git-commit-phase.sh`'s `is_contained()` and `git-commit-scoped.sh`'s
      `is_contained_v10()` in full immediately before writing, to transcribe the rule rather than
      reconstruct it from this plan's prose. *(completed)*
- [x] Create `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh` exporting one
      function that takes a candidate path and the NAME of a bash array holding the scope entries
      (a nameref parameter, so both sites keep their own differently-named arrays). Implement
      Decision 3's rule: full trailing-slash reduction of both sides, then exact match, literal
      `/**`-suffix deep-glob prefix (base, children, every descendant), child-of-entry, and
      ancestor-of-entry. *(completed)*
- [x] Write the header on `engine-written-state-paths-lib.sh`'s model: the contract statement, the
      "sourced, never executed" rule, an explicit statement that the library implements NO
      fallback and that fail-open posture belongs to each call site, the enumerated consumer list,
      and the one documented divergence from site 2 (a double-trailing-slash candidate path, noted
      as unreachable from either site's real input). *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-containment-predicate-lib.sh`
      covering, at minimum: exact match; `dir/` and `dir//` entries against `dir/x.sh`; the
      `scripts` vs `scripts-archive/x.sh` boundary case (must be OUT); a newly-created file under
      a declared directory entry (must be IN); a `dir/**` entry against the base, a child, and a
      deep descendant; the ancestor-of-entry direction; and a genuinely unrelated path (OUT).
      *(completed: 14 of 14 cases pass)*
- [x] Register both new paths in `agent-system/extensions/core/manifest.json`'s `provides.scripts`,
      in the same commit as the files themselves. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set covers it — one selector call over that set returns a mixed
output (the sentinel for the two paths that do not exist yet, so the sentinel is not claimed,
plus the real suites the manifest edit maps to): test-backlog-prompt-filter.sh
test-batch-gate-pending-marker.sh test-common-lib.sh test-deploy-propagation.sh
test-deploy-verify-overlap.sh test-double-loading-check.sh test-gate3-parallel-equivalence.sh
test-gate3-strict-equivalence.sh test-gate8-expected-new-distinction.sh
test-gate8-suite-selection.sh test-gate-cache-equivalence.sh test-gate-lock-host-scope.sh
test-gate-lock.sh test-git-commit-phase.sh test-index-entries-schema.sh
test-install-uninstall-extension.sh test-lint-agent-contracts.sh
test-lint-branch-gated-sections.sh test-lint-task-lookup-adoption.sh
test-lint-test-root-resolution.sh test-manifest-scripts-sync.sh test-mcp-merge-target.sh
test-orchestrate-cycle-postflight.sh test-plan-file-scope-harvest.sh
test-return-meta-status-vocabulary.sh test-roadmap-command-registration.sh
test-routing-resolution.sh test-run-all-failure-reporting.sh test-run-all-parallel.sh
test-run-all-selection.sh test-run-all-shared-fixture.sh test-run-task-observers.sh
test-script-inventory.sh test-skill-base-lifecycle.sh test-source-store-path-lib.sh
test-validate-artifact.sh test-validate-no-python-state-write.sh test-validate-return-meta.sh
test-verify-deploy-gate-selection.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh` - new: the shared
  predicate
- `agent-system/extensions/core/scripts/tests/test-containment-predicate-lib.sh` - new: its suite
- `agent-system/extensions/core/manifest.json` - register both new scripts in `provides.scripts`

**Verification**:

- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-containment-predicate-lib.sh`
  exits 0 with zero FAIL lines (a brand-new suite; absolute, not baseline-relative).
- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/sync-manifest-scripts.sh --check`
  reports 0 missing and 0 absent, matching its measured green baseline. Run this AFTER the commit
  that adds the files, since it enumerates via `git ls-files` and cannot see an untracked file.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the three declared paths>` exits 0,
  or reports only failures present in the recorded baseline.
- Deployed-vs-source drift gates 3, 5 and 13 are NOT asserted here; they are deferred by name to
  Phase 7, which performs the redeploy.

---

### Phase 2: Migrate Site 3 Onto the Shared Library [COMPLETED]

**Goal**: `git-commit-scoped.sh`'s V10 containment test delegates to the shared library, removing
one hand-copy without changing V10's behavior on any realistic input.

**Tasks**:

- [x] Re-read `git-commit-scoped.sh`'s V10 block and `is_contained_v10()` immediately before
      editing. *(completed)*
- [x] Source the new library alongside the script's existing library sourcing, with the same
      fail-open shape the script already uses for `engine-written-state-paths-lib.sh`: a sourcing
      failure must leave V10 at least as permissive as it is today, never more restrictive and
      never fatal. *(completed)*
- [x] Replace `is_contained_v10()`'s body with a call into the shared function over
      `containment_scope_arr`, keeping the function name and its single-argument signature so no
      V10 call site changes. *(completed)*
- [x] Keep the `containment_scope_arr`-empty disable switch, the deployed-tree `.claude/` strip,
      and V10's drop-and-warn/exit-7 posture exactly as they are. *(completed: unchanged)*
- [x] Add a fixture to `test-git-commit-scoped.sh` pinning the boundary case at site 3 (a declared
      entry that is a string prefix of a non-child sibling path is NOT admitted) and one pinning
      that a sourcing failure of the library does not make V10 refuse. *(completed: Z20, Z21)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set covers it — one selector call over that set returns exactly the
commit-path one-hop dependent set this signature-preserving body swap can reach:
test-claude-refresh-matcher.sh test-commit-source-store-path.sh test-generate-task-order.sh
test-git-commit-phase.sh test-git-commit-scoped.sh test-guard-destructive-git.sh
test-guard-git-push.sh test-handoff-dispatch-identity.sh
test-lint-directory-pathspec-boundary.sh test-lint-scoped-commit-boundary.sh
test-orchestrate-conclusion-aggregate.sh test-orchestrate-conclusion-roadmap.sh
test-orchestrate-context-growth.sh test-orchestrate-cycle-plan.sh
test-orchestrate-cycle-postflight.sh test-orchestrate-record-decision.sh
test-orchestrate-recover-message-findings.sh test-orchestrate-retract-blocked-phase.sh
test-orchestrate-unwind-dispatch.sh test-redeploy-checkpoint-promotion.sh
test-scope-excursion-record-lib.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - V10's `is_contained_v10()`
  delegates to the shared library; sourcing added with the script's existing fail-open shape
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` - boundary-case and
  library-sourcing-failure fixtures

**Verification**:

- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh`
  reports no FAIL outside its recorded baseline (the single `Fixture containment: ...
  specs/events.jsonl CHANGED` concurrency artifact). Phrased baseline-relative deliberately: the
  suite exits 1 at `0ab4bbdeb`. Every assertion other than that one fixture-containment row must
  pass, and the new fixtures this phase adds must pass absolutely.
- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-git-commit-phase.sh`
  reports no FAIL that is not in a baseline recorded for it immediately before this phase's edits.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two declared paths>` reports no
  failure absent from the baseline recorded for that same invocation before the edits.
- Deployed-vs-source drift gates 3, 5 and 13 are deferred by name to Phase 7.

---

### Phase 3: Predicate Parity at Site 1 [COMPLETED]

**Goal**: `compute_scope_excursions` classifies a candidate path with the shared library instead
of the bare-`startswith` jq filter, tightening the over-match and gaining trailing-slash
normalization, with every fail-open and order-dependency property preserved.

**Tasks**:

- [x] Re-read `compute_scope_excursions` in full (its three existing scope splices, the
      `length > 0` guard, and the `excursions_json='[]'` default) immediately before editing.
      *(completed)*
- [x] Source the shared library near the script's existing library sourcing, with the same
      fail-open shape the engine-written-state splice already uses. *(completed)*
- [x] Replace the single jq excursion filter with a bash loop over `modified_files_json`'s entries
      that calls the shared predicate against `effective_file_scope_json` read into a bash array,
      re-serializing the non-members into `excursions_json`. *(completed)*
- [x] Preserve, explicitly and verifiably: `meta_file`, `modified_files_json`, `file_scope_json`,
      `task_dir_rel` and `excursions_json` remain GLOBALS with no `local`; `excursions_json='[]'`
      remains the pre-guard default; the `length > 0` guard still decides whether the check runs
      at all; the `quiet` argument still suppresses exactly the three diagnostic lines and nothing
      else; and the ADVISORY line keeps its detection-only, no-exit-code wording. *(completed:
      verified by grep -- all excursions_json/effective_file_scope_json readers/writers stay
      inside compute_scope_excursions)*
- [x] If the library cannot be sourced, fall back to a path that admits at least what today's
      filter admits — never to a narrower classification and never to an abort. *(completed: falls
      back to the exact prior jq filter)*
- [x] Add fixtures to `test-orchestrate-cycle-postflight.sh` for: a genuine out-of-territory path
      still producing an `EXCURSION DROPPED` line, still being absent from the resulting commit,
      and still being left on disk; and fail-open for each of a task missing from `state.json`, an
      empty `file_scope`, and a malformed `file_scope` (a non-array value, and an array with a
      non-string member). *(completed: 7 new fixtures, all passing; a deliberate malformed-scope
      type guard was added inside compute_scope_excursions, since the pre-existing length>0 guard
      alone passes for a non-array JSON value too -- see the function's own updated header
      comment)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set covers it — one selector call over that set returns exactly the
cycle-engine one-hop dependent set a change confined to this one function can reach:
test-commit-attribution-lib.sh test-corroborate-phase-counts.sh test-deploy-baseline-lib.sh
test-force-phases.sh test-gate-out-derived-staleness.sh test-git-commit-scoped.sh
test-handoff-dispatch-identity.sh test-handoff-reader-parity.sh
test-lint-deliberate-break-residue.sh test-lint-json-channel-discipline.sh
test-orchestrate-context-growth.sh test-orchestrate-cycle-plan.sh
test-orchestrate-cycle-postflight.sh test-orchestrate-recover-message-findings.sh
test-run-task-observers.sh test-skill-base-lifecycle.sh test-stall-reprompt-wiring.sh.

**Scope Hypothesis**: this phase expects to touch exactly one function
(`compute_scope_excursions`) in `orchestrate-cycle-postflight.sh`, leaving WORK (i)'s drop loop
and `commit_leftover_work()` untouched because both consume `excursions_json` rather than
recomputing it. Confirm by grepping for every reader of `excursions_json` and
`effective_file_scope_json` after the edit and checking that the only changed reader is inside
`compute_scope_excursions` itself; if a second site turns out to need editing, record it rather
than silently widening the phase.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` -
  `compute_scope_excursions` calls the shared predicate; library sourcing added
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` -
  excursion-still-dropped and three fail-open fixtures

**Verification**:

- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
  reports **no FAIL outside the operative baseline list** (the 10 recorded above, or the list from
  this phase's own pre-edit re-run if it differs — see the Measured Baselines obligation). This is
  phrased baseline-relative deliberately: the suite is not green at `0ab4bbdeb`.
- The new fixtures themselves PASS absolutely — each is new, so a FAIL in one is this task's own.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two declared paths>` reports no
  failure absent from the pre-edit baseline for that same invocation.
- Deployed-vs-source drift gates 3, 5 and 13 are deferred by name to Phase 7.

---

### Phase 4: Port the Extension-Manifest Widening to Site 1 [COMPLETED]

**Goal**: Site 1 admits a touched extension's own `manifest.json` whenever this cycle's
`modified_files` also names a path under that same extension's `scripts/` tree, matching sites 2
and 3.

**Tasks**:

- [x] Re-read `git-commit-phase.sh:717-744` immediately before editing, and transcribe its
      matching rule verbatim: full relative path under `scripts/` (not basename),
      `scripts/deprecated/*` excluded, extension prefix taken from the matching entry itself and
      never a hardcoded path-root literal. *(completed)*
- [x] Add a fourth splice into `compute_scope_excursions`'s construction of
      `effective_file_scope_json`, beside the own-task-directory, derived-output-prefix and
      engine-written-state splices, deriving the manifest member from `modified_files_json`.
      *(completed)*
- [x] Keep the splice local to the comparison: never written back to `state.json`'s declared
      `file_scope`, so the batch-admission gate's conflict-detection input is untouched.
      *(completed: a local bash array + JSON splice over effective_file_scope_json only)*
- [x] Keep it structurally fail-open: a pure string derivation over entries already in hand, with
      no filesystem, git or network lookup, so an entry matching nothing contributes nothing.
      *(completed)*
- [x] Add fixtures to `test-orchestrate-cycle-postflight.sh`: a cycle whose `modified_files` names
      an extension `scripts/` path plus that extension's `manifest.json` admits the manifest (no
      `EXCURSION DROPPED`, present in the commit); a `scripts/deprecated/` path does NOT admit it;
      and a `manifest.json` with no sibling `scripts/` path in the same `modified_files` is still
      dropped. *(completed: 4 new fixtures, all passing)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set covers it — the edit is a data-level splice confined to
`compute_scope_excursions`'s scope-array construction with no signature or cross-module surface,
and one selector call over that set returns: test-commit-attribution-lib.sh
test-corroborate-phase-counts.sh test-deploy-baseline-lib.sh test-force-phases.sh
test-gate-out-derived-staleness.sh test-git-commit-scoped.sh test-handoff-dispatch-identity.sh
test-handoff-reader-parity.sh test-lint-deliberate-break-residue.sh
test-lint-json-channel-discipline.sh test-orchestrate-context-growth.sh
test-orchestrate-cycle-plan.sh test-orchestrate-cycle-postflight.sh
test-orchestrate-recover-message-findings.sh test-run-task-observers.sh
test-skill-base-lifecycle.sh test-stall-reprompt-wiring.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - fourth scope splice in
  `compute_scope_excursions`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - three
  extension-manifest widening fixtures

**Verification**:

- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
  reports no FAIL outside the operative baseline list; the three new fixtures PASS absolutely.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two declared paths>` reports no
  failure absent from the pre-edit baseline for that same invocation.
- Deployed-vs-source drift gates 3, 5 and 13 are deferred by name to Phase 7.

---

### Phase 5: Cross-Site Agreement Battery [COMPLETED]

**Goal**: A fixture in `test-orchestrate-cycle-postflight.sh` proves site 1 and site 2 return the
same verdict over one shared battery of (declaration, candidate path) pairs, including every case
the record's Acceptance section names.

**Tasks**:

- [x] Define the battery once, as data, in `test-orchestrate-cycle-postflight.sh`: exact match;
      `a/b/tests/` (trailing slash) vs `a/b/tests/x.sh` (IN); `a/b//` vs `a/b/x.sh` (IN);
      `a/b/scripts` vs `a/b/scripts-archive/x.sh` (OUT — the boundary case a string prefix of a
      non-child sibling); `a/b/` vs `a/b/newly-created.sh` (IN — a newly created file under a
      declared parent); `a/b/**` vs `a/b`, `a/b/x.sh`, `a/b/c/d/x.sh` (all IN) and `a/b-other/x.sh`
      (OUT); `a/b/c.sh` vs candidate `a/b` (the ancestor-of-entry direction); and an unrelated path
      (OUT). *(completed: 11 battery rows via assert_battery_row, all PASS)*
- [x] Obtain site 1's verdict by driving the real `compute_scope_excursions` path end to end, not
      by re-implementing its logic in the fixture. *(completed: site1_verdict drives a full
      run_sut dispatch fixture per row)*
- [x] Obtain site 2's verdict by `awk`-extracting the `is_contained() { ... }` block from
      `git-commit-phase.sh` and evaluating it in a subshell with `file_scope_arr` populated from
      the battery's declaration. Assert FIRST that the extracted body is non-empty and contains
      the expected loop, so a future rename or restructure at site 2 fails this fixture loudly
      rather than passing vacuously. *(completed: extraction guard verified to fail loudly by
      manually pointing the awk pattern at a nonexistent function name during implementation --
      0 lines extracted, which the guard's `[ -n "$SITE2_BODY" ]` check correctly rejects)*
- [x] Assert verdict equality per battery row, reporting the row's declaration, candidate and the
      two verdicts on any mismatch. *(completed)*
- [x] Record, in the fixture's own comment, the one documented divergence Decision 3 names (a
      double-trailing-slash candidate path) and why it is unreachable, so a reader does not mistake
      its absence from the battery for an oversight. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set covers it — it adds only test code to one suite file with no
production surface touched, and one selector call over that set returns:
test-corroborate-phase-counts.sh test-handoff-dispatch-identity.sh
test-lint-deliberate-break-residue.sh test-orchestrate-context-growth.sh
test-orchestrate-cycle-plan.sh test-orchestrate-cycle-postflight.sh
test-orchestrate-recover-message-findings.sh test-stall-reprompt-wiring.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - the shared
  cross-site agreement battery and its extraction guard

**Verification**:

- Every battery row PASSES, absolutely — these fixtures are new.
- The extraction guard is confirmed to fail loudly: temporarily point the extraction at a
  non-existent function name, observe a FAIL rather than a vacuous pass, then restore.
- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh`
  reports no FAIL outside the operative baseline list.
- Deployed-vs-source drift gates 3, 5 and 13 are deferred by name to Phase 7.

---

### Phase 6: The Standard Stops Misdescribing Itself [COMPLETED]

**Goal**: `git-staging-scope.md` states the predicate situation accurately, records this plan's
rulings and the follow-up-commit verdict, and its coupled `line_count` entry is reconciled in the
same phase.

**Tasks**:

- [x] Re-read the "Three Containment sites, not one", "A fourth per-site widening", and "A second,
      mid-dispatch consumer point exists" sections immediately before editing. *(completed)*
- [x] Replace the opening claim that "the same Containment predicate ... is now checked at three
      independent sites" with an accurate statement: the three sites test the same containment
      INTENT; sites 1 and 3 share one library function
      (`scripts/lib/containment-predicate-lib.sh`), and site 2 carries an independent,
      behaviorally-equivalent implementation of the same rule, with its migration to the library
      an open, separately-scoped item. *(completed)*
- [x] Correct the "fourth per-site widening" paragraph's sentence saying site 1 is "deliberately
      NOT covered" — site 1 carries the extension-manifest widening after Phase 4, so that
      sentence is wrong the moment this plan lands, and must be corrected in this same edit.
      *(completed: heading and body both corrected)*
- [x] Add a one-line cross-reference from the "Three Containment sites, not one" section to the
      "A second, mid-dispatch consumer point exists" section, so a reader of the three-sites
      overview reaches the recovery route without reading further down the document. *(completed)*
- [x] State the recovery-route ruling explicitly: the sanctioned route for landing a path the
      predicate correctly dropped is the mid-dispatch widening call through `state-write.sh`
      followed by a `--task`-bearing scoped commit, so the recovery commit is checked by the same
      predicate that dropped the path; this covers site 2's window rather than leaving it
      ambiguous; and site 1's own analog is `commit_leftover_work()`'s automatic
      `proposed_file_scope` merge ahead of its excursion check. *(completed: new paragraph added)*
- [x] Record the follow-up-commit verdict: a direct `git-commit-scoped.sh` invocation with `--task`
      omitted leaves `containment_scope_arr` empty, which is the documented single disable switch,
      so such a commit is unchecked by design; the sanctioned route always supplies `--task`.
      *(completed, in the same new paragraph)*
- [x] Record the one documented divergence Decision 3 names, and the boundary-correctness and
      trailing-slash-normalization properties the shared rule now guarantees. *(completed: new
      paragraph after the three-sites numbered list)*
- [x] Write every amendment as a current-state statement. No `previously`, `no longer`, `used to`,
      `formerly`, `supersedes`, or any other phrasing relative to an unstated past, and no task
      numbers — `agent-system/**` is covered by both
      `rules/no-record-versioning-in-deliverables.md` and
      `rules/no-task-references-in-deliverables.md`. Name the widening, the library and the
      recovery route by their own durable names, never by a record number. *(completed: verified
      via check-record-versioning.sh and check-task-references.sh against the deployed copy --
      0 BLOCKING findings and 0 task-reference occurrences on every line this phase added; a
      stray "used to be" phrase introduced mid-edit was caught by the same check and corrected
      before this row was checked off)*
- [x] Reconcile the coupled surface: run
      `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`
      and confirm the only changed `line_count` is the one for `standards/git-staging-scope.md`,
      reverting any unrelated entry the sweep touches. *(completed: 604 entries, 604 exact after
      write; `git diff` confirms exactly one changed line_count, 1320 -> 1361)*

**Timing**: 1.5 hours

**Depends on**: 2, 5

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's whole declared path set covers it — one selector call over that set returns real suites
with no sentinel, covering the index entry and the standard's reachability:
test-context-reachability.sh test-deploy-orphans.sh test-git-commit-phase.sh
test-index-entries-schema.sh test-install-uninstall-extension.sh test-manifest-scripts-sync.sh
test-roadmap-command-registration.sh test-todo-move-pair-staging.sh.

**Files to modify**:

- `agent-system/extensions/core/context/standards/git-staging-scope.md` - the three-sites section,
  the fourth-widening paragraph, the recovery-route cross-reference and ruling, the follow-up
  commit verdict
- `agent-system/extensions/core/index-entries.json` - the coupled `line_count` for
  `standards/git-staging-scope.md`, moved by the edit above and reconciled in this same phase

**Verification**:

- `REPO_ROOT=<repo> bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check`
  exits 0 reporting 0 numeric mismatch, 0 null and 0 missing source — absolute, because this gate
  is green at `0ab4bbdeb` (604 entries, 604 exact) and this phase owns the only change to it. The
  total entry count may legitimately differ if a sibling adds a context file; the three
  zero-assertions are the operative criterion.
- `git diff -- agent-system/extensions/core/index-entries.json` shows exactly one changed
  `line_count` value.
- `grep -nEi 'previously|no longer|used to|formerly|supersed|withdrawn' ` over the diff of
  `git-staging-scope.md` returns nothing introduced by this phase, and
  `bash agent-system/extensions/core/scripts/check-task-references.sh agent-system/extensions/core/context/standards/git-staging-scope.md`
  exits 0.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two declared paths>` reports no
  failure absent from the pre-edit baseline for that same invocation.
- Deployed-vs-source drift gates 3, 5 and 13 are deferred by name to Phase 7: this phase's
  source-store edits are correct-but-undeployed until that redeploy runs, so no absolute clean
  pass on those gates is asserted here.

---

### Phase 7: Redeploy and Close Out [COMPLETED]

**Goal**: The deployed `.claude/` tree carries every source-store change, and the task's
verification obligation is discharged or explicitly deferred to the orchestration close.

**Tasks**:

- [x] Re-read `.claude-extensions.json` and confirm core's resolved `source_dir` is still the tree
      this plan edited. *(completed: resolves to
      /home/benjamin/.config/nvim/agent-system/extensions/core)*
- [x] Run the deploy: `bash agent-system/extensions/core/scripts/deploy-headless.sh` (whole-tree
      regeneration — hence the `__WHOLE_TREE__` declaration below). *(completed: first run landed
      with a shellcheck SC2034 verify-red finding in Phase 5's new fixture; fixed with an inline
      disable comment and committed, then re-run -- RESULT=landed_verify_clean, 42 checks, 0
      failures)*
- [x] Confirm the deployed copies of the five edited/created source files match their sources.
      *(completed: all nine declared file_scope paths diffed byte-identical against their
      deployed counterparts, except manifest.json and index-entries.json which deploy to
      different paths by design -- manifest.json confirmed identical at
      .claude/extensions/core/manifest.json; index-entries.json has no verbatim deployed
      counterpart, its effect is verified instead via generate-context-line-counts.sh --check,
      604/604 exact)*
- [x] Run the scoped touched-path check over every path this task touched and record the result.
      *(completed: 75 passed, 1 EXPECTED failure (test-gate-cache-equivalence.sh, a pre-existing,
      separately-tracked flake), 0 NEW failures)*
- [x] Record the two disclosed follow-ups in the task summary so neither is lost: (a) migrate site
      2 (`git-commit-phase.sh`) onto the shared predicate library, the one remaining hand-copy;
      (b) close the adherence gap on the mandatory follow-up-commit trigger, by auditing a drop
      recorded in a task's `issues.jsonl` against whether that path ever reached a later commit or
      a widened `file_scope`. Neither is implemented here; both are outside this task's
      `file_scope`. *(completed: recorded in the implementation summary's Follow-ups section)*

**Timing**: 1 hour

**Depends on**: 6

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - whole-tree regeneration via the deploy script
- `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh` - verified deployed
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - verified deployed
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` - verified deployed
- `agent-system/extensions/core/context/standards/git-staging-scope.md` - verified deployed

**Verification**:

- `bash .claude/scripts/verify-touched.sh <every path this task touched>` exits 0, or reports only
  failures present in the operative baseline recorded in this plan.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 <repo_root>` — the deployed-vs-source
  drift gates every earlier phase deferred by name to this one — passes, with `<repo_root>` the
  directory containing `.claude-extensions.json`, never core's `source_dir`.
- Under `/orchestrate`, the complete gate set is **deferred to the orchestration close** (the
  once-per-invocation batch gate stage), which is where this `full` tier's ceiling is discharged;
  this phase does not invoke the full battery independently. On a standalone, non-orchestrated run
  there is no close to defer to, and `bash .claude/scripts/verify-deploy.sh` runs here in full.

---

## Testing & Validation

- [ ] Site 1 and site 2 agree on every row of the shared battery, including the trailing-slash
      directory entry, the string-prefix-of-a-non-child-sibling boundary case, and a newly created
      file under a declared parent directory.
- [ ] A genuinely out-of-territory path is still dropped, still warned (`EXCURSION DROPPED`), still
      absent from the cycle commit, and still left on disk.
- [ ] Fail-open holds at site 1 for a missing, an empty, and a malformed `file_scope`.
- [ ] Site 1 admits a touched extension's `manifest.json` under the same rule sites 2 and 3 use,
      and does not admit it for a `scripts/deprecated/` path or without a sibling `scripts/` path.
- [ ] `test-git-commit-scoped.sh` introduces no FAIL outside its recorded baseline.
- [ ] `test-orchestrate-cycle-postflight.sh` introduces no FAIL outside the operative baseline.
- [ ] `generate-context-line-counts.sh --check` and `sync-manifest-scripts.sh --check` both match
      their green baselines.
- [ ] `git-staging-scope.md` carries no new record-versioning language and no task-number
      reference.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-containment-predicate-lib.sh` (new)
- Edits to `orchestrate-cycle-postflight.sh`, `git-commit-scoped.sh`, their two suites,
  `git-staging-scope.md`, `manifest.json`, `index-entries.json`
- A regenerated deployed `.claude/` tree
- A task summary recording: the two disclosed follow-ups, the follow-up-commit verdict, and the
  operative test baseline actually observed during implementation

## Reasoned Exclusions

- **Outcome 3's recovery route** — ruled already-landed (Decision 1). Recorded in the standard
  rather than rebuilt.
- **Site 2's migration onto the shared library** — `git-commit-phase.sh` is not in this task's
  `file_scope`, and widening scope by hand is barred by the record's Hard Constraints. Disclosed
  as a follow-up in Phase 7.
- **The adherence gap on the mandatory follow-up-commit trigger** — a different mechanism
  (detecting that a documented protocol step was skipped) from this record's outcomes, and the
  file that would carry it (`general-implementation-agent.md`) is out of `file_scope`. Disclosed
  as a follow-up in Phase 7.
- **Arming a refusal or a warning when `git-commit-scoped.sh` is called without `--task`** — the
  omission is the documented, deliberate disable switch, and the Hard Constraints bar making any
  site fatal. The verdict is recorded instead (Decision 7).
- **Factoring the extension-manifest derivation into a library** — decided against (Decision 5):
  it is glue, not a list, and factoring it would have to reach site 2, which is out of scope.

## Rollback/Contingency

Each phase commits independently through `git-commit-scoped.sh`, so reverting is a per-phase
`git revert` of that phase's own commit, newest first. Phases 2, 3 and 4 are the only ones with
runtime behavior change; each is a self-contained edit to one function whose signature and
fail-open posture are unchanged, so reverting any one of them restores the prior classification
without touching the others. If the Phase 3 refactor cannot preserve the WORK (h) -> WORK (i)
order dependency, stop and record it rather than relaxing the dependency: the correct contingency
is to keep the jq filter's structure and replace only its predicate expression with a
boundary-correct jq equivalent, accepting a second expression of the shared rule and recording
that divergence explicitly. Before any intentional rollback, snapshot with
`bash .claude/scripts/git-snapshot.sh 501`; never use the reverting default form as a routine
checkpoint.
