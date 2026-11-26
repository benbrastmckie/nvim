# Research Report: Task #726

**Task**: 726 - Populate the suite-selection map and no-suite class rows so touched-path verification actually narrows
**Started**: 2026-11-26T20:08Z
**Completed**: 2026-11-26T20:40Z
**Effort**: ~1 session (research)
**Dependencies**: None blocking; territory edges to #650 (closed), #696 (closed), #599 (researching, concurrent)
**Sources/Inputs**: Codebase (scripts/lib/suite-selection-lib.sh, suite-resolver-lib.sh, unmapped-fallback-lib.sh, verify-touched.sh, report-suite-coverage.sh), the two live data files, archived task #650's plan/summary, task #696's completion_summary, live mechanical probes of the resolver via direct function calls, live `git diff`/`git status` measurement of the current touched-path set
**Artifacts**: - specs/726_populate_suite_selection_map_for_narrowing/reports/01_populate-suite-selection-map.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The default resolver backend (`suite_selection_select` in `suite-selection-lib.sh`) already
  performs exactly the pairing deliverable (b) asked about: strict `test-<thing>.sh` /
  `test-<thing>-lib.sh` basename pairing (stratum a) **plus** a grep-based "any suite that
  textually references this basename" lookup (stratum b). Bulk-populating `map.data` for
  `scripts/` and `scripts/lib/` would mostly restate pairings the default backend already finds —
  confirmed by direct measurement, not assumption. Only genuine mismatches (new files with no
  suite landed yet, renamed files, data files with no `test-` counterpart) belong as explicit
  rows, which is exactly the pattern the existing 7 rows already follow.
- Deliverable (a)'s premise needs a correction before authoring: the grep stratum (b) already
  intercepts `specs/state.json` (83 suites), `specs/TODO.md` (21 suites), `specs/ROADMAP.md` (9
  suites), `.return-meta.json` (20 suites), `issues.jsonl` (10 suites) and `metrics.jsonl` (4
  suites) **before** a path ever reaches `suite-selection-noclass.data` — a noclass row for any
  of these six recurring basenames would never be consulted under the current resolver's
  first-resolved-wins order, because `suite_resolver_resolve` only escalates a path to the
  classifier when the default backend leaves it `UNRESOLVED`. The rows with real, measured effect
  are the **per-task-unique-slug** artifact paths: `reports/*`, `plans/*`, `summaries/*`,
  `handoffs/*` are confirmed genuinely `UNRESOLVED` today.
- One of those six "already resolved" cases is a demonstrated false-positive, not legitimate
  coverage: a generic artifact name (`01_foo.md`) resolves to `test-orchestrate-batch-gate.sh`
  solely because that suite's own fixture happens to contain the literal string `01_foo.md` —
  the suite's PASS/FAIL is not actually sensitive to a real file by that name. This is the same
  "per-fixture" hazard `suite-selection-noclass.data`'s own header already warns against for
  class rows; the grep stratum has no equivalent guard.
- Measured today (2026-11-26, this session): 192 discovered suites (not the dispatch's stale
  184), `map.data` 7 rows / `noclass.data` 2 rows (unchanged), the `free` cost-class currently
  resolves to 101 suites (not 156 — 156 is `suite-cost-hints.txt`'s total row count, a different
  and larger population than the `free` bucket within it), and the live touched-path set for
  this very session is 341 paths (284 `specs/`, 55 `agent-system/`) — wider than the dispatch's
  own stale 2026-11-25 measurement of ~100, confirming the input-width problem is still growing,
  not stable.
- `report-suite-coverage.sh` already prints a coverage number
  (`"N file(s) enumerated, M unresolved by suite/map, K with no suite, no map row, and no class
  row... unconverged count: K"`), which functionally satisfies deliverable (d)'s intent today;
  no code change is required there. Running it over a large scope (whole `specs/`, ~12.6k files)
  is itself slow (120s timeout observed) because of the per-path grep stratum cost — a scope
  caveat for whoever runs it, not a defect in this record's remit.
