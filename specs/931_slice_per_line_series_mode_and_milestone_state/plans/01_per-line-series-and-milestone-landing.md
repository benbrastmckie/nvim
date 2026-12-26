# Implementation Plan: Key /slice series, landing mode and milestone landed-state on the landing line

- **Task**: 931 - Key /slice series, landing mode and milestone landed-state on the landing line
- **Status**: [IMPLEMENTING]
- **Effort**: 11.5 hours
- **Dependencies**: None (task 932 depends on this one; see Decisions)
- **Research Inputs**: specs/931_slice_per_line_series_mode_and_milestone_state/reports/01_per-line-series-and-milestone-state.md
- **Artifacts**: plans/01_per-line-series-and-milestone-landing.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The landing line -- the `(work ref, target)` pair -- becomes the key for everything `/slice`
currently keys on the work ref alone, and a milestone records one landed entry per line in place
of one global `review.state == "merged"` boolean. Three coupled subsystems move: the series
lookup and remembered landing mode in `slice-series.sh`, the milestone landed record across the
state schema, the maturity predicates, the roadmap renderer and the state validator, and
`abandon`'s refusal clause. Done when the suite proves two series with different modes coexist
from one work ref against two targets, a milestone landed on one line is omitted from a cut for
that line and still offered for the other, the roadmap holds it open until both lines land, and
`abandon` succeeds on a pushed series with no open request.

### Research Integration

The research report is integrated in full. Four findings materially shape this plan:

1. **`series_id` is already derived from `(work ref, target)`**, so two series against two targets
   already occupy two documents at two paths. The defect is entirely in the *lookup*, which
   shrinks description item 1 to one new read-only subcommand plus a keyed record.
2. **All three work-ref-only lookup sites live in `commands/slice.md`**, which this task's edit
   targets omit and which task 932 re-authors wholesale. This plan lands the mechanism in
   `slice-series.sh` and leaves the three prose sites to 932 (see Decisions D1).
3. **`review.state` carries two disjoint meanings with disjoint writers** -- a landing signal
   (`merged`, written only by `ss_cmd_reconcile`) and a review-preparation axis, written only by
   `milestone-review-handoff.sh`. Only the first is per-line, so `landed[]` is added *beside*
   `review`, never in place of it (Decisions D2).
4. **Three edit targets the description omits are load-bearing**: `state-schema.json`
   (`additionalProperties: false` on the milestone entry rejects a new `landed` key),
   `roadmap-entry-template.md` and `roadmap-format.md`. All three are in this plan's edit set.

### Premise Re-Validation

The dispatch's `## Premise Re-Validation` section extracted one description line as a
trigger-class claim: "/slice cannot run a PR series on one line and squash commits on another
from one work branch...". Re-derived against live code at the starting commit
`a2d86e67747312fae984895e60b95fd81bc931bd`, independently of the research report's own
re-derivation, and **confirmed unchanged**:

- Exactly two work-ref-only glob sites exist in `commands/slice.md`, at lines 160 and 418
  (`grep -n 'orchestration/slices/\*\.json'`). No third site, and none in `slice-series.sh`.
- No work-ref-keyed series-lock refusal exists anywhere in `slice-series.sh`
  (`grep -n 'series lock\|series_lock'` returns nothing); the lock is `slice.md` prose only. This
  is what makes clause 1 of DONE WHEN satisfiable from `slice-series.sh` alone.
- `SS_LANDING_MODE_RECORD="specs/.orchestration/slice-landing-mode.json"` at `slice-series.sh:3577`
  is written as the whole object `{"mode": "<value>"}` at `:3627` -- one unkeyed per-repo value.
- `ss_cmd_abandon` refuses unconditionally on a resolvable `refs/remotes/<remote>/slice/...` at
  `slice-series.sh:3207-3208`, with `git fetch --prune` as its only offered remedy.
- `roadmapMilestoneEntry` carries `"additionalProperties": false` at
  `state-schema.json:1074`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and this plan therefore
consults no milestone entry. The task nonetheless *changes* how milestones close, so the
behavioural consequence is recorded under Risks & Mitigations rather than as a roadmap-item
claim this plan cannot substantiate.

## Goals & Non-Goals

**Goals**:

- One read-only `slice-series.sh` subcommand that resolves "which series is in flight for this
  `(work ref, target)` pair, and in what mode", so the lookup exists once in tested code.
- A remembered-mode record keyed on the `(work ref, target)` pair, with legacy read-through so no
  existing record bricks and no migration pass is needed.
- A `landing_lines` repo-level declaration, with its reader and its fail-open-on-absence
  guarantee matching the three existing declarations exactly.
- A per-line `landed[]` record on a milestone entry, modelled in the state schema, written by
  `reconcile`, read by three predicates, and consumed by the roadmap renderer and the validator.
- `abandon` refuses only for a slice with an open request; a pushed-but-unopened branch is listed
  with the delete line the operator types, and the local series is removed.

**Non-Goals**:

- **The three `commands/slice.md` prose sites.** This plan edits no `slice.md` text. The two
  glob-and-match sites and the lock refusal stay as written until task 932's wholesale rewrite
  consumes the subcommand this plan lands. Consequence stated plainly: between this task closing
  and 932 landing, `slice.md`'s STEP 1/STEP 2 prose and its STEP 6 abandon sentence describe the
  pre-change behaviour while the script underneath has changed. This is the price the settled
  sequencing decision accepts, not an oversight.
- **Per-line review *preparation*.** `milestone-review-handoff.sh` fires once per milestone; a
  milestone needing review on a second line gets no second invitation. The description makes the
  *landing* record per-line, not the review record.
