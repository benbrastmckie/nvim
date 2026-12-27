# Implementation Summary: Task #437

- **Task**: 437 - Zotero reconstruction export CSL fields and shrink guard
- **Status**: [COMPLETED]
- **Started**: 2026-12-26T18:28:00Z
- **Completed**: 2026-12-26T20:15:00Z
- **Effort**: ~2.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_zotero-reconstruction-fields-guard-provenance.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

Repaired three measured defects in the Zotero export and search path: the sqlite
reconstruction path (Path 3) now carries `type`, `container-title`, `page` and `DOI`; the shrink
guard evaluates the existing export's baseline quality before blocking a correction and reports
which items disappeared, not only a count delta; and the generating path (reconstruction vs.
live API) is surfaced at both the status and search surfaces. All four plan phases completed;
the deployed `.claude/**` tree was regenerated via `deploy-headless.sh`.

## What Changed

- `agent-system/extensions/literature/scripts/zotero-generate-export.sh` — `fetch_path3()`'s
  sqlite query gained correlated subselects for `publicationTitle`, `bookTitle`, `pages`, `DOI`,
  and selects `ityp.typeName`; the `jq` projection maps `typeName` to a CSL `type`, reads
  `container-title` as `publicationTitle // bookTitle`, and omits any of the four new keys that
  would be empty. `check_shrink_guard()` gained a baseline-quality evaluation (conjunctive:
  previous count exactly equals the raw sqlite `items` row count AND untitled fraction exceeds
  a stated 0.10 threshold) that corrects a disqualified baseline without `--allow-shrink`, plus
  a disappeared-item report (bounded to 20 sample entries, true total always stated) on any
  blocked or baseline-rejected decision. Header comment, `SHRINK GUARD`/`BASELINE QUALITY`
  sections, and `show_usage()` updated so `--allow-shrink` reads as the bypass of last resort.
- `agent-system/extensions/literature/scripts/tests/generate-zotero-sqlite-fixture.sh` — added a
  `--chapter N` option seeding bookSection-shaped rows whose container is reachable only through
  `publicationTitle`, plus pages and a DOI.
- `agent-system/extensions/literature/scripts/tests/test-zotero-generate-export.sh` — added
  `path3-csl-fields`, `shrink-guard-corrupt-baseline`, and `shrink-guard-disappeared-report`
  scenarios (16/16 scenarios passing); the three pre-existing shrink-guard scenarios pass
  unchanged.
- `agent-system/extensions/literature/scripts/zotero-export-status.sh` — reads `.source` from
  the meta stamp and names the generating path in every rationale line reporting an existing
  export; emitted directive tokens unchanged.
- `agent-system/extensions/literature/scripts/zotero-search.sh` — emits a
  `[RECONSTRUCTION-PATH EXPORT]` banner (independent of the existing staleness banner) when the
  meta stamp names `sqlite-reconstruction`; scores `container-title` at weight 3 (same as
  `title`) and `DOI` at weight 1, emitting `container_title`/`doi` in each result record.
- `agent-system/extensions/literature/context/project/literature/tools/zotero-scripts.md` — new
  section documenting the reconstruction-path field set and the provenance banner.
- `agent-system/extensions/literature/index-entries.json` — summary/keywords extended for the
  `zotero-scripts.md` entry; `line_count` regenerated (71 -> 105) by the Phase 4 redeploy.
- Deployed `.claude/**` tree regenerated via `deploy-headless.sh` to mirror all of the above.

## Decisions

- The literal acceptance clause ("item 6936 findable by 'Handbook of Modal Logic'") was restated
  per-chapter by the container string Zotero actually holds for each item (item 3583 by
  "Handbook of Modal Logic"; item 6936 by "Studies in Logic and Practical Reasoning" and by its
  DOI), since item 6936's own `publicationTitle` names the series, not the book, and no export-
  path change can alter that without a Zotero-side metadata correction.
