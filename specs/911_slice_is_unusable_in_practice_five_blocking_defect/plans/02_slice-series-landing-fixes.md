# Implementation Plan: Task #911

- **Task**: 911 - /slice is unusable in practice: five blocking defects measured in one session
- **Status**: [IMPLEMENTING]
- **Effort**: 22 hours
- **Dependencies**: None
- **Research Inputs**: specs/911_slice_is_unusable_in_practice_five_blocking_defect/reports/02_slice-series-landing-defects.md, specs/911_slice_is_unusable_in_practice_five_blocking_defect/reports/01_manual-slice-run-seed.md
- **Artifacts**: plans/02_slice-series-landing-fixes.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/context/patterns/ref-plumbing-landing.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `ea24718bf`

## Overview

`/slice` cannot be driven to land a slice series without hand-intervention: admission resolves
one candidate and the drafter stops at the first refusal, `--plan` cannot bootstrap past that
refusal, literal-path plans go stale on every parallel commit, squash mode self-blocks after
every landing, the printed push line trips its own guard, and a series whose content has landed
without local refs can never be advanced by any command path. This plan fixes all ten numbered
requirements plus the sixth, previously unnamed gap the research round found, across two
extensions' source stores, in six phases ordered by the real dependency edges the research
identified. Done when a `--stack` series cuts every ready slice in one invocation and a `--pr`
series pushes and opens every ready slice under one minted grant, with both landing modes'
behaviour pinned by the two coupled test suites.

### Research Integration

The research round (`reports/02_slice-series-landing-defects.md`) confirmed every numbered item
against live code and supplied the four facts this plan's structure rests on:

- **Item 6 governs; items 1, 2 and 4 largely dissolve into it.** The one-slice-per-invocation
  shape has four independent chokepoints — `milestone_maturity_candidate`'s `head -1`, the
  drafter's contiguous-ready-run, `build`'s squash-mode no-stack gate, and `reconcile`'s
  local-ref requirement — each of which must change separately.
- **Item 2's fix is not independently landable.** Branching STEP 2's "Zero matches" on `--plan`
  reaches a drafter that still yields zero slices on a refusing first candidate, so the drafter
  change is its prerequisite. Both land in Phase 3 together.
- **`dir/*` is a silent-drop bug, `dir/` is safe.** The same `paths` entries are matched twice:
  by bash `[[ == ]]` at check time (where `*` crosses `/`) and as git `:(glob)` pathspecs at
  build time (where it does not). A drafter emitting `dir/*` would produce a document `check`
  validates as a complete partition while `build` drops every nested path.
- **`--pr`'s grant needs a new action class, not a new grammar form.** `push_branch` resolves
  `head_sha` from `refs/heads/<ref>` at both mint and consume time, so a `slice/<series>/*`
  wildcard cannot mint and could not cover N differently-committed branches if it did. The
  `/tag` wildcard precedent works only because `push_tag` resolves from `HEAD`.

Additionally: `gh pr create` is not hook-guarded, so only the N pushes in `--pr` mode cost a
mint; and `--stack` needs no grant work at all, which is why it ships before `--pr`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and `specs/ROADMAP.md` was
not consulted. This plan therefore asserts no roadmap alignment. The `/slice` admission path
this plan changes reads `roadmap_milestones` entries, but that is a code dependency, not a
roadmap-item claim.

### Premise Re-Validation (carried figures re-derived at plan time)

Every load-bearing claim this plan acts on was re-derived against the working tree at
`ea24718bf`. Results stated whether or not they changed anything:

| Carried claim (source) | Verdict at plan time |
|---|---|
| `milestone_maturity_candidate` is `jq ... \| head -1` over non-closed entries (report F1, `:228-234`) | **Confirmed verbatim** |
| `ss_check_ancestor` refuses 22 unconditionally, called by `check` and `build` (F4, `:490-495`) | **Confirmed verbatim** |
| Squash no-stack gate skips a dependent whose dependency is not `merged` (F6, `:1747-1751`) | **Confirmed verbatim** |
| `ss_resolve_work_ref_commit` prefers `.work_ref.name` over `.work_ref.commit` (F8, `:467-478`) | **Confirmed verbatim** |
| `reconcile`'s identity guard compares resolved commits; its merge test requires a local ref (F8/F11, `:2280`, `:2298-2308`) | **Confirmed verbatim** |
| `pg_grant_find_match` binds `head_sha` to `refs/heads/<ref>` for `push_branch`, `HEAD` otherwise (F7) | **Confirmed verbatim** |
| `pg_categorical_excluded` refuses `refspec_count > 1` before grant lookup (F5, `:474-482`) | **Confirmed verbatim** |
| `guard-git-push.sh`'s token loop classifies every non-flag token as a refspec via its `*)` arm | **Confirmed verbatim**; the fix is a `continue` arm beside the existing `-*)` arm |
| `test-slice-series.sh`'s static no-push/checkout/merge/rebase grep assertion (`:266-271`) | **Confirmed verbatim**; it also covers `gh pr`/`glab mr` write verbs |
| `ss_check_landing_mode` refuses exit 10 on any value but `pr`/`squash` (`:436-443`) | **Confirmed verbatim** |
| `--squash` token in 8 files, `"squash"` value in 5 (F7) | **Raw counts confirmed (18 and 13 occurrences) but the figure CONFLATES two unrelated tokens** — see the correction below |

**One correction to a carried figure.** Four of the eight `--squash` files carry `gh pr merge
--squash` or `git merge --squash`, not `/slice`'s landing-mode flag:
`core/hooks/guard-gh-write.sh:138` (which sets `method="squash"` for the GitHub merge method),
`core/scripts/tests/test-guard-gh-write.sh:192`, `core/context/standards/git-workflow-narrative.md:293`,
and `core/rules/pr-prohibition.md:36`. `core/hooks/guard-gh-write.sh` likewise accounts for one
of the five `"squash"`-value files for the same reason. The real `/slice` flag surface is **4
files** and the real landing-mode value surface is **4 files**. A blind global rename would
corrupt the `gh pr merge` method guard; Phase 4 renames by reviewed occurrence, never by sweep.

### Measured gate and suite baselines at `ea24718bf`

Measured at plan time against the starting commit, recorded here so the implementer compares
against a number this plan committed to:

| Gate / suite | Baseline at `ea24718bf` |
|---|---|
| Gate 3 — doc-lint (`check-extension-docs.sh`) | **PASS** (plus STRICT_CORE_DEPLOY: no undeployed event files) |
| Gate 4 — task-reference lint | **PASS**, no findings |
| Gate 22 — shellcheck lint | **PASS**, no findings at `-S warning` |
| Gate 31 — source-store suite roster lint | **PASS** |
| `test-guard-git-push.sh` (source-store mode) | **PASS** |
| `test-milestone-maturity-lib.sh` (source-store mode) | **PASS** |
| `test-slice-series.sh` (source-store mode) | **PASS** |
| `test-please-grant.sh` (source-store mode) | **PASS** |

Every named gate is green at the starting commit, so absolute criteria (`exits 0`, `no
findings`) are correct and preferred throughout this plan rather than baseline-relative phrasing
— with the single, separate exception of the deployed-vs-source drift gates, deferred by name to
Phase 6 for the reason stated immediately below.

### The pre-redeploy true-read requirement (read this before Phase 1)