- **A backfill or migration script** for existing `review.state == "merged"` milestones. The
  compatibility read is a predicate clause, not a pass over the store.
- **The goal-grain `primary_goals[].review` object.** A separate once-only marker with its own
  schema description, untouched here.
- **Task 933's push-grant surface** and 932's commit-range division model.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Adding `landed` to a milestone entry breaks `validate-state.sh --deep` in every consumer repository until the schema models it | H | H | Phase 3 lands the `state-schema.json` model and Phase 4 the first writer, so the schema is strictly *earlier* than any write (Decisions D3). Phase 4's own criteria include a `--deep` run. |
| 932 re-authors `slice.md` and the prose this plan deliberately leaves stale | M | H | Stated as a Non-Goal above and carried by the settled 932-depends-on-931 edge; the mechanism 932 consumes is a tested subcommand, not prose. |
| Concurrent writers on `slice-series.sh` / `test-slice-series.sh` / `slice-landing-modes.md`, shared with 932 and 933 | H | M | The settled dependency edge sequences 932 after this task. If 932 is nonetheless admitted concurrently, take a first-claim contended-path lease on the three shared files before Phase 1 begins. |
| An undeclaring repository's milestone-close behaviour silently changes | H | M | The per-line conjunct is *skipped*, not evaluated over an empty set, when no line is declared -- the explicit fail-open shape the three existing declarations all document. Phase 4 carries a no-declaration regression fixture asserting byte-identical close behaviour. |
| A milestone that gained a member after landing on a line is omitted from a cut for that line forever, because its stale `landed[]` entry survives the reopen | H | M | Phase 4 extends `state-write.sh`'s existing milestone-staleness reset to drop `landed[]` entries on the same two triggers that already drop `review` (reopen, member-add). This is an extension beyond the research report; see Decisions D5. |
| `agent-system/extensions/core/index-entries.json` already carries an uncommitted foreign edit (dispatch dirty-tree warning), and `git-commit-scoped.sh` stages the full working-tree content of every named path | M | M | Declared in Phases 2, 3 and 5 as a coupled generated surface and regenerated deterministically in Phase 5; the correct recovery for a collision on a generator-written path is re-running the generator, never a manual merge. Each phase's commit review (`git status --short`, `git diff --staged`) must name the foreign hunk before committing, and the phase commit must not be taken while that hunk is in the declared path set unless it has landed independently. |
| The roadmap stops dropping completed milestones in a two-line repository until both lines land, making `ROADMAP.md` longer in exactly the situation that motivated this task | L | H | Intended consequence of the description's own quantifier. Phase 3 states it in `roadmap-format.md` beside the existing render-drop rule rather than leaving a reader to discover it. |
| `ss_check_landing_mode` is named in the description's edit targets but needs no behavioural change | L | H | Confirmed by the research report: it validates a per-document field and a document is already per-line. Phase 1's only change to it is a doc-comment cross-reference to the new per-line resolution. Recorded here so its near-absence from the diff is not read as an omission. |

## Decisions

**D1 -- The mechanism lands in `slice-series.sh`; `commands/slice.md` is not edited.** The prior
cycle's batched user decision settled the 931/932 relationship as "add 932 depends-on 931 and run
931 first (931 lands the mechanism in `slice-series.sh`, 932 consumes it)". Read literally, that
places no `slice.md` edit in this task. The research report's alternative -- one narrow
two-call-substitution edit to `slice.md`, paid twice -- is declined on that ground, and because
the suite-level DONE WHEN clauses are all satisfiable from `slice-series.sh` alone: no
work-ref-keyed refusal exists in the script, so a fixture that builds two series against two
targets from one work ref genuinely proves clause 1 without any prose change.

**D2 -- `review` is not replaced; `landed[]` is added beside it.** The description reads as a
replacement. The field carries two disjoint meanings with disjoint writers, and only the landing
meaning is per-line; replacing the whole field removes `milestone-review-handoff.sh`'s
once-per-milestone latch. Flagged here as a deliberate departure from the description's literal
wording, adopting the research report's Decision 2 on the same evidence.

**D3 -- The schema model lands strictly before the first writer, not in the same commit.** The
research report's risk row says to land `state-schema.json`'s `landed` model "in the same commit
as the first writer, never after". The hazard that phrasing guards against is one-directional:
`additionalProperties: false` rejects an unmodelled key, so a writer landing *ahead of* the model
breaks `--deep`. A model landing ahead of the writer permits a key nothing writes yet, which is
inert. Phase 3 (model) therefore precedes Phase 4 (writer), satisfying the constraint in its safe
direction while keeping schema and predicate work in one phase and script-write work in another.

**D4 -- The landing line is keyed by resolved target, not by declared id.** The declaration
supplies a line's `id` and default `mode`, but a cut against an undeclared target is still a line
for recording purposes: its `landed[]` entry names the resolved `<remote>/<branch>` verbatim.
`/slice`'s STEP 2 offers free entry of any branch name, and a keying scheme that could not
represent a free-entry target would either refuse those cuts or mis-record them. The
roadmap-closing quantifier ranges over *declared* lines only, so a free-entry landing records
without ever blocking a close.

**D5 -- `landed[]` entries are reset on the same two triggers that already reset `review`.** This
extends the research report, which did not consider the reopen case. Without it the feature has a
live deadlock: a milestone that lands on line A and then gains a new member is no longer
complete, so it is neither closed nor render-dropped, yet its surviving `landed[]` entry for A
makes the cut-side filter omit it from every subsequent A cut -- so the new member's content can
never land on A. `state-write.sh`'s milestone-staleness reset already drops the whole `review` key
on exactly these two triggers (reopen, member-add); dropping `landed[]` entries alongside it is
the direct analogue of an existing mechanism rather than a new one, and is scheduled in Phase 4
beside the first writer it protects.

