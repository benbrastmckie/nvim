# Implementation Plan: Zotero Reconstruction Fields, Shrink Guard, Provenance

- **Task**: 437 - Zotero reconstruction export CSL fields and shrink guard
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None
- **Research Inputs**: None (no research round ran; planned directly from the task
  description, which is a specification with each defect measured and its fix named)
- **Artifacts**: plans/01_zotero-reconstruction-fields-guard-provenance.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light
- **Starting commit**: 828762ea7 (plus the four uncommitted source-store edits this dispatch's
  Dirty Tree Warning enumerates, none of which this task may stage)

## Overview

Three defects, all live at the starting commit: the sqlite reconstruction drops `type`,
`container-title`, `page` and `DOI`, so a chapter is unfindable by its container; the shrink
guard treats any prior count as authoritative, so a corruption-to-correction replacement is
indistinguishable from data loss and needs `--allow-shrink`, which bypasses the check without
evaluating it; and the provenance the meta stamp already records is never surfaced. The work is
three edits plus a redeploy: carry the four fields through `fetch_path3()`, give the guard a
baseline-quality test and a disappeared-item report, and have the status and search surfaces
name the generating path.

### Re-verification of the Description's Carried Figures

The description carries `[CARRIED-UNVERIFIED]`. Re-measured at the starting commit; four
figures drifted and one clause is not achievable as written:

- **Export on disk**: 1,563 entries, generated 2026-12-22 via `sqlite-reconstruction`
  (described: 1,556). Its keys are exactly `abstract, attachments, author, citation-key,
  issued, keyword, title` — zero entries carry `type` or `container-title`. **Defect 1 confirmed
  live.**
- **Raw `items` row count**: 4,056 (described: 4,042). True bibliographic count: 1,563.
- **Untitled entries in the current bibliographic set**: 0 (described: 716 — that figure
  described the superseded 4,042-entry export, not anything now on disk).
- **The corrupt baseline is gone.** The recorded baseline is now a correct 1,563, so Defect 2 is
  no longer reproducible from disk. The fix stays right as tooling; its tests must therefore be
  fixture-based, never a real regeneration.
- **The meta stamp already records the generating path** as `source: "sqlite-reconstruction"`
  with `source_path`. Defect 3's stamp half is already satisfied; only the surfacing half
  (status, search) remains.
- **The `Handbook of Modal Logic` acceptance clause cannot be met as written.** Only item 3583
  (`Higher Order Modal Logic`, Muskens, pages 621–653, no DOI) carries that string, under
  `publicationTitle`. Item 6936 (`6 Algebras and coalgebras`, pages 331-426, DOI
  `10.1016/s1570-2464(07)80009-7`) carries `publicationTitle = Studies in Logic and Practical
  Reasoning` — the series, not the book, and no field on it holds the book title. No export-path
  change can make that one query return it; see **Decisions** for the achievable clause.

## Decisions

1. **Acceptance clause restated, not quietly narrowed.** Each chapter must become findable by
   the container string Zotero actually holds for it: item 3583 by `Handbook of Modal Logic`,
   item 6936 by `Studies in Logic and Practical Reasoning` and by its DOI. Making item 6936
   answer to `Handbook of Modal Logic` would need a Zotero-side metadata correction, which is
   the user's library, not this tooling's business — recorded as a follow-up, not scoped here.
2. **`type` is mapped, not passed through raw.** Path 1 emits real CSL types, so the
   reconstruction maps `itemTypes.typeName` to its CSL equivalent (`journalArticle` ->
   `article-journal`, `bookSection` -> `chapter`, `conferencePaper` -> `paper-conference`, and
   the identity cases `book`, `thesis`, `manuscript`, `webpage`, `report`). An unmapped
   `typeName` passes through verbatim rather than emitting null — a silent null would recreate
   the defect for any type the table misses.
3. **`container-title` reads `publicationTitle` (37) first, then `bookTitle` (44).** Zotero
   base-field-maps `bookTitle` onto `publicationTitle` for `bookSection`, and the live database
   stores the Handbook chapter's container under `publicationTitle`; reading only `bookTitle`
   finds nothing.
4. **The guard's new corrupt-baseline predicate is conjunctive, not disjunctive.** A baseline is
   treated as non-authoritative only when its count equals the raw `items` row count AND its
   untitled fraction exceeds a stated threshold. Either signal alone can occur legitimately; a
   disjunctive test would silently stop guarding a genuinely shrinking library.