- A genuine, previously unflagged coverage gap: `agent-system/extensions/*/commands/*.md`
  (slash-command docs) resolve via neither stratum, yet at least six corpus-scanning lint
  suites (`test-lint-branch-gated-sections.sh`, `test-lint-dead-command-recommendations.sh`,
  `test-lint-task-lookup-adoption.sh`, `test-lint-scoped-commit-boundary.sh`,
  `test-lint-state-writer-boundary.sh`, `test-lint-roadmap-batch-proposals.sh`) read that
  directory as part of their own corpus scan — the exact shape `noclass.data`'s existing
  `agents/*.md` row already covers for a sibling directory. Recommend this as a fourth, concrete
  noclass row alongside the dispatch's three named remedies.
- Task #696 (cited by the dispatch as "not_started", owning the shared `suite-selection-lib.sh`
  surface) is now **completed**; its own completion summary confirms it narrowed the batch-gate's
  verify-deploy invocation via a direct `--only-gate 10` call, never through
  `suite_selection_select`, and touched neither `suite-selection-lib.sh` nor either data file.
  The feared serializing dependency edge between #696 and this record never materialized and can
  be dropped from the plan's territory section.
- No suite today validates the two **real, checked-in** data files' own shape (every row has
  exactly 3 TAB fields; every named suite/lint exists on disk) — every existing test
  (`test-suite-resolver-lib.sh`, `test-unmapped-fallback-lib.sh`, `test-verify-touched.sh`) uses
  synthetic sandbox fixtures. `verify-touched.sh`'s own preflight performs this check at runtime,
  but no suite asserts it statically against the live files, which is exactly the coverage the
  dispatch's VERIFICATION section asks to confirm or extend.

## Context & Scope

This is the unfinished "data half" of the touched-path verification mechanism task #650 built.
#650's own mechanism (resolver, fallback classifier, scope declaration, entry point) is correct
and out of scope for this record; only `scripts/tests/suite-selection-map.data` and
`scripts/tests/suite-selection-noclass.data` (plus, if deliverable (c) is adopted,
`UNMAPPED_FALLBACK_COST_CLASS`'s default, and if deliverable (d) is adopted, a reporting tweak to
`scripts/report-suite-coverage.sh`) are in scope. The research task was to confirm the dispatch's
four numbered remedies against the mechanism's actual, current behavior (not against the
dispatch's own prose, which carries measurements a day old) and to design the specific rows and
decisions a planning phase can execute directly.

## Findings

### Codebase Patterns