**`CORE_TEST_SUBJECT_MODE=source-store` is mandatory on every suite run in Phases 1-5.** This is
not a convenience flag. `test-slice-series.sh`, `test-please-grant.sh` and
`test-guard-git-push.sh` all resolve their subjects through `common_test_resolve_subject` in
`deploy-tree-first` mode, which returns the **deployed** `.claude/...` copy whenever one exists —
so a suite run in any of Phases 1-5 would verify the stale deployed code rather than the
source-store edit the phase just made. The function emits a loud stderr staleness WARNING in
that case but deliberately still returns the deployed path and still exits 0; the run can
therefore pass while proving nothing. Exporting `CORE_TEST_SUBJECT_MODE=source-store` is the
sanctioned true-read mechanism (`source-store` mode, per plan-format.md's "True-read obligation
for a pre-redeploy step naming a deployed-tree subject", mechanism (ii)), and running the
source-store copy of the runner alone does **not** supply it — resolution mode and runner copy
are independent. Verified at plan time: the invocation shape below runs and discovers the git
extension's suites correctly.

    CORE_TEST_SUBJECT_MODE=source-store \
      bash agent-system/extensions/core/scripts/tests/run-all.sh --only SUITE[,SUITE...]

Correspondingly, the deployed-vs-source drift gates — gates **3**, **5** and **13** (identified
from `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`)
and gate **31** (whose corpus spans both trees by literal path) — go red the moment Phase 1
commits a correct-but-undeployed source-store edit, and stay red until Phase 6 redeploys. No
phase before Phase 6 asserts a clean pass on any of the four; each defers them **by name to
Phase 6**.

## Goals & Non-Goals

**Goals**:

- One `/slice` invocation evaluates every open milestone candidate, cuts every slice that is
  ready, and lists each refusing candidate with its clause without blocking anything.
- `--plan` writes a plan on a refusing admission, or says plainly that it will not.
- The drafter emits a trailing-slash glob where a slice's territory is a directory, and a
  `dir/*`-shaped `paths` entry is refused at check time so hand-authored plans are protected too.
- `--stack` (today `--squash`) cuts every ready slice as a chain of local branches, fast-forwards
  the local target to the last, pushes nothing, and ends with ONE push line for the target.
- `--pr` pushes every ready slice branch and opens its request in the same run, under a
  series-scoped grant minted from one typed `/slice --pr`.
- `check`/`build` cut from the pinned work commit, so a commit landing on the work ref mid-run
  changes nothing.
- A slice can read its content from a named earlier commit (`content_commit`), so finished work
  under an in-progress task's later commits can be held back at path grain.
- The command makes one tree-preserving merge-up per series itself, replacing the per-landing
  hand merge.
- A series whose content has landed without local slice refs can be advanced by `reconcile` and
  built by STEP 6.
- A decorated `git push` no longer trips the multi-refspec exclusion, for every push in the
  repository and not only `/slice`'s printed line.

**Non-Goals**:

- **End-to-end `/slice` verification is out of scope and cannot be performed by the
  implementer.** `rules/pr-prohibition.md` §5 forbids an agent invoking `/slice` at all, so the
  DONE WHEN criteria phrased as invocations ("one invocation with one approval cuts every ready
  slice of a ten-slice series") are verifiable only by the user. Every phase below verifies
  through `slice-series.sh` subcommands and the two test suites instead, which is the strongest
  evidence available to this task.
- No push, no PR open, and no write of any kind to the measurement repository
  (`/home/benjamin/Projects/Sapience/lean-agents`). The live `work-to-main` series there is read
  as evidence only.
- No relaxation of `ss_check_ancestor` into a content-containment test. Item 6 plus the
  once-per-series merge-up (Phase 4) reduce defect 4 to once-per-series, which the research
  identified as the cheaper resolution; the ancestry test stays as written.
- No forge-side design for ten simultaneously-open pull requests beyond stating the existing
  `base_slice` retarget cost.
- No `cut_commit` extension. `content_commit` is a new path-grain field; `cut_commit`'s whole
  contract is "in place of `paths`" and a document mixing the two already refuses exit 39.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|---|---|---|---|
| A pre-redeploy suite run resolves the stale deployed copy and passes vacuously | H | H | `CORE_TEST_SUBJECT_MODE=source-store` on every Phase 1-5 suite run, stated in each phase's own verification criteria, never left to the runner's default |
| Swapping `ss_resolve_work_ref_commit`'s preference silently disables `reconcile` for every series with a moved tip (a bare `continue`, no report line) | H | H | Phase 2 adds the pin as a SEPARATE resolution and reworks `reconcile`'s identity guard to compare the branch ref; regression test lands a commit on the work ref and asserts `reconcile` still reports |
| A blind `--squash` -> `--stack` rename corrupts `guard-gh-write.sh`'s `gh pr merge` method detection | H | M | Phase 4 renames by reviewed occurrence against the 4-file real surface measured above, never by sweep; `test-guard-gh-write.sh` stays green as the check |
| A half-done rename bricks in-flight series (`ss_check_landing_mode` exit 10) | H | M | Flag-only rename accepting the stored `"squash"` value on read; both durable stores keep their existing value |
| A drafter emitting `dir/*` passes `check` and silently drops nested paths at build | H | M | Phase 3 emits the trailing-slash form only; Phase 2 adds the check-time refusal on a `dir/*`-shaped entry, which protects hand-authored plans independently |
| Removing `build`'s squash no-stack gate reintroduces the force-push hazard it was added to prevent | M | L | `--stack` pushes nothing at all, so there is no push to force; Phase 4 records the new reason in the schema comment and keeps the static no-push assertion green |
| The new ref-moving code (merge-up, target advance) trips `test-slice-series.sh`'s static no-push/checkout/merge/rebase assertion | M | M | Both capabilities use `git commit-tree` plus three-argument compare-and-swap `git update-ref` only, per `ref-plumbing-landing.md`; neither contains a forbidden token. The assertion is run as the phase's first check, not its last |
| Advancing the local target desynchronises a worktree that has it checked out | M | M | Phase 4 guards with `git worktree list --porcelain` and refuses by name; the merge-up's tree-preserving construction makes the work-ref move safe for the same reason |
| The `--pr` series grant needs a counted-uses field on a schema whose every field is "required exactly once", with HMAC implications | H | M | Phase 5 prefers N grants minted from one prompt over a counted field; the counted-field variant is a declared fallback, not the default |
| A `HEAD`-bound series grant dies on any concurrent commit — the exact case the pin exists to tolerate | H | M | Phase 5's new action class binds `head_sha` to the pinned work commit, which is why it depends on Phase 2 |
| `PG_EXPIRY_WINDOW`'s 600s default is shorter than a review pass plus an approval plus ten pushes | M | H | Phase 5 gives the new class its own longer window rather than widening the global default |
| `.claude-extensions.json` is already modified in the working tree at the starting commit | L | — | Phase 6 declares it explicitly (`deploy-headless.sh` rewrites it); the implementer reviews the pre-existing modification before staging rather than folding it into a phase commit blindly |

## Decisions

- **Phase boundaries are drawn at the research round's stated dependency edges, not at the
  description's numbering.** The description's items 1-10 are a requirements list; items 1, 2 and
  4 each depend on item 6, so a per-item phasing would have manufactured edge-free boundaries.
- **Phases 1, 2 and 3 share Wave 1 on disjoint file territory, not on an argued absence of
  ordering.** Phase 1 owns `core/hooks/guard-git-push.sh` plus its own core suite; Phase 2 owns
  `git/scripts/slice-series.sh` plus its suite; Phase 3 owns
  `core/scripts/lib/milestone-maturity-lib.sh` plus `git/commands/slice.md`. No path appears in
  two of the three.
- **The `dir/*` check-time refusal (Phase 2) and the trailing-slash emission (Phase 3) are
  complementary halves with no ordering edge between them.** The refusal protects hand-authored
  documents; the emission is correct whether or not the refusal exists. Neither blocks the other,
  so they are not serialized.
- **The push-guard fix covers every decorated push, not only `/slice`'s line.** The research
  measured `git push origin main 2>&1` tripping the same exclusion, so the remedy lands in the
  hook's token loop (Phase 1) rather than as a `slice.md` warning alone; the warning is added in
  Phase 4 as belt-and-braces.
- **`--stack` ships before `--pr`.** `--stack` needs no grant work and delivers the whole measured
  win (one invocation, one approval, ten slices); `--pr`'s new action class is the largest single
  piece and is severable.
- **F11 is fixed inside this task rather than filed separately.** It is the same series document,
  the same two files, and the same invocation shape as the description's own undiagnosed note;
  its two halves land with their natural owners (the `reconcile` half in Phase 2, the STEP 6
  build arm in Phase 3).

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4 | 2, 3 |
| 3 | 5 | 1, 2, 4 |
| 4 | 6 | 5 |

Phases within the same wave can execute in parallel.

### Phase 1: Push-Guard Redirection-Token Filter [COMPLETED]

**Goal**: A `git push` carrying an appended redirection no longer counts that redirection as a
second refspec, so it reaches grant lookup instead of tripping the never-grantable multi-refspec
exclusion. Fixes every decorated push in the repository, not only `/slice`'s printed line.

**Tasks**:
- [x] Add a `continue` arm to `guard-git-push.sh`'s token loop, beside the existing `-*)` arm and
      before the `*)` arm, matching redirection-shaped tokens: a bare `>`/`>>`, a `>file`/`>>file`,
      a bare `N>` (the residue `2>&1` leaves once segment extraction truncates at the `&`), and an
      `N>file`/`N>>file`. Do not match a token merely containing `>` elsewhere. *(completed)*
- [x] Document in the loop's own comment why the arm exists and which forms reach it, citing the
      measured table rather than restating the mechanism in prose. *(completed)*
- [x] Extend `test-guard-git-push.sh` with the probe's eight-row table as the fixture: assert
      `refspecs=1` and reach-grant-lookup for the bare refspec, `2>&1`, `2>/tmp/e`, `>>/tmp/o`,
      `&>/tmp/o`, and `| tee /tmp/l`; and assert the genuine multi-refspec form still REFUSES.
      *(completed: 8 rows added, plus a decorated two-refspec exclusion row)*
- [x] Assert explicitly that the bare-pipe and `&>file` rows were already passing before this
      change (the research refuted the description's "or pipe" sub-claim), so the new arm is not
      credited with fixing them. *(completed: verified against the HEAD copy of the hook, which
      refuses only the `2>&1` / `2>file` / `>>file` rows)*
- [x] Confirm no grant is minted, looked up, or consumed by the new test rows. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared paths resolves to exactly `test-deploy-propagation.sh`, `test-guard-gh-write.sh`, `test-guard-git-push.sh`, `test-lint-hook-registration-paths.sh`, `test-orchestrate-build-dispatch.sh`, `test-please-grant.sh` and `test-validate-artifact.sh` (no `__FULL_SWEEP__` member), of which `test-guard-git-push.sh` covers the edited token loop directly.

**Files to modify**:
- `agent-system/extensions/core/hooks/guard-git-push.sh` - add the redirection-token `continue` arm to the token loop
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh` - add the eight-row decorated-push fixture

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-git-push.sh,test-please-grant.sh` passes. The environment variable is mandatory: without it the suite resolves the stale deployed hook and proves nothing about this edit.
- `bash .claude/scripts/verify-deploy.sh --only-gate 22 /home/benjamin/.config/nvim` exits 0 with no shellcheck findings (absolute criterion: gate 22 is green at `ea24718bf`).
- Gates 3, 5, 13 and 31 (deployed-vs-source drift) are NOT asserted here and are deferred by name to **Phase 6**: this phase's committed source-store edit makes them red by construction until the redeploy lands.

---

### Phase 2: Pinned Work Commit, Reconcile Rework, Glob Refusal, `content_commit`, and the Stack Gate [COMPLETED]

**Goal**: `slice-series.sh` gains every script-side capability the later phases consume: cutting
from the pinned work commit, a `reconcile` that can advance a series with no local slice refs, a
refusal on the silent-drop `dir/*` entry shape, a path-grain `content_commit` field, and
predecessor chaining in place of squash mode's no-stack gate.

**Tasks**:
- [x] Add a pin resolution SEPARATE from `ss_resolve_work_ref_commit` — a new
      `ss_resolve_work_ref_pin` (or an explicit mode argument), never a swapped preference inside
      the existing function — and consume it from `check` and `build`. *(completed: added
      `ss_resolve_work_ref_pin` plus an optional `ss_resolve_commits [pin|tip]` mode, default
      `tip`; `check`/`build` pass `pin`, `status`/`next`/`reconcile` keep the tip)*
- [x] Rework `ss_cmd_reconcile`'s identity guard to compare the work ref's branch REF against the
      current branch rather than comparing resolved commits. Without this, pinning makes
      `reconcile` skip every series the moment one commit lands on the work ref, silently, via a
      bare `continue` that produces no report line. *(completed: `_ss_reconcile_series_is_current`
      compares branch identity, with an ANCESTOR commit fallback replacing the equality test)*
- [x] Give `reconcile` a ref-independent content test: compare the slice's declared `paths`
      between the work ref (or pin) and the target, rather than between a built slice commit and
      the target, so a content-landed slice with no local ref can be marked `merged`. Preserve the
      existing built-commit path for slices that do have a ref. *(completed: reported as
      `via=ref` / `via=content`)*
- [x] Make that same test reachable for a `cut_commit` slice, which `ss_slice_content_matches_target`
      currently returns false for because it has no `paths`. *(completed: `_ss_slice_content_pathspecs`
      derives a literal set from the cut base..cut_commit diff, minus the same holdback filter
      `ss_cut_commit_tree` applies)*
- [x] Add a `check`-time refusal on a `paths` entry of the form `dir/*` (a trailing `/*`), naming
      the trailing-slash form as the fix. Reuse an existing refusal code or allocate one, and
      record it in the exit-code table.
      *(deviation: altered — the refusal is conditioned on ACTUAL divergence (a claimed path
      nested deeper than one level), not on the entry shape alone; refusing the shape outright
      failed 87 of 224 existing suite rows built on correct one-level globs. New code 40,
      `glob_drops_nested_paths`, recorded in the exit-code table)*
- [x] Document the two-matcher asymmetry in `_ss_path_matches_glob`'s own header and in the
      schema comment for `paths`, including the measured three-row table (`dir/` agrees, `dir/**`
      agrees, `dir/*` diverges). *(completed)*
- [x] Add a per-slice `content_commit` field to the document schema: when present, substitute it
      for `SS_WORK_COMMIT` at `ss_slice_diff_entries`'s diff endpoints and at
      `ss_overlay_slice_tree`'s `git ls-tree` source. Do not extend `cut_commit`. *(completed:
      both substitutions route through `_ss_slice_content_source`; `cut_commit` untouched. Scope
      Hypothesis CONFIRMED — those are the only two content-sourcing uses of `SS_WORK_COMMIT`;
      every other use is check-time measurement, ancestry, or reporting. Also added
      `ss_check_content_commit` (exit 41) so an unresolvable or off-history value refuses rather
      than building silent nonsense)*
- [x] State in the schema comment that a `content_commit` slice can leave the work-ref version of
      its paths unassigned, and that `not_landing` is the correct carrier for that residue. *(completed)*
- [x] Remove the squash-mode no-stack gate and route squash mode through the `pr` path's
      `ss_resolve_unmerged_base` chaining, so slice *k* is one commit on slice *k-1* and the first
      is on the target tip. The commit-cut arm immediately above it is the in-file precedent. *(completed)*
- [x] Rewrite the schema comment that justified the gate: state what now prevents a force push
      (`--stack` pushes nothing) rather than deleting the rationale. *(completed)*
- [x] Extend `test-slice-series.sh` for each of the above, including the named regression the
      research prescribes: land a commit on the work ref mid-series and confirm `reconcile` still
      reports. *(completed: 17 new rows, 242 passed / 0 failed)*

**Timing**: 5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared paths resolves to exactly `test-delivery-cause-report.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh` and `test-suite-selection-dual-copy.sh` (no `__FULL_SWEEP__` member), of which `test-slice-series.sh` covers the changed resolver, schema and build path directly.

**Scope Hypothesis**: this phase asserts that `content_commit` needs exactly TWO call-site substitutions (`ss_slice_diff_entries`'s diff endpoints and `ss_overlay_slice_tree`'s `ls-tree` source) and no new tree primitive, carried from research finding F9. Confirm at implementation time by grepping `slice-series.sh` for every use of `SS_WORK_COMMIT` in the build path and checking each against the two named sites before writing the substitution; a third site means the field's blast radius is wider than planned and the schema comment must say so.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - pin resolution, reconcile identity guard and ref-independent content test, `dir/*` refusal, `content_commit` field and its two call sites, squash no-stack gate removal plus predecessor chaining, matcher-asymmetry documentation
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - regression coverage for each change, including the moved-tip reconcile regression

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-slice-greenness.sh,test-slice-gate-forecast.sh,test-slice-ci-tracker.sh` passes, baseline `test-slice-series.sh` PASS at `ea24718bf`.
- `test-slice-series.sh`'s static no-push/checkout/switch/merge/rebase/forge-write assertion still passes — run and read this one first, since it is the assertion the later ref-moving phases are most likely to trip.
- The moved-tip regression explicitly asserts `reconcile` emits a report line rather than skipping silently.
- `bash .claude/scripts/verify-deploy.sh --only-gate 22 /home/benjamin/.config/nvim` exits 0 (absolute: green at `ea24718bf`).
- Gates 3, 5, 13 and 31 deferred by name to **Phase 6**.

---

### Phase 3: All-Ready Candidate Set, All-Ready Drafter, `--plan` Bootstrap, Glob Emission, and the Proposed-Slice Build Arm [COMPLETED]

**Goal**: One invocation evaluates every open milestone candidate and drafts every ready slice;
`--plan` can write a plan on a refusing admission; the drafter emits directory globs rather than
brittle literal enumerations; and STEP 6 can build a declared-but-unbuilt `proposed` slice.

**Tasks**:
- [x] Add `milestone_maturity_candidates` beside the existing `milestone_maturity_candidate`,
      returning the whole non-closed set in array order. Leave the singular function's contract
      untouched — its own doc comment already frames it as "the first entry in array ORDER (no
      ranking, no scoring)". `milestone_maturity_evaluate` is already per-id and needs no change. *(completed:
      singular form left byte-unchanged; its behaviour asserted unchanged by new rows beside the
      plural ones)*
- [x] Change `slice.md` STEP 1 to evaluate every candidate and print one verdict line each,
      instead of evaluating only the first and deferring a single STOP to STEP 2. *(completed)*
- [x] Change STEP 4's drafter from "the contiguous run of ready entries, stopping at the first
      refuse" to "every ready candidate; a refusing candidate is listed with its clause and blocks
      nothing". *(completed: the drafter reads STEP 1's recorded `slice_target_ids` rather than
      re-evaluating)*
- [x] Branch STEP 2's "Zero matches" outcome on `--plan`: continue to STEP 2.5/4/4a with the
      admission refusal text still printed, and STOP only without the flag. State in the bullet
      that without `--plan` the command says plainly it will not write a plan, so the description's
      own escape clause is satisfied either way. *(completed)*
- [x] Change STEP 4's narrowing step to emit the TRAILING-SLASH form (`dir/`) where a slice's
      territory is a directory, never `dir/*`, and state in the step why: `dir/*` passes `check`'s
      bash matcher and silently drops every nested path from `build`'s `:(glob)` tree. *(completed)*
- [x] Add a STEP 6 build arm for a declared-but-unbuilt `proposed` slice. Today STEP 6's only
      build arm is the `rebuild_due` bullet, which presupposes a built commit, and its squash
      landing bullet gates on `remote_matches_recorded=yes` — so "continue" currently yields
      bookkeeping and no progress. *(completed: the new arm builds the WHOLE series, since a
      chain's later slices need the predecessor's commit from the same invocation)*
- [x] Verify the new drafter against the live measurement repository READ-ONLY: confirm it would
      reach M6 (ready behind four `member_not_done` refusals) rather than producing a zero-slice
      draft. No write of any kind to that repository. *(completed: Scope Hypothesis PARTLY
      DISCONFIRMED — the carried candidate table drifted by one entry. Live now: M2/M5/M9/M11
      refuse `member_not_done`, M7/M10 refuse `milestone_not_dispatched`, and BOTH M6 and M8 are
      ready (M8 was refusing at research time). The singular resolver still returns M2, so the
      old contiguous-run drafter still yields a zero-slice draft; the new rule yields two. Only
      the worked example changed, never the fix, exactly as the hypothesis anticipated)*

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared paths resolves to exactly `test-batch-admission-lib.sh`, `test-migrate-roadmap-to-milestones.sh`, `test-milestone-maturity-lib.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-conclusion-roadmap.sh`, `test-roadmap-generation.sh`, `test-slice-greenness.sh` and `test-slice-series.sh` (no `__FULL_SWEEP__` member), of which `test-milestone-maturity-lib.sh` covers the new library function and `test-slice-series.sh` the command file's documented contract.

**Scope Hypothesis**: this phase assumes the live measurement repository still reproduces the research round's candidate table (`candidate=M2`; M2/M5/M8/M9/M11 refuse `member_not_done`; M6 ready; M7/M10 refuse `milestone_not_dispatched`), carried from research finding F1 which re-derived it live. Confirm by re-running `milestone_maturity_evaluate` over every open `roadmap_milestones` entry in that repository read-only before relying on M6 as the worked example; a changed table changes only the example, never the fix.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` - add `milestone_maturity_candidates` (whole open set, array order)
- `agent-system/extensions/git/commands/slice.md` - STEP 1 all-candidate evaluation, STEP 2 `--plan` branch on zero matches, STEP 4 all-ready drafter and trailing-slash glob emission, STEP 6 proposed-slice build arm

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-milestone-maturity-lib.sh,test-slice-series.sh,test-roadmap-generation.sh,test-orchestrate-conclusion-roadmap.sh` passes, baselines `test-milestone-maturity-lib.sh` PASS and `test-slice-series.sh` PASS at `ea24718bf`.
- The singular `milestone_maturity_candidate`'s existing behaviour is asserted unchanged by its own pre-existing test rows, not merely assumed.
- A hand-authored multi-candidate fixture produces a multi-slice draft where the old contiguous-run rule produced zero.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4,22 /home/benjamin/.config/nvim` exits 0 with no findings (absolute: both green at `ea24718bf`).
- Gates 3, 5, 13 and 31 deferred by name to **Phase 6**.

---

### Phase 4: `--stack` Mode and the Once-Per-Series Merge-Up [COMPLETED]

**Goal**: `--stack` cuts every ready slice as a chain of local branches, fast-forwards the local
target to the last by compare-and-swap, pushes nothing, and ends with one printed push line for
the target; and the command makes one tree-preserving merge-up per series itself, replacing the
per-landing hand merge.

**Tasks**:
- [x] Rename the flag `--squash` -> `--stack` as a FLAG-ONLY change, accepting the stored
      `"squash"` value on read in both durable stores (in-flight series documents' `landing_mode`
      and `specs/.orchestration/slice-landing-mode.json`). `ss_check_landing_mode` refuses exit 10
      on an unrecognised value, so a half-rename bricks every in-flight series. *(completed:
      `SS_LANDING_MODE` canonicalizes; `stack` additionally accepted on read, and
      `landing-mode set stack` stores `squash`)*
- [x] Rename by REVIEWED OCCURRENCE across the measured 4-file real surface, never by sweep: 4 of
      the 8 files matching `--squash` carry `gh pr merge --squash` or `git merge --squash`, an
      unrelated token (see Premise Re-Validation). Keep `guard-gh-write.sh` and its suite
      untouched. *(completed: Scope Hypothesis CONFIRMED exactly — 8 files match `--squash`, 4 of
      them the `/slice` flag; 5 match `"squash"`, 4 of them the landing-mode value.
      `guard-gh-write.sh` and `test-guard-gh-write.sh` untouched and green)*
- [x] In `--stack` mode, keep every slice branch local, chain each on its predecessor's built
      commit (the chaining Phase 2 enabled), and advance the LOCAL target with
      `git update-ref refs/heads/<target> <last-slice-commit> <old>` — three-argument
      compare-and-swap, tip read immediately before, retry on failure and never force, serialized
      under `task-lock.sh commit-acquire`, per `ref-plumbing-landing.md`. *(completed:
      `ss_advance_ref`, with a fast-forward refusal (43) beside the compare-and-swap (30))*
- [x] Guard the target advance with `git worktree list --porcelain` and refuse BY NAME when the
      target branch is checked out in some worktree. No such guard exists in this script today.
      *(completed: `ss_worktree_guard`, exit 42)*
- [x] Add the once-per-series merge-up as a command-made operation:
      `git commit-tree <work>^{tree} -p <work> -p <target>` then
      `git update-ref refs/heads/<work> <new> <old>`. It keeps the work ref's tree by
      construction, which is both what the requirement asks for and what makes it safe on a
      checked-out branch (index and working tree stay consistent across the ref move). Never
      `git merge`, which is prohibited by `ref-plumbing-landing.md` and asserted against by
      `test-slice-series.sh`'s static grep. *(completed: the `merge-up` subcommand; its real-case
      test asserts a 22-refusing target becomes an ancestor again through one two-parent,
      tree-preserving commit, with the work ref's tree byte-identical across the move)*
- [x] Make `--stack` end with exactly ONE printed push line, for the target only, and annotate
      that line with the warning that it must be run UNDECORATED — a `2>&1` or `>file` appended to
      it is counted as a second refspec. Phase 1 makes the decoration harmless; this warning is
      belt-and-braces for a repository running an older deployed hook. *(completed: the line is
      the CLOSED `/please push <remote> <branch>` grammar now, since the target's ref carries no
      `src:dst` colon; the colon-bearing open-class form is no longer printed in this mode at
      all)*
- [x] Update `git/README.md`'s Landing Modes section (confirmed present at authoring time): it
      names `--squash` and must name `--stack`. Leave its "no new grant class" sentence for
      Phase 5, which is the phase that overturns it. *(completed: the sentence was rewritten to
      state that `--stack` needs no grant class of its own BECAUSE it pushes no slice branch —
      true independently of Phase 5's `--pr` class, so it is not the claim Phase 5 overturns)*
- [x] Update `core/context/standards/repo-level-declarations.md`'s landing-mode paragraph
      (confirmed present at authoring time, three `--squash` mentions): the flag spelling changes
      while the STORED value stays `"squash"`, and the paragraph must say both. If either target
      has moved by the time this phase runs, locate the landing-mode section by heading rather
      than by line and record the discrepancy in place. *(completed: located by heading, `## The
      Landing-Mode Record (Not a Declaration)`, present and unmoved; both the flag spelling and
      the unchanged stored value are now stated)*
- [x] Review `core/index-entries.json`'s `summary` for `standards/repo-level-declarations.md`
      against the rewritten content and reach a stated conclusion. That summary currently spells
      the landing-mode record as `{"mode": "pr"|"squash"}` verbatim, so the rename's
      flag-vs-stored-value distinction must either be reflected there or be explicitly recorded as
      not requiring a change. Confirmed at authoring time that neither `core/README.md` nor
      `git/README.md` carries a per-file table row for this note, so the `index-entries.json`
      `summary` is its only registration description. *(completed: the summary was AMENDED rather
      than recorded as unaffected — it now carries the flag-versus-stored-value distinction and
      why both spellings are deliberate; `line_count` reconciled by
      `generate-context-line-counts.sh --write`, 1 entry changed)*

**Timing**: 5 hours

**Depends on**: 2, 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's six declared paths resolves to exactly `test-audit-task-proposals.sh`, `test-batch-admission-lib.sh`, `test-check-record-versioning.sh`, `test-check-task-references.sh`, `test-context-reachability.sh`, `test-delivery-cause-report.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-gate3-parallel-equivalence.sh`, `test-gate3-strict-equivalence.sh`, `test-gate-cache-equivalence.sh`, `test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lean-src-roots.sh`, `test-lint-agent-contracts.sh`, `test-lint-dead-command-recommendations.sh`, `test-lint-extension-readme-table.sh`, `test-manifest-scripts-sync.sh`, `test-milestone-review-handoff.sh`, `test-orchestrate-batch-admit.sh`, `test-orchestrate-build-dispatch.sh`, `test-plan-file-scope-harvest.sh`, `test-record-version-patterns.sh`, `test-roadmap-command-registration.sh`, `test-script-inventory.sh`, `test-slice-ci-tracker.sh`, `test-slice-gate-forecast.sh`, `test-slice-greenness.sh`, `test-slice-series.sh`, `test-solver-offload-provider-seam.sh`, `test-suite-selection-dual-copy.sh` and `test-validate-state.sh` (no `__FULL_SWEEP__` member), of which `test-slice-series.sh` covers the renamed mode and the new ref-moving subcommands and `test-index-entries-schema.sh` plus `test-generate-context-line-counts.sh` the index-entry edit.

**Scope Hypothesis**: this phase asserts the real `/slice --squash` flag surface is 4 files and the real landing-mode value surface is 4 files, measured at plan time against `ea24718bf` and correcting research finding F7's conflated 8-and-5 figure. Confirm at implementation time with `grep -rn -- '--squash' agent-system/extensions` and `grep -rn '"squash"' agent-system/extensions`, classifying each hit as `/slice` landing mode or `gh pr merge`/`git merge` method before editing it.

**Files to modify**:
- `agent-system/extensions/git/scripts/slice-series.sh` - `--stack` flag and `"squash"`-on-read acceptance, local-branch chaining, compare-and-swap target advance, worktree guard, merge-up subcommand
- `agent-system/extensions/git/commands/slice.md` - `--stack` spelling, the single target push line and its undecorated-invocation warning, the merge-up step
- `agent-system/extensions/git/scripts/tests/test-slice-series.sh` - `--stack`/`"squash"` acceptance, chaining, target advance, worktree refusal, merge-up, and the static no-push assertion held green
- `agent-system/extensions/git/README.md` - Landing Modes section: `--squash` -> `--stack`
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - landing-mode paragraph: flag spelling vs. stored value
- `agent-system/extensions/core/index-entries.json` - `line_count` for the edited standards note, and its `summary` reviewed against the rewritten landing-mode content

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-slice-series.sh,test-guard-gh-write.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-slice-greenness.sh` passes. `test-guard-gh-write.sh` is in this list specifically to prove the rename did not touch the `gh pr merge --squash` method detection.
- `test-slice-series.sh`'s static no-push/checkout/switch/merge/rebase/forge-write assertion passes — run FIRST, before the behavioural rows, since the two new ref-moving capabilities are what could trip it.
- A fixture series whose `landing_mode` is the stored `"squash"` loads without refusing exit 10.
- The target-advance worktree guard refuses by name when the target is checked out, rather than advancing.
- `bash .claude/scripts/generate-context-line-counts.sh --write` reconciles the source-store `line_count` for the edited standards note in THIS phase. This step is a permitted pre-redeploy deployed-tree read: it resolves from the already-deployed `scripts/` tree, writes to the source store, and does not depend on a redeploy of this phase's own edits.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4,22 /home/benjamin/.config/nvim` exits 0 with no findings (absolute: both green at `ea24718bf`).
- Gates 3, 5, 13 and 31 deferred by name to **Phase 6**. Deployed-vs-source CONTENT drift for Phases 1-3's already-committed edits genuinely waits for the redeploy; only the source-store `line_count` above is fixable here, and it is fixed here.

---

### Phase 5: `--pr` Series-Scoped Push Grant and the Landing-Modes Contract [COMPLETED]

**Goal**: One typed `/slice --pr` mints a series-scoped grant sufficient for every ready slice's
push, bound to the pinned work commit so a concurrent commit cannot invalidate it; and the
landing model both modes implement is written down once rather than reconstructed from two large
files.

**Tasks**:
- [x] Add a NEW push-grant action class for a series-scoped slice-branch push, resolving
      `head_sha` the `push_tag` way rather than from `refs/heads/<ref>`. A `push_branch` grant
      with `REF=slice/<series>/*` cannot mint at all (`git rev-parse refs/heads/slice/<series>/*`
      resolves to nothing) and could not cover N differently-committed branches if it did — this
      is a new class, not a new grammar form on an existing one. *(completed: `push_slice_series`,
      with `pg_series_ref_matches_pattern` admitting only a concrete slice ref inside the
      pattern's own series)*
- [x] Bind the new class's `head_sha` to the PINNED work commit (Phase 2's resolution), not to
      `HEAD`. A `HEAD`-bound grant dies the moment a concurrent commit moves the work ref, which
      is the exact case the pin exists to tolerate. *(completed: `pg_series_pinned_commit`, called
      identically from the mint hook and the matcher, resolving from the series' own document)*
- [x] Bound the grant to non-force pushes of `slice/<series_id>/*` only. *(completed: a
      categorical exclusion refusing EVERY force form for this class, not merely the FORCE-field
      equality the matcher already applies)*
- [x] Resolve the single-use problem: prefer N grants minted from one prompt over a counted-uses
      field. `pg_grant_consume` both deletes the grant file and appends its HMAC to a `.consumed`
      ledger precisely so re-materialising the bytes cannot re-authorize, so a counted field is a
      schema widening on a file whose every field is "required exactly once", with HMAC
      implications. If the counted field proves unavoidable, treat its HMAC coverage as a
      first-class part of this phase's tests rather than an afterthought. *(completed: N grants
      from one prompt; the counted field was NOT needed. The HMAC hazard appeared anyway, in a
      place the plan did not anticipate — N byte-identical grants share ONE HMAC, so the
      `.consumed` ledger marked the whole set consumed on the first push, measured as the second
      push of a two-slice series being blocked with one grant still on disk. Closed by varying
      `REQUEST_TEXT` per grant, a field that is HMAC-covered and matched on by nothing, so the
      set is distinguishable with no schema change and no change to `pg_grant_verify`'s own
      exactly-once field list. The N-then-blocked consume row is the regression test)*
- [x] Give the new class its own expiry window longer than `PG_EXPIRY_WINDOW`'s 600s default,
      which a review pass plus an approval plus ten pushes can exceed. Do not widen the global
      default. *(completed: `PG_SERIES_EXPIRY_WINDOW`, 5400s, via `pg_grant_expiry_window`; the
      global default is asserted unchanged for every other class)*
- [x] Add the new mint source to `please-grant.sh`, whose header documents "exactly three
      prefixes" (`/please`, `/tag`, `/pr`) and whose `case` statement enumerates them. A typed
      `/slice --pr` becomes a fourth, minting from repo state at prompt time — the `/tag` and
      `/pr` precedent — with no free-text parsing. *(completed: recognition is conditional on the
      `--pr` token as its own word, so `--stack`, a bare `/slice` and `--plan` all mint nothing;
      zero or more than one matching in-flight series mints nothing and names the count)*
- [x] Update `core/rules/pr-prohibition.md` §3's scoped-exception text to name the new source, and
      §5's user-only `/slice` clause to state that `--pr`'s opens need no mint because `gh pr
      create` is not hook-guarded, while its pushes do. Confirmed at authoring time that both
      sections exist; if either has moved, locate it by heading and record the discrepancy.
      *(completed: both sections present and unmoved; §5's new paragraph states the open-versus-push
      asymmetry as a fact about the enforcement surface, not an endorsement — the prohibition on
      an agent opening a request holds by rule rather than by hook)*
- [x] Update `core/context/standards/push-consent-relay.md` to cover the new class alongside the
      existing push, merge, `git_command` and `task_status_write` classes. *(completed: including
      why ONE typed line minting N grants is still exactly one authorization)*
- [x] State the per-class `head_sha` binding in `push-grant-lib.sh`'s own `PG_ACTION_CLASSES`
      comment — today the difference is derivable only by reading `pg_grant_find_match`'s
      conditional, and it is the fact that decides whether any future wildcard class is possible.
      *(completed: a three-row per-class binding table in the `PG_ACTION_CLASSES` comment)*
- [x] In `--pr` mode, push every ready slice branch and open its request in the same run. State
      the `base_slice` stack's retarget cost for dependent chains up front rather than discovering
      it at open time; independent slices base on the target and carry none of it. *(completed:
      STEP 5's `--pr` branch now builds the whole series with no `--only` selector and states the
      up-to-nine-retargets cost for a ten-slice dependent chain, with the actual count for the
      series in hand)*
- [x] Write `git/context/contracts/slice-landing-modes.md`: for each mode, what is pushed, by
      whom, under what grant, and what marks a slice merged. The landing model currently lives
      only inside `slice.md` and `slice-series.sh`'s schema comment. *(completed: 157 lines)*
- [x] Register the new note in `git/index-entries.json` (path, domain, subdomain, summary,
      `line_count`, keywords, topics, `load_when`, `on_demand`), matching the shape the two
      existing `contracts/` entries use. *(completed)*
- [x] Add the new note to `git/README.md`'s Membership list, which enumerates
      `context/contracts/slice-greenness-check.md` and `context/contracts/slice-ci-tracker.md`
      today. Separately, correct that file's Landing Modes claim that squash-mode landing
      "consumes the **open** `git_command` grant class ... no new grant class" — this phase
      overturns it directly. Reach a stated conclusion on `git/index-entries.json`'s existing
      summaries too, rather than assuming they are unaffected. *(completed: the Membership list
      gains the new note, the `please-grant.sh` line names all four mint prefixes, and the
      Landing Modes claim is corrected — `--stack` needs no grant class because it pushes no
      slice branch, while `--pr` mints the new one. STATED CONCLUSION on the two existing
      `git/index-entries.json` summaries: NEITHER requires a change.
      `contracts/slice-greenness-check.md` and `contracts/slice-ci-tracker.md` describe the
      greenness facility and the CI tracker; neither summary mentions a landing mode, a grant
      class, or a push form, so nothing in either became inaccurate)*

**Timing**: 6 hours

**Depends on**: 1, 2, 4

**Verification Tier**: full

**Tier Justification**: `push-grant-lib.sh` is the shared grant substrate every guard hook consumes — `guard-git-push.sh`, `guard-gh-write.sh`, `guard-destructive-git.sh` and `git-push-granted.sh` all route through its class vocabulary, mint path and HMAC ledger — so a new action class is a cross-cutting change to the repository's whole push-and-write authorization surface, which no module-scoped or one-hop-dependent tier covers.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` - new series-scoped action class, pinned-commit `head_sha` binding, per-class expiry, per-class binding documented in the class comment
- `agent-system/extensions/git/hooks/please-grant.sh` - fourth mint source for a typed `/slice --pr`
- `agent-system/extensions/core/rules/pr-prohibition.md` - §3 scoped-exception text names the new source; §5 states opens need no mint, pushes do
- `agent-system/extensions/core/context/standards/push-consent-relay.md` - the new class alongside the existing four
- `agent-system/extensions/git/scripts/tests/test-please-grant.sh` - mint, match, consume, expiry, wildcard bound, and non-force restriction for the new class
- `agent-system/extensions/git/commands/slice.md` - `--pr` pushes and opens in one run; the `base_slice` retarget cost stated up front
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` - NEW: the landing model for both modes
- `agent-system/extensions/git/index-entries.json` - register the new note; existing summaries reviewed against the rewritten content
- `agent-system/extensions/git/README.md` - Membership list gains the new note; the Landing Modes "no new grant class" claim corrected
- `agent-system/extensions/core/index-entries.json` - `line_count` and `summary` review for the edited `push-consent-relay.md`

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-please-grant.sh,test-guard-git-push.sh,test-guard-gh-write.sh,test-guard-destructive-git.sh,test-index-entries-schema.sh,test-generate-context-line-counts.sh` passes, baselines `test-please-grant.sh` PASS and `test-guard-git-push.sh` PASS at `ea24718bf`. The three guard suites are in this list because they share `push-grant-lib.sh`'s class vocabulary.
- A grant minted for the new class and bound to the pinned work commit still matches after a commit lands on the work ref; a `HEAD`-bound control does not. This is the regression that proves the Phase 2 dependency was honoured.
- The new class refuses a force push and refuses a ref outside `slice/<series_id>/*`.
- Every existing grant class's mint/match/consume behaviour is asserted unchanged, not assumed.
- `bash .claude/scripts/generate-context-line-counts.sh --write` reconciles the source-store `line_count` for the new and edited context notes in THIS phase (permitted pre-redeploy: resolves from the already-deployed `scripts/` tree, writes to the source store).
- `bash .claude/scripts/verify-deploy.sh --only-gate 4,22 /home/benjamin/.config/nvim` exits 0 with no findings (absolute: both green at `ea24718bf`).
- Under `/orchestrate` this phase's `full` tier is discharged in-dispatch by `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's own ten declared paths; the complete gate set is deferred to the orchestration close. Gates 3, 5, 13 and 31 are additionally deferred by name to **Phase 6**, which is where a deployed tree exists to compare against.

---

### Phase 6: Registration Reconciliation, Redeploy, and Final Verification [COMPLETED]

**Goal**: The deployed tree is regenerated from the five phases of source-store edits, every
derived registration surface is reconciled, and the drift gates every earlier phase deferred are
discharged for the first time.

**Tasks**:
- [x] Re-read the pre-existing working-tree modification to `.claude-extensions.json` recorded in
      this plan's Risks table before staging anything, and keep it out of this phase's commit
      unless it is genuinely part of the regeneration. *(completed: the pre-existing diff stripped
      the `version` key and most extension registrations — a truncated file, not a deliberate
      edit. `deploy-headless.sh` regenerated the full set, so the regeneration genuinely
      supersedes it and it IS staged here)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from the
      source store. *(completed: three runs — the first two `landed_verify_red` on gate 5 and
      gate 20, the third `landed_verify_clean`)*
- [x] Reconcile every derived surface the regeneration touches: `index-entries.json`
      `line_count` values in both extensions, and `.claude/CLAUDE.md` if the git extension's
      `EXTENSION.md` changed (confirmed at authoring time that `EXTENSION.md` carries no
      `--squash` text, so the rename alone does not reach it — re-confirm rather than assume).
      *(completed: `EXTENSION.md` re-confirmed to carry no `--squash`/`--stack` text, so
      `.claude/CLAUDE.md` needed no change and is byte-unchanged;
      `generate-context-line-counts.sh --write` reports 0 changed. One surface the plan did NOT
      anticipate: `git/manifest.json`'s `provides.context` also needed the new note — an
      `index-entries.json` row registers a file for discovery but does not DEPLOY it, which gate
      5 caught as `git: Missing context: contracts/slice-landing-modes.md`)*
- [x] Discharge gates 3, 5, 13 and 31 — the deployed-vs-source drift gates every earlier phase
      deferred by name — now that source and deployed trees agree for the first time since
      Phase 1. *(completed: all four PASS, plus 4, 20 and 22. Gate 20 required a reviewed, dated
      baseline move from 82,300 B to 82,900 B — see the Reasoned Exclusions record below for
      gate 8, the one gate still red, on a pre-existing and unrelated 16-suite classification
      gap)*
- [x] Report to the user that `/slice` is ready for a real invocation, naming explicitly which
      DONE WHEN criteria this task verified mechanically and which only a user-typed `/slice` can
      close (see Non-Goals). *(completed: reported in the implementation summary's Verification
      and Follow-ups sections)*

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `agent-system/extensions/core/index-entries.json` - final `line_count` reconciliation
- `agent-system/extensions/git/index-entries.json` - final `line_count` reconciliation

**Verification**:
- `bash .claude/scripts/verify-deploy.sh /home/benjamin/.config/nvim` — the complete gate set, including gates 3, 5, 13 and 31 for the first time in this plan. Under `/orchestrate` this phase's own in-dispatch obligation is `bash .claude/scripts/verify-touched.sh` over this phase's touched paths plus the four previously-deferred drift gates (`--only-gate 3,5,13,31`), with the complete set deferred to the orchestration close; a standalone, non-orchestrated run of this phase runs the complete set directly.
- `CORE_TEST_SUBJECT_MODE` is deliberately NOT set in this phase: after the redeploy the deployed tree is the current code, so `deploy-tree-first` resolution is correct here and the full suite run is the real evidence.
- All four previously-measured gate baselines (3, 4, 22, 31) are green again, absolute, matching `ea24718bf`.

## Testing & Validation

- [x] `CORE_TEST_SUBJECT_MODE=source-store` is set on every suite run in Phases 1-5, without
      exception. A run without it verifies stale deployed code and is not evidence. *(completed:
      set on every Phase 1-5 suite run; Phase 6 deliberately omits it, per its own criterion)*
- [x] `test-slice-series.sh` passes, including its static no-push/checkout/switch/merge/rebase/
      forge-write assertion, after the two new ref-moving capabilities land. *(completed: 264 rows
      pass source-store, and again deployed at Phase 6; the static assertion runs first and stayed
      green across both the target advance and the merge-up)*
- [x] `test-please-grant.sh` passes, including every pre-existing grant class asserted unchanged.
      *(completed: 77 rows)*
- [x] `test-guard-git-push.sh` passes with the eight-row decorated-push fixture. *(completed, and
      the fixture was proven non-vacuous against the HEAD copy of the hook)*
- [x] `test-guard-gh-write.sh` passes, proving the `--squash` rename did not reach `gh pr merge`'s
      method detection. *(completed: green at Phase 4 and again at Phase 6;
      `guard-gh-write.sh` and its suite were never edited)*
- [x] `test-milestone-maturity-lib.sh` passes, with the singular candidate function's behaviour
      asserted unchanged alongside the new plural one. *(completed: 55 rows, including a
      ready-behind-a-refusing-one fixture the singular form provably cannot reach)*
- [x] A fixture series carrying the stored `landing_mode: "squash"` loads without exit 10 after
      the flag rename. *(completed: both `"squash"` and the flag spelling `"stack"` load; an
      unrecognised value still refuses 10)*
- [x] `reconcile` reports rather than silently skipping after a commit lands on the work ref.
      *(completed: the pin-only moved-tip row, plus an other-branch exclusion row proving the
      branch comparison did not widen into "reconcile everything")*
- [x] A series-scoped grant bound to the pinned work commit survives a concurrent commit; a
      `HEAD`-bound control does not. *(completed: both halves asserted in one paired row)*
- [x] Gates 3, 4, 5, 13, 22 and 31 all green at Phase 6, absolute, matching the `ea24718bf`
      baselines recorded above. *(completed: all six PASS absolute. Gate 20 additionally required
      a reviewed, dated baseline move, 82,300 B -> 82,900 B. Gate 8 is RED on a pre-existing,
      unrelated 16-suite classification gap, provably unchanged by this task — neither
      `suite-classification.data` nor any of the 16 suites is in this task's commit range — and
      was deliberately omitted from the plan's own measured baseline table at `ea24718bf`)*
- [x] **Not verifiable by the implementer**: the DONE WHEN criteria phrased as `/slice`
      invocations. `rules/pr-prohibition.md` §5 forbids an agent invoking `/slice`, so "one
      invocation with one approval cuts every ready slice of a ten-slice series", "`--stack` ends
      with the local target advanced and one push line", and "`--pr` ends with every ready slice
      pushed and opened" are closed by the user, not by this task. This is stated as a boundary,
      not a gap in the plan. *(completed as stated: these three criteria remain open to the user,
      by design, and are named as such in the implementation summary's Follow-ups)*

## Artifacts & Outputs

- `agent-system/extensions/core/hooks/guard-git-push.sh` — redirection-token filter
- `agent-system/extensions/core/scripts/lib/push-grant-lib.sh` — series-scoped action class
- `agent-system/extensions/core/scripts/lib/milestone-maturity-lib.sh` — `milestone_maturity_candidates`
- `agent-system/extensions/core/rules/pr-prohibition.md`, `agent-system/extensions/core/context/standards/push-consent-relay.md`, `agent-system/extensions/core/context/standards/repo-level-declarations.md` — updated grant and landing-mode text
- `agent-system/extensions/git/scripts/slice-series.sh` — pin, reconcile rework, glob refusal, `content_commit`, chaining, `--stack`, target advance, merge-up
- `agent-system/extensions/git/commands/slice.md` — all-ready admission and drafter, `--plan` bootstrap, glob emission, proposed-slice build arm, two-mode landing
- `agent-system/extensions/git/hooks/please-grant.sh` — fourth mint source
- `agent-system/extensions/git/context/contracts/slice-landing-modes.md` — NEW landing-model contract
- `agent-system/extensions/git/README.md`, both extensions' `index-entries.json` — registration surfaces
- `agent-system/extensions/core/scripts/tests/test-guard-git-push.sh`, `agent-system/extensions/git/scripts/tests/test-slice-series.sh`, `agent-system/extensions/git/scripts/tests/test-please-grant.sh` — regression coverage
- Regenerated `.claude/**` deploy tree (Phase 6)

## Rollback/Contingency

Each phase commits per green sub-step, so the natural rollback unit is a phase's own commits
rather than the whole task. Phases 1, 2 and 3 are independently revertible: they share no file
territory and no phase depends on another's content. Phase 5 is the designated severable cut —
if the series-scoped grant proves larger than planned, Phases 1-4 ship the whole measured
`--stack` win (one invocation, one approval, every ready slice, no push by the command at all)
with `--pr` left exactly as it is today, and Phase 6 redeploys that smaller set.

If an intentional rollback of uncommitted work becomes necessary, follow
`context/contracts/recovery.md`'s rollback rung for the snapshot-then-rollback invocation shape,
including its out-of-scope override flag for a deliberate whole-tree revert — not a bare
precautionary checkpoint. For an ordinary defensive checkpoint before the ref-moving work in
Phase 4, use `bash .claude/scripts/git-snapshot.sh 911 --no-revert`, which is durable without
reverting the working tree.

Two rollback hazards specific to this task:

- **A half-done flag rename bricks in-flight series.** `ss_check_landing_mode` refuses exit 10 on
  an unrecognised `landing_mode`, so reverting Phase 4's `slice-series.sh` change while leaving a
  series document written with a new value — or vice versa — leaves that series unloadable.
  Because the rename is flag-only and the stored value stays `"squash"`, a clean revert of the
  whole phase is safe; a partial revert is not.
- **A reverted source-store edit leaves the deployed tree ahead of the source.** Any revert after
  Phase 6 must be followed by `bash .claude/scripts/deploy-headless.sh` again, or gates 3, 5 and
  13 stay red against a tree nothing matches.
