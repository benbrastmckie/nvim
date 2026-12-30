# Implementation Plan: Task #941

- **Task**: 941 - Give /slice a batched, operator-selected force-with-lease re-push path
- **Status**: [IMPLEMENTING]
- **Effort**: 10 hours
- **Dependencies**: None
- **Research Inputs**: specs/941_slice_batched_force_repush_selection/reports/01_slice-batched-force-repush.md
- **Artifacts**: plans/01_slice-batched-force-repush.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md, source-store-deploy-boundary.md
- **Type**: general
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Add a fourth push-grant action class, `push_slice_force`, carrying `FORCE=lease`, minted one
grant per rebuilt-and-already-pushed unmerged slice from a typed `/slice --repush`, and spend it
from inside `/slice` STEP 6 item 4 through an operator selection surface so a series rebuilt
after being pushed is re-pushed on one approval instead of N hand-typed lines. The class is added
*beside* `push_slice_series`, never loosened into it: `push_slice_series` keeps refusing every
force form on its own stated ground, `pg_categorical_excluded` is not edited at all, and bare
force and default-branch force stay categorically unreachable. Done when the class mints, binds
per slice to that slice's freshly built commit, is admitted at both consume sites only on a live
matching fresh grant, is covered by cases under the git extension's test suite, is documented
correctly across every prose surface that states the old ruling, and the deployed tree is
regenerated.

### Research Integration

The research report is integrated throughout. Its load-bearing findings this plan is built on:
the five per-class wiring points in `push-grant-lib.sh` (two of which fail loudly, three of which
fail quietly); that `pg_categorical_excluded` needs no edit; that the per-slice commit binding
reuses the existing `refs/heads/<ref>` resolution rather than a new resolver; that
`pg_grant_revoke_scoped`'s bucket rule and `pg_grant_expiry_window` both need per-class extension
and are easy to miss; that `--repush` collides with none of `slice.md`'s parsed flags; and that
the eager-context ceiling has two bytes of headroom. Phase ordering follows its Recommendation 10
(settle the byte ceiling early, not at the end).

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was re-checked against live state at starting
commit `873abe9903b2c2e309f89f4539c3f9753d28f019`. Results, stated explicitly including where
they only confirm the description unchanged:

- **CONFIRMED** — `pg_categorical_excluded` (read directly at
  `agent-system/extensions/core/scripts/lib/push-grant-lib.sh:502-525`) refuses a bare force
  first and class-blind, refuses any force form keyed on the literal `push_slice_series` class
  name, and refuses `lease` on the default branch via `pg_is_default_branch` (which fails closed
  when the default branch cannot be determined by either tier). A fourth class carrying
  `FORCE=lease` on a non-default-branch slice ref passes through untouched. The function needs no
  edit.
- **CONFIRMED** — `PG_ACTION_CLASSES` (line 237) registers 19 classes and does not include
  `push_slice_force`. The per-class conditionals the research named are at the lines it named:
  the `HEAD_SHA` binding (909, 918, 945), the expiry window (868), the revoke bucket (1322, 1330).
- **CONFIRMED** — `please-grant.sh` matches `--pr` and `--stack` as their own space-delimited
  words inside the `/slice[[:space:]]*` prefix arm (lines 158-171) and mints nothing for any other
  `/slice` invocation. `--repush` appears nowhere in `agent-system/extensions/` — no collision.
- **CONFIRMED** — both consume sites gate their two slice arms on `[ "$force" = "0" ]`
  (`git-push-granted.sh:173,192`; `guard-git-push.sh:253,266`), so a `--force-with-lease`
  invocation reaches neither today; `git-push-granted.sh:84` already parses `--force-with-lease`
  into `force="lease"`. `guard-git-push.sh:291-292`'s refusal dispatcher names `/slice --pr` for
  any slice-shaped ref regardless of force.