**Default backend already does basename pairing (answers deliverable (b)'s prerequisite).**
`_ssl_resolve_one` in `scripts/lib/suite-selection-lib.sh` (lines 289-344) resolves three strata
per touched path, in order:
- Stratum 0 (self-identity): the touched path IS itself a discovered `test-*.sh` suite.
- Stratum (a): strict pairing — `test-<basename>` and, for a `.sh` file, `test-<noext>-lib.sh`.
- Stratum (b): `grep -l -F` for the touched file's literal basename across every `test-*.sh` file
  in both the tests directory and the scripts root — a broad, many-to-one, textual-reference
  lookup.

`scripts/lib/suite-resolver-lib.sh`'s `_srl_default_resolve_one` calls
`suite_selection_unmapped`/`suite_selection_select` first and only consults the explicit
`suite-selection-map.data` pre-pass when that default call leaves the path unmapped
(`suite_resolver_resolve`, lines 198-289: `_sr_default_resolved[path]` is set the moment the
default backend emits even one `SELECT` line for that path; the path is `UNRESOLVED` only when
**both** the default backend and the map pre-pass produce nothing). This two-stage order is the
load-bearing fact behind the correction in the Executive Summary: a map/noclass row can only ever
affect a path the default backend's own basename-and-grep pass could not already resolve.

**The grep stratum is coarse and can both over- and under-reach.** Direct probes via
`suite_resolver_resolve <repo_root> <path>` (sourcing the three libraries and calling the public
function live, no suite execution involved) against this repository's real data files produced:

| Touched path (example) | Resolution today | Suite count |
|---|---|---|
| `specs/state.json` | SELECT (grep stratum) | 83 |
| `specs/TODO.md` | SELECT (grep stratum) | 21 |
| `specs/ROADMAP.md` | SELECT (grep stratum) | 9 |
| `specs/726_.../\.return-meta.json` | SELECT (grep stratum) | 20 |
| `specs/726_.../issues.jsonl` | SELECT (grep stratum) | 10 |
| `specs/726_.../metrics.jsonl` | SELECT (grep stratum) | 4 |
| `specs/726_.../records/full-sweep-owed.jsonl` | SELECT (grep stratum, legitimate) | 3 |
| `specs/726_.../reports/01_foo.md` | SELECT (grep stratum, **coincidental fixture match**) | 1 (`test-orchestrate-batch-gate.sh`) |
| `specs/726_.../plans/01_foo.md` | SELECT (grep stratum, same coincidental match) | 1 |
| `specs/726_.../summaries/01_foo-summary.md` | **UNRESOLVED** | 0 |
| `specs/726_.../handoffs/research-handoff-20261126T000000Z.md` | **UNRESOLVED** | 0 |

The `01_foo.md` row is a demonstrated false-positive, not borderline: `grep -l -F "01_foo.md"`
over every suite file returns exactly `test-orchestrate-batch-gate.sh`, and inspection confirms
that suite uses `01_foo.md` as one of its own internal fixture filenames — the match is
coincidental string overlap, not a real reference to artifact content. A generic MM-numbered
slug (`01_foo.md`, `01_bar.md`, etc.) risks the same coincidence for any suite that happens to
use a similarly-shaped fixture name; a sufficiently distinctive slug (the actual artifact
convention already uses a 3-5 word kebab-case slug, not a bare `01_foo.md`) is far less likely to
collide, and the two genuinely-unresolved rows above (`...-summary.md`,
`research-handoff-...md`) used realistic, longer slugs and were clean.

**`report-suite-coverage.sh` already reports a convergence number.** Its final two lines are:
```
report-suite-coverage.sh: scope '<scope>', <N> file(s) enumerated, <M> unresolved by suite/map, <K> with no suite, no map row, and no class row:
report-suite-coverage.sh: unconverged count: <K>
```
This already gives a reader "`K` of `N`" information (reachable = `N - K`), just not phrased as
deliverable (d) literally suggests ("N of M suites reachable"). Running it over `specs/` (12,596
tracked+untracked files in this repository) did not complete within a 120s bound — the grep
stratum's `grep -l -F` call runs once per unresolved path per suite file, which is the expected
cost shape for a whole-large-subtree scope, not a defect specific to this record's remit (the
real touched-path sets `verify-touched.sh` resolves are two orders of magnitude smaller: 341
paths measured live this session, see below).