**D6 -- No new context file.** Every concept this task introduces has an existing owner:
`repo-level-declarations.md` for the declaration, `slice-landing-modes.md` for the landing model,
`roadmap-entry-template.md` for the milestone entry shape, `roadmap-format.md` for the render-drop
rule.

**D7 -- `milestone_maturity_evaluate` stays line-blind.** It runs before a target is resolved, and
widening it to take a target would force either an earlier target resolution in the command or a
refusal clause that cannot be evaluated where it is called. The per-line filter is a *subtraction*
applied where a target is known, exposed as a standalone predicate the caller invokes.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |
| 4 | 5 | 4 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint extensions
(`git/` and `core/` respectively) and share no file. Phase 4 depends on Phase 1 for territory
(`slice-series.sh`, `test-slice-series.sh`) and on Phase 3 for the model and predicates its
writer calls.

**Measured plan-time baselines**, all against the starting commit
`a2d86e67747312fae984895e60b95fd81bc931bd`, for the gates whose scope exceeds any one phase's
edit scope:

- `bash .claude/scripts/validate-state.sh --deep`: **exit 0 -- 27 PASS, 1 WARN, 0 FAIL**. The one
  warning is Check 14 on `project_number 923` (`dependency_rationale["918"]` has kind `semantic`
  but an absent or empty `consumes`), unrelated to this task.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`: **exit 0 -- 3
  checks, 0 failures**, both gates green.
- Source-store suite run over the nine suites this plan's phases edit or regress
  (`bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only
  test-slice-series.sh,test-batch-admission-lib.sh,test-milestone-maturity-lib.sh,test-validate-state.sh,test-roadmap-generation.sh,test-milestone-review-handoff.sh,test-state-write-roadmap-regen.sh,test-orchestrate-conclusion-roadmap.sh,test-index-entries-schema.sh`):
  **9 passed, 0 failed, 0 skipped, 9 total**.

Because the suite set and gates 3/4 are green at the starting commit, absolute criteria are
correct for them, with one exception stated per phase below: gate 3's `input_corpus` in
`scripts/gate-registry.data` names both `@extensions` and `.claude`, so it is a deployed-vs-source
drift gate and is deferred by name to Phase 5 (this plan's `` `__WHOLE_TREE__` `` redeploy phase)
in every earlier phase's criteria. `validate-state.sh --deep` is phrased baseline-relative against
the measurement above.

---

### Phase 1: `(work ref, target)` keying and request-only abandon in `slice-series.sh` [COMPLETED]

**Goal**: The series lookup and the remembered landing mode are keyed on the landing line, and
`abandon` refuses only for a slice with an open request -- all inside `slice-series.sh`, with the
suite proving two series of different modes coexist from one work ref.

**Tasks**:

- [x] Add a read-only `series-find` subcommand: `series-find --work-ref <ref> --target
      <remote>/<branch>`, globbing `specs/.orchestration/slices/*.json`, keeping documents whose
      `.work_ref.name` resolves live to `<ref>` **and** whose `.target.remote`/`.target.branch`
      equal the given target, and printing one line
      `series=<id> path=<path> mode=<pr|squash> merged=<n> of <m>` for the single survivor, or
      `series=none`. This is the same two-conjunct filter `slice.md`'s plan lookups already apply,
      lifted into the script.
- [x] Update the file's `SUBCOMMANDS` header block to name the new subcommand and its arity,
      keeping the header's own count statement accurate.
- [x] Reshape `SS_LANDING_MODE_RECORD`'s document to `{ "mode": <legacy>, "lines": { "<ref>|<remote>/<branch>": <mode> } }`.
- [x] Extend `ss_cmd_landing_mode get` to accept `--work-ref` and `--target`, resolving in order:
      `lines["<ref>|<target>"]` (`source=last-used`), the declared line's own `mode`
      (`source=declared`, wired in Phase 4's consumer -- in this phase the step is a documented
      hole, not a call), the legacy top-level `.mode` (`source=last-used-legacy`), then `pr`
      (`source=default`).
- [x] Extend `ss_cmd_landing_mode set` to accept `--work-ref` and `--target`, writing only that
      one `lines` key and leaving every other key and the legacy `.mode` untouched.
- [x] Keep a bare `landing-mode get` / `landing-mode set <mode>` with no `--target` byte-behaviour
      identical to today over the legacy `.mode` key, so no existing record bricks and no
      migration pass is required.
- [x] Scope `ss_cmd_abandon` pass 1's remote-ref test: a resolvable
      `refs/remotes/<remote>/slice/<series>/<id>` with **no** recorded `request_url` is no longer a
      refusal. Collect those slices for pass 2.
- [x] In `ss_cmd_abandon` pass 2, print `ABANDON <id> pushed, no request: git push <remote> --delete slice/<series>/<id>`
      beside the existing local-ref removal line. This is a line for the operator to type;
      `slice-series.sh` invokes no `git push`, and the suite's existing static assertion over the
      file's non-comment lines must continue to hold.
- [x] Keep the existing refusal for a slice carrying a `request_url` the forge does not report
      closed/merged, and keep the fail-closed behaviour when no forge tool is reachable. Drop the
      now-misleading `git fetch --prune` remedy from the no-request branch's text only.
- [x] Add a doc-comment cross-reference on `ss_check_landing_mode` naming the new per-line
      resolution, and state in that comment why its own validation needs no change (it validates a
      per-document field, and a document is already per-line).
- [x] Extend `slice-landing-modes.md`'s "The Flag, the Stored Value, and Why They Differ" table
      with a per-line row, and document the keyed record's four-step resolution order with its
      legacy read-through.
- [x] Review `slice-landing-modes.md`'s two registration descriptions against the rewritten
      content and reach a stated conclusion for each: the `git/README.md` row (confirmed present
      at authoring time, `README.md:21` and `:34`) and the `contracts/slice-landing-modes.md`
      `summary` field in `git/index-entries.json` (confirmed present at authoring time,
      `index-entries.json:54-60`). Record "no registration change required" only after reading
      both against the new content, never as a default.
- [x] **Suite, forward direction**: add a fixture building a `pr` series against target A from
      work ref W and asserting `series-find --work-ref W --target A` returns that document and
      mode `pr`.
- [x] **Suite, second direction of the same pair**: from the same work ref W, build a `squash`
      series against target B and assert `series-find --work-ref W --target B` returns the *other*
      document and mode `squash`, that neither build refused the other, and that
      `landing-mode get --work-ref W --target A` and `... --target B` disagree.
- [x] **Suite**: add a fixture asserting `abandon` on a series with a pushed, unopened branch
      succeeds, prints the delete line, and removes the local refs and the document.
- [x] **Suite**: re-point the existing case at `test-slice-series.sh:1485-1486` ("a remote ref in
      the local ref database refuses `abandon_open_request` (33)") to the success case above, and
      confirm the `request_url`-bearing refusal case at `:1463-1464` and the fail-closed case at
      `:2942-2948` still refuse.
- [x] **Suite**: confirm the existing `slice.md` static checks (the STEP 1 landing-mode wiring
      check and the STEP 5/6 D8/D9 checks at `:2954-2969`) still pass unchanged -- this phase
      edits no `slice.md` text, so each must be green with no re-pointing. If any fails, the
      change reached further into `slice.md`'s contract than intended and the diff is wrong.

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: the description estimates the whole task's diff at "Net: +150" lines. This
figure is carried from the task description (dispatch `## Description`, "Removes: ... Net: +150")
and was not re-derived at plan time. This phase alone is estimated at roughly +170 script lines
and +120 suite lines, which already exceeds that whole-task figure; treat the description's `+150`
as a stale underestimate rather than a budget, and confirm the real figure at implementation time
with `git diff --stat` against the starting commit. Nothing in this plan is scoped to fit `+150`.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-series.sh agent-system/extensions/git/scripts/tests/test-slice-series.sh agent-system/extensions/git/context/contracts/slice-landing-modes.md agent-system/extensions/git/README.md agent-system/extensions/git/index-entries.json`
covers this phase: `landing-mode`'s accessor gains optional flags consumed by `slice.md` and by
Phase 4, so the changed surface is a signature whose call sites span files, which is exactly the
`interface` row, and the selector resolves this path set to a suite list (not a sentinel-only
output) so no cheaper tier's single-module build applies.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - new `series-find` subcommand; a keyed
  get/set pair on `ss_cmd_landing_mode`; `ss_cmd_abandon` request-only refusal plus the printed
  delete line; `ss_check_landing_mode` doc comment; header subcommand block.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - two per-line series fixtures,
  one abandon success fixture, one re-pointed existing abandon case.
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` - per-line row in the
  flag/stored-value table; the keyed record's resolution order.
- `agent-system/extensions/git/README.md` - registration-description review target for the
  rewritten contract note; edited only if the review concludes its row is now inaccurate.
- `agent-system/extensions/git/index-entries.json` - coupled generated surface: the contract
  note's `line_count` moves with this phase's doc edit, and its `summary` is a
  registration-description review target. Regeneration is scheduled in Phase 5 (the drift check
  is advisory in this repository, not commit-blocking).

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh` passes
  with zero failures, run **directly against the source store** rather than through
  `verify-touched.sh`: this phase's edits are source-store edits not yet redeployed, and
  `verify-touched.sh` resolves its suites against the deployed `.claude/scripts/tests/run-all.sh`
  mirror first, so a deployed-tree run would prove nothing about this diff. Baseline at the
  starting commit: this suite passed.
- `bash .claude/scripts/verify-touched.sh <this phase's five declared paths>` additionally run
  for the selector-resolved breadth, with its deployed-tree caveat recorded alongside the
  source-store run above rather than treated as the evidence.
- Manually: `series-find` returns `series=none` for a `(work ref, target)` pair with no document,
  and exits 0 rather than refusing.
- Gate 3 (doc-lint, `check-extension-docs.sh` -- `input_corpus` `@extensions,.claude`, a
  deployed-vs-source drift gate) is **deferred by name to Phase 5**, this plan's
  `` `__WHOLE_TREE__` `` redeploy phase. This phase must not assert a clean pass on it: its own
  committed source-store edits are what make it red until the redeploy runs.

---

### Phase 2: The `landing_lines` repo-level declaration and its reader [COMPLETED]

**Goal**: A repository can declare its landing lines in `.claude-extensions.json`, read through a
fail-open reader whose signature and absence table match the three existing declaration readers
exactly.

**Tasks**:

- [x] Add `batch_admission_landing_lines <root>` to `batch-admission-lib.sh`, matching
      `batch_admission_slice_plan_dir`'s signature and `_bal_declared` usage. It emits the declared
      array as compact JSON, or nothing at all.
- [x] Define each entry as `{ "id", "remote", "branch", "mode" }`: `id` is the stable key a
      milestone's `landed[]` entry names, `remote`/`branch` resolve a cut's target to a line, and
      `mode` is that line's default landing mode (the `source=declared` step Phase 1 left as a
      documented hole).
- [x] Make the reader fail open on every absence shape: no key, no file, no `jq`, an empty array,
      or a malformed entry all resolve to "no declared lines", under which every downstream
      behaviour is byte-identical to today. Drop a malformed entry individually with a named
      warning rather than discarding the whole array.
- [x] Add a `## The `landing_lines` Declaration` section to `repo-level-declarations.md`, sited
      beside the existing `slice_plan_dir` and Landing-Mode Record sections, with the entry schema,
      the fail-open table, and the reader's name.
- [x] Add the `landing_lines` row to `repo-level-declarations.md`'s Sibling-Key Index (line 23),
      and state in the Landing-Mode Record section (line 1021) that `landing_lines` is the first
      key that *is* a declaration where the record deliberately is not.
- [x] Review `repo-level-declarations.md`'s registration descriptions against the new sections and
      reach a stated conclusion for each: its `summary` field in `core/index-entries.json`, and
      its `core/README.md` row. **Confirmed at authoring time that `core/README.md` carries no row
      naming `repo-level-declarations.md`** (`grep -n 'repo-level-declarations' core/README.md`
      returns nothing), so only the `index-entries.json` `summary` is a live review target here.
      If the README has gained such a row by implementation time, review it too.
- [x] **Suite**: add `test-batch-admission-lib.sh` fixtures for a well-formed two-line
      declaration, each individual absence shape, and a malformed entry dropped with its warning.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: one new reader function of roughly 20 lines, no change to any existing
function in `batch-admission-lib.sh`. Confirm at implementation time with
`git diff --stat -- agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` that no
existing function body is in the diff.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh agent-system/extensions/core/context/standards/repo-level-declarations.md agent-system/extensions/core/index-entries.json`
covers this phase, and `local` is the cheapest tier that applies because the change adds one new
function and alters no existing signature, so no call site outside the library can observe it.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` - the new
  landing-lines declaration reader, `batch_admission_landing_lines`.
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` - well-formed,
  absence-shape and malformed-entry fixtures.
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - a new
  landing-lines declaration section, its Sibling-Key Index row, and the Landing-Mode Record
  cross-reference.
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the standards
  note's `line_count` moves with this phase's doc edit, and its `summary` is a
  registration-description review target. Regeneration is scheduled in Phase 5. This file carries
  an uncommitted foreign edit at the starting commit (dispatch dirty-tree warning); see Risks.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-admission-lib.sh`
  passes with zero failures, run directly against the source store for the same pre-redeploy
  reason stated in Phase 1. Baseline at the starting commit: this suite passed.
- With no `landing_lines` key present (this repository's actual state), the reader emits nothing
  and `batch_admission_evaluate`'s output is byte-identical to the starting commit's.
- Gate 3 (doc-lint, a deployed-vs-source drift gate) is **deferred by name to Phase 5**; this
  phase asserts no clean pass on it.

---

### Phase 3: The `landed[]` state model and the per-line milestone predicates [COMPLETED]

**Goal**: A milestone entry may carry a `landed[]` array, the schema and both milestone-entry
format documents describe it and the two review axes it separates, and three predicates answer
the per-line questions -- all before any writer exists.

**Tasks**:

- [x] Model `landed` on `state-schema.json`'s `roadmapMilestoneEntry` as an optional array of
      objects `{ "line", "target", "series", "at" }` with `additionalProperties: false` on the
      element, keeping the entry's own `additionalProperties: false` intact. `line` is the declared
      `id` when the target matches a declared line and the literal `<remote>/<branch>` otherwise;
      `target` is always the resolved `<remote>/<branch>`, so an entry stays interpretable if a
      declaration is later renamed.
- [x] Split `roadmap-entry-template.md`'s single `review.state` row into two rows naming each
      axis's own writer -- the landing axis (`landed[]`, written by `reconcile`) and the
      review-preparation axis (`review.state`, written by `milestone-review-handoff.sh`) -- and
      add the `landed[]` field rows beside the existing `review.*` rows. Record that `merged`
      stays in the `review.state` enum for stores already carrying it. *(deviation: altered —
      edit applied, but commit deferred: this file carries a live, uncommitted foreign hunk
      predating this dispatch; see issues.jsonl)*
- [x] State in `roadmap-format.md`, beside its existing render-drop rule, that a completed
      milestone now leaves the rendered file only once it has landed on every declared line, and
      that an undeclaring repository's render-drop behaviour is unchanged.
- [x] Add `milestone_landed_on_line <state_file> <id> <line-key>` to `milestone-maturity-lib.sh`:
      true when the milestone has a `landed[]` entry whose `line` or `target` equals the key, and
      also true, as the compatibility read, when `landed[]` is absent and `review.state` is
      exactly `merged` and the key names the repository's first declared line.
- [x] Add `milestone_landed_on_every_line <state_file> <archive> <id> <declared-lines-json>`:
      true when `landed[]` covers every declared line's `id`. With an empty or absent declared-line
      set the predicate reports **skipped**, never vacuously true -- this is the clause that keeps
      an undeclaring repository closing exactly as today, and it must be distinguishable from both
      true and false by its caller.
- [x] Leave `milestone_maturity_evaluate` and `milestone_maturity_candidates` byte-unchanged
      (Decisions D7), and record in a comment beside them why the per-line filter is a separate
      predicate rather than a sixth clause.
- [x] Add a doc-comment cross-reference in `milestone-review-handoff.sh` naming the axis split:
      its `review.state != "none"` latch reads the preparation axis only, is unaffected by this
      change, and the per-line review-preparation gap is an out-of-scope residual. No behavioural
      change in this file.
- [x] Review the registration descriptions of the two rewritten format notes
      (`roadmap-entry-template.md`, `roadmap-format.md`) and reach a stated conclusion for each:
      their `summary` fields in `core/index-entries.json`, and any `core/README.md` row.
      **Confirmed at authoring time that `core/README.md` names neither file**, so only the two
      `index-entries.json` summaries are live review targets; re-check for a README row at
      implementation time.
- [x] **Suite**: add `test-milestone-maturity-lib.sh` fixtures for both predicates -- a milestone
      landed on one of two declared lines, one landed on both, the legacy
      `review.state == "merged"` compatibility read, and the no-declaration **skipped** verdict
      asserted as distinct from true and from false.

**Timing**: 2.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: two new predicates and one new schema definition, with
`milestone_maturity_evaluate`'s clause ladder untouched. Confirm at implementation time that
`git diff -- agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` contains no hunk
inside `milestone_maturity_evaluate` or `milestone_maturity_candidates`.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/schemas/state-schema.json agent-system/extensions/core/context/formats/roadmap-entry-template.md agent-system/extensions/core/context/formats/roadmap-format.md agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh agent-system/extensions/core/scripts/milestone-review-handoff.sh agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh agent-system/extensions/core/index-entries.json`
covers this phase, and `interface` is the cheapest tier that applies because the schema change is
read by `validate-state.sh` and the new predicates by `slice-series.sh` -- an enumerated two-file
direct-dependent set, with no runtime behaviour yet reaching either, since no writer exists until
Phase 4.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/state-schema.json` - the `landed` array modelled
  on the milestone entry definition.
- `agent-system/extensions/core/context/formats/roadmap-entry-template.md` - the split review-axis
  rows and the `landed[]` field rows.
- `agent-system/extensions/core/context/formats/roadmap-format.md` - the per-line render-drop
  statement beside the existing rule.
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - `milestone_landed_on_line`
  and `milestone_landed_on_every_line`.
- `agent-system/extensions/core/scripts/milestone-review-handoff.sh` - axis-split doc comment only;
  no behavioural change.
- `agent-system/extensions/core/scripts/tests/test-milestone-maturity-lib.sh` - predicate fixtures
  including the no-declaration skipped verdict.
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: the two format
  notes' derived line counts move with this phase's doc edits, and their `summary` fields are
  registration-description review targets. Regeneration is scheduled in Phase 5.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-milestone-maturity-lib.sh,test-milestone-review-handoff.sh,test-index-entries-schema.sh`
  passes with zero failures, run directly against the source store for the pre-redeploy reason
  stated in Phase 1. Baseline at the starting commit: all three suites passed.
- `bash .claude/scripts/validate-state.sh --deep` is **baseline-relative**: 0 FAIL, with the
  warning count unchanged at 1 (Check 14, `project_number 923`'s `dependency_rationale`,
  pre-existing and unrelated), as measured at the starting commit above. Check its exit status,
  not only a diff of its output.
- A hand-constructed milestone entry carrying a well-formed `landed[]` validates under `--deep`;
  one carrying an unknown sibling key is still rejected, proving `additionalProperties: false`
  was narrowed, not removed.
- Gate 3 (doc-lint, a deployed-vs-source drift gate) is **deferred by name to Phase 5**.

---

### Phase 4: Per-line landing writes, the roadmap render and the validator clause [NOT STARTED]

**Goal**: `reconcile` records a landing on the line whose series landed it, closes a milestone
only once it has landed on every declared line, the renderer holds it open until then, the
validator's clause (o) becomes landed-aware, and a reopen or member-add resets a stale landing.

**Tasks**:

- [ ] In `ss_cmd_reconcile`'s milestone block, resolve the landing line for each series whose
      merged slice ids match a milestone: its declared `id` where the resolved target matches a
      `landing_lines` entry (via `batch_admission_landing_lines`), the literal
      `<remote>/<branch>` otherwise.
- [ ] Record the landing: extend the single `state-write.sh --regen-todo` jq program to append or
      update one `landed[]` entry per `(milestone, line)` pair, at most one entry per line, with a
      repeat landing on the same line updating in place. Do **not** add a second `state-write.sh`
      call -- the existing invocation already batches every close into one write.
- [ ] Stop writing `review = {"state": "merged", "updated": ...}` from `reconcile`. Record in a
      comment that the value stays in the enum for stores already carrying it, read as the
      compatibility case by Phase 3's predicate.
- [ ] Add `milestone_landed_on_every_line` as a conjunct of `reconcile`'s close-candidate filter.
      With no declared lines the predicate reports **skipped** and the conjunct is omitted
      entirely, so an undeclaring repository closes exactly as today.
- [ ] Print one report line per recorded landing (`MILESTONE <id> landed on <line>`), distinct from
      the existing `MILESTONE <id> closed` line, so a landing without a close is visible.
- [ ] Change `roadmap-integration.sh`'s render-drop condition (the
      `select((.complete and .review_state == "merged") | not)` filter) to drop a completed
      milestone only once its `landed[]` covers every declared line, reading
      `review.state == "merged"` with no `landed[]` as the compatibility case. With no declared
      lines, the rendered output must be byte-identical to the starting commit's.
- [ ] Add the landed-aware successor to `validate-state.sh`'s Check 13 clause (o): keep the
      existing `active` + `review.state == "merged"` warning for legacy stores, and add a warning
      for a `closed` milestone whose `landed[]` does not cover every declared line, and for a
      `landed[]` entry naming a line the declaration does not recognise.
- [ ] **Separately from the landing write**: extend `state-write.sh`'s milestone-staleness reset
      so the two triggers that already drop the whole `review` key (reopen from `closed`;
      gaining a member not in the pre-transform batches union) additionally drop every `landed[]`
      entry, printing one stderr line per reset naming the milestone and the trigger. Decisions D5
      states the deadlock this closes. This is its own task item, not a tail of the write above:
      it edits a different file, fires on a different trigger, and needs its own fixture.
- [ ] **Suite, omission direction**: assert a milestone with a `landed[]` entry for line A is
      reported landed on A by `milestone_landed_on_line` and is omitted from the candidate set a
      cut for A would consume.
- [ ] **Suite, offering direction of the same pair**: assert the same milestone is still reported
      *not* landed on line B and is still offered for a cut against B.
- [ ] **Suite**: with two declared lines and one landed, `reconcile` records the landing, does
      **not** close the milestone, and the regenerated `specs/ROADMAP.md` still shows it; after the
      second line lands, `progress.status` becomes `closed` and the milestone leaves the rendered
      file.
- [ ] **Suite**: a no-declaration regression case asserting `reconcile`'s close behaviour and the
      rendered `specs/ROADMAP.md` are byte-identical to the starting commit's.
- [ ] **Suite**: a `test-state-write-roadmap-regen.sh` fixture for the `landed[]` reset on each of
      the two triggers, and a negative case proving a `slice-series.sh`-shaped close (status to
      `closed`, `landed[]` appended, no member change) satisfies neither trigger and is untouched.
- [ ] **Suite**: a `test-validate-state.sh` fixture per new clause-(o) warning, plus a negative
      case for a correctly-landed closed milestone.

**Timing**: 3.5 hours

**Depends on**: 1, 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the research report enumerated five writers and five readers of
`review.state` using two differently-shaped greps; this phase changes one writer
(`ss_cmd_reconcile`), two readers (`roadmap-integration.sh`, `validate-state.sh`) and one reset
path (`state-write.sh`), leaving `milestone-review-handoff.sh` and
`migrate-roadmap-to-milestones.sh` untouched. Confirm at implementation time by re-running the
report's own writer-shaped enumeration (`grep -rn '\.review = \|del(\.review)\|review: {'
--include=*.sh agent-system/extensions/`) and checking that every hit outside this phase's four
declared scripts is unchanged.

**Tier Justification**: This phase changes `review.state`'s meaning across four scripts in two
extensions plus the generated `specs/ROADMAP.md`, and the change is semantic through *unchanged*
signatures -- `reconcile` simply stops writing a value `state-write.sh`'s reset trigger and
`roadmap-integration.sh`'s render filter both still read -- which is precisely the `interface`
row's stated blind spot ("behavior changes visible to other modules through unchanged
signatures"), so no cheaper tier covers this cross-cutting surface.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - `ss_cmd_reconcile`: landing-line
  resolution, the `landed[]` append/update inside the existing single `state-write.sh` call, the
  dropped `review = merged` write, the close conjunct, and the new report line.
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - the two-declared-line
  reconcile fixtures and the no-declaration regression case.
- `agent-system/extensions/core/scripts/roadmap-integration.sh` - the landed-aware render-drop
  condition.
- `agent-system/extensions/core/scripts/validate-state.sh` - the landed-aware Check 13 clause-(o)
  successor.
- `agent-system/extensions/core/scripts/state-write.sh` - `landed[]` reset on the two existing
  milestone-staleness triggers.
- `agent-system/extensions/core/scripts/tests/test-roadmap-generation.sh` - the two-line render
  case and the byte-identity regression.
- `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - one fixture per new
  clause-(o) warning plus a negative case.
- `agent-system/extensions/core/scripts/tests/test-state-write-roadmap-regen.sh` - the `landed[]`
  reset fixtures and the untouched-close negative case.

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-roadmap-generation.sh,test-validate-state.sh,test-state-write-roadmap-regen.sh,test-milestone-maturity-lib.sh,test-orchestrate-conclusion-roadmap.sh`
  passes with zero failures, run directly against the source store for the pre-redeploy reason
  stated in Phase 1. Baseline at the starting commit: all six suites passed.
- `bash .claude/scripts/validate-state.sh --deep` is **baseline-relative**: 0 FAIL, warning count
  unchanged at 1 (Check 14, `project_number 923`), per the measurement recorded above. Exit status
  checked, not only an output diff.
- `bash .claude/scripts/roadmap-integration.sh --regenerate` (or the `state-write.sh --regen-todo`
  path that chains it) leaves `specs/ROADMAP.md` byte-identical to the starting commit's, this
  repository declaring no landing lines.
- Under `/orchestrate`, this phase's `full` tier is discharged in-dispatch by
  `bash .claude/scripts/verify-touched.sh <this phase's eight declared paths>` scoped to those
  paths, with the complete gate set explicitly deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`), not independently run here. Gate 3 (doc-lint, a
  deployed-vs-source drift gate) is additionally deferred by name to Phase 5.

---

### Phase 5: Redeploy and reconcile the derived surfaces [NOT STARTED]

**Goal**: The deployed `.claude/**` tree matches the source store, every derived `line_count` is
current, and the drift gates every earlier phase deferred report clean.

**Tasks**:

- [ ] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` to
      reconcile the `line_count` fields both `index-entries.json` files' edited entries moved
      across Phases 1, 2 and 3.
- [ ] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the whole deployed tree from the
      source store.
- [ ] Re-read the two `index-entries.json` files after regeneration and confirm no
      registration-description `summary` reached by Phases 1-3's review conclusions is still
      inaccurate against the content as deployed.
- [ ] Run the gate-3 drift check every earlier phase deferred here by name and confirm it reports
      clean now that the deployed tree carries this task's edits.
- [ ] Confirm the deployed `slice-series.sh` exposes `series-find` and the keyed `landing-mode`
      accessors -- a true read of the deployed copy, which only this phase can take.

**Timing**: 1 hour

**Depends on**: 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: `generate-context-line-counts.sh --write` is expected to move exactly the
`line_count` fields of the five context/format/standards notes Phases 1-3 edited, and no other
entry. Confirm at implementation time with
`git diff -- agent-system/extensions/*/index-entries.json` that only `line_count` fields of those
five entries are in the diff; any `summary` or `keywords` hunk means a hand edit leaked in.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, an
  implicit scope claim over the entire deployed tree that no real declared path can express.
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration.
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation for the three
  core notes Phases 2 and 3 edited.
- `agent-system/extensions/git/index-entries.json` - `line_count` reconciliation for the contract
  note Phase 1 edited.

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 3 /home/benjamin/.config/nvim` reports a
  clean pass -- the deferred drift gate, now legitimately assertable because the redeploy has run.
  Absolute rather than baseline-relative: gate 3 was green at the starting commit (measured above).