- **CONFIRMED** — the overreaching sentence is at `slice.md:1006-1008` ("A force form is never
  grant-authorizable"), cross-referenced from `slice.md:1053`, and the manual-line framing recurs
  at `slice.md:1191`, `:1340` and `:1349`.
- **CORRECTED** — the description says to "correct the sentence there [`rules/pr-prohibition.md`
  section 3] that currently reads the force case as never grant-authorizable". No such sentence
  exists in that file: its only force sentence is "default-branch force stays barred" (line 58),
  which remains true under the new class. The overreaching claim lives in `slice.md` (above) and,
  in a scoped-but-unscoped-looking form, at `push-consent-relay.md:42` ("every force form is
  categorically excluded for this class"), which is correct about `push_slice_series` and must be
  made explicitly class-scoped rather than deleted. `pr-prohibition.md` §3 therefore gains a new
  exception and no correction.
- **CONFIRMED, measured at plan time** — eager-context total **83,598 B** against
  `eager_load.baseline_bytes` of **83,600 B** (`bash .claude/scripts/verify-deploy.sh --only-gate
  20`, `[PASS] eager-load total (83598 B) within baseline (83600 B)`), with
  `rules/pr-prohibition.md` contributing **6,969 B** of it. Two bytes of headroom. Gate 20 is
  GREEN at the starting commit.
- **CONFIRMED, measured at plan time** — `bash
  agent-system/extensions/git/scripts/tests/test-please-grant.sh` reports **96 passed, 0 failed**.
- **CORRECTED** — the dispatch's deploy-freshness block reports the `lean` extension's deployed
  tree STALE. The authoritative content checks disagree: `verify-deploy.sh --only-gate 3,5`
  reports `[PASS] doc-lint reports no failures`, `[PASS] STRICT_CORE_DEPLOY reports no undeployed
  event files` and `[PASS] declared-vs-deployed parity and content-hash equality (all loaded
  extensions)`. Gates 3 and 5 are GREEN at the starting commit, which is what makes the
  deferred-drift-gate phrasing below necessary (this task's own phases are what turn them red).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed. Any roadmap-worthy follow-up discovered here is
recorded under `## Reasoned Exclusions` for `/roadmap` to dispose of; this plan writes no roadmap
entry.

## Goals & Non-Goals

**Goals**:
- Register `push_slice_force` as a fourth push-grant class carrying `FORCE=lease`, bound per
  slice to a concrete `slice/<series_id>/<id>` ref and that slice's freshly built commit.
- Mint one grant per rebuilt-and-already-pushed, unmerged slice from a literally typed
  `/slice --repush`, and from nothing else.
- Give `slice.md` STEP 6 item 4 a selection surface conforming to
  `context/standards/interactive-selection.md`'s actual threshold model, and have the command
  perform only the selected pushes itself through `scripts/git-push-granted.sh`.
- Keep every retained categorical exclusion refusing exactly as it does today, and prove it with
  test cases.
- Correct, not merely extend, every prose surface that states the old force ruling.
- Settle the eager-context byte cost of `pr-prohibition.md`'s new exception deliberately.

**Non-Goals**:
- Loosening `push_slice_series`. It keeps refusing every force form by its own class name.
- Editing `pg_categorical_excluded`. Measured unnecessary.
- Writing a `pg_slice_recorded_commit` resolver. The existing `refs/heads/<ref>` binding resolves
  the freshly built commit because the stored `REF` is concrete, not a wildcard.
- `--stack` mode and promoted series. Neither can reach a rebuilt-and-already-pushed slice.
- Fixing `slice.md` STEP 6 item 7's existing informal "2-4 ceiling" phrasing as a side effect.
- Hand-editing anything under `.claude/**`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Eager-context ceiling exceeded by the fourth exception (2 B headroom measured) | H | H | Phase 2 settles it before any other prose lands: consolidate §3's three `/slice` exceptions into one paragraph, then compact under the admissible-cut rule, and only then a reviewed dated `baseline_bytes` move with rationale in the budget file's own `note`. Never a silent re-derivation. |
| Omitting the new class from `pg_grant_find_match`'s binding conditional fails QUIETLY (lands in the bare-`HEAD` branch) | H | M | Phase 4's per-slice-commit-binding case (distinct `HEAD_SHA` per grant) is a required case, not optional. |
| `pg_grant_revoke_scoped`'s two-bucket rule leaves the class in the singleton bucket | H | M | Phase 1 extracts a `pg_class_bucket` helper returning `series` for both slice-multi classes; Phase 4 asserts a later `/please push` mint does not wipe live `push_slice_force` grants. |
| 600 s global expiry window too short for a status sweep, a triage gate, a human, and eight pushes | M | M | Phase 1 returns `PG_SERIES_EXPIRY_WINDOW` for the new class; Phase 4 asserts the resolution and that no other class's window moved. |
| N byte-identical grant bodies share one HMAC, so consuming the first ledgers the whole set | H | M | Phase 3 varies `REQUEST_TEXT` per grant with an ordinal, exactly as the `push_slice_series` arm already does; Phase 4's multiplicity case asserts N grants authorize exactly N pushes. |
| A work ref that keeps moving makes `--repush` never converge (each rebuild invalidates its own grants) | M | M | Fail-closed and correct; Phase 5 states the remedy in the refusal path (run `/slice --repush` again) and has STEP 6 report whether this invocation itself rebuilt anything. |
| A stale selection discarding a reviewer's commit | H | L | The lease is the mitigation by construction — per-slice refuse-rather-than-overwrite; Phase 4 covers it with a remote-advanced case, and Phase 5 has STEP 6 fetch (or report its last fetch) before printing the old SHAs. |
| `guard-git-push.sh`'s refusal dispatcher names `/slice --pr` for a lease push of a slice-shaped ref | M | H | Phase 3 branches that dispatcher on `FORCE`. |
| A new test fixture written from scratch refuses lease grants for want of a resolvable default branch | M | M | `pg_is_default_branch` fails closed; Phase 4 reuses `make_series_fixture`, which already sets `git config init.defaultBranch master`. |
| `index-entries.json`'s hand-authored `summary` for `slice-landing-modes.md` silently drifts (it enumerates the grant classes and their force bounds) | M | H | Declared as a review target in Phase 5's `Files to modify` with a stated conclusion required about it, per the Registration-description review obligation. |

## Decisions

- **Class name `push_slice_force`, mint token `--repush`.** `please-grant.sh` mints only from a
  literally typed word and a bare `/slice` mints nothing, so riding on `--pr` is structurally
  unavailable. `--repush` collides with none of `slice.md`'s five parsed flags (verified: zero
  occurrences anywhere under `agent-system/extensions/`).
- **Two-invocation design.** The mint hook is `UserPromptSubmit` and fires before the agent's
  turn, so a grant cannot bind to a commit the same invocation's rebuild is about to produce. The
  rebuild invocation names the next typed line; `/slice --repush` is the invocation that mints and
  pushes. `slice-landing-modes.md`'s "What Neither Mode Does" already states this for both
  existing modes and now covers three typed lines.
- **Concrete ref, not a wildcard.** The stored `REF` is `slice/<series_id>/<id>`, which lets the
  existing `refs/heads/<ref>` binding and the existing exact-ref matcher branch serve the class
  with no new matching logic, and is a tighter bound than `push_slice_series`' pattern: one grant
  authorizes one slice.
- **Mint-time commit-equality refusal rather than a new resolver.** Refuse to mint for a slice
  whose live `refs/heads/slice/<sid>/<id>` does not equal the series document's recorded
  `.slices[].commit`. This is what makes "bound to its freshly built commit" true, at the cost of
  one `jq` read per slice instead of a `pg_series_pinned_commit` sibling and a fourth matcher
  branch. The alternative (document as sole authority, via a new resolver) is more code for the
  same guarantee and was rejected on that ground.
- **Both slice-multi classes share the `series` revoke bucket.** The consequence — a typed
  `/slice --repush` revokes a live `push_slice_series` grant and vice versa — is correct and is
  stated in the contract: one slice-push authorization is live per series at a time.
- **The selection surface follows `context/standards/interactive-selection.md`'s real two-axis
  model** (a single-select triage gate for `N > 4`, then the packed single call), not STEP 6
  item 7's informal "documented 2-4 ceiling" phrasing. The "Re-push all N slices" triage option is
  what actually delivers one approval for eight pushes.
- **Byte-budget route order, decided at plan time**: (a) consolidate §3's second/third/fourth
  `/slice` exceptions into one paragraph; (b) compact `pr-prohibition.md` under the admissible-cut
  rule (a passage leaves an eager file only if a named non-eager note already states it,
  grep-confirmed, or is moved verbatim in the same commit); (c) a reviewed, dated `baseline_bytes`
  move with the rationale recorded in the budget file's own `note`, as four prior moves already
  are. Take (c) only after (a) and (b) have been attempted and measured.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1 |
| 3 | 4, 5 | 1, 3 / 2, 3 |
| 4 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Register `push_slice_force` and extend the four per-class wiring points [COMPLETED]

**Goal**: The class exists, verifies, binds to the right commit, lives in the right revoke
bucket, and carries the longer freshness window — with `pg_categorical_excluded` untouched.

**Tasks**:
- [x] Add `push_slice_force` to `PG_ACTION_CLASSES` (line 237), so `pg_grant_verify` admits it. *(completed)*
- [x] Add `push_slice_force` to `pg_grant_find_match`'s `refs/heads/<ref>` `HEAD_SHA`-binding
      conditional (line 909), beside `push_branch` and `push_slice_stack`. Confirm it does NOT
      fall through to the bare-`HEAD` branch. *(completed)*
- [x] Add the matching arm at the matcher's per-class ref-comparison branch (lines 918/945) so a
      concrete `slice/<sid>/<id>` ref is compared exactly, never via
      `pg_series_ref_matches_pattern`. *(completed: the existing default `else` arm already does
      exact comparison, so the change is a stated reason at that site rather than a fourth
      branch -- a no-new-branch outcome, recorded because "every site either names the new class
      or has a stated reason not to" is the phase's own confirmation criterion)*
- [x] Extract `pg_grant_revoke_scoped`'s hardcoded two-bucket rule into a `pg_class_bucket
      <class>` helper returning `series` for `push_slice_series` and `push_slice_force`,
      `singleton` otherwise; replace both literal comparisons (lines 1322, 1330) with calls to it. *(completed)*
- [x] Extend `pg_grant_expiry_window` (line 868) to return `PG_SERIES_EXPIRY_WINDOW` for
      `push_slice_force`. Do not widen `PG_EXPIRY_WINDOW`. *(completed: keyed on `pg_class_bucket`
      rather than a second class enumeration, so a future series-bucket class cannot get the
      right revoke semantics and the wrong window)*
- [x] Extend the class-documentation comment block (lines ~192-215) with `push_slice_force`:
      what mints it, what `REF` holds, which `HEAD_SHA` resolution applies, and the bucket it
      shares. *(completed: class block plus a new row in the per-class HEAD_SHA binding table)*
- [x] Verify by direct function probe that `pg_categorical_excluded push_slice_force origin
      slice/s1/a lease` still returns admitted, and that bare force, default-branch lease, and
      every force form under `push_slice_series` still return their existing refusal strings
      verbatim. *(completed: 13 probe rows, all as expected; `pg_categorical_excluded` unedited)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/lib/push-grant-lib.sh` selects this path's covering suites —
measured at plan time by one `suite_selection_select` call over this phase's whole declared path
set, returning `test-guard-destructive-git.sh`, `test-guard-gh-write.sh`,
`test-guard-git-push.sh`, `test-orchestrate-build-dispatch.sh`, `test-please-grant.sh`,
`test-postflight-landing-gate.sh`, `test-push-grant-consume-once.sh` and
`test-update-task-status.sh` — run as a direct source-store pass (`bash
agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`) because the edit awaits
Phase 6's redeploy and `verify-touched.sh` resolves against the deployed mirror first.

**Scope Hypothesis**: Four per-class wiring points need edits (registry, binding conditional,
revoke bucket, expiry window) plus one comment block, and `pg_categorical_excluded` needs none —
carried from the research report's five-wiring-point inventory and confirmed at plan time by
reading lines 237, 502-525, 868, 909/918/945 and 1322/1330 of the live source-store library.
Confirm at implementation time by grepping `push_slice_stack` and `push_slice_series` across the
file after the edit and checking that every site either names the new class or has a stated reason
not to.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - register the class; extend the
  binding conditional, the matcher's ref comparison, the revoke bucket (via a new
  `pg_class_bucket` helper) and the expiry window; document the class in the comment block

**Verification**:
- The eight suites named in the Tier Justification pass under a direct source-store
  `run-all.sh --only` pass, with `test-please-grant.sh` still at its plan-time baseline of
  96 passed / 0 failed (measured at starting commit `873abe990`) or better.
- `pg_grant_verify` accepts `ACTION_CLASS=push_slice_force`; a probe of `pg_grant_expiry_window
  push_slice_force` returns `PG_SERIES_EXPIRY_WINDOW`'s value and `pg_grant_expiry_window
  push_branch` still returns the global.
- The four `pg_categorical_excluded` rows re-probed and matching their existing refusal strings
  verbatim.
- Deployed-vs-source drift gates 3, 5 and 13 (identified from `scripts/gate-registry.data` by an
  `input_corpus` naming both `@extensions` and `.claude`) are NOT asserted here: they are GREEN at
  the starting commit and this phase's committed source-store edit is what turns them red, so they
  are deferred BY NAME to Phase 6, the redeploy phase.

---

### Phase 2: Settle the eager-context byte budget and add §3's fourth scoped exception [NOT STARTED]

**Goal**: `rules/pr-prohibition.md` §3 documents `push_slice_force` and gate 20 still passes,
with the byte route taken deliberately rather than discovered at the end.

**Tasks**:
- [ ] Draft the fourth scoped exception's content: `/slice --repush` mints `push_slice_force` —
      one `--force-with-lease` grant per rebuilt, already-pushed, unmerged slice, each bound to
      that slice's own `slice/<series_id>/<id>` ref and its freshly built commit; never a bare
      force, never the default branch; pointer to the git extension's
      `context/contracts/slice-landing-modes.md`.
- [ ] Apply route (a): consolidate §3's second, third and new fourth exceptions into one
      `/slice`-scoped exception paragraph covering all three classes, replacing the two existing
      bold headings and their framing sentences with one. Renumber §5's internal cross-reference
      to "§3's third scoped exception" (line 111) to match whatever structure results.
- [ ] Measure: `bash .claude/scripts/verify-deploy.sh --only-gate 20
      /home/benjamin/.config/nvim`. This is a TRUE read before redeploy —
      `measure-eager-context.sh` predicts the eager set from the SOURCE STORE (its own `[PASS]`
      line maps `.claude/rules/pr-prohibition.md` to
      `agent-system/extensions/core/rules/pr-prohibition.md` and measures the latter's bytes), and
      this phase edits neither that script nor `verify-deploy.sh`, so no deployed-tree staleness
      affects the reading.
- [ ] If still above 83,600 B, apply route (b): compact `pr-prohibition.md` under the
      admissible-cut rule — a passage leaves only if a named non-eager note already states it
      (grep-confirmed) or is moved verbatim in the same commit.
      `context/standards/push-consent-relay.md` is the established non-eager home for exactly this
      relocation and is already being edited in Phase 5.
- [ ] Only if (a) and (b) together still leave the total above 83,600 B, apply route (c): a
      reviewed, dated `baseline_bytes` move in
      `agent-system/extensions/core/context/config/orchestrator-context-budget.json`, with the
      rationale appended to that file's own `note` field in the same shape the four prior moves
      use, and `measured_bytes`/`measured_at` refreshed. Never silently re-derive the baseline
      from a fresh measurement — the file forbids exactly that.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-deploy.sh --only-gate 20
/home/benjamin/.config/nvim` is the one gate this edit can break, plus `bash
agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared paths,
whose covering suites — measured at plan time by one `suite_selection_select` call over the whole
declared path set — are `test-plan-file-scope-harvest.sh` and
`test-verify-deploy-context-budget.sh`.

**Scope Hypothesis**: A standalone fourth exception paragraph costs roughly 250-300 B against 2 B
of measured headroom (83,598 B of 83,600 B, measured at plan time via gate 20 against starting
commit `873abe990`), and route (a)'s consolidation of the two existing `/slice` paragraphs (~630 B
today) into one three-class paragraph is expected to absorb most of that. Whether it absorbs ALL
of it is the hypothesis; confirm by re-running gate 20 after the edit, and fall through to routes
(b) then (c) as the task list above specifies. `orchestrator-context-budget.json` is the
contingency path route (c) would touch and is declared below whether or not that route is taken.

**Files to modify**:
- `agent-system/extensions/core/rules/pr-prohibition.md` - §3's `/slice` scoped exceptions
  consolidated into one paragraph covering `push_slice_series`, `push_slice_stack` and the new
  `push_slice_force`; §5's internal cross-reference to the exception numbering updated to match
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - contingency
  (route (c) only): a reviewed, dated `baseline_bytes` move with rationale appended to `note`, and
  refreshed `measured_bytes`/`measured_at`

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 20 /home/benjamin/.config/nvim` passes.
  An ABSOLUTE criterion is correct here: gate 20 is green at the starting commit (measured at
  plan time at 83,598 B within the 83,600 B baseline), so no baseline-relative phrasing is owed.
  Under route (c) the pass is against the newly recorded baseline, with the move's rationale
  present in `note`.
- `test-plan-file-scope-harvest.sh` and `test-verify-deploy-context-budget.sh` pass under a
  direct source-store `run-all.sh --only` pass.
- Gate 4 (task-reference lint) passes over the edited file:
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`.
- Drift gates 3, 5 and 13 are deferred BY NAME to Phase 6, for the same reason stated in Phase 1.

---

### Phase 3: Mint `/slice --repush` and admit the class at both consume sites [NOT STARTED]

**Goal**: A literally typed `/slice --repush` mints one correctly-bound grant per eligible slice,
and both the wrapper and the raw-push guard admit the class only on a live, matching, fresh grant.

**Tasks**:
- [ ] Add a sixth `MINT_SOURCE` (`slice_repush`) inside `please-grant.sh`'s existing
      `/slice[[:space:]]*` prefix arm, matched as its own space-delimited word beside `--pr` and
      `--stack`. Keep the match anchored on the typed prefix so an `<agent-message>`-wrapped
      prompt can never match.
- [ ] Place `--repush` in the existing mutual-exclusion ordering against `--pr`, `--stack` and
      `--config`, with its own refusal sentence about an already-minted grant expiring unspent.
- [ ] Implement the discovery predicate: the ONE in-flight `pr`-mode series for the current work
      ref (reusing the `--pr` arm's per-branch lookup verbatim), restricted to slices whose
      `state` is not `merged`, whose local `refs/heads/slice/<sid>/<id>` exists, and whose
      `refs/remotes/<remote>/slice/<sid>/<id>` exists and differs from the recorded commit. Mint
      nothing — with the same count-naming refusal sentence shape the other two arms use — for
      zero or two in-flight series, or when the restricted set is empty.
- [ ] Refuse to mint for any slice whose live `refs/heads/slice/<sid>/<id>` commit does not equal
      the series document's recorded `.slices[].commit`. This is what makes the per-slice commit
      binding true at mint time.
- [ ] Set `ACTION_CLASS=push_slice_force`, `FORCE=lease`, `REF=slice/<sid>/<id>` (concrete, never
      a pattern), and resolve `HEAD_SHA` via the same `refs/heads/<ref>` rule Phase 1 added to
      `pg_grant_find_match`.
- [ ] Vary `REQUEST_TEXT` per grant with an ordinal, exactly as the `push_slice_series` arm does,
      so N grants do not share one HMAC.
- [ ] Update the header comment (line 4) so the recognised-prefix inventory is accurate.
- [ ] Add the force arm to `git-push-granted.sh` after the three existing arms, conditioned
      `[ "$CONSUME_OK" -ne 1 ] && [ "$ACTION_CLASS" = "push_branch" ] && [ "$force" = "lease" ] &&
      pg_series_id_from_ref "$ref"`, consuming `push_slice_force`.
- [ ] Add the symmetric arm to `guard-git-push.sh` after its `push_slice_stack` arm.
- [ ] Keep `pg_categorical_excluded` running first and unconditionally at both sites, before any
      grant lookup.
- [ ] Branch `guard-git-push.sh`'s refusal dispatcher on `FORCE`: `lease` on a slice-shaped ref
      names `/slice --repush`; `0` keeps `/slice --pr`. Mirror the same branch in
      `git-push-granted.sh`'s own refusal guidance (lines ~201-211).

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: The new class name is a literal consumed across three files in two
extensions whose call sites interlock through the library Phase 1 changed, so the enumerated
dependent set is exactly those three plus that library; `bash
agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared paths
selects their covering suites — measured at plan time by one `suite_selection_select` call over
the whole declared path set, returning `test-deploy-propagation.sh`,
`test-guard-destructive-git.sh`, `test-guard-gh-write.sh`, `test-guard-git-push.sh`,
`test-lint-hook-registration-paths.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-please-grant.sh`, `test-push-grant-consume-once.sh`, `test-record-stash-provenance.sh`,
`test-slice-series.sh`, `test-solver-offload-provider-seam.sh` and `test-validate-artifact.sh` —
run as a direct source-store `run-all.sh --only` pass because the edits await Phase 6's redeploy.

**Scope Hypothesis**: Three files need edits — one new mint arm, two new consume arms, two
refusal-dispatcher branches — and no new library function beyond Phase 1's `pg_class_bucket`.
Carried from the research report's wiring inventory and confirmed at plan time by reading
`please-grant.sh:137-311,654-691`, `git-push-granted.sh:70-217` and `guard-git-push.sh:245-292`.
Confirm at implementation time by grepping `push_slice_stack` across all three files and checking
each site either names `push_slice_force` or has a stated reason not to.

**Files to modify**:
- `agent-system/extensions/git/hooks/please-grant.sh` - sixth `MINT_SOURCE` (`slice_repush`),
  discovery predicate, per-slice commit-equality refusal, per-grant `REQUEST_TEXT` ordinal,
  `HEAD_SHA` resolution, mutual-exclusion ordering, header comment
- `agent-system/extensions/core/scripts/git-push-granted.sh` - fourth consume arm, gated on a
  lease force value and slice-ref shape; refusal guidance branched on force
- `agent-system/extensions/core/hooks/guard-git-push.sh` - symmetric consume arm; refusal
  dispatcher branched on `FORCE` so a lease push of a slice-shaped ref names `/slice --repush`

**Verification**:
- The fourteen suites named in the Tier Justification pass under a direct source-store
  `run-all.sh --only` pass, with `test-please-grant.sh` at or above its plan-time baseline of
  96 passed / 0 failed.
- A manual probe against a throwaway series fixture: a typed `/slice --repush` writes one grant
  file per eligible slice, each with `ACTION_CLASS=push_slice_force`, `FORCE=lease`, a concrete
  `slice/<sid>/<id>` `REF`, and a `HEAD_SHA` distinct from its siblings'.
- An `<agent-message>`-wrapped `/slice --repush` writes nothing.
- A bare `--force` on a slice ref and a `--force-with-lease` on the default branch each still
  refuse at both sites with their existing exclusion strings.
- Drift gates 3, 5 and 13 are deferred BY NAME to Phase 6, for the same reason stated in Phase 1.

---

### Phase 4: Cover the class under the git extension's test suite [NOT STARTED]

**Goal**: Every bound the task names has a case, and the suite is green.

**Tasks**:
- [ ] **Mint**: a typed `/slice --repush` mints exactly one grant per
      rebuilt-and-already-pushed unmerged slice, each with `ACTION_CLASS=push_slice_force`,
      `FORCE=lease`, the concrete `slice/<sid>/<id>` ref, and `HEAD_SHA` equal to that slice's own
      built commit — asserting the SHAs are distinct across grants, the property
      `push_slice_series` cannot have.
- [ ] **Mint, negative**: a bare `/slice`, `/slice --pr`, `/slice --stack` and an
      `<agent-message>`-wrapped `/slice --repush` each mint nothing of this class; zero and two
      in-flight series each mint nothing and name the count; a never-pushed slice and a `merged`
      slice are each excluded from the count.
- [ ] **Per-slice commit binding**: moving one slice's local ref after the mint kills that
      slice's grant and leaves the others live.
- [ ] **Lease refusal**: a slice whose remote advanced out of band since the last fetch refuses at
      push time rather than overwriting, and the other selected slices still push.
- [ ] **Retained exclusions, each with the new class registered**: bare `--force`/`-f` on a slice
      ref; `--force-with-lease` on the default branch; every force form under `push_slice_series`;
      a ref outside the series pattern; an ordinary non-slice branch; `--mirror`, `--all`,
      `--tags`, `--prune`, a deletion refspec, and a multi-refspec push.
- [ ] **Multiplicity**: N grants authorize exactly N pushes and the N+1-th is blocked.
- [ ] **Bucket**: a later `/please push` mint does NOT wipe live `push_slice_force` grants, while
      a `/slice --pr` mint does.
- [ ] **Window**: `pg_grant_expiry_window push_slice_force` resolves `PG_SERIES_EXPIRY_WINDOW`
      and every other class keeps the global default.
- [ ] **Wrapper path**: `git-push-granted.sh --force-with-lease` on a slice ref consumes exactly
      one grant and lands the push on the fixture's bare remote.
- [ ] Reuse `make_series_fixture`, `deployify_series_fixture`, `run_mint_deployed_in`,
      `run_guard_deployed_in` and `lib_call`. If any new fixture is written from scratch, set
      `git config init.defaultBranch master` in it, or every lease case refuses for the wrong
      reason via `pg_is_default_branch`'s fail-closed path.

**Timing**: 2.5 hours

**Depends on**: 1, 3

**Verification Tier**: local

**Tier Justification**: The edit is confined to one suite file, and the covering check is that
suite itself plus its three co-selected siblings — measured at plan time by one
`suite_selection_select` call over this phase's whole declared path set, returning
`test-guard-git-push.sh`, `test-please-grant.sh`, `test-record-stash-provenance.sh` and
`test-solver-offload-provider-seam.sh`, named via `bash
agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/git/scripts/tests/test-please-grant.sh` and run as a direct source-store
`run-all.sh --only` pass because Phases 1 and 3's edits await Phase 6's redeploy.

**Scope Hypothesis**: Roughly 20-25 new cases across the nine groups above land in the existing
suite file, extending its plan-time baseline of 96 passed / 0 failed (measured at starting commit
`873abe990`) rather than standing up a new harness, because `make_series_fixture` and its four
sibling primitives already supply every fixture the groups need. Confirm at implementation time by
running the suite and checking the passed count rose by the number of cases actually added with
zero failures; if a group genuinely needs a primitive the existing fixtures do not provide, add it
to this same file rather than creating a second suite.

**Files to modify**:
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - cases for the mint, the
  negative mints, the per-slice commit binding, the lease refusal, every retained categorical
  exclusion, multiplicity, the revoke bucket, the expiry window, and the wrapper path

**Verification**:
- `bash agent-system/extensions/git/scripts/tests/test-please-grant.sh` reports 0 failed, with a
  passed count strictly above the plan-time baseline of 96.
- The four suites named in the Tier Justification pass under a direct source-store
  `run-all.sh --only` pass.
- Drift gates 3, 5 and 13 are deferred BY NAME to Phase 6, for the same reason stated in Phase 1.

---

### Phase 5: The STEP 6 selection surface and the corrected prose surfaces [NOT STARTED]

**Goal**: `/slice` STEP 6 item 4 offers the batched selection and performs the selected pushes,
and every prose surface states the force ruling accurately and class-scoped.

**Tasks**:
- [ ] Rewrite `slice.md` STEP 6 item 4's "Already pushed" bullet: print every
      rebuilt-and-already-pushed slice first, one line per slice with id, old short SHA
      (`status`'s `remote_commit`) and new short SHA (the recorded `.commit` / `local_commit`).
      Have STEP 6 fetch — or report its last fetch — before printing the old SHAs, and report
      whether this invocation itself rebuilt anything.
- [ ] Branch on this invocation's own named flag, exactly as items 6 and 7 already do. **Flag is
      `--repush`**: for `N > 4`, a single-select triage gate ("Re-push all N slices" / "Choose
      specific slices" / "Cancel" — no "Narrow by" option, since no natural grouping axis exists
      here, per the standard's own parenthetical); on "all", treat the whole set as selected with
      no further question; on "choose specific", partition into up to 4 chunks of up to 4 and
      issue ONE `AskUserQuestion` call carrying up to 4 `multiSelect` questions with DISTINCT
      question text (the Answer-Map Constraint). For `N <= 4`, one `multiSelect` question
      directly. Carry each slice's id in the option `description` as the stable key (the
      Accumulation Rule: union by that key, never by array position).
- [ ] Push each selected slice one at a time via `bash .claude/scripts/git-push-granted.sh
      --remote <remote> --ref slice/<sid>/<id> --force-with-lease`, reporting each result inline:
      success with the new remote SHA; a guard refusal with the guard's own stderr verbatim,
      stopping THAT SLICE only and continuing the loop; never appending a bare force on any
      refusal. Give a lease refusal its own remedy line — fetch, re-run `/slice`, re-select —
      never a force.
- [ ] **Flag is anything else** (a bare `/slice`, or `--pr`): skip every push attempt and print
      the typed line needed instead, once: `then: /slice --repush`. State that an unselected
      slice, and every slice on this branch, keeps its own manual `--force-with-lease` line, so
      the per-slice escape hatch is never lost.
- [ ] Replace `slice.md:1006-1008`'s false general claim with the accurate, narrower statement: a
      BARE force form is never grant-authorizable on any ref; `--force-with-lease` is never
      grant-authorizable on the default branch, and never under `push_slice_series`; a rebuilt,
      already-pushed slice's `--force-with-lease` push is authorized by its own
      `push_slice_force` class, one grant per slice, bound to that slice's own ref and its freshly
      built commit. Carry the same correction through `slice.md:1053`, `:1191`, `:1340` and
      `:1349`, each of which frames the force-with-lease push as the one still-manual line.
- [ ] `slice-landing-modes.md`: document `push_slice_force` in the `--pr` section's grant
      subsection; amend the Bounds paragraph ("Every force form is categorically excluded for this
      class") to say explicitly that it is `push_slice_series` that excludes them, not slice pushes
      generally; amend "What Neither Mode Does", whose two-invocation statement now covers three
      typed lines.
- [ ] `push-consent-relay.md`: amend the "Generalizes to Every Grant Class" section, which names
      `push_slice_series` as "the one class whose single typed prompt mints MORE THAN ONE grant"
      (now false), and scope line 42's "every force form is categorically excluded for this class"
      explicitly to `push_slice_series`. State `push_slice_force`'s own safety argument on its own
      terms: the lease, plus per-slice commit binding, plus one grant per slice.
- [ ] `agent-system/extensions/git/README.md`: update the hand-authored grant paragraph (lines
      ~62-69), which enumerates the classes and asserts "only a literally typed `/slice --pr` or
      `/slice --stack` mints anything".
- [ ] **Registration-description review** (a conclusion to reach, never a default assumption):
      read `agent-system/extensions/git/index-entries.json`'s `summary` for
      `contracts/slice-landing-modes.md` against the rewritten content and update it — it
      explicitly enumerates "the series-scoped push_slice_series grant class ... the force and
      pattern bounds", which this phase overturns. Read
      `agent-system/extensions/core/index-entries.json`'s `summary` for
      `standards/push-consent-relay.md` against its rewritten content and record a stated
      conclusion either way. Read `git/README.md`'s own rows naming `slice-landing-modes.md`
      (lines 21, 43); no `core/README.md` row names `push-consent-relay.md` (verified at plan
      time), so that extension's README is not a review target.
- [ ] Reconcile the two `line_count` fields this phase's doc edits move — `push-consent-relay.md`
      at 363 and `slice-landing-modes.md` at 435, both in sync at the starting commit — by running
      `bash .claude/scripts/generate-context-line-counts.sh --write` IN THIS PHASE. That script
      writes to the source store and needs only a pre-existing deployed `scripts/` tree, not a
      redeploy of this phase's own edits, so it is a legitimate pre-redeploy fix rather than
      something deferred to Phase 6.

**Timing**: 2 hours

**Depends on**: 2, 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's declared paths selects their covering suites — measured at plan time by one
`suite_selection_select` call over the whole declared path set, whose output is MIXED (one or more
declared paths map to no suite alongside the 33 that do, so the honest claim names the real suites
and omits the sentinel): `test-audit-task-proposals.sh`, `test-batch-admission-lib.sh`,
`test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-context-reachability.sh`,
`test-deploy-orphans.sh`, `test-doc-layers-lib.sh`, `test-engine-written-state-paths-lib.sh`,
`test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`,
`test-gate-cache-equivalence.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`,
`test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`,
`test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`,
`test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-plan-file-scope-harvest.sh`, `test-postflight-scribe-pass.sh`,
`test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`,
`test-script-inventory.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`,
`test-slice-greenness.sh`, `test-slice-series.sh`, `test-solver-offload-provider-seam.sh` and
`test-validate-state.sh` — run as a direct source-store `run-all.sh --only` pass
because the edits await Phase 6's redeploy.

**Scope Hypothesis**: Five prose surfaces plus two `index-entries.json` files need edits, and the
`slice.md` correction touches five cited line regions (1006-1008, 1053, 1191, 1340, 1349) —
carried from the research report's prose-surface list and confirmed at plan time by grepping
`force` and `never grant-authorizable` across all three core surfaces and reading
`slice.md:985-1070`. Confirm at implementation time by re-grepping `never grant-authorizable` and
`every force form is categorically excluded` across `agent-system/extensions/` and checking every
remaining hit is explicitly class-scoped.

**Files to modify**:
- `agent-system/extensions/git/commands/slice.md` - STEP 6 item 4 rewritten as the selection
  surface; the false general force claim corrected at its five cited regions
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` - the class documented in
  the `--pr` grant subsection; the Bounds paragraph scoped to `push_slice_series`; "What Neither
  Mode Does" amended to three typed lines
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - the
  one-class-mints-many claim and the categorical-force claim each scoped to `push_slice_series`;
  the new class's own safety argument stated on its own terms
- `agent-system/extensions/git/README.md` - the hand-authored grant paragraph, and the rows that
  name the slice-landing-modes contract
- `agent-system/extensions/git/index-entries.json` - the hand-authored summary for the
  slice-landing-modes contract entry (which enumerates the grant classes and force bounds), and
  that entry's regenerated line count
- `agent-system/extensions/core/index-entries.json` - the summary for the push-consent-relay
  standard entry, reviewed with a stated conclusion, and that entry's regenerated line count

**Verification**:
- The suites named in the Tier Justification pass under a direct source-store
  `run-all.sh --only` pass.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4
  /home/benjamin/.config/nvim` passes (task-reference lint over the edited prose).
- `bash .claude/scripts/generate-context-line-counts.sh --write` leaves both edited notes'
  `line_count` fields matching their files' actual line counts.
- A re-grep of `never grant-authorizable` and `every force form is categorically excluded` across
  `agent-system/extensions/` returns only class-scoped occurrences.
- The registration-description review reached a STATED conclusion for both `summary` fields and
  both README rows — "no registration change required" is recorded only where both descriptions
  were read against the new content, never assumed.
- Drift gates 3, 5 and 13 are deferred BY NAME to Phase 6, for the same reason stated in Phase 1.

---

### Phase 6: Redeploy and close [NOT STARTED]

**Goal**: The deployed tree matches the source store and the complete gate set is satisfied for
this invocation.

**Tasks**:
- [ ] Run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool `timeout`
      parameter raised to 600000 (never its 120000 ms default), per
      `context/patterns/external-process-wait.md` Rule 1.
- [ ] Confirm the deployed mirrors of every file Phases 1-5 edited now match the source store,
      including the `lean` extension staleness the dispatch reported (gates 3 and 5 measured GREEN
      at the starting commit despite that report; a redeploy settles the question either way).
- [ ] Re-run `bash agent-system/extensions/git/scripts/tests/test-please-grant.sh` against the
      freshly deployed tree, since the suite resolves its subjects deploy-tree-first.
- [ ] Run the scoped touched-path check over this task's own touched paths and record the
      deferral of the complete gate set to the orchestration close.

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree, an implicit scope
  claim over all of it that no real declared path can express
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- `bash .claude/scripts/verify-touched.sh <every path Phases 1-5 touched>` passes, as this
  phase's own in-dispatch obligation, with the complete gate set explicitly DEFERRED to the
  orchestration close (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate
  stage) rather than independently re-run here. Under a standalone, non-orchestrated run with no
  Move 4 to defer to, run `bash .claude/scripts/verify-deploy.sh /home/benjamin/.config/nvim`
  directly instead.
- Drift gates 3, 5 and 13 — deferred by name from every one of Phases 1-5 — are discharged HERE,
  at or after the redeploy, and pass. This is the plan's one legitimate assertion point for them.
- `bash .claude/scripts/verify-deploy.sh --only-gate 20 /home/benjamin/.config/nvim` passes
  against whichever baseline Phase 2 left in place.
- `bash agent-system/extensions/git/scripts/tests/test-please-grant.sh` reports 0 failed against
  the freshly deployed tree.

## Testing & Validation

- [ ] `bash agent-system/extensions/git/scripts/tests/test-please-grant.sh` — 0 failed, passed
      count strictly above the plan-time baseline of 96.
- [ ] Every suite named in each phase's Tier Justification passes under a direct source-store
      `run-all.sh --only` pass before Phase 6, and against the deployed tree after it.
- [ ] Gate 20 (orchestrator context budget) passes.
- [ ] Gates 3, 5 and 13 (deployed-vs-source drift) pass at or after Phase 6.
- [ ] Gate 4 (task-reference lint) passes over every edited prose surface.
- [ ] Manual end-to-end against a throwaway series fixture: rebuild a multi-slice pushed series,
      type `/slice --repush`, confirm the triage gate appears for `N > 4`, select a subset, and
      confirm only the selected slices push and each unselected slice still prints its manual
      line.
- [ ] Negative end-to-end: a bare `--force` on a slice ref and a `--force-with-lease` on the
      default branch each refuse, and an `<agent-message>`-wrapped `/slice --repush` mints
      nothing.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — `push_slice_force` registered
  and wired at four per-class points, with a new `pg_class_bucket` helper.
- `agent-system/extensions/git/hooks/please-grant.sh` — the `slice_repush` mint arm.
- `agent-system/extensions/core/scripts/git-push-granted.sh`,
  `agent-system/extensions/core/hooks/guard-git-push.sh` — the fourth consume arm at each site.
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` — the new case set.
- `agent-system/extensions/git/commands/slice.md` — STEP 6 item 4's selection surface.
- `agent-system/extensions/core/rules/pr-prohibition.md`,
  `agent-system/extensions/git/context/contracts/slice-landing-modes.md`,
  `agent-system/extensions/core/context/standards/push-consent-relay.md`,
  `agent-system/extensions/git/README.md`,
  `agent-system/extensions/git/index-entries.json`,
  `agent-system/extensions/core/index-entries.json` — the corrected prose and registrations.
- Possibly `agent-system/extensions/core/context/config/orchestrator-context-budget.json` — only
  under Phase 2's route (c).
- A regenerated `.claude/**` deploy tree.

## Reasoned Exclusions

- **A five-point "adding a new action class" checklist for `push-grant-lib.sh`.** The research's
  own Context Extension Recommendation. Four classes have now been added one at a time and the
  fifth should not have to re-derive the list — but this task's description does not ask for it,
  and adding a checklist file is a separable deliverable. Recorded here as a follow-up rather
  than silently absorbed.
- **Migrating `slice.md` STEP 6 item 7's existing "documented 2-4 ceiling" phrasing to
  `interactive-selection.md`'s real two-axis model.** The research found `slice.md` is an
  unmigrated consumer absent from the archived consumer-handoff record. This plan brings its own
  NEW question into line with the standard; it deliberately does not silently fix item 7's
  existing text as a side effect, and the broader re-grep for consumers postdating that record is
  a follow-up.

## Rollback/Contingency

Every phase commits independently to the source store, so reverting is per-phase: `git revert`
the phase's own commit (or commits, under the per-substep commit mandate) and re-run Phase 6's
redeploy to bring the deployed tree back in line. No destructive git on uncommitted work is
required or sanctioned here.

If a genuine rollback of UNCOMMITTED work becomes necessary mid-phase, take the snapshot first
per `context/contracts/recovery.md`'s rollback rung — including its out-of-scope override flag for
the deliberate whole-tree case — and only then run the reverting command. Never emit a bare
`git-snapshot.sh 941` as a routine start-of-phase precaution; `--no-revert` is the durable,
non-reverting checkpoint for ordinary defensive use.

The one route that is not cleanly revertible by `git revert` alone is Phase 2's route (c): a
`baseline_bytes` move is a reviewed decision recorded in the budget file's `note`, so reverting it
means reverting the §3 exception it was made for as well, not the number in isolation.
