# Implementation Summary: Task #501

- **Task**: 501 - Give the cycle-postflight containment site predicate parity and a guarded
  recovery route for a dropped path
- **Status**: [COMPLETED]
- **Started**: 2026-12-02T00:00:00Z
- **Completed**: 2026-12-02T03:40:00Z
- **Effort**: ~3.5 hours
- **Dependencies**: 328, 430, 435, 448, 461, 472, 476, 484, 486, 570 (all settled at plan time)
- **Artifacts**: plans/01_containment-predicate-parity.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The cycle-postflight containment site (`orchestrate-cycle-postflight.sh`'s
`compute_scope_excursions`) tested a candidate path with a bare `startswith` jq filter that
over-matched a declared entry against a non-child sibling path and never normalized a
trailing-slash entry, while the phase-commit and `git-commit-scoped.sh` sites ran a
boundary-correct, trailing-slash-normalizing bash predicate. This implementation extracts that
bash predicate into one new shared library, migrates the `git-commit-scoped.sh` site onto it,
replaces the postflight site's jq filter with it, ports the phase-commit site's
extension-manifest scope widening to the postflight site, and corrects the standard that
previously claimed all three sites already ran one predicate. A guarded recovery route (the
plan's fourth candidate outcome) is ruled already-landed territory and is recorded rather than
rebuilt.

## What Changed

- `agent-system/extensions/core/scripts/lib/containment-predicate-lib.sh` — new shared,
  boundary-correct, trailing-slash-normalizing Containment predicate
  (`containment_predicate_is_contained`), consumed by the two sites below via a nameref
  parameter so each keeps its own differently-named scope array.
- `agent-system/extensions/core/scripts/tests/test-containment-predicate-lib.sh` — new suite for
  the library, 14 cases, all passing.
- `agent-system/extensions/core/manifest.json` — registers both new library/test paths in
  `provides.scripts`.
- `agent-system/extensions/core/scripts/git-commit-scoped.sh` — `is_contained_v10()` delegates to
  the shared predicate when the library sources successfully, falling back to its exact
  pre-delegation inline predicate otherwise (never more restrictive, never fatal on a sourcing
  failure).
- `agent-system/extensions/core/scripts/tests/test-git-commit-scoped.sh` — gained the boundary
  case (Z20) and the library-sourcing-failure fallback (Z21); `REQUIRED_SCRIPTS` and every
  chmod-exclusion list updated to carry the new library into scratch fixture repos.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` —
  `compute_scope_excursions` classifies each `modified_files` entry with the shared predicate
  against a bash array built from `effective_file_scope_json`, instead of the bare jq filter; an
  explicit malformed-scope type guard makes fail-open deliberate for a non-array or
  mixed-type-member `file_scope` (previously an accidental side effect of a jq type error); a
  fourth splice ports the extension-manifest widening (sites 2 and 3's rule) to this site.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` — gained 23
  new fixtures: a genuine-excursion re-pin, 4 fail-open shapes, 3 extension-manifest-widening
  cases, and a 12-case cross-site agreement battery (an extraction guard plus 11 rows) proving
  this site and the phase-commit site's independent implementation agree on every row, including
  the boundary case, trailing-slash normalization, the deep-glob shapes, and the reverse
  ancestor-of-entry direction.
- `agent-system/extensions/core/context/standards/git-staging-scope.md` — the "Three Containment
  sites, not one" section states the three sites test the same containment INTENT rather than
  the same predicate; records which two sites share the library and that the phase-commit site's
  own migration is a disclosed follow-up; adds a one-line cross-reference to the recovery-route
  section; the "fourth per-site widening" paragraph's heading and body are corrected now that the
  postflight site also carries the extension-manifest widening; a new paragraph states the
  sanctioned recovery-route ruling and the follow-up-commit verdict (`--task` omission is V10's
  documented single disable switch); a new paragraph records the shared predicate's rule and its
  one documented divergence (an unreachable double-trailing-slash candidate path).
- `agent-system/extensions/core/index-entries.json` — the coupled `line_count` entry for
  `standards/git-staging-scope.md` reconciled (1320 → 1361).

## Decisions

- The shared predicate lives in a new library and covers the postflight and
  `git-commit-scoped.sh` sites only; the phase-commit site's own `is_contained()` is out of this
  task's `file_scope` and its migration is disclosed as a follow-up rather than performed here.
- The library's canonical rule applies the phase-commit site's own full trailing-slash reduction
  to BOTH the candidate and the entry (a strict superset of both pre-existing bash copies), and
  adopts the reverse ancestor-of-entry direction for parity — unreachable for a concrete-file
  candidate in real input, but pinned by a fixture rather than silently dropped.
- The extension-manifest widening is ported to the postflight site as a third inline copy of the
  same ~6-line derivation (consistent with the two existing copies), not factored into a library,
  since the underlying rule is a derivation over paths already in hand, not a static list.
- The guarded recovery route (the plan's fourth candidate outcome) is ruled already-landed
  territory: the two-step route (widen `file_scope` via the no-status-transition
  `update-task-status.sh preflight ... --file-scope-add` call, then land a `--task`-bearing
  scoped commit) already exists and is now documented explicitly in the standard, including the
  postflight site's own agent-adherence-free analog (`commit_leftover_work()`'s automatic
  `proposed_file_scope` merge ahead of its own excursion check).
- The malformed-scope guard added to `compute_scope_excursions` (an explicit `type == "array" and
  all-string-members` check) is an implementation detail beyond the plan's literal prose, added
  because the naive replacement (suppressing jq errors when reading the scope into a bash array)
  silently inverted fail-open into a narrowing for a non-array or mixed-type `file_scope` — see
  Plan Deviations below.

## Plan Deviations

- **No deviation from any stated plan task.** One implementation DETAIL beyond the plan's literal
  prose was required to satisfy the plan's own fail-open requirement: Phase 3's task list says
  "preserve fail-open" without specifying the mechanism, and the first mechanism tried (reading
  the scope into a bash array via `jq -r '.[]?'`, suppressing errors) silently produced an EMPTY
  array for a non-array or mixed-type `file_scope`, which made every `modified_files` entry
  classify as an excursion — narrowing, the opposite of fail-open. An explicit
  `type == "array" and (all(.[]?; type == "string"))` guard was added inside
  `compute_scope_excursions`'s classification branch to make the fail-open deliberate; this is
  recorded as an approach tried and corrected during Phase 3, not a deviation from any plan
  instruction.

## Verification

- Build: N/A (bash/jq source tree, no build step).
- Tests: `test-containment-predicate-lib.sh` 14/14 PASS (new suite). `test-git-commit-scoped.sh`
  95/95 PASS (93 pre-existing + Z20 + Z21; the plan's recorded baseline's single concurrency-
  artifact FAIL did not recur on re-measurement). `test-git-commit-phase.sh` 123/123 PASS
  (unaffected; confirmed as a pre-edit baseline for Phase 2's parity obligation).
  `test-orchestrate-cycle-postflight.sh` 424/437 PASS, 13 FAIL — the 13 are the plan's own
  recorded, pre-existing baseline (three clusters: `verdict=defer` x5, `landing (A)` x5, `case
  997` x3), re-measured identically immediately before Phase 3's edit and unchanged after every
  subsequent phase; every one of the 36 new fixtures across Phases 3-5 PASSES absolutely.
  `generate-context-line-counts.sh --check`: 604 entries, 604 exact, 0 mismatch (matches the
  plan's measured baseline). `sync-manifest-scripts.sh --check`: 0 missing, 0 absent, every
  extension exact. `check-record-versioning.sh` on the edited standard: 0 BLOCKING (9 pre-existing
  ADVISORY findings, none introduced by this task). `check-task-references.sh` on the edited
  standard: 0 unexempted occurrences.
- Files verified: Yes — the deployed `.claude/` tree carries every source-store change
  byte-identical (`deploy-headless.sh` RESULT=landed_verify_clean, 42 checks, 0 failures on the
  second run, after a shellcheck SC2034 finding from the first run was fixed and committed). The
  scoped touched-path check over every path this task's declared `file_scope` names: 75 passed, 1
  EXPECTED failure (`test-gate-cache-equivalence.sh`, a pre-existing, separately-tracked flake), 0
  NEW failures.

## Impacts

- A task declaring a `file_scope` entry that was only ever admitted by the postflight site's old
  over-match (a declared entry that happened to be a string prefix of an unrelated sibling path)
  will now see that sibling path classified as a genuine excursion and dropped from its
  completion commit. This is the Hard Constraint's explicit, intended tightening — a task relying
  on the over-match was relying on unintended behavior.
- A task's `modified_files` entry that is a declared extension's own `manifest.json`, reported
  alongside a path under that same extension's `scripts/` tree, is no longer dropped from the
  postflight completion commit — matching the phase-commit and `git-commit-scoped.sh` sites'
  existing behavior.
- A task whose declared `file_scope` is malformed (a non-array JSON value, or an array containing
  a non-string member) now reaches a deliberate, explicitly-tested fail-open path at the
  postflight site, rather than an accidental one that depended on a jq runtime error.

## Follow-ups

- Migrate the phase-commit site (`git-commit-phase.sh`'s own `is_contained()`) onto the shared
  `containment-predicate-lib.sh`, closing the one remaining hand-copy of the predicate. That file
  is not in this task's `file_scope`; widening scope by hand to perform it here was barred by the
  originating record's own Hard Constraints.
- Close the adherence gap on the mandatory follow-up-commit trigger
  (`general-implementation-agent.md`'s Mechanical follow-up-commit trigger): the "ADDED EVIDENCE"
  recurrences the originating record cites are an adherence gap against an EXISTING,
  already-documented mechanism, not a missing one. A future task should audit a drop recorded in
  a task's `issues.jsonl` against whether that path ever actually reached a later commit or a
  widened `file_scope`, to measure how often the existing mechanism goes unused. The file that
  would carry this audit (`general-implementation-agent.md`) is outside this task's `file_scope`.

## References

- Plan: specs/501_cycle_postflight_containment_parity/plans/01_containment-predicate-parity.md
- Report: specs/501_cycle_postflight_containment_parity/reports/01_containment-predicate-parity-and-recovery.md
- Phase handoffs: specs/501_cycle_postflight_containment_parity/handoffs/