**`agent-system/extensions/*/commands/*.md` is a genuine, undeclared coverage gap.** Probing
individual command docs (`please.md`, `slice.md`) with the literal-basename grep returns zero
hits — neither stratum resolves them. Checking the lint scripts directly (not the suites) shows
at least six (`lint-branch-gated-sections.sh`, `lint-dead-command-recommendations.sh`,
`lint-task-lookup-adoption.sh`, `lint-scoped-commit-boundary.sh`, `lint-state-writer-boundary.sh`,
`lint-roadmap-batch-proposals.sh`) reference the `commands/` directory in their own scan logic,
i.e. they genuinely read this corpus independent of which file changed — the textbook
NO-SUITE-BY-CLASS shape `noclass.data`'s header describes, structurally identical to the existing
`agents/*.md` row. The grep stratum misses it because a lint script's own directory-glob
reference (`commands/*.md` inside the lint's source) does not textually contain the touched
file's own basename (`please.md`).

**Today's live touched-path set (re-derived, not carried from the dispatch's 2026-11-25
measurement).** `git diff --name-only HEAD` + `git ls-files --others --exclude-standard` +
`git diff --name-only $(git merge-base origin/master HEAD) HEAD`, de-duplicated: **341** paths
total this session (vs. the dispatch's stale ~100), **284** under `specs/` (83%), **55** under
`agent-system/`. The proportion is consistent with the dispatch's own ~70% figure; the absolute
size has grown, which is itself evidence that the input-width problem compounds over an
unpushed, multi-task-batch session exactly as described, not a one-off measurement artifact.

**#696 is closed and its feared serializing edge did not materialize.** `#696`'s
`completion_summary` states it "narrowed orchestrate-batch-gate.sh's shared verify-deploy
invocation to a single corpus-matched gate (`--only-gate 10`)" — a direct gate-number flag, not a
call through `suite_selection_select`. Neither `suite-selection-lib.sh` nor either data file
appears in its `file_scope`. The dependency note in the originating description ("A serializing
dependency edge is owed if the two end up editing suite-selection-lib.sh or the data files
together") can be retired: that condition did not occur.

**#650's 7 seeded rows were explicitly scoped to its own new files, not a considered population
decision for the rest of the repository.** The archived plan's Phase 7 artifact list reads "map
rows for this plan's own new files" — there is no stated reasoning in #650's summary or plan
for *not* populating further; it is simply out of that record's stated scope. This record is
correctly its continuation, not a revision of a deliberate prior deferral.

### External Resources

Not applicable — this is a closed-corpus, codebase-internal mechanism with no external
documentation dependency; `context/standards/shell-script-testing.md`'s existing resolver-backend
contract section (already authored by #650) is the relevant internal reference and needed no
correction during this research.

## Recommendations

1. **Author `suite-selection-noclass.data` rows for the per-task-unique-slug artifact
   subpaths**, not for the six recurring basenames the grep stratum already intercepts. Concrete
   row candidates (final `lints`/`reason` text and glob precision are a planning-phase detail,
   not re-litigated here): `specs/*/reports/**`, `specs/*/plans/**`, `specs/*/summaries/**`,
   `specs/*/handoffs/**`, `specs/*/records/**` (for record basenames not already covered by a
   legitimate grep match on their own documented schema). Do **not** add rows naming
   `state.json`, `TODO.md`, `ROADMAP.md`, `.return-meta.json`, `issues.jsonl`, or `metrics.jsonl`
   specifically — a row for any of these is unreachable under the current first-resolved-wins
   order and would be pure maintenance debt, the same category the dispatch itself warns against
   for `map.data`. State this explicitly in the plan/data file comments rather than silently
   omitting the six basenames, so a future reader does not wonder why they are missing or
   re-propose them.
2. **Do not bulk-populate `map.data` for `scripts/` and `scripts/lib/`.** The default backend's
   basename-and-grep pairing already covers the overwhelming majority of that surface (confirmed
   above). Add a row only when a genuine mismatch is found — new file awaiting its own suite,
   rename, or a data/config file with no `test-` counterpart — following the existing 7 rows'
   own pattern exactly.
3. **Add a `noclass.data` row for `agent-system/extensions/*/commands/*.md`**, naming the six
   lint suites identified above, mirroring the existing `agents/*.md` row's shape and its
   "confirmed against the named lint's own live-corpus scan scope" discipline.
4. **Sequence deliverable (c) (the `UNMAPPED_FALLBACK_COST_CLASS` default) after (a) and (b)
   land, not before or concurrently.** Measure the real OWED rate once the new rows are in place;
   narrowing the fallback class now, before the OWED volume this record is designed to shrink has
   actually been measured post-change, risks cheapening the exact debt-forcing-function the
   dispatch's own NON-NEGOTIABLE INVARIANT wants to keep visible. Record today's baseline for
   that later comparison: `free` = 101 suites, `moderate` = 46, `slow` = 9, `unknown` (unhinted)
   = 59, out of 192 discovered suites.
5. **No code change needed for deliverable (d) as literally stated** — `report-suite-coverage.sh`
   already emits an equivalent "N enumerated / K unconverged" convergence number. If a cosmetic
   rewording to "`N - K` of `N` suites reachable from a declared row" is wanted for readability,
   it is a one-line, low-risk change; treat it as optional polish, not a gap-closing deliverable.
6. **Extend `scripts/tests/` coverage to validate the two real, checked-in data files directly**
   (not only the synthetic-fixture library tests that already exist): every row has exactly 3
   TAB-separated fields, and every named suite/lint basename exists on disk at a canonical
   location — the same two checks `verify-touched.sh`'s own preflight performs at runtime, but
   currently asserted nowhere as a static suite against the live files. This directly answers the
   dispatch's "Extend scripts/tests/ coverage for the data files' own shape if a suite for that
   does not already exist" instruction: confirmed, that suite does not exist yet.
7. **Retire the #696 dependency-edge concern** from the plan's territory section (see Findings);
   it no longer applies. **Consider whether #599 (still researching) should carry a stated
   dependency on this record** so its "## Batch Gate Deferral" directive is authored against
   this record's landed schema rather than in parallel — this research did not add that edge
   itself (out of this record's file_scope and a plan/orchestrator-level decision), but flags it
   for the plan phase or orchestrator to decide and record if still open when #599 resumes.

## Decisions

- Confirmed (not re-litigated): the resolver interface, entry point, and fallback classification
  logic are correct as designed and are not touched by this record's recommendations — every
  recommendation above is a data-file or lint-coverage addition, never a mechanism change.
- Decided: noclass rows target per-task-unique-slug artifact subpaths, not the six recurring
  artifact basenames the grep stratum already resolves (see Recommendation 1). Rejected
  alternative: adding rows for all artifact basenames named in the dispatch's deliverable (a)
  uniformly — rejected because six of those rows would never be consulted under the current
  resolver order, which is wasted authoring effort presented as if it narrowed something it does
  not.
- Decided: no blanket `map.data` population for `scripts/`/`scripts/lib/`. Rejected alternative:
  "population pass" populating rows for every file in those directories regardless of whether
  the default backend already resolves it — rejected per the dispatch's own instruction to
  confirm existing coverage first, and confirmed here that most of it already resolves.
- Decided: sequence the `UNMAPPED_FALLBACK_COST_CLASS` default reconsideration (remedy c) after
  (a)/(b) land and a fresh OWED-rate measurement exists. Rejected alternative: narrowing the
  default fallback class now, in the same pass as (a)/(b) — rejected because it would hide
  whether (a)/(b) actually worked (a narrower fallback plus fewer OWED hits looks the same in the
  record either way) and risks weakening the debt-visibility the invariant protects before that
  trade has been measured.
- Decided: deliverable (d) needs no mechanism change; `report-suite-coverage.sh` already reports
  the convergence number the dispatch asked to confirm exists. Rejected alternative: writing a
  net-new "coverage percentage" reporting feature — rejected as duplicate effort against an
  existing, adequate report.
- Decided: add the `commands/*.md` noclass row as a fourth, concrete remedy discovered during
  this research, beyond the three named in the dispatch — justified because it is the same class
  shape `noclass.data`'s existing `agents/*.md` row already covers for a sibling path, confirmed
  against each named lint's own scan behavior rather than assumed from filename similarity.

## Risks & Mitigations

- **Risk**: a future author re-proposes a noclass row for `state.json`/`TODO.md`/etc., not
  realizing it would be unreachable. **Mitigation**: state the reason explicitly in the data
  file's own header/comments when the plan phase authors the new rows (Recommendation 1), not
  only in this report.
- **Risk**: row-order collisions once `specs/**`-shaped rows exist alongside more specific future
  rows (both `noclass.data` and `map.data` are first-match-wins). **Mitigation**: the plan phase
  should order a broad `specs/*/reports/**`-style row's specificity deliberately, and this
  record's recommended rows do not currently overlap each other (reports/plans/summaries/
  handoffs/records are disjoint subpaths), so no ordering conflict exists yet — but a later,
  narrower row added inside one of these subpaths must be placed *before* the broader row it
  would otherwise be shadowed by.
- **Risk**: the coincidental-fixture-match hazard demonstrated for `01_foo.md` could recur for
  any sufficiently generic touched-path basename, independent of this record's own changes
  (it is a property of the grep stratum, explicitly out of this record's remit to fix).
  **Mitigation**: none proposed here by design (the dispatch states the resolver interface is
  correct as-is and out of scope); flagged for whichever future record, if any, revisits the
  grep stratum's precision.
- **Risk**: `report-suite-coverage.sh` being slow over a large scope could be mistaken for a
  regression this record introduced. **Mitigation**: this report states plainly that the slowness
  is pre-existing and scope-dependent (confirmed via direct timing), not caused by adding rows —
  adding rows, if anything, only ever *shrinks* the unconverged roster it has to print, never
  widens the corpus it walks.
- **Risk (non-negotiable invariant)**: any new row must not collapse the distinct
  SELECT / NO-SUITE-BY-CLASS / OWED verdict reporting into something that reads as a full-battery
  pass. **Mitigation**: none of this record's recommendations touch `verify-touched.sh`'s verdict
  strings or `unmapped-fallback-lib.sh`'s classification logic; they only change which bucket a
  given path lands in before that logic runs, which the dispatch's own "makes narrowing
  EFFECTIVE, must not make it look broader" framing already anticipates and permits.

## Context Extension Recommendations

- **Topic**: the two-stage resolver order (default backend fully decides a path's fate before
  the explicit map/noclass data is ever consulted) and the grep stratum's coincidental-match
  hazard demonstrated for `01_foo.md`.
- **Gap**: `context/standards/shell-script-testing.md`'s existing resolver-backend-contract
  section documents the mechanism's shape (strata, composition, conformance) but does not state
  the practical consequence that a handful of recurring artifact basenames are effectively
  unreachable by `noclass.data`, nor the demonstrated false-positive risk in the grep stratum for
  generically-named touched files.
- **Recommendation**: when the plan phase lands the new rows, add a short note to that same
  section (or to `suite-selection-noclass.data`'s own header, which already documents the
  per-fixture caveat for *class* rows) cross-referencing that the grep stratum shares the same
  per-fixture hazard but has no declarative guard against it — so a future maintainer debugging
  an unexpectedly-broad or unexpectedly-narrow resolution knows to check the grep stratum first,
  not only the two data files.

## Appendix

- Search queries / probes used: direct `grep -c`/`grep -l -F` basename probes against
  `scripts/tests/test-*.sh` and `scripts/test-*.sh`; sourcing `verification-scope-lib.sh`,
  `suite-selection-lib.sh`, and `suite-resolver-lib.sh` in a live shell and calling
  `suite_resolver_resolve <repo_root> <path>` directly for the table in Findings;
  `suite_selection_by_cost_class {free,moderate,slow,unknown}` and `_ssl_discovered_basenames`
  for the 101/46/9/59-of-192 baseline; `git diff --name-only HEAD`, `git ls-files --others
  --exclude-standard`, and `git diff --name-only $(git merge-base origin/master HEAD) HEAD`
  (de-duplicated) for the live 341-path touched-set measurement; `bash
  agent-system/extensions/core/scripts/report-suite-coverage.sh --path-scope specs` (observed
  timeout at 120s against 12,596 tracked+untracked `specs/` files, confirming but not resolving
  the scope-cost caveat noted above).
- Primary files read: `scripts/lib/suite-selection-lib.sh`, `scripts/lib/suite-resolver-lib.sh`,
  `scripts/lib/unmapped-fallback-lib.sh`, `scripts/verify-touched.sh`,
  `scripts/report-suite-coverage.sh`, `scripts/tests/suite-selection-map.data`,
  `scripts/tests/suite-selection-noclass.data`, `scripts/tests/suite-cost-hints.txt`,
  `scripts/tests/test-verify-touched.sh`, `scripts/tests/test-unmapped-fallback-lib.sh`,
  `scripts/tests/test-suite-resolver-lib.sh` (existence/shape check only).
- References: `specs/archive/650_touched_path_verify_entry_and_unmapped_fallback/{plans,
  summaries}/01_touched-path-entry-and-fallback*.md` (prior-record scope and seeding rationale);
  `specs/state.json`'s `active_projects` entries for #696 (now completed) and #599 (still
  researching, concurrent this cycle).