- `bash .claude/scripts/verify-touched.sh <this phase's declared real paths>` for the scoped
  touched-path check.
- Under `/orchestrate`, the complete gate set (`bash .claude/scripts/verify-deploy.sh`) is owed
  once per invocation and is **deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`), not independently run as this phase's own criterion.
  Standalone, with no orchestration close to defer to, this phase runs
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- `bash .claude/scripts/validate-state.sh --deep` baseline-relative: 0 FAIL, warning count
  unchanged at 1.

---

## Testing & Validation

- [ ] **DONE WHEN clause 1**: the suite proves a `pr` series and a `squash` series build from one
      work ref against two targets with neither refusing the other, and `series-find` resolves the
      right document and mode for each target (Phase 1).
- [ ] **DONE WHEN clause 2, omission direction**: a milestone landed on one line is omitted from a
      draft for that line (Phase 4).
- [ ] **DONE WHEN clause 2, offering direction**: the same milestone is still offered for the
      other line (Phase 4).
- [ ] **DONE WHEN clause 3**: the roadmap shows that milestone open until both lines land, and
      drops it once they have (Phase 4).
- [ ] **DONE WHEN clause 4**: `abandon` succeeds on a series with pushed branches and no open
      request, printing the delete line per slice (Phase 1).
- [ ] No-declaration regression: with no `landing_lines` key, `reconcile`'s close behaviour, the
      rendered `specs/ROADMAP.md`, and `batch_admission_evaluate`'s output are all byte-identical
      to the starting commit's (Phases 2 and 4).
- [ ] Legacy compatibility: a milestone carrying `review.state == "merged"` and no `landed[]`
      reads as landed on the first declared line at every consumer, with no migration pass
      (Phases 3 and 4).
- [ ] Reset symmetry: a reopen or member-add drops `landed[]` on the same triggers that already
      drop `review`, and a `slice-series.sh`-shaped close fires neither (Phase 4).
- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --quiet --only test-slice-series.sh,test-batch-admission-lib.sh,test-milestone-maturity-lib.sh,test-validate-state.sh,test-roadmap-generation.sh,test-milestone-review-handoff.sh,test-state-write-roadmap-regen.sh,test-orchestrate-conclusion-roadmap.sh,test-index-entries-schema.sh`
      passes with zero failures (baseline at the starting commit: 9 passed, 0 failed).
