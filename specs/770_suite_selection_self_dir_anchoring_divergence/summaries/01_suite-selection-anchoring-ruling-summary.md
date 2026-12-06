# Implementation Summary: Task #770

- **Task**: 770 - suite_selection_select self-dir anchoring divergence between source-store and
  deployed copies of suite-selection-lib.sh
- **Status**: [COMPLETED]
- **Started**: 2026-12-06T05:00:00Z
- **Completed**: 2026-12-06T06:20:00Z
- **Effort**: ~1.5 hours
- **Dependencies**: None
- **Artifacts**: plans/01_suite-selection-anchoring-ruling.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

`suite_selection_select` previously anchored its source-store-mode suite discovery to the
directory the sourced copy of `suite-selection-lib.sh` physically lived in, so the deployed and
source-store copies of the same byte-identical file disagreed about which suites cover a given
touched path. The fix lands one ruling -- suite discovery anchors on repository structure,
resolved by mode, scanning the union of every LOADED extension's own `scripts/` +
`scripts/tests/` in source-store mode -- entirely inside the source-store copy, with the
reasoning and two rejected alternatives recorded in the library's own header. A new dual-copy
identity fixture proves the two copies now agree, and the existing Gate 8 suite-selection
regression suite stays green.

## What Changed

- `agent-system/extensions/core/scripts/lib/suite-selection-lib.sh` -- added
  `_ssl_loaded_extension_names` (loaded-extension-set resolver: upward walk to the nearest
  `.claude-extensions.json`, reading `.extensions | keys`, falling back to the on-disk union when
  not found); generalized `_ssl_roots_for_path` from a fixed two-line emitter to a multi-pair
  emitter (one pair per loaded extension in source-store mode, the touched path's own named
  extension ordered first; the single existing pair, unchanged, in deployed mode); updated
  `_ssl_resolve_one` to iterate every emitted pair into the existing `sort -u` union; added
  `_ssl_invocation_context` so the loaded-extension resolution is computed once per top-level
  call (`suite_selection_select` / `suite_selection_unmapped`), never once per touched path;
  rewrote the `SCOPE` header and `MAPPING STRATA` preamble to record the ruling and the two
  rejected alternatives (anchoring to the sourced copy's own location; an explicit caller-passed
  root) on their own merits, and to note the boundary around `_ssl_discovered_basenames` and the
  declarative class/tag/cost-class functions, which this ruling does not widen.
- `agent-system/extensions/core/scripts/tests/test-suite-selection-dual-copy.sh` -- new dual-copy
  identity fixture: sources the deployed and source-store copies in separate subshells and
  asserts identical `suite_selection_select` output across five cases (a reproducer, a core doc
  path, a core lib path, an already-agreeing control, and an unmappable-in-both control). Each
  case's touched-path basename is written split across a string-literal boundary to prevent the
  fixture's own text from self-matching stratum (b)'s corpus-wide grep once the file is part of
  the scanned corpus.
- `agent-system/extensions/core/manifest.json` -- registered the new fixture file in
  `provides.scripts` (required for a clean deploy; the file was on disk but undeclared).

## Decisions

- Suite discovery in source-store mode unions over the DECLARED/loaded extension set
  (`.claude-extensions.json`'s `.extensions` keys), never the on-disk set -- the declared set is
  exactly what the deployed tree's flat merge already contains, so unioning on-disk directories
  instead would reproduce the same divergence with its sign flipped.
- Anchoring to the sourced copy's own location is the mechanism of the defect, not a candidate
  fix. An explicit caller-passed root would break the library's zero-extra-argument public API
  at every call site and still not guarantee two callers agree.
- The widened scan measurably slows a representative 5-path call (~33ms before, ~575ms after,
  ~17x). Not applying the plan's named contingency (batching the stratum (b) grep into one
  multi-root invocation) in this phase, since the absolute added cost is small relative to
  `run-all.sh`'s own typical suite-execution cost.

## Plan Deviations

- Each `CASE_*_PATH` basename in the new fixture is written split across a string-literal
  boundary (and the case D/A suite-name assertions that re-embed a hazardous substring too), not
  specified by the plan's task text but required for cases D and E to behave as the plan's own
  Phase 1 observation requires (D/E must PASS even pre-fix). See the fixture's own "SELF-MATCH
  PRECAUTION" comment.
- Phase 3's redeploy required a manifest.json registration (`sync-manifest-scripts.sh --write`)
  for the new fixture file and a shellcheck `source=/dev/null` directive fix to that same file,
  neither named by the plan's task text, surfaced only by the deploy's own fast-gate checks.

## Verification

- Build: N/A
- Tests: Passed -- dual-copy fixture 8/8; `test-gate8-suite-selection.sh` 26/26;
  `verify-touched.sh` against `suite-selection-lib.sh` + the new fixture baseline-unchanged (7
  passed / 1 failed, the same two pre-existing `test-gate-slow-bucket-split.sh` cases, plus the
  new suite passing); `verify-deploy.sh --skip-slow --only-gate 3,5,13` -- PASS, 4 checks, 0
  failures.
- Files verified: Yes

## Impacts

- `suite_selection_select` / `suite_selection_unmapped` now return the same answer for the same
  touched path regardless of which copy of `suite-selection-lib.sh` a caller sourced, closing the
  silent measurement-mode disagreement between a source-store-mode planner and a deployed-mode
  validator (the originating symptom).
- A representative multi-path `suite_selection_select` call is ~17x slower than before (still
  well under 1 second for a 5-path call); recorded as a non-blocking performance finding, not
  remediated in this task.

## Follow-ups

- If selector latency becomes a real bottleneck, apply the plan's named contingency: batch
  stratum (b)'s `grep -l -F` into a single multi-root invocation per path rather than one per
  loaded-extension pair.
- A pre-existing, unrelated fast-gate failure (orchestrator context-budget baseline: eager-load
  total exceeds its recorded baseline) remains after this task's redeploy; confirmed unrelated to
  this task's files via `measure-eager-context.sh --check` (0 volatile-file hits).
- `agent-system/extensions/core/index-entries.json` carries an uncommitted, unrelated line-count
  drift for `context/formats/plan-format.md` (not a file this task touched), left for whichever
  task owns that edit.

## References

- Plan: `specs/770_suite_selection_self_dir_anchoring_divergence/plans/01_suite-selection-anchoring-ruling.md`
- Report: `specs/770_suite_selection_self_dir_anchoring_divergence/reports/01_suite-selection-anchoring-ruling.md`
- Progress files: `specs/770_suite_selection_self_dir_anchoring_divergence/progress/phase-{1,2,3}-progress.json`
