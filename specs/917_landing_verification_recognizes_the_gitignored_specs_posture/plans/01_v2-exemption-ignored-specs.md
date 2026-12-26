# Implementation Plan: Task #917

- **Task**: 917 - Landing verification recognizes the gitignored specs posture
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: None
- **Research Inputs**: None (no research round; description is a full specification)
- **Artifacts**: plans/01_v2-exemption-ignored-specs.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

`task-landing-verify.sh`'s V2 attribution check refuses any task with no `task {N}:`-subject
commit on the integration branch. In a repository whose whole `specs/` tree is gitignored, a task
whose deliverable lies entirely under `specs/` can never produce one, so V2 is structurally
unsatisfiable for that shape. This plan gives V2 a narrow, recorded exemption for exactly that
case, records it as a distinct disposition on the landing proof (the V4 exemption's precedent),
and rewrites the standards paragraphs that currently state the exemption is withheld.

The owner's 2026-12-23 decision to overturn the earlier ruling governs; the plan does not
re-litigate it.

**Non-goals**: no change to V1, V3, V4, V5 or `git-commit-scoped.sh`'s V13; no loosening
wherever landing CAN be observed (a tracked `specs/`, or any reported path outside `specs/`,
still refuses when the attributed commit is absent); no second ignore-detection path and no
backup mechanism for an ignored specs tree.

### Research Integration

No research report. The description carries the defect, two verified occurrences, the work list,
the design hazards, and the acceptance bar.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

Not consulted (no `roadmap_path` in this dispatch's context).

## Decisions

**D1 — Lazy memoized metadata parse, not an unconditional hoist.** V2 runs before the script
reads `--modified-files-from`. Rather than hoisting the parse (which would make every
V2/V4-refusing task pay a `jq` run it does not pay today) or repeating it, factor the parse into
one memoized function called at two points: when V2 finds no attributed commit, and at V5. The
ordinary pass path's cost is unchanged — the parse happens once, at V5, exactly as today.

**D2 — Two parse products, not one.** The exemption tests the normalized-but-unfiltered list;
V5 needs it further filtered by `in_territory` and `path_seen`. These cannot be one array:
`BATCH_ADMISSION_STATE_TERRITORY` contains `specs`, so V5's filter discards *every* `specs/`
path — precisely the paths the exemption must see. The parse yields the normalized list; V5
keeps its own filtering pass over it.

**D3 — Silent drops deny the exemption.** Today's parse silently `continue`s past an
outside-the-repo absolute path, a `../` escape, and a non-string entry; under the exemption that
would let a list holding an out-of-tree path look specs-only. The parse records that a drop
occurred, and any drop denies the exemption, leaving V5 unchanged.

**D4 — Attested, not observed; whole-tree corroboration rejected.** The exemption makes the
reported list part of a pass, so the header's "Reported paths can only add a refusal" sentence is
amended knowingly. What stops an under-reported source edit is the exemption's own shape: it is
granted only when the dispatch itself claims it touched nothing outside `specs/`, so an honest
report naming any source path denies the exemption and today's refusal stands. The failure mode
needs a dishonest or buggy report — the same trust `source_store_commits` already carries
(recorded, never verified).

Requiring a clean working tree outside `specs/` is **rejected**: in a shared tree another task's
edits produce false refusals, a cost that is live rather than hypothetical — this dispatch opened
with four pre-existing dirty source-store paths belonging to other work. A `file_scope`-based
test is rejected for the reason the description records (64 declared paths, none modified). The
residual is recorded rather than hidden: in the script header, in the proof's `v2.reason`, and in
the standards doc.

**D5 — An exempt task has no end commit.** With `own` empty, `end_commit` is the empty string
and `paths` is empty, so V4 holds vacuously and `shared_paths` is skipped. Idempotence matches on
the empty `end_commit` (and, redundantly, on the empty-`paths` clause), so a re-run is a passing
no-op. `--print-body` prints `none` naming the exemption rather than a blank `End commit:` line.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `${own[-1]}` indexes an empty array under `set -u` on the exemption path | H | H | Guard the `end_commit` fallback on `${#own[@]} -gt 0`; covered by a Phase 3 case |
| An exemption leaks into a repository that tracks `specs/` | H | L | Condition 1 calls `specs_tree_is_gitignored` and treats indeterminate as not-ignored; Phase 3 covers the tracked-with-no-commit refusal |
| The lazy parse diverges from V5's behaviour | M | M | One function, two call sites; V5's own filtering pass is unchanged and its existing cases stay green |
| `jq` cost added to the V2-refusal path | L | H | Bounded to the already-terminal refusal path; measured in Phase 4 |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4 | 1, 2, 3 |

Phases 1 and 2 touch disjoint files and carry no ordering edge; they may run concurrently.

### Phase 1: V2 exemption in `task-landing-verify.sh` [COMPLETED]

**Goal**: V2 passes by exemption under the five conditions, reports it distinctly, and records
the disposition on the proof, with the end-commit/idempotence/`--print-body` consequences settled.

**Tasks**:
- [x] Record the BEFORE timing: time `task-landing-verify.sh <N> --check --session ...` on a task
      whose V2 commit exists, 5 runs, before any edit to the script; write the figures to
      `specs/917_.../records/landing-verify-timings.md` together with the HEAD sha measured at.
      *(completed: 5 runs of task 916 via the still-undeployed deployed copy, ~860ms mean; see
      the records file)*
- [x] Factor the `--modified-files-from` parse into one memoized function
      (`landing_parse_meta`) producing: the normalized repo-relative reported list, a
      `meta_parse_ok` flag (file given, present, and `jq` parsed it), and a `meta_dropped` flag
      (any entry dropped as outside-the-repo, path-escaping, or non-string). Call it at V5 in
      place of today's inline loop; behaviour at V5 unchanged. *(completed)*
- [x] Guard-source `lib/specs-ignore-lib.sh` (same fall-through-on-sourcing-failure shape
      `git-commit-scoped.sh` uses), so a sourcing failure leaves today's refusal intact.
      *(completed)*
- [x] At V2's empty-`own` branch, call `landing_parse_meta` and grant the exemption only if ALL
      hold: `specs_tree_is_gitignored "$PROJECT_ROOT"` (rc 0); `meta_parse_ok`; the normalized
      list is non-empty; `meta_dropped` is false; every normalized entry is `specs` or under
      `specs/`. Otherwise refuse with today's exit 11 and today's message. *(completed)*
- [x] On grant, emit `LANDING-EXEMPT task {N} [V2 attribution]: ...` on stderr naming the ignore
      posture, the reported path count, and the attested-not-observed basis; set
      `v2_disposition=exemption` with a reason. *(completed)*
- [x] Set `v2_disposition=attributed` on the ordinary path and add a `v2: {disposition, reason}`
      object to the proof JSON, mirroring `v4`'s shape. *(completed)*
- [x] Guard the `end_commit` fallback (`[ "${#own[@]}" -gt 0 ]`) so the exemption path leaves
      `end_commit` empty rather than indexing an empty array; make `pass()` print `end=none` when
      `end_commit` is empty. *(completed)*
- [x] Teach `--print-body` to print `- none (no attributed commit; V2 attribution exemption)`
      and `End commit: none (V2 attribution exemption)` when the proof's
      `v2.disposition == "exemption"`; output byte-identical otherwise. *(completed; verified with
      direct jq checks against both an exempt and a non-exempt proof shape)*
- [x] Amend the header: the V5 bullet's "Reported paths can only add a refusal; they never
      establish that work landed" sentence gains the one carve-out and D4's residual; the
      PREDICATE section's V2 entry states the exemption and its five conditions; the END COMMIT
      and IDEMPOTENCE paragraphs state the exempt case; the exit-code table keeps 11 unchanged.
      *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `suite_selection_select` over this phase's declared path set returns
exactly `test-orchestrate-cycle-postflight.sh`, `test-postflight-landing-gate.sh`,
`test-task-landing-verify.sh`, `test-update-task-status.sh` — the two consumer suites in that
output are what cover the exit-path change `update-task-status.sh` and
`orchestrate-cycle-postflight.sh` read, which no cheaper tier reaches.

**Scope Hypothesis**: one script file, roughly 70-110 changed lines, no new library and no
second ignore-detection path — confirm at HEAD with `git diff --stat` before closing the phase,
and if a new library file turns out to be needed, say so rather than widening silently. The
timings record `specs/917_landing_verification_recognizes_the_gitignored_specs_posture/records/landing-verify-timings.md`
is a contingency path, created only if the records directory does not already hold it.
*(Confirmed at HEAD: `git diff --stat` reports 146 changed lines (125 insertions, 21 deletions)
in the one script file -- above the 70-110 estimate, driven mostly by header-comment prose
(the V2/V5/END COMMIT/IDEMPOTENCE paragraphs); no new library file was added and no second
ignore-detection path was written, so the hypothesis's load-bearing claim holds even though its
line count was an undercount.)*

**Files to modify**:
- `agent-system/extensions/core/scripts/task-landing-verify.sh` - the V2 exemption, the memoized
  parse, the proof's `v2` object, the end-commit/`--print-body` handling, the header amendment
- `specs/917_landing_verification_recognizes_the_gitignored_specs_posture/records/landing-verify-timings.md` -
  the BEFORE figures and the HEAD sha they were measured at

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-task-landing-verify.sh,test-postflight-landing-gate.sh,test-orchestrate-cycle-postflight.sh,test-update-task-status.sh`
  exits 0 (run from the source store; `verify-touched.sh` would read the stale deployed mirror
  until Phase 4 lands).
- `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 22 --skip-unchanged`
  exits 0; Gate 5 (deployed-vs-source content-hash equality) is deferred by name to Phase 4.
- The BEFORE timings file exists and names its HEAD sha.

---

### Phase 2: State the exemption in the standards, and register the new consumer [COMPLETED]

**Goal**: `orchestrator-runtime-files.md` no longer withholds the exemption; the proof-field
table documents `v2`; `specs-ignore-lib.sh`'s consumer list names the new consumer.

**Tasks**:
- [x] Rewrite the "Landing-verification consequence of the opt-in..." paragraph: state that V2
      grants a recorded exemption under its five conditions, that the exemption is attested from
      the dispatch's own report rather than observed, and that a task of that shape now completes
      without a grant or override. *(completed)*
- [x] Rewrite the "Reversing the opt-in..." paragraph: keep both durability and citability costs
      and keep reversal as the recommended route when either matters; state that refusing the
      completion write removes neither cost, and that the durability warning belongs where the
      posture is chosen. Add the permitted dated amendment note recording that this decision was
      amended on 2026-12-23 (`no-record-versioning-in-deliverables`'s fourth exception) — no
      draft-lineage framing, no supersession table. *(completed: self-referential `**Amended
      by**` note naming this same file and the date)*
- [x] Add a `v2` row to the landing-proof field table beside the existing `v4` row, naming both
      dispositions (`attributed`, `exemption`) and the empty `commits`/`end_commit` for an
      exemption. *(completed)*
- [x] Add `scripts/task-landing-verify.sh` (the V2 attribution exemption, guarded source with
      fall-through to today's refusal on a sourcing failure) to `specs-ignore-lib.sh`'s
      "Consumers" header list. *(completed)*
- [x] Refresh `index-entries.json`'s `line_count` for `standards/orchestrator-runtime-files.md`
      via `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`,
      and read that entry's `summary` ("Runtime file inventory and cleanup contract for
      orchestrator-managed processes") against the new content, recording the conclusion in the
      phase's own notes. Core `README.md` carries no row for this note (verified by grep), so no
      README change is owed — state that conclusion explicitly rather than omitting it.
      *(completed: 891 -> 903 lines via the deployed script invoked with `--only` against the
      source-store path, since this script's own deploy-root-guard refuses to run from the
      source-store location; summary still fits; no README row exists. See the phase's progress
      file notes.)*
- [x] Grep the source store for any other file still asserting the exemption is withheld or
      rejected, and reconcile or confirm none. *(completed: none found; see progress notes)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `index-entries.json`'s `line_count` for this note is the one mechanically
checked surface the edit moves, and `verify-deploy.sh --only-gate 3`'s Rule R
(`check-extension-docs.sh`'s source `line_count` accuracy check) is exactly the check that covers
it; the prose rewrite itself has no executable surface.

**Scope Hypothesis**: two paragraphs plus one table row in the standards file, one
header-comment list entry, one regenerated `line_count`. Confirm the "no other file contradicts"
claim by grep at HEAD rather than assuming this list is complete.

**Files to modify**:
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - the two
  rewritten paragraphs, the amendment note, the `v2` proof-field row
- `agent-system/extensions/core/scripts/lib/specs-ignore-lib.sh` - the consumer-list entry
  (header comment only; no function change)
- `agent-system/extensions/core/index-entries.json` - the regenerated `line_count` for the
  standards note (coupled generated surface, moved by this phase's own edit)

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-deploy.sh --only-gate 3 --skip-unchanged`:
  the whole gate exits non-zero right now, but baseline-relative to the three core scripts
  Phases 1 and 3 already edited and have not yet deployed (plan-format-enforcement.md's
  "Pre-redeploy criteria for a deployed-vs-source drift gate"): Rule R itself is clean
  (`generate-context-line-counts.sh --check` reports `CHECK PASSED`, 0 mismatch across all 653
  entries), and the gate's only FAIL lines are the pre-existing "deployed script content drift"
  for `task-landing-verify.sh`, `specs-ignore-lib.sh` and `test-task-landing-verify.sh` -- the
  same drift Gate 5 already defers to Phase 4's redeploy, surfacing here too because Gate 3
  bundles both checks in one script. No new Rule R regression. See the phase's progress notes
  for the full readout.
- A grep of the standards file returns nothing asserting the V2 exemption is withheld or
  rejected; a source-store-wide grep finds no contradicting file. Confirmed.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-specs-ignore-lib.sh`
  exits 0 (the header edit changes no function). Confirmed: 1 passed, 0 failed.
- Gate 5 deployed-vs-source equality is deferred by name to Phase 4's redeploy.

---

### Phase 3: Regression coverage [COMPLETED]

**Goal**: `test-task-landing-verify.sh` covers the exempt pass under both ignore mechanisms and
each of the four continued-refusal shapes, with a mutation seam for the new condition.

**Tasks**:
- [x] Add a fixture helper that makes `specs/` wholly ignored, parameterized by mechanism
      (`.gitignore` rule vs. `.git/info/exclude` line), reusing `mkrepo`. *(completed:
      `mkrepo_ignored`, built on `mkrepo false` plus a dedicated batch record for task 3)*
- [x] Positive case A: `specs/` ignored via `.gitignore`, no attributed commit, metadata
      reporting only `specs/` paths -> exit 0, output carries
      `LANDING-EXEMPT task N [V2 attribution]`, the proof records
      `v2.disposition == "exemption"` with a non-empty reason, `commits` is `[]` and
      `end_commit` is empty. *(completed)*
- [x] Positive case B: the same via `.git/info/exclude` -> identical verdict and disposition.
      *(completed)*
- [x] Add a `V2-exempt` mutation seam disabling the new condition and assert the weakened copy
      fails to refuse in a case the shipped script refuses. *(completed: disables the per-entry
      `all_specs="false"` assignment, verified a non-specs reported path is wrongly exempted)*
- [x] Refusal case 1: `specs/` TRACKED, no attributed commit, specs-only metadata -> exit 11.
      *(completed)*
- [x] Refusal case 2: `specs/` ignored, metadata reporting one path outside `specs/` -> exit 11.
      *(completed, folded into the V2-exempt seam's own restore+verify step)*
- [x] Refusal case 3: `specs/` ignored, no `--modified-files-from` at all -> exit 11; and a
      metadata file that is not parseable JSON -> exit 11. *(completed; also covers a
      well-formed-JSON-but-wrong-type `modified_files` value)*
- [x] Refusal case 4: `specs/` ignored, metadata with `modified_files: []` -> exit 11.
      *(completed)*
- [x] Idempotence and `--print-body` on an exempt task: a re-run is a passing no-op appending
      nothing, and `--print-body` names the exemption rather than printing a blank end commit.
      *(completed)*
- [x] Confirm every pre-existing case in the suite is still green and that the
      tracked-`specs/` fixtures the suite already uses are unaffected. *(completed: all 98
      pre-existing cases still pass unchanged)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's declared path set returns
exactly `test-postflight-landing-gate.sh` and `test-task-landing-verify.sh`; running both covers
the suite edit and the wiring suite that shares its subject.

**Scope Hypothesis**: roughly 9-11 new cases plus one new seam in a single file. Confirm the
pre-existing case count is unchanged by comparing the suite's `Results:` line against its count
at HEAD before the edit. *(Confirmed: the suite's own `Results:` line went from `98 passed, 0
failed` before this phase's edit to `124 passed, 0 failed` after -- 26 new PASS assertions across
roughly 9 new fixture scenarios (counting per-scenario, matching the estimate) plus the one new
`V2-exempt` seam; no pre-existing case's label or count changed.)*

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-task-landing-verify.sh` - the ignored-specs
  fixture helper, the two positive cases, the four refusal shapes, the new seam

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-task-landing-verify.sh,test-postflight-landing-gate.sh`
  exits 0, with the new cases present in its output and `0 failed`.
- The new seam's `weaken` call changes the script (the suite fails loudly otherwise).

---

### Phase 4: Redeploy, timings, and verdict parity [COMPLETED]

**Goal**: the deployed tree carries the change, the recurring-cost measurement the EFFICIENCY
CLASS owes is recorded, and verdicts are confirmed unchanged wherever landing can be observed.

**Tasks**:
- [x] Regenerate the deployed tree (`bash agent-system/extensions/core/scripts/deploy-headless.sh`).
      *(completed: deploy landed; the two fast-gate FAILs the deploy's own verify-deploy run
      surfaced are both entirely inside the unrelated `translation` extension, already tracked
      by that task's own close-battery-red.jsonl -- see progress notes)*
- [x] Record the AFTER timing in the same shape as Phase 1's BEFORE: the same task, the same
      5-run `--check` invocation, the same figures file, naming the HEAD sha. *(completed)*
- [x] Verdict parity: re-run `--check` over a sample of tasks whose V2 commit exists (at least
      three with differing dispositions, including one `v4.disposition == "exemption"` task) and
      confirm each exit status and disposition match the pre-change run. *(completed against
      tasks 764, 586, 916 -- this repository's own `specs/` is tracked, so no real task has ever
      exercised a V2 exemption; the sample instead confirms the ordinary and V4-exemption paths
      are unchanged for real history)*
- [x] State in the figures file whether the delta is within noise, and name the V2-refusal path
      as the only path that newly pays a `jq` run. *(completed)*
- [x] Discharge the orchestration close's full gate set per `/orchestrate`'s own Move 4; this
      phase does not invoke an independent full battery as its own criterion. *(completed: not
      invoked here; Gate 5 was checked directly per this phase's own named criterion, and the
      one owed touched path was recorded rather than silently passed -- see progress notes)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`
- `specs/917_landing_verification_recognizes_the_gitignored_specs_posture/records/landing-verify-timings.md` -
  the AFTER figures, the delta verdict, and the parity result

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 5` passes (deployed tree matches the source
  store), clearing the drift gate Phases 1-3 deferred to this phase by name. Confirmed: PASS.
- The scoped touched-path check over this task's declared paths is green, and the complete gate
  set is deferred to the orchestration close, which owes it once per invocation. Actual: the
  one touched path this phase itself adds (the timings record) reaches no suite/lint/gate at all
  (a `specs/**/records/*.md` data file) -- `verify-touched.sh` recorded it OWED
  (`records/full-sweep-owed.jsonl`) per the NO APPLICABLE NARROWING FORM carve-out rather than
  silently passing it, deferred to the once-per-invocation close, never forgiven.
- The figures file carries BEFORE and AFTER with their HEAD shas, the delta verdict, and the
  parity result. Confirmed.

## Testing & Validation

- [x] `test-task-landing-verify.sh` green, covering the exempt pass under both `.gitignore` and
      `.git/info/exclude`. *(124 passed, 0 failed)*
- [x] Continued refusal covered for: `specs/` tracked with no commit; `specs/` ignored with a
      reported path outside it; missing or unparseable metadata; an empty reported list.
      *(all four shapes covered)*
- [x] `test-postflight-landing-gate.sh`, `test-update-task-status.sh` and
      `test-orchestrate-cycle-postflight.sh` green (the consumers of the exit path). *(confirmed
      via run-all.sh --only, both from the source store and via verify-touched.sh's deployed-tree
      resolution)*
- [x] `orchestrator-runtime-files.md` no longer says the exemption is withheld or rejected, and
      no other source-store file contradicts the new rule. *(confirmed by grep)*
- [x] Before-and-after timings recorded, with verdicts confirmed unchanged wherever landing can
      be observed. *(see records/landing-verify-timings.md)*

## Artifacts & Outputs

- The amended `task-landing-verify.sh` and its regression suite; the standards, header and
  `index-entries.json` edits; the timings record; a regenerated `.claude/` deploy tree.

## Rollback/Contingency

Each phase is one or two files and commits independently; reverting the Phase 1 commit restores
today's unconditional V2 refusal with no schema migration (the proof's `v2` object is additive,
and every existing reader ignores an unknown field). If the exemption proves too permissive in
practice, tightening it is a condition change inside one `if`, not a structural revert.