- [ ] `bash .claude/scripts/validate-state.sh --deep`: 0 FAIL, warning count unchanged at 1.
- [ ] Gate 3 clean after the Phase 5 redeploy; the complete gate set discharged at the
      orchestration close.

## Artifacts & Outputs

- `specs/931_slice_per_line_series_mode_and_milestone_state/plans/01_per-line-series-and-milestone-landing.md` (this file)
- `specs/931_slice_per_line_series_mode_and_milestone_state/summaries/01_per-line-series-and-milestone-landing-summary.md` (at completion)
- A `series-find` subcommand and keyed `landing-mode` accessors in
  `agent-system/extensions/git/scripts/slice-series.sh`
- A `batch_admission_landing_lines` reader in
  `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`
- A `landed` array on `roadmapMilestoneEntry` in
  `agent-system/extensions/core/context/schemas/state-schema.json`
- Two per-line predicates in `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh`
- Documentation in `slice-landing-modes.md`, `repo-level-declarations.md`,
  `roadmap-entry-template.md` and `roadmap-format.md`
- New fixtures in five suites

## Rollback/Contingency

Each phase commits per green sub-step, so the cheapest rollback is `git revert` of the phase's own
commits -- no working-tree discard, no snapshot needed.

If a phase must be rolled back while its edits are still uncommitted, take a durable checkpoint
first with `bash .claude/scripts/git-snapshot.sh 931 --no-revert`, which records the tree without
reverting it. Only a genuine rollback uses the default reverting form; see
`context/contracts/recovery.md`'s rollback rung for that invocation shape, including its
out-of-scope override flag. The tree already carries five uncommitted source-store edits belonging
to another task (dispatch dirty-tree warning), so a whole-tree revert would destroy work this task
did not create -- never take one.

Phase-specific contingencies:

- **Phase 3's schema change is the one edit with cross-repository blast radius.** If `--deep`
  starts failing in a consumer repository, reverting that single commit restores
  `additionalProperties: false`'s prior shape; no writer depends on it until Phase 4.
- **If Phase 4's no-declaration byte-identity regression fails**, the per-line conjunct is being
  evaluated over an empty set rather than skipped. Fix forward by correcting
  `milestone_landed_on_every_line`'s skipped verdict; do not relax the regression assertion.
- **If `deploy-headless.sh` in Phase 5 leaves the tree inconsistent**, re-run it: the generator is
  deterministic and idempotent over its own source inputs, so re-running is the correct recovery
  for a generated-file collision, never a manual merge of generated content.