5. **No real regeneration anywhere in this plan.** Every check runs against the test fixture
   sqlite database. Regenerating the user's actual library is out of scope and is not a
   verification step.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 3 | -- |
| 2 | 2 | 1 |
| 3 | 4 | 2, 3 |

Phases 1 and 3 hold disjoint file territory and may run concurrently in Wave 1.

---

### Phase 1: Carry type, container-title, page and DOI Through Reconstruction [COMPLETED]

**Goal**: A reconstruction-path export entry carries `type`, `container-title`, `page` and
`DOI` alongside the seven fields it already emits.

**Tasks**:
- [x] Extend `fetch_path3()`'s sqlite query with correlated subselects for `publicationTitle`
      (37), `bookTitle` (44), `pages` (32) and `DOI` (58), and select `ityp.typeName` (the join
      is already present). *(completed)*
- [x] Extend the `jq` projection to emit `type` (via Decision 2's mapping table),
      `container-title` (`publicationTitle // bookTitle`, per Decision 3), `page` and `DOI`.
      Omit a key whose value is empty rather than emitting `""`, matching how Path 1's CSL-JSON
      serializes an absent field. *(completed)*
- [x] Extend `generate-zotero-sqlite-fixture.sh` to seed the four new fields and at least two
      distinct item types, including one chapter-shaped row whose container is reachable only
      through `publicationTitle`. *(completed: added --chapter N option and bookSection item type)*
- [x] Add a `path3-csl-fields` scenario to `test-zotero-generate-export.sh` asserting all four
      fields are present and correct on the fixture's chapter-shaped row, and that the existing
      `path3-itemtype` count assertion still holds. *(completed)*
- [x] Update the Path 3 header-comment block to name the field set it now reconstructs. *(completed)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's exact path set resolves to
`test-zotero-generate-export.sh` alone, which is the suite that owns `fetch_path3()`'s fixture
and assertions.

**Scope Hypothesis**: asserts the four fields need no new table in the query, and that Decision
2's table covers every `typeName` in the live library. Confirm at HEAD against
`SELECT DISTINCT typeName` over the bibliographic set, recording any fall-through.

**Files to modify**:
- `agent-system/extensions/literature/scripts/zotero-generate-export.sh` - `fetch_path3()`
  query and `jq` projection; Path 3 header comment
- `agent-system/extensions/literature/scripts/tests/generate-zotero-sqlite-fixture.sh` - seed
  the four fields and a second item type
- `agent-system/extensions/literature/scripts/tests/test-zotero-generate-export.sh` - adds the
  new path3-csl-fields scenario, registered in SCENARIOS and the ordered roster

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-zotero-generate-export.sh`
  passes, with the new scenario reported.
- The fixture's chapter-shaped row carries a non-empty `container-title`, `page`, `DOI` and a
  CSL-shaped `type`.

---

### Phase 2: Baseline Quality and Disappeared-Item Reporting in the Shrink Guard [COMPLETED]

**Goal**: `check_shrink_guard()` tells a correction from a regression without `--allow-shrink`,
and names which items disappeared rather than only a count delta.

**Tasks**:
- [x] Add a baseline-quality evaluation to `check_shrink_guard()`: read the existing export's
      untitled fraction and compare `previous_count` against the raw `items` row count of the
      resolved sqlite database. Per Decision 4, treat the baseline as non-authoritative only
      when both signals fire, and state the threshold in the diagnostic. *(completed: 0.10
      untitled-fraction threshold, conjunctive test)*
- [x] On a non-authoritative baseline, proceed with the write and log a named rationale line
      saying the baseline was evaluated and rejected — never a silent pass, and never the same
      wording as a bypass. *(completed)*
- [x] Add a disappeared-item report: on any blocked or baseline-rejected decision, diff the
      previous export's `citation-key`/`title` pairs against the candidate's and emit up to a
      bounded number of the entries present before and absent after, plus the total. *(completed:
      bounded to 20 sample entries, true total always stated)*
- [x] Update the SHRINK GUARD header section and `show_usage()` so `--allow-shrink` reads as the
      bypass of last resort, not the normal route through a correction. *(completed)*
- [x] Add `shrink-guard-corrupt-baseline` and `shrink-guard-disappeared-report` scenarios to
      `test-zotero-generate-export.sh`, both fixture-based (Decision 5). Keep the three existing
      shrink-guard scenarios passing unchanged. *(completed; full suite 16/16 passing)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the same single covering suite as Phase 1,
`test-zotero-generate-export.sh`, which already owns all three existing shrink-guard scenarios.

**Scope Hypothesis**: asserts the untitled fraction is computable from the export file alone
(one `jq` pass) and the raw `items` count from the already-resolved `$ZOTERO_SQLITE` with no new
resolution step. Confirm at HEAD; if the sqlite path is unresolvable (a Path 1 run), the
count-equality half of Decision 4 degrades to "not established" and the baseline stays
authoritative.

**Files to modify**:
- `agent-system/extensions/literature/scripts/zotero-generate-export.sh` - the
  check_shrink_guard function, its header section, show_usage
- `agent-system/extensions/literature/scripts/tests/test-zotero-generate-export.sh` - two new
  scenarios, registered in `SCENARIOS` and the ordered roster

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-zotero-generate-export.sh`
  passes, including both new scenarios and the three pre-existing shrink-guard scenarios.
- A fixture run replacing a corrupt baseline exits 0 with no `--allow-shrink` and logs the
  baseline-rejected rationale; a fixture run shrinking a *clean* baseline still exits 4.

---

### Phase 3: Surface the Generating Path at the Status and Search Surfaces [COMPLETED]

**Goal**: `zotero-export-status.sh` and `zotero-search.sh` say when the export came from
reconstruction, and search can match a container title.

**Tasks**:
- [x] In `zotero-export-status.sh`, read `.source` from the meta stamp beside the resolved
      library path and name it in every rationale line reporting an existing export. The emitted
      token vocabulary is unchanged — rationale text only, so no caller breaks. *(completed)*
- [x] In `zotero-search.sh`, add a provenance banner, independent of the existing staleness
      banner, emitted when `.source` names a reconstruction path: say that container fields may
      be absent and that a zero-result answer may reflect the generating path, not an absent
      item. A missing or unparseable stamp yields no banner and no error. *(completed)*
- [x] Add `container-title` to the `jq` scoring program at weight 3 (the same weight as
      `title`, since a chapter's container is as identifying as its own title) and emit
      `container_title` in each result record. *(completed: also added DOI at weight 1 with a
      `doi` output field, needed to satisfy the Testing & Validation acceptance clause that
      item 6936 be findable by its DOI, not listed in this phase's own task bullets but required
      by Decision 1)*
- [x] Document the reconstruction-path field set and the provenance banner in
      `zotero-scripts.md`. *(completed)*
- [x] Review both of `zotero-scripts.md`'s registration descriptions against the new content,
      with a stated conclusion on each: `index-entries.json`'s `summary` (currently names only
      search/read/write/setup/chunk/attach-chunks/cite-extract/online-ingest plus the argument
      gotcha, so it almost certainly needs a clause for the new section — do not record "no
      change required" without reading it against the new text), and the extension `README.md`,
      verified at authoring time to carry no row for this file, so there is nothing to review
      there rather than an omission. *(completed: index-entries.json summary and keywords
      extended; README.md confirmed to carry no row for this file, grep-verified)*
- [x] `index-entries.json`'s `line_count` for this entry (71 at the starting commit) derives from
      the file this phase edits; `deploy-headless.sh` regenerates it in Phase 4. *(deferred to
      Phase 4 redeploy as planned)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: `suite_selection_unmapped` reports `zotero-search.sh` and
`zotero-export-status.sh` as covered by no suite at all, and the phase additionally edits
`index-entries.json`, the context-index surface every context-budget and doc-sync gate reads —
no cheaper tier covers either.

**Scope Hypothesis**: asserts the provenance read needs no change to either script's
library-path resolution (all three already resolve it identically), and that adding
`container-title` to the scoring program changes no existing result's score, the field being
absent from every entry on disk. Confirm the second half at HEAD by diffing search results
before and after against the unmodified export. If the unmapped-coverage finding is to be closed
rather than noted, a new suite lands at
`agent-system/extensions/literature/scripts/tests/test-zotero-search-provenance.sh` — declared
below because it may not materialize.

**Files to modify**:
- `agent-system/extensions/literature/scripts/zotero-export-status.sh` - reads and reports the
  meta stamp's source field in the existing-export rationale lines
- `agent-system/extensions/literature/scripts/zotero-search.sh` - provenance banner, plus
  container-title scoring and output field, plus the header comment's CSL-structure block
- `agent-system/extensions/literature/context/project/literature/tools/zotero-scripts.md` -
  reconstruction-path field set and provenance banner
- `agent-system/extensions/literature/index-entries.json` - summary review per the task above;
  this entry's line_count is regenerated by the Phase 4 redeploy
- `agent-system/extensions/literature/scripts/tests/test-zotero-search-provenance.sh` -
  contingency path per the Scope Hypothesis above; may not materialize

**Verification**:
- With a stamp naming `sqlite-reconstruction`, status names the source in its rationale and
  emits its unchanged token; search prints the provenance banner.
- With the stamp absent or unparseable, both scripts behave exactly as today — no banner, no
  error, same tokens and exit codes.
- A search for a term matching only a `container-title` returns the entry; a search against the
  unmodified export returns the pre-change result set.
- The complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`); this phase discharges its own in-dispatch obligation
  with `bash .claude/scripts/verify-touched.sh` over its touched paths, read per-check rather
  than by exit code alone, since the deployed-vs-source drift gate necessarily reports drift
  until Phase 4 redeploys.

---

### Phase 4: Redeploy and End-to-End Acceptance [COMPLETED]

**Goal**: The source-store edits reach the deployed tree, and the restated acceptance clause is
demonstrated end to end.

**Tasks**:
- [x] `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree,
      including `index-entries.json`'s `line_count` for the edited context note. *(completed:
      line_count 71 -> 105; deploy-headless.sh itself reported RESULT=landed_verify_red -- exit
      3 because its own inline verify-deploy.sh --skip-slow battery found 1 of 43 checks
      failing; the deploy itself landed, that one finding is undiagnosed here and deferred,
      never forgiven, to the once-per-batch close per context/contracts/batch-gate-stage.md, per
      this phase's own declared Verification criteria)*
- [x] Generate a fixture export carrying both chapter-shaped rows; confirm each is findable by
      the container string Zotero actually holds for it (Decision 1), and the 6936-shaped row
      also by its DOI. *(completed: item 3583-shaped row found via "Handbook of Modal Logic",
      item 6936-shaped row found via "Studies in Logic and Practical Reasoning" and via its DOI
      substring "s1570")*
- [x] Record the follow-up that item 6936's Zotero metadata names the series rather than the
      book, so no export-path change can make it answer to the book title. *(completed: recorded
      in the implementation summary's Follow-ups section)*

**Timing**: 1 hour

**Depends on**: 2, 3

**Verification Tier**: full

**Scope Hypothesis**: asserts the redeploy is the only remaining write and that it touches the
deployed mirror wholesale rather than any further source-store file. Confirm with
`git status --short` before and after: the source store must show no new modification beyond
`index-entries.json`'s `line_count`.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/**` tree; the
  reserved sentinel is declared so `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension
  serializes this phase against any other whole-tree regeneration in flight

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-zotero-generate-export.sh`
  passes against the deployed copy with no `WARNING: ... the source-store copy is NEWER` line in
  stderr — that warning's absence is the positive evidence the redeploy landed.
- `bash .claude/scripts/verify-touched.sh` over this task's touched paths is green or
  baseline-unchanged, read per-check.
- **The complete gate set is deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch-gate stage), not run
  independently here. This phase declares `full` as the ceiling and discharges its own in-dispatch
  obligation with the scoped checks above.

---

## Testing & Validation

- [ ] A reconstruction-path export entry carries `type`, `container-title`, `page` and `DOI`.
- [ ] Item 3583's shaped row is findable by `Handbook of Modal Logic`; item 6936's by
      `Studies in Logic and Practical Reasoning` and by its DOI (Decision 1).
- [ ] A corrupt baseline is replaced without `--allow-shrink`, with a named rationale; a clean
      baseline still blocks a >10% shrink at exit 4.
- [ ] A blocked or baseline-rejected decision names which items disappeared, not only a delta.
- [ ] Status and search both name the generating path when it was reconstruction, and behave
      exactly as today when the stamp is absent.
- [ ] `test-zotero-generate-export.sh` passes in both the source store and the deployed tree.

## Rollback/Contingency

Every edit is to a source-store script under version control, and no phase writes to the user's
Literature directory. Revert the task's own commits to restore prior behavior; the export and
meta stamp on disk are untouched by this plan, so no regeneration is needed to roll back.