- `type` is mapped from `itemTypes.typeName` to its CSL equivalent rather than passed through
  raw; an unmapped `typeName` passes through verbatim rather than emitting null, so an unmapped
  type never silently recreates the dropped-field defect.
- `container-title` reads `publicationTitle` before `bookTitle`, matching how Zotero base-field-
  maps `bookTitle` onto `publicationTitle` for `bookSection` items.
- The shrink guard's corrupt-baseline test is conjunctive (count-equals-raw-items AND high
  untitled fraction), never disjunctive, so a genuinely small unfiltered library or a real
  export with a temporarily sparse title field cannot trip a false correction.
- DOI scoring/output in `zotero-search.sh` was added beyond this phase's own enumerated task
  list, because the plan's Testing & Validation acceptance clause requires item 6936 to be
  findable by its DOI, which container-title scoring alone cannot satisfy (its container names
  only the series).

## Plan Deviations

- None beyond the DOI-scoring addition recorded above as a Decision, which the plan's own
  Testing & Validation section required even though Phase 3's task bullets enumerated only
  container-title scoring.

## Verification

- Build: N/A (bash/jq scripts)
- Tests: `test-zotero-generate-export.sh` — 16/16 scenarios passing (source store and, via
  `run-all.sh --only`, confirmed against the deployed copy with no staleness warning)
- `verify-touched.sh` over all 7 touched paths: 9 suites selected, 103 passed/0 failed, 3 owed
  (no-suite-by-class, same 3 surfaces: `zotero-export-status.sh`, `zotero-search.sh`,
  `zotero-scripts.md`) recorded in this task's own `records/full-sweep-owed.jsonl`, deferred to
  the once-per-batch close, never forgiven
- End-to-end fixture acceptance: item 3583-shaped row found via "Handbook of Modal Logic"; item
  6936-shaped row found via "Studies in Logic and Practical Reasoning" and via its DOI substring
- `deploy-headless.sh` landed the redeploy (`RESULT=landed_verify_red`, exit 3): its own inline
  `verify-deploy.sh --skip-slow` battery reported 1 of 43 checks failing. This script's own
  documented contract states such a finding may be pre-existing and is not distinguished by the
  script itself; per this phase's own declared Verification criteria and
  `context/contracts/batch-gate-stage.md`, the complete gate set is deferred to the
  once-per-invocation batch-gate close, not independently chased down in this dispatch
- Files verified: Yes

## Impacts

- A chapter in an edited volume is now findable by the book or series it appears in (and, where
  the container names only the series, by its DOI), not only by its own title.
- A corrupted reconstruction-path baseline (one that enumerated attachments/annotations/notes as
  bibliographic entries) can now be corrected by a plain regeneration, with no `--allow-shrink`
  flag and no silent data-loss risk, while a genuinely shrinking clean library is still blocked.
- A reconstruction-path export's limitations (possible absent container fields) are now visible
  at both the status check and the search banner, rather than presenting as a silent zero-result
  answer.

## Follow-ups

- Item 6936's own Zotero metadata names its container as "Studies in Logic and Practical
  Reasoning" (the series), not "Handbook of Modal Logic" (the book it is also part of). No
  export-path change can make it answer to the book title; correcting this would require editing
  the item's metadata directly in the user's Zotero library, which is out of scope for this
  tooling task.
- The single fast-gate finding from `deploy-headless.sh`'s inline `verify-deploy.sh --skip-slow`
  run (1 of 43 checks) was not independently diagnosed in this dispatch, per the Batch Gate
  Deferral directive; it is deferred to the once-per-invocation batch-gate close, which attributes
  the complete gate result back to this task by its own `modified_files`.

## References

- Plan: `specs/437_zotero_reconstruction_export_csl_and_shrink_guard/plans/01_zotero-reconstruction-fields-guard-provenance.md`
- `agent-system/extensions/literature/context/project/literature/tools/zotero-scripts.md`
