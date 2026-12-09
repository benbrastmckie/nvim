# Implementation Plan: Task #756

- **Task**: 756 - slice_greenness_anticipated_at_proposal
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: Shares write territory (`commands/slice.md`, `scripts/tests/test-slice-series.sh`) with tasks 748, 750, 752 — batch-serialized, not excluded
- **Research Inputs**: specs/756_slice_greenness_anticipated_at_proposal/reports/01_slice-greenness-at-proposal.md
- **Artifacts**: plans/01_slice-greenness-at-proposal.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

`/slice` learns a division's gate greenness only after each slice is built (STEP 5 runs
`slice-greenness.sh` per built ref), so a division that cannot be green is approved and built
before anyone learns it. This plan adds proposal-time REPORTING over the already-shipped
mechanisms: a three-state greenness-verifiability statement at STEP 3/STEP 4 derived from
`verification_scope.closing_gate` / `project_gates`, and a per-slice predicted-gate-status
report in STEP 4's proposal table derived from `coupled_generated_surfaces` trigger matches.
It separately closes one unrelated leak in the same file — STEP 4a of `/slice --plan` writes a
plan file into the tracked `slice_plan_dir` and leaves it uncommitted — by having STEP 4a commit
the file it just wrote. No new gate, no new refusal, no new declaration schema, and STEP 4's
prompt arms stay unchanged in count and meaning.

### Research Integration

The research report settled the shape this plan is built on, and three findings drive the phase
order:

- Part (a) and part (b) are governed by **different** declaration fields and must never be
  collapsed into one boolean. `closing_gate` absence is what produces `slice-greenness.sh`'s
  post-build exit-20 skipped report, so it alone governs the "unverifiable" statement.
  `project_gates` carries the per-entry `input_corpus` a trigger-matched generated path can be
  tested against, so it alone can support a NAMED per-slice prediction. Three states are
  rendered, not two: neither declared / only `project_gates` / `closing_gate` declared.
- The per-slice prediction has no existing implementation, but both halves exist as proven
  primitives: `validate-artifact.sh`'s inline `_cgs_*` reader (trigger-match plus
  missing-generated-path test) and `verification-scope-lib.sh`'s `verification_scope_project_gates`
  (`input_corpus` reader). Nobody intersects them today.
- Implementing the first as a second consumer trips a promotion
  `context/standards/repo-level-declarations.md` already names by name, which is why the library
  promotion is Phase 1 rather than deferred tidiness.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and `roadmap_flag` is not set; no roadmap phases
are added and no roadmap file was consulted.

### Premise Re-Validation (carried figures checked against live state)

Every carried figure the dispatch's Premise Re-Validation block extracted was re-derived at
plan-authoring time against the source store at starting commit `f733a6484`. Results, stated
explicitly even where they only confirm the description unchanged:

| Carried claim | Source | Live result at `f733a6484` |
|---|---|---|
| STEP 5 runs `slice-greenness.sh` per built slice | description | CONFIRMED — `commands/slice.md:817` (`check --only <id>`), `:1011` (whole-series form), `:560` (STEP 4's own "STEP 5 runs ..." sentence) |
| `slice_plan_dir` sits outside the orchestrator state territory | description | CONFIRMED — `batch-admission-lib.sh:145`, `BATCH_ADMISSION_STATE_TERRITORY=("specs" ".claude-extensions.json" ".memory")` |
| An uncommitted `slice_plan_dir` path already has a named cause-guess | report | CONFIRMED verbatim — `batch-admission-lib.sh:416` |
| `coupled_generated_surfaces` declared by no repository | description | CONFIRMED for THIS repository — `.claude-extensions.json` has no `coupled_generated_surfaces`, no `verification_scope`, no `slice_plan_dir` key |
| `scripts/lib/coupled-surface-lib.sh` is an unclaimed filename | report | CONFIRMED — absent from `agent-system/extensions/core/scripts/lib/` |
| The promotion trigger is recorded in the declarations doc | report | CONFIRMED — `repo-level-declarations.md:133-138`, "a second consumer is the recorded trigger to promote it to `scripts/lib/`" |
| STEP 2.5 commits with an explicit file list and no `--task` | report | CONFIRMED — `commands/slice.md:349-356` |
| STEP 4b mints `sess_slice_<series_id>` | report | CONFIRMED — `commands/slice.md:711`, `:717` |
| `slice-series.sh` subcommand surface is pinned at six | report | CONFIRMED in the script header (`slice-series.sh:13`); the *test suite* does NOT assert the count — `grep 'exactly six\|SUBCOMMANDS'` over `test-slice-series.sh` returns nothing. The report's "the test suite asserts that count" is CORRECTED here: only the script's own header pins it |
| `rules/git-workflow.md` System Operations table has no slice row | report | CONFIRMED — four rows (`todo:`, `errors:`, `review:`, `sync:`), no `slice:` row |
| `commands/slice.md` is 1194 lines | report | CORRECTED — 1193 lines in both the source store and the deployed copy. Immaterial to the work; recorded so no later step treats 1194 as a fixture |

## Goals & Non-Goals

**Goals**:

- STEP 3/STEP 4 state explicitly, at proposal time, which of three greenness-verifiability
  states the current repository is in, using the same phrase STEP 5 already uses for the
  undeclared case so the two surfacings read as one fact stated twice.
- STEP 4's proposal table carries a per-slice predicted-gate-status report derived from
  `coupled_generated_surfaces` trigger matches intersected with `project_gates[].input_corpus`,
  printed beside the table the existing four prompt arms act on.
- `validate-artifact.sh`'s inline `_cgs_*` reader is promoted to
  `scripts/lib/coupled-surface-lib.sh` and sourced by both consumers, behavior preserved.
- STEP 4a commits the plan file it writes, on both its write paths, through
  `git-commit-scoped.sh` with an explicit single-file pathspec; the printed next-step line stops
  instructing a commit that already happened.
- `rules/git-workflow.md`'s System Operations table gains the slice-plan commit row.
- `scripts/tests/test-slice-series.sh` covers the undeclared-repository path and the
  declared-with-predicted-red path, and pins that a STEP 4a-shaped commit leaves `slice_plan_dir`
  clean.

**Non-Goals**:

- Declaring `verification_scope.project_gates`, `closing_gate`, or
  `coupled_generated_surfaces` in this or any consumer repository. That is a repo-local
  `/meta --local` act filed from the declaring repository.
- Rebuilding `slice-greenness.sh`, its `check --only <id>` form, its exit-20 skipped report, the
  declaration schemas, or STEP 4's prompt family.
- Adding a seventh `slice-series.sh` subcommand, a new gate, a new refusal, or a new declaration
  schema field.
- Defining task 748's "preparation required" trigger set, or re-implementing its prompt arm.
  Part (b)'s output is a natural feed into that definition; supplying this one condition's signal
  is the whole of this plan's relationship to it.
- Re-litigating whether slice size is a defect. This plan is about gate greenness only; the size
  bar stays descriptive reporting.
- Changing how admission RESPONDS to a dirty tree. This plan removes one cause of a dirty tree;
  the response is owned separately.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Collapsing `closing_gate` and `project_gates` into one flag misrepresents what the post-build check verifies | H | M | Phase 2 renders three textually and structurally separate states; Phase 3's prediction never names `closing_gate` as a predicted subject, because it has no `input_corpus` to narrow by |
| A second, copied `_cgs_*` reader silently diverges from `validate-artifact.sh`'s fail-open and malformed-entry-dropping behavior | H | M | Phase 1 performs the promotion before any second consumer exists; Phase 3 sources the shared library and never copies the reader |
| The new static assertions over `commands/slice.md` read the STALE deployed copy, since `test-slice-series.sh` resolves `CMD` deploy-tree-first | H | H | Phase 5 authors them; their green verification is deferred BY NAME to Phase 6, the redeploy phase (true-read mechanism (i)) |
| Gates 3, 5 and 13 compare deployed against source and go red the moment Phase 1 commits a source-store edit | M | H | Every pre-redeploy phase's criteria defer gates 3/5/13 by name to Phase 6; no phase asserts an absolute clean pass on them before the redeploy lands |
| The STEP 4a commit fixture needs `git-commit-scoped.sh`, which serializes through `specs/.commit-lock/` | M | M | Phase 5's fixture sandbox creates `specs/` before invoking the script; if the lock proves unusable in a sandbox, the fixture asserts the identical staged-then-committed outcome via the same explicit single-file pathspec and records the deviation rather than widening the pathspec |
| `git-workflow.md` is an eager-loaded rule file; any addition touches the eager-context surface | L | M | Phase 4 adds exactly one table row; its criteria are phrased relative to the plan-time measured baseline below, never as an absolute pass |
| Adding `slice-gate-forecast.sh` without a matching `test-slice-gate-forecast.sh` leaves it unmapped by the suite selector, so every future touch triggers a full sweep | M | H | Phase 5 creates `test-slice-gate-forecast.sh` as the script's own suite, which both maps it for the selector and houses the fixture-driven forecast cases |

### Measured baselines at the starting commit

The task's starting commit is `f733a6484`. Measured once, at plan time, and held fixed:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-validate-artifact.sh,test-manifest-scripts-sync.sh` (source-store mode) — **3 passed, 0 failed, 0 skipped**. GREEN, so absolute criteria over these three suites are correct and preferred.
- `bash .claude/scripts/validate-context-budgets.sh` — **FAIL, exit 1, 10 violations** (agent budgets OK; tier classification OK; 4 dead entries; 1 redundant double-loading entry, `standards/source-store-deploy-boundary-narrative.md`). NOT green, so any criterion naming this gate is phrased baseline-relative: *violations unchanged at 10*.
- `bash .claude/scripts/measure-eager-context.sh` (check mode) — **CHECK PASSED**, 0 volatile-file hits; TOTAL 75545 B / 18886 est. tokens.
- Deployed-vs-source drift: the dispatch's own deploy-freshness context reports the deployed `.claude/` tree already STALE for extension `core` at invocation start. Gates 3, 5 and 13 are the drift gates (identified from `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`), and they are red before this plan writes anything.

## Decisions

- **Three states, not a boolean.** `closing_gate` alone governs the "unverifiable" statement;
  `project_gates` alone governs the predicted-red report. A repository can declare either
  without the other, and the BimodalLogic evidence in the task record names four distinct gate
  commands rather than one closing gate — exactly the `project_gates`-without-`closing_gate`
  shape.
- **The forecast lives in a sibling script, not a seventh subcommand.**
  `agent-system/extensions/git/scripts/slice-gate-forecast.sh`, following
  `slice-greenness.sh`'s already-established "sibling script, never a sixth subcommand"
  precedent. `slice-series.sh` is not edited by this plan at all.
- **The per-slice concrete path set is recomputed in the forecast script, not exposed by
  `slice-series.sh`.** `ss_check_assignment_and_globs` computes it internally but emits only
  aggregate counters; the glob-match idiom (`[[ "$p" == ${pattern} ]]`, `slice-series.sh:384`) is
  re-run over the diff STEP 4 already captures and each slice's own declared `paths`.
- **The promotion happens in this task, not later.** `repo-level-declarations.md` already
  records a second consumer as the trigger; Phase 3 is that second consumer.
- **STEP 4a's commit fires on both write paths.** An overwritten-but-uncommitted plan is exactly
  as dirty as a freshly-written one, and nothing in the state-territory exclusion distinguishes
  them.
- **STEP 4a's commit follows two in-file precedents rather than inventing a third convention**:
  STEP 2.5's explicit file list with no `--task` argument, and STEP 4b's
  `sess_slice_<series_id>` session literal. The message scope prefix is `slice:`, already live
  in STEP 2.5's own commit message.
- **A STEP 4a commit failure is surfaced, never swallowed.** The `plan written <path>` line stays
  (the file is on disk either way), but a named warning instructs the operator to commit that one
  path by hand. A silent non-blocking swallow would reintroduce the leak one step later and now
  unreported.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |
| 4 | 5 | 1, 3, 4 |
| 5 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Promote the `coupled_generated_surfaces` reader to a shared library [COMPLETED]

**Goal**: `scripts/lib/coupled-surface-lib.sh` exists as the single reader of
`coupled_generated_surfaces`, sourced by `validate-artifact.sh` with byte-identical behavior, so
Phase 3 can consume it instead of copying it.

**Tasks**:

- [x] Create `agent-system/extensions/core/scripts/lib/coupled-surface-lib.sh`, moving
      `_cgs_find_repo_root`, `_cgs_resolve_repo_root`, `_cgs_load_entries_json` and `_cgs_entries`
      out of `validate-artifact.sh` verbatim. Give the library the sourced-never-executed posture
      `suite-selection-lib.sh` documents in its own header: set no shell options, never call
      `exit`, and keep the public names (the four reader functions) un-unset while internals stay
      `local`. *(completed)*
- [x] Have `validate-artifact.sh` source the new library in place of the removed inline block,
      leaving every call site (`_cgs_repo_root`, `_cgs_declared_entries`, the per-phase
      trigger-match loop) textually unchanged. Resolve the library the same deploy-tree-first way
      the script already resolves its other sourced libraries — do not hardcode a single path.
      *(completed: `${BASH_SOURCE[0]}`-relative candidate list, exit 5 on missing, matching the
      phase-heading-patterns.sh/plan-status-line.sh precedent)*
- [x] Register `lib/coupled-surface-lib.sh` in `agent-system/extensions/core/manifest.json`'s
      `provides.scripts` array, in the array's existing sort position. *(completed)*
- [x] Rewrite `repo-level-declarations.md`'s "Single-consumer inline-reader decision" paragraph
      (lines 133-138 at `f733a6484`) to record the promotion as DONE and name both consumers,
      and correct the `## See Also` line that calls `validate-artifact.sh` "the sole current
      reader of `coupled_generated_surfaces`". *(completed)*
- [x] **Registration-description review** (owed because this phase rewrites the CONTENT of a
      registered context note): read `index-entries.json`'s `summary` for
      `standards/repo-level-declarations.md` against the new content and reach a stated
      conclusion. Measured at plan time: that summary enumerates `derived_artifact_probes`, its
      fail-open guarantee, bounded execution, the first-blocking-staleness-gate claim, and the
      milestone maturity predicate family — and names neither `coupled_generated_surfaces` nor
      `verification_scope`, both of which the file already documents. The conclusion is therefore
      already determined: the summary needs updating, not merely reviewing. Extend it to name
      `coupled_generated_surfaces` and `verification_scope`. For the README half of the
      obligation: `agent-system/extensions/core/README.md` carries no per-context-file row for
      this path (grep returns nothing), so there is no row to update — record that conclusion
      rather than leaving the half unanswered. *(completed: summary extended; confirmed README.md
      has no row for this path)*
- [x] Regenerate the derived `line_count` for the edited note:
      `bash .claude/scripts/generate-context-line-counts.sh --write`. Measured at plan time,
      `index-entries.json`'s `line_count` for this path is 893 and `wc -l` agrees, so this phase's
      edit will move it. *(completed: 893 -> 898)*
- [x] Reference no task numbers in any file this phase touches
      (`rules/no-task-references-in-deliverables.md`) and state the current design only, never
      this plan's own draft history (`rules/no-record-versioning-in-deliverables.md`).
      *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: the extraction is hypothesized to move exactly four functions
(`_cgs_find_repo_root`, `_cgs_resolve_repo_root`, `_cgs_load_entries_json`, `_cgs_entries`),
leaving every `_cgs_*` *variable* and the per-phase trigger-match loop in `validate-artifact.sh`.
Confirm at implementation time with
`grep -n '_cgs_' agent-system/extensions/core/scripts/validate-artifact.sh` before and after: the
four `_cgs_*() {` definition lines disappear and no other `_cgs_` occurrence changes. The
carried line window (461-530 for the helper block, 575-578 and 875-925 for the call sites,
measured at `f733a6484`) is a plan-time read, not a fixture — re-locate by name, never by line.

**Tier Justification**: `full` because `validate-artifact.sh` is the shared artifact validator
every gate-out invocation runs against every report, plan and summary, and `manifest.json` is
the deploy manifest every category-parity gate reads — a cross-cutting pair no single-module or
one-hop-dependent build observes. Measured for the record: `suite_selection_select` over this
phase's whole declared path set returns 52 real suite basenames alongside the sentinel, i.e.
effectively the whole battery, which is why no cheaper tier is claimable here.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/coupled-surface-lib.sh` - new; the four promoted `_cgs_*` reader functions
- `agent-system/extensions/core/scripts/validate-artifact.sh` - existing; sources the library in place of the inline helper block
- `agent-system/extensions/core/manifest.json` - existing; registers the new library in `provides.scripts`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - existing (893 lines at `f733a6484`, confirmed present); rewrites the single-consumer paragraph and the See Also line. If the paragraph has moved or been rewritten by a concurrent task by the time this phase runs, re-locate it by its heading text ("Single-consumer inline-reader decision") and amend whatever is there; do not skip the task and do not invent a replacement paragraph elsewhere
- `agent-system/extensions/core/index-entries.json` - existing (confirmed to carry an entry for `standards/repo-level-declarations.md`); `summary` extended and derived `line_count` regenerated

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-artifact.sh,test-manifest-scripts-sync.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh` run directly from the source store — the real pre-redeploy evidence, since `verify-touched.sh` resolves its `run-all.sh` from the deployed mirror first. `test-validate-artifact.sh` and `test-manifest-scripts-sync.sh` were measured GREEN at `f733a6484`, so an absolute pass is the criterion for those two.
- The six `coupled_generated_surfaces` fixtures `test-validate-artifact.sh` already pins (matched-and-missing warning, no-false-positive, absent-key fail-open, malformed-entry drop, `--strict` promotion, no-trigger-match) all still pass — this is the behavior-preservation claim the extraction rests on.
- Gates 3, 5 and 13 (deployed-vs-source drift, identified from `gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are DEFERRED BY NAME to Phase 6, the `__WHOLE_TREE__` redeploy phase. They are already red at `f733a6484` and this phase's commits make them redder by design; no absolute clean pass is asserted here.

---

### Phase 2: State the greenness-verifiability condition at proposal time [COMPLETED]

**Goal**: STEP 3 and STEP 4 say, before anything is written or built, which of three
greenness-verifiability states the current repository is in — replacing the situation where the
undeclared case surfaces only later as a post-build exit-20 skipped report.

**Tasks**:

- [x] Source `verification-scope-lib.sh` in STEP 1's existing source block (which already does
      `source .claude/scripts/lib/batch-admission-lib.sh` and
      `source .claude/scripts/lib/milestone-maturity-lib.sh` at `commands/slice.md:81-82`), and
      resolve `verification_scope_closing_gate` and `verification_scope_project_gates` for the
      project root STEP 1 already resolved. *(completed)*
- [x] Add a printed, no-question line to STEP 3, beside the existing `bar` line, rendering the
      resolved state. Three states, never a boolean:
      **neither declared** — greenness is UNVERIFIABLE in this repository: no declared gate of
      either kind, so `/slice` can neither predict nor later confirm it;
      **`project_gates` present, `closing_gate` absent** — no post-build whole-tree confirmation
      will run (STEP 5's exit-20 skipped report is still coming), but STEP 4's table predicts per
      slice against the N declared project gates;
      **`closing_gate` present** — post-build confirmation WILL run at STEP 5/STEP 6 (today's
      behavior, unchanged), and STEP 4's table additionally predicts against any declared
      `project_gates`. *(completed)*
- [x] Reuse, for the undeclared case, the exact phrase STEP 5 already uses (`no
      verification_scope.closing_gate declared in this repository`) so the proposal-time and
      post-build surfacings read as one fact stated twice, not two different claims.
      *(completed)*
- [x] Extend STEP 4's existing standing sentence beneath the proposal table — the one that today
      reads "No per-slice check ran; nothing here proves slice `b` builds or passes without slice
      `c`. STEP 5 runs `slice-greenness.sh` after each build to answer that for the slice just
      built." — so it names the resolved state rather than implying a confirmation that will not
      run. Keep the sentence's existing "state explicitly, once, beneath the table" posture.
      *(completed)*
- [x] Change no prompt arm, no option label, no option count, and add no second
      `AskUserQuestion` call anywhere in STEP 4. *(completed: diff read-through confirms the
      options array and footer arm list are untouched)*
- [x] Reference no task numbers and add no version/draft-history language to `commands/slice.md`.
      *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md` — the one command "narrow" means, over this phase's single declared path.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - existing (1193 lines at `f733a6484`); STEP 1's source block gains `verification-scope-lib.sh`, STEP 3 gains the three-state line, STEP 4's standing sentence beneath the table is extended

**Verification**:

- A diff read-through confirming every changed hunk lies inside STEP 1's source block, STEP 3, or STEP 4's standing sentence, and that STEP 4's `options` array and footer arm list are untouched (`approve / adjust bar / revise / cancel`, plus `create prep task` under its existing visibility rule).
- `bash agent-system/extensions/git/scripts/tests/test-slice-series.sh` run directly from the source store still passes. It was measured GREEN at `f733a6484`, so an absolute pass is the criterion. NOTE: this suite resolves `commands/slice.md` deploy-tree-first, so it reads the STALE deployed copy here — a pass therefore attests only that this phase broke no EXISTING assertion, never that this phase's own new prose is present. The presence assertions are Phase 5's deliverable, verified at Phase 6.
- In THIS repository, which declares no `verification_scope` at all (confirmed at plan time), the new line must render the "neither declared" state. Confirm by executing the resolved reader calls by hand against the repository root and reading the two empty results.
- Gates 3, 5 and 13 are DEFERRED BY NAME to Phase 6.

---

### Phase 3: Forecast per-slice predicted gate status from declared couplings [COMPLETED]

**Goal**: STEP 4's proposal reports, per proposed slice, which declared project gates would be
red — derived from `coupled_generated_surfaces` trigger matches intersected with
`project_gates[].input_corpus` — so a division that cannot be green can be revised before any
ref is built.

**Tasks**:

- [x] Create `agent-system/extensions/git/scripts/slice-gate-forecast.sh` as a sibling script
      (never a seventh `slice-series.sh` subcommand). It sources the Phase 1 library
      (`coupled-surface-lib.sh`) and `verification-scope-lib.sh`, resolving both the same
      deploy-tree-first way `slice-greenness.sh` already resolves its own sourced core libraries
      — cross-extension sourcing of a core `scripts/lib/` file is already established practice.
      *(completed)*
- [x] Implement the forecast as: for each proposed slice, derive its concrete assigned diff paths
      by re-running `ss_check_assignment_and_globs`'s own glob-match idiom
      (`[[ "$p" == ${pattern} ]]`, `slice-series.sh:384`) against the diff STEP 4 already captures
      (`git diff --name-status <target> ${work_ref}`) and that slice's declared `paths`. Then for
      each declared `coupled_generated_surfaces` entry whose `trigger_glob` matches an assigned
      path AND whose `generated_paths` are not fully covered by that same assigned-path set, test
      each missing `generated_paths` member against every declared `project_gates[].input_corpus`
      by path-prefix match, and report the matching gate name(s) as predicted RED for that slice,
      naming the triggering glob and the missing generated path(s). *(completed; hand-verified
      against a throwaway fixture: trigger match + missing generated path inside a declared
      gate's input_corpus reports that gate predicted RED)*
- [x] A slice with no match predicts GREEN **against the declared project gates only**. Never
      predict for or against `closing_gate`: it carries no `input_corpus` to narrow by, so it can
      only be the subject of Phase 2's coarser declared-or-not statement. *(completed)*
- [x] Preserve the fail-open posture on absence end to end: no `.claude-extensions.json`, no
      `jq`, an absent or empty `coupled_generated_surfaces`, an absent `project_gates`, or a
      malformed entry each produce a reported no-op, never a refusal and never a nonzero exit
      that could stop `/slice`. *(completed: project_gates is resolved BEFORE the candidate
      document is even read, so a jq-less environment exits 0 before ever reaching a
      document-parsing step that would otherwise hard-depend on jq; hand-verified with jq
      entirely removed from PATH)*
- [x] Register `slice-gate-forecast.sh` in `agent-system/extensions/git/manifest.json`'s
      `provides.scripts` array. *(completed)*
- [x] Add `Bash(.claude/scripts/slice-gate-forecast.sh:*)` to `commands/slice.md`'s
      `allowed-tools` frontmatter line. Add neither `Agent` nor `Skill` — `test-slice-series.sh`
      asserts twice that this line names neither. *(completed)*
- [x] Wire the invocation into STEP 4: print the forecast as new row(s)/column content beside the
      existing proposal table, after `check` succeeds and before the approve question. Keep it
      textually and structurally separate from the existing `generated   none declared; every
      path counts toward the bar` line, which is an unrelated bar-counting exemption placeholder,
      not a greenness statement. *(completed)*
- [x] Keep all six existing fixed footer lines printed with zeros shown as zeros, and change no
      prompt arm, label, or count. *(completed)*
- [x] Do not edit `agent-system/extensions/git/scripts/slice-series.sh` in this phase or any
      other: its subcommand surface stays at six and this plan adds nothing to it. *(completed:
      `git diff --stat` confirms byte-unchanged)*

**Timing**: 2.5 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: the forecast is hypothesized to need no new declaration-schema field and
no change to `slice-series.sh` — both halves of the computation read fields that already exist
(`coupled_generated_surfaces`' `trigger_glob`/`generated_paths`, `project_gates`' `input_corpus`)
and the per-slice path assignment is recomputable from data STEP 4 already holds. Confirm by
checking, before writing the script, that `git diff --name-status <target> ${work_ref}` and each
slice's declared `paths` array are both genuinely in hand at the point STEP 4 prints the table
(re-read STEP 4's drafting and defect-detector paragraphs), and that
`git diff --stat agent-system/extensions/git/scripts/slice-series.sh` is empty when this phase
closes.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/scripts/slice-gate-forecast.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/git/manifest.json` — the one command "narrow" means, over this phase's whole declared path set.

**Files to modify**:

- `agent-system/extensions/git/scripts/slice-gate-forecast.sh` - new; the forecast computation, fail-open on every absence
- `agent-system/extensions/git/commands/slice.md` - existing; `allowed-tools` gains the new script's grant, STEP 4 gains the forecast invocation and its printed rows
- `agent-system/extensions/git/manifest.json` - existing (`provides.scripts` currently lists five entries: `slice-series.sh`, `slice-greenness.sh`, and three `tests/` entries); registers the new script

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-manifest-scripts-sync.sh` run directly from the source store passes. Both were measured GREEN at `f733a6484`, so an absolute pass is the criterion.
- `bash -n agent-system/extensions/git/scripts/slice-gate-forecast.sh` and `shellcheck` clean, matching whatever posture the existing git-extension scripts already satisfy.
- Executed by hand against THIS repository, which declares neither key: the script exits 0 and reports a no-op, proving the fail-open path rather than asserting it.
- Executed by hand against a throwaway fixture root declaring both keys, with a slice whose assigned path matches a `trigger_glob` and whose missing generated path falls inside a declared gate's `input_corpus`: the named gate is reported predicted-RED for that slice. This is the hand-run precursor to Phase 5's fixture, not a substitute for it.
- Gates 3, 5 and 13 are DEFERRED BY NAME to Phase 6.

---

### Phase 4: STEP 4a commits the plan it writes [COMPLETED]

**Goal**: `/slice --plan` leaves no uncommitted file behind in `slice_plan_dir` on either of STEP
4a's write paths, and stops telling the operator to commit something already committed. This
phase is independent of Phases 2 and 3 in substance — it shares only the file.

**Tasks**:

- [x] In STEP 4a, immediately after the write to `<plan_dir>/<series_id>.json` and before the
      printed success line, commit that one file via
      `bash .claude/scripts/git-commit-scoped.sh --message "<msg>" --session
      "sess_slice_<series_id>" -- <plan_dir>/<series_id>.json`. An explicit single-file pathspec
      only — never a directory pathspec, never a glob, per `rules/git-workflow.md`'s
      over-staging prohibitions. No `--task` argument, matching STEP 2.5's own precedent
      (`/slice` carries no task number, and `git-commit-scoped.sh` documents the omitted form as
      byte-identical to a caller that never passes it). *(completed)*
- [x] Use `slice: write plan <series_id>` on the fresh-write path and `slice: update plan
      <series_id>` on the overwrite-an-already-matched-plan path. The commit fires on BOTH paths:
      an overwritten-but-uncommitted plan is exactly as dirty as a freshly-written one.
      *(completed)*
- [x] Rewrite the printed next-step line to drop the commit instruction while keeping the review
      guidance — "review the plan, or edit it and re-run `/slice --plan`" and the existing "when
      ready to put it in flight, run `/slice` (no flag)" line. Keep the `plan written <path>`
      line as written: it is true regardless of commit outcome, because the write precedes the
      commit attempt. *(completed)*
- [x] On commit failure, still print `plan written <path>`, then print a named warning
      instructing the operator to commit that one path by hand. Never fold the failure silently
      into the success line: a silent swallow reintroduces the leak one step later and now
      unreported. *(completed)*
- [x] Add one row to `rules/git-workflow.md`'s System Operations table: `Write/update slice plan`
      -> `slice: write plan {series_id}` / `slice: update plan {series_id}`. The `slice:` scope
      prefix is already live in the same command file (STEP 2.5's `slice: apply review fixes
      (<n> findings, <m> files)`), so this extends an existing convention under the file's own
      documented `{scope}: {action} {description}` shape rather than introducing a new one.
      *(completed)*
- [x] Add no task-number reference to either file. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/git/commands/slice.md agent-system/extensions/core/rules/git-workflow.md` — the one command "narrow" means, over this phase's whole declared path set.

**Files to modify**:

- `agent-system/extensions/git/commands/slice.md` - existing; STEP 4a gains the scoped commit and the rewritten next-step line
- `agent-system/extensions/core/rules/git-workflow.md` - existing; System Operations table gains the slice-plan row (four rows at `f733a6484`: `todo:`, `errors:`, `review:`, `sync:`)

**Verification**:

- A diff read-through confirming the commit call carries an explicit single-file pathspec, no `--task`, and the `sess_slice_<series_id>` session literal; that both write paths reach it; and that the next-step line no longer instructs a commit.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-validate-no-task-references.sh,test-guard-destructive-git.sh` run directly from the source store passes. `test-slice-series.sh` was measured GREEN at `f733a6484`; the other two are run here because this phase touches the commit-convention and git-guard surfaces.
- `bash .claude/scripts/validate-context-budgets.sh`: **violations unchanged at 10** relative to `f733a6484` (measured baseline above), and `bash .claude/scripts/measure-eager-context.sh` still reports 0 volatile-file hits. An absolute pass is NOT the criterion here — this gate fails at the starting commit for pre-existing reasons.
- Gates 3, 5 and 13 are DEFERRED BY NAME to Phase 6.

---

### Phase 5: Fixture coverage for both reporting paths and the STEP 4a commit [COMPLETED]

**Goal**: the undeclared-repository path, the declared-with-predicted-red path, and the STEP 4a
clean-`slice_plan_dir` outcome are each pinned by a fixture, so none of the three can silently
regress.

**Tasks**:

- [x] Create `agent-system/extensions/git/scripts/tests/test-slice-gate-forecast.sh` as
      `slice-gate-forecast.sh`'s own suite, following the deployed-shape sandbox convention
      `test-slice-series.sh` already uses (`common_test_repo_root` / `common_test_ext_root` /
      `common_test_resolve_subject`, never a fixed-depth parent walk). Creating this file also
      maps the new script for `suite_selection_select`, which otherwise returns `__FULL_SWEEP__`
      for every future touch of it. *(completed; 14 cases, all passing from the source store)*
- [x] Cover, in that suite: the **undeclared-repository path** — a fixture root whose
      `.claude-extensions.json` declares neither `verification_scope` nor
      `coupled_generated_surfaces` produces the reported no-op and the UNVERIFIABLE state, exit 0;
      and the **declared-with-predicted-red path** — a fixture root declaring `project_gates`
      with an `input_corpus`, plus a `coupled_generated_surfaces` entry whose `trigger_glob`
      matches a slice's assigned path and whose `generated_paths` member falls outside that
      slice's own path set and inside the declared gate's `input_corpus`, produces that gate named
      as predicted RED for that slice. Add the fail-open negative cases alongside: absent key,
      empty array, malformed entry, no `jq`. *(completed; also added a GREEN-path case: a slice
      whose own declared paths cover the generated path too)*
- [x] In `agent-system/extensions/git/scripts/tests/test-slice-series.sh`, add the two cases this
      task's DONE WHEN names at the command surface: a static assertion that STEP 3/STEP 4 carry
      the undeclared-greenness statement, and a static assertion that STEP 4's proposal carries
      the per-slice predicted-gate-status report. Declare the new script as a fourth subject
      alongside `SS`, `GUARD` and `CMD`, and update the suite's own header comment, which today
      describes it as covering `slice-series.sh` only. *(completed)*
- [x] Add the STEP 4a fixture: in a sandbox repository (with `specs/` created, since
      `git-commit-scoped.sh` serializes through `specs/.commit-lock/`), write a plan file into
      `slice_plan_dir` and run the exact invocation STEP 4a specifies — explicit single-file
      pathspec, no `--task`, `sess_slice_<series_id>` session literal — then assert
      `git status --porcelain <plan_dir>` is EMPTY. Pair it with a static assertion that STEP 4a's
      printed next-step line contains no commit instruction. *(completed; required installing
      git-commit-scoped.sh into the fixture's own deployed-shape sandbox rather than invoking the
      resolved $GCS path directly, since it resolves its own PROJECT_ROOT the same
      ${SCRIPT_DIR}/../.. way every script in this family does)*
- [x] Register `tests/test-slice-gate-forecast.sh` in
      `agent-system/extensions/git/manifest.json`'s `provides.scripts`. *(completed)*
- [x] Add no task-number reference to any test file. *(completed)*

**Timing**: 2 hours

**Depends on**: 1, 3, 4

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: three fixture groups are hypothesized to be sufficient for the DONE WHEN
bar — the undeclared path, the declared-with-predicted-red path, and the STEP 4a clean-tree pin
— plus the fail-open negatives. Confirm at implementation time by re-reading this task's own
DONE WHEN clauses against the authored case list, and by checking that
`test-slice-gate-forecast.sh`'s existence actually maps the new script: `suite_selection_select
agent-system/extensions/git/scripts/slice-gate-forecast.sh` must stop returning
`__FULL_SWEEP__`. Separately hypothesized and worth confirming cheaply:
`script-inventory.sh`'s `has_test` pairing is advisory only — a repo-wide grep at plan time found
no gate consuming it, and `shell-script-testing.md` records it as deliberately not reused — so a
missing pairing would not have been gate-blocking either way.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` invoked with this phase's three declared `Files to modify` paths passed explicitly as its `PATH...` arguments — the one command "narrow" means, over this phase's whole declared path set.

**Files to modify**:

- `agent-system/extensions/git/scripts/tests/test-slice-gate-forecast.sh` - new; the forecast script's own fixture-driven suite
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - existing (2315 lines at `f733a6484`); the two DONE-WHEN-named command-surface assertions, the STEP 4a fixture, the fourth declared subject, and the updated header comment
- `agent-system/extensions/git/manifest.json` - existing; registers the new test suite

**Verification**:

- `bash agent-system/extensions/git/scripts/tests/test-slice-gate-forecast.sh` run directly from the source store passes every new case, including the fail-open negatives. This suite's subject is the NEW script, for which no deployed copy exists, so `common_test_resolve_subject`'s deploy-tree-first fallback lands on the source store — a true read, with no redeploy needed.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-manifest-scripts-sync.sh,test-suite-selection-dual-copy.sh` run directly from the source store passes for every case that does not read `commands/slice.md`'s content.
- **TRUE-READ DEFERRAL, stated explicitly**: the new static assertions over `commands/slice.md` cannot be verified green in this phase. `test-slice-series.sh` resolves `CMD` deploy-tree-first (`commands/slice.md:45-47` of that suite at `f733a6484`), so before a redeploy it reads the STALE deployed copy, which carries none of Phases 2/3/4's prose. Their green verification is deferred BY NAME to **Phase 6**, the `__WHOLE_TREE__` redeploy phase — permitted mechanism (i), running at or after the redeploy. This is the correct shape stated up front, not a deviation to record later.
- Gates 3, 5 and 13 are DEFERRED BY NAME to Phase 6.

---

### Phase 6: Redeploy and close [COMPLETED]

**Goal**: the deployed `.claude/` tree is regenerated from the source store, the deferred
deployed-tree assertions and drift gates are discharged against a fresh tree, and the complete
gate set is accounted for.

**Tasks**:

- [x] Redeploy under the bounded-wait idiom: `timeout 540 bash .claude/scripts/deploy-headless.sh`
      with the Bash tool's own `timeout` parameter raised to 600000 (NOT its 120000 ms default),
      per `context/patterns/external-process-wait.md` Rule 1. The dispatch's deploy-freshness
      context already reports the deployed tree STALE for extension `core` before this plan wrote
      anything, so this redeploy discharges both that pre-existing staleness and every
      source-store edit Phases 1-5 committed. *(completed; a first redeploy surfaced an exec-bit
      regression on the two new Phase 3/5 files, written via a tool that doesn't set the
      executable bit -- fixed via a mode-only commit and a second, genuinely final redeploy)*
- [x] Confirm the regenerated tree actually carries this plan's work: the new
      `coupled-surface-lib.sh` and `slice-gate-forecast.sh` are present under
      `.claude/scripts/` and `.claude/scripts/lib/`, the new test suite is present under
      `.claude/scripts/tests/`, and `.claude/commands/slice.md` carries Phases 2/3/4's prose.
      *(completed: diff -q confirms every deployed copy matches its source-store original)*
- [x] Run the deferred deployed-tree assertions from Phase 5 — the static assertions over
      `commands/slice.md` that `test-slice-series.sh` resolves deploy-tree-first — and confirm
      they pass now that the deployed copy is current. *(completed: 137 passed, 0 failed, run
      against the deployed tree with no mode override; the dual-copy case C divergence recorded
      in Phase 5's handoff also resolved -- 8 passed, 0 failed)*
- [x] Hand-patch nothing under `.claude/**`. A hand-authored file there is silently wiped by the
      next regeneration; if the redeploy leaves a file wrong, fix the source store and redeploy
      again. *(completed: the exec-bit fix was applied to the source store and landed via
      redeploy, never hand-patched under .claude/**)*
- [x] Run this phase's own scoped touched-path check and record the deferral of the complete gate
      set to the orchestration close (see Verification below). *(completed: verify-touched.sh
      over this phase's own touched paths -- 2 selected suites, both green. The complete gate
      set, run as a side effect of deploy-headless.sh's own pipeline, surfaced two findings
      outside this phase's own named criteria -- the Gate 20 eager-load ceiling, partly
      attributable to this task's own Phase 4 git-workflow.md row (an already-named, accepted
      risk in this plan), and an unrelated skill-orchestrate/SKILL.md ceiling overshoot caused
      entirely by a concurrent, foreign commit landed during this dispatch's run -- both recorded
      via issue-record.sh and deferred BY NAME to the once-per-invocation batch close per the
      dispatch's own Batch Gate Deferral directive)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:

- `__WHOLE_TREE__` - the reserved sentinel; this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is an implicit scope claim over the entire deployed tree that no real declared path can express

**Verification**:

- `bash .claude/scripts/verify-touched.sh` with this phase's own touched paths passed explicitly (never the no-argument form, whose default derivation under a shared batch tree sweeps in every serialized sibling's edits too) — this phase's in-dispatch obligation under `/orchestrate`.
- **The complete gate set is DEFERRED to the orchestration close** — the once-per-invocation batch gate stage (`context/contracts/batch-gate-stage.md`) — not independently invoked as this phase's own criterion. Under a standalone, non-orchestrated run with no such close to defer to, run `bash .claude/scripts/verify-deploy.sh` directly instead.
- Gates 3, 5 and 13, deferred by name from every earlier phase, are discharged HERE: `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` reports no deployed-vs-source drift for any path this plan touched. Pre-existing findings unrelated to this plan's paths are held at whatever they were; a NEW drift naming one of this plan's own files is a failure.
- `bash .claude/scripts/validate-context-budgets.sh`: violations unchanged at 10 relative to `f733a6484`.
- Full `bash .claude/scripts/tests/run-all.sh --only test-slice-series.sh,test-slice-gate-forecast.sh,test-validate-artifact.sh,test-manifest-scripts-sync.sh` against the now-fresh DEPLOYED tree passes, including the previously-deferred `commands/slice.md` static assertions.

---

## Testing & Validation

- [ ] `test-slice-gate-forecast.sh` passes from both the source store and the deployed tree:
      undeclared-repository path, declared-with-predicted-red path, and every fail-open negative
      (absent key, empty array, malformed entry, no `jq`).
- [ ] `test-slice-series.sh` passes, including the two DONE-WHEN-named command-surface assertions
      and the STEP 4a clean-`slice_plan_dir` fixture.
- [ ] `test-validate-artifact.sh` passes with all six existing `coupled_generated_surfaces`
      fixtures green after the library extraction — the behavior-preservation claim Phase 1 rests
      on.
- [ ] `test-manifest-scripts-sync.sh` passes with all three newly-registered scripts
      (`lib/coupled-surface-lib.sh`, `slice-gate-forecast.sh`,
      `tests/test-slice-gate-forecast.sh`).
- [ ] `test-index-entries-schema.sh` and `test-generate-context-line-counts.sh` pass after
      Phase 1's `index-entries.json` edits.
- [ ] STEP 4's prompt arms are unchanged in count and meaning: four options plus `create prep
      task` under its existing visibility rule, one `AskUserQuestion` call, and all six fixed
      footer lines still printed with zeros as zeros.
- [ ] `agent-system/extensions/git/scripts/slice-series.sh` is byte-unchanged by this plan
      (`git diff --stat` empty for that path), so its pinned six-subcommand surface is untouched.
- [ ] Gates 3, 5 and 13 report no NEW deployed-vs-source drift for any path this plan touched,
      after Phase 6's redeploy.
- [ ] `validate-context-budgets.sh` violations unchanged at 10 relative to `f733a6484`.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/coupled-surface-lib.sh` — the promoted
  `coupled_generated_surfaces` reader, sourced by both consumers
- `agent-system/extensions/git/scripts/slice-gate-forecast.sh` — the per-slice predicted-gate
  forecast, fail-open on every absence
- `agent-system/extensions/git/scripts/tests/test-slice-gate-forecast.sh` — the forecast script's
  own fixture-driven suite
- `agent-system/extensions/git/commands/slice.md` — STEP 1's source block, STEP 3's three-state
  line, STEP 4's forecast report and extended standing sentence, STEP 4a's scoped commit and
  rewritten next-step line, and the `allowed-tools` grant
- `agent-system/extensions/core/rules/git-workflow.md` — the System Operations slice-plan row
- `agent-system/extensions/core/scripts/validate-artifact.sh` — now sources the shared reader
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` — the
  promotion-complete paragraph and corrected See Also line
- `agent-system/extensions/core/index-entries.json` — updated `summary` and regenerated
  `line_count`
- `agent-system/extensions/core/manifest.json`, `agent-system/extensions/git/manifest.json` —
  the three new script registrations
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` — the DONE-WHEN-named cases
  and the STEP 4a fixture
- A regenerated `.claude/` deploy tree (Phase 6)

## Rollback/Contingency

Every phase commits per green sub-step, so the unit of rollback is a commit, not the working
tree. To back out a phase, revert its own commits in reverse order and redeploy under the same
bounded-wait idiom Phase 6 uses; the deployed tree is a disposable artifact and never needs
hand-repair.

Two phases are independently revertible without touching the rest: Phase 4 (STEP 4a's commit and
the `git-workflow.md` row) shares only the file with the greenness work and nothing depends on
it, and Phase 1's library extraction can be reverted by restoring the inline `_cgs_*` block in
`validate-artifact.sh` — but only if Phase 3 is reverted first, since Phase 3 is the second
consumer the promotion exists to serve.

If a rollback must discard uncommitted work rather than revert a commit, take a durable
checkpoint first — `bash .claude/scripts/git-snapshot.sh 756 --no-revert` for an ordinary
defensive checkpoint — and for a genuine revert-the-tree rollback follow
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag. Note the dispatch's standing dirty-tree warning: the pre-existing
uncommitted `agent-system/extensions/sapience/settings-fragment.json` was not created by this
work and must never be staged by any commit this plan makes.
