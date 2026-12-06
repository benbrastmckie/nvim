# Implementation Plan: Pre-dispatch surfaces share dirty-tree admission verdict

- **Task**: 753 - pre_dispatch_surfaces_share_dirty_tree_admission_verdict
- **Status**: [IMPLEMENTING]
- **Effort**: 11 hours
- **Dependencies**: None
- **Research Inputs**: specs/753_pre_dispatch_surfaces_share_dirty_tree_admission_verdict/reports/01_shared-admission-verdict-and-dirty-tree-warning.md
- **Artifacts**: plans/01_shared-admission-verdict-and-dirty-tree-warning.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

`batch_admission_evaluate` in `scripts/lib/batch-admission-lib.sh` is the whole-invocation
admission gate, and it has exactly one production call site. Every surface that *presents* a
batch as runnable consults a different, narrower predicate, so "admit" from those surfaces does
not mean the invocation will be admitted. This plan (i) converts the `dirty_primary_tree`
refusal into an admit plus a structured warning that is computed once per invocation and carried
into every dispatch file of that invocation, (ii) gives that warning a three-layer, strictly
bounded cause guess and a `/meta` follow-up suggestion for an attributed writer, (iii) makes the
three batch-presenting surfaces read the same whole-invocation verdict through one shared
presentation wrapper, (iv) moves the surviving `off_integration_branch` / `isolation_unimplemented`
refusals ahead of session mint, and (v) makes an authored roadmap batch's rendered command state
exactly why each omitted member is omitted. Done when a dirty tree outside the state territory
admits and dispatches with one warning, every dispatch file from that invocation carries the
named do-not-stage paths, the wrong branch still refuses but now before session mint, and both
affected suites pin every direction in deliverable (g).

### Research Integration

The research report closed all four of the description's open questions, and this plan is built
on those answers rather than re-deriving them:

- **One call site, confirmed live at authoring time.** `batch_admission_evaluate` appears in
  exactly one non-test production script: `scripts/orchestrate-cycle-plan.sh:869`. The other
  library consumers use only the record accessors. Re-measured during this plan's authoring with
  a grep over `scripts/*.sh`, `scripts/lib/*.sh`, `commands/*.md` and `skills/*/SKILL.md` with
  `/tests/` filtered out — unchanged from the report.
- **`--dry-run` already reports both refusals**, because `dry_run` gates only the record *write*,
  not the evaluation. So deliverable (e)'s gap is purely the *live* path's refusal timing, not a
  dry-run blind spot. Confirmed by direct read of `cycle_plan_admission()` and of
  `batch_admission_evaluate`'s step-6 write guard (`[ "$dry_run" != "true" ]`).
- **`git-commit-scoped.sh` V10 is belt-and-braces, not the sole protection.** Re-read at
  authoring time: V10's own header states "Posture is drop-and-warn, never refuse" and enumerates
  four unconditional fail-open conditions (`--task` omitted, no state entry, missing/empty/
  malformed `file_scope`, any internal resolution error). The warning's do-not-stage instruction
  therefore stays load-bearing.
- **Deliverable (f)'s gap is in the render, not in a missing lint.**
  `scripts/lib/task-readiness-lib.sh`'s `build_ready_set()` collapses three distinct criteria
  into one boolean and `task_is_ready()` is a pure membership test, so
  `orchestrate-suggest-next-batch.sh`'s omission line cannot distinguish a terminal member from
  one waiting on a predecessor. `validate-state.sh` Check 13 already names a terminal member by
  number, but no batch-presenting surface invokes `validate-state.sh`.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, and the `roadmap_flag` is
not set, so no roadmap phases are added and no roadmap consultation was performed.

### Premise Re-Validation Results

The dispatch file extracted seven description lines matching a Carried-Figure trigger shape.
Each was checked against the research report and against live state at plan-authoring time:

| Carried claim | Verdict |
|---------------|---------|
| Source store is the edit target (`agent-system/extensions/core/**`), redeploy via `deploy-headless.sh` | **CONFIRMED.** `.claude-extensions.json` resolves `.extensions.core.source_dir` to `/home/benjamin/.config/nvim/agent-system/extensions/core`. |
| Two invocations ended ZERO DISPATCH on an unrelated dirty tree | **CARRIED-UNVERIFIED**, source: the task description's own measured incident records. Not independently re-derivable (both sessions are closed); this plan does not depend on re-measuring them. |
| The refusal message's "6 tracked path(s) outside the state territory (specs, .claude-extensions.json, .memory)" wording | **CONFIRMED** as to shape and territory. `BATCH_ADMISSION_STATE_TERRITORY=("specs" ".claude-extensions.json" ".memory")` is live; the message template that produces that sentence is live in `batch_admission_evaluate` step 5. The count `6` is incident-specific and is not re-derivable. |
| `git-commit-scoped.sh` already refuses an out-of-pathspec path — research to say how strongly | **RESOLVED: belt-and-braces.** V10 is drop-and-warn with four fail-open conditions; see Research Integration above. |
| Layer 1's fixed classification set is pure string work against already-loaded declarations | **CONFIRMED feasible.** `batch_admission_slice_plan_dir` (live, returns `.slice-plans` here) and the per-extension `source_dir` map (nine extensions, all readable via one `jq` pass over `.claude-extensions.json`) are the only inputs layer 1 needs. |
| Layer 2's table has exactly one measured instance (`slice_plan_dir` -> `/slice --plan` STEP 4a) | **CARRIED-UNVERIFIED**, source: the description's own WRITER SWEEP, measured 2026-12-04. Phase 3 carries a `**Scope Hypothesis**:` with the confirmation command rather than this plan re-running the whole sweep. |
| Layer 3 must be hard-bounded, fail fast to empty, no per-path fan-out | **Accepted as a constraint, not a measurement.** Phase 3 implements it as one bounded `git log` call over the whole dirty set, never one call per path. |
| An unattributed path says so plainly; the warning never invents an attribution | **Accepted as a constraint.** Phase 3's renderer emits a literal "no attribution" line. |

### Measured Baseline (plan time)

Measured against commit `bf835af42ef65177242a319b32eaf13fc4a6a214`. HEAD advanced from
`90bef628aabc8749327cfbf4de0229b9c2a8ea97` (the commit at dispatch start) to `bf835af4` **during
this plan's authoring**, because concurrent sibling tasks were committing on the same shared tree;
`bf835af4` is the commit the measurement actually ran against and is the baseline this plan
commits to.

| Suite | Result at `bf835af4` |
|-------|----------------------|
| `test-batch-admission-lib.sh` | PASS |
| `test-task-readiness-lib.sh` | PASS |
| `test-orchestrate-suggest-next-batch.sh` | PASS |
| `test-lint-roadmap-batch-proposals.sh` | PASS |
| `test-orchestrate-predispatch-review.sh` | PASS |
| `test-orchestrate-cycle-plan.sh` | PASS |
| `test-orchestrate-build-dispatch.sh` | PASS |

All seven were measured directly, each by its own source-store invocation at `bf835af4`.

`scripts/tests/known-failures.txt` rosters exactly two suites —
`test-run-all-parallel.sh` (intermittent) and `test-gate-cache-equivalence.sh` (load-sensitive).
**Neither appears in any suite set this plan's phases select**, so no phase criterion needs a
known-failure carve-out. Because every directly affected suite is green at the baseline commit,
every phase criterion below is phrased **absolutely**, not baseline-relative.

The working tree was clean by the predicate at authoring time: `batch_admission_dirty_paths .`
returned empty (the modified `specs/**` and `.claude-extensions.json` paths are state territory;
`tmp/` and the new `specs/**` directories are untracked and never count). Every fixture in
deliverable (g) is therefore synthetic, built inside a test workdir — no phase depends on the
real tree being dirty.

## Goals & Non-Goals

**Goals**:

- One whole-invocation verdict, read by every batch-presenting surface through one shared
  presentation wrapper that reuses the existing `batch_admission_evaluate` predicate — never a
  second copy of the predicate.
- `dirty_primary_tree` stops being a refusal: `batch_admission_evaluate` returns `admit` plus a
  structured warning object, computed once on the invocation's first cycle, persisted in that
  invocation's one batch record, and rendered into **every** dispatch file of that invocation
  (first cycle and later cycles alike) with explicit first-cycle-snapshot framing.
- The warning names every pre-existing dirty path, states that the dispatch did not create them,
  and forbids this dispatch's own commits from ever staging them.
- A three-layer cause guess: a guaranteed path-shape classification (layer 1), a one-row
  known-writer lookup (layer 2), and one strictly bounded git-provenance call (layer 3) that
  fails fast to empty.
- A `/meta` follow-up suggestion, printed only for a layer-2-attributed path, naming the writer
  and its source-store path. Suggests only — creates no task, writes no state, dispatches nothing.
- `off_integration_branch` and `isolation_unimplemented` keep refusing, and now refuse before
  session mint, Pre-Dispatch Review, `queue-check`, `session-register` and `queue-register`.
- An authored roadmap batch's rendered command states exactly why each omitted member is omitted
  (terminal, or waiting on a named predecessor), and an in-batch-ordered member stays includable.

**Non-Goals**:

- Restoring a dirty-tree refusal, or adding any flag that opts back into one. Settled by operator
  decision; not re-litigated here.
- An expensive attribution pass, a writer-registration convention, a discovery mechanism, or a
  lint requiring every writer to register. Layer 2 stays a one-row static lookup.
- Changing the state-territory exemption, the first-cycle-only computation window, Class J's own
  narrower per-candidate `file_scope` advisory (which is left exactly as it is and is **not**
  merged into the new warning), or the under-stage-not-over-stage commit direction.
- Wiring `validate-state.sh` Check 13 into a dispatch-time surface. Deliverable (f) is fixed in
  the render, which also keeps Check 13 where it was designed to run.
- Editing `context/contracts/batch-gate-stage.md`. A concurrent sibling owns that file this
  cycle; the prose this task owes lands in `context/standards/repo-level-declarations.md` and
  `context/standards/git-workflow-narrative.md` instead.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| R1: a shared-verdict caller passes `dry_run` conditioned on the *invocation's* `--dry-run` flag instead of unconditionally `"true"`, so a presentation surface writes or pre-empts the one per-session batch record and a later live Move 1 sees a stale `first_cycle="false"` — silently skipping the dirty-tree warning and the branch re-check | H | M | Phase 6 routes all three surfaces through ONE wrapper (`batch_admission_present_verdict`) that hardcodes `dry_run="true"` internally and accepts no `dry_run` parameter at all, so no call site can get it wrong. Phase 6 adds a dedicated fixture asserting that a presentation call against a clean, declared, record-free fixture leaves the batch-record directory empty. |
| R2: the first-cycle-only window is broken in either direction — a later cycle re-derives the warning from a now-legitimately-dirty tree, or a later cycle replays the snapshot without saying it is a snapshot | H | M | Phase 1 computes the warning strictly under `first_cycle = true` and persists it in the batch record; later cycles READ it from the record and render it with explicit "computed at the start of this invocation's first cycle at `<admitted_at>`" framing (see Decisions D2). Phase 1 and Phase 5 each pin both directions. |
| R3: concurrent sibling task 776 also declares `scripts/orchestrate-cycle-plan.sh` in its `file_scope` this same cycle | M | H (already true) | This plan's cycle-plan edits are confined to two named, non-adjacent regions: `cycle_plan_admission()` and the `build_args` assembly block in `(l)`. Every phase touching that file re-reads it immediately before editing, stages only its own hunks by explicit file list, and never runs `git-snapshot.sh` in its reverting default mode. `context/contracts/batch-gate-stage.md` is excluded from this plan's scope entirely. |
| R4: the two suites that resolve their subject in `deploy-tree-first` mode (`test-orchestrate-suggest-next-batch.sh`, `test-lint-roadmap-batch-proposals.sh`) silently test the STALE deployed copy of a script this plan just edited in the source store | H | H if unmitigated | Phases 2 and 6 declare a true-read mechanism explicitly: stage the edited script to its deployed path with a targeted single-file copy immediately before running the suite, superseded authoritatively by Phase 7's whole-tree redeploy. `common_test_resolve_subject` already WARNs when it resolves a deployed copy older than the source-store copy, so a missed staging is loud rather than silent. |
| R5: rewriting the six `dirty_primary_tree` refusal fixtures loosens them into vacuity — e.g. asserting only `verdict == admit` without asserting the warning actually rendered | M | M | Each rewritten fixture asserts BOTH halves: `verdict == "admit"` AND the warning object is non-empty and names the specific dirty path the fixture created. Phase 1's criteria require the path name to appear in the warning, matching the existing `*"src/g39.txt"*` assertion shape the cycle-plan suite already uses. |
| R6: a concurrent sibling's commits on the shared tree turn one of the seven affected suites red between this plan's baseline commit and the phase that runs it, and the implementer attributes it to this task | M | M | All seven suites were measured green at `bf835af4` (see Measured Baseline). On a red first entry, re-run that suite at `bf835af4` in a detached worktree before attributing the failure; if it is red there too, record the finding via `issue-record.sh` and treat that one criterion as baseline-relative rather than fixing an unrelated regression inside this task. |
| R7: layer 3's git call grows with the dirty-path count, or retries | M | M | Phase 3 implements layer 3 as exactly ONE `git log` invocation over the whole dirty-path set with a hard `--max-count` and a `timeout`, no loop and no per-path call, and treats any non-zero exit or empty output as the normal empty result. Phase 3's criteria pin that the call count does not vary with the number of dirty paths. |
| R8: the additive `dirty_tree_warning` field on the batch record breaks an existing record assertion | L | L | The existing record fixtures assert named fields plus `(has("isolation") | not)`; none asserts field exhaustiveness. Schema stays `1`, matching the library header's own precedent for `isolation` as "an additive field write that changes no existing field". |

## Decisions

- **D1 — the dirty warning arms exactly where the refusal armed, and nowhere wider.** Step 5's
  dirty test is nested inside the `integration_branch`-declared branch of
  `batch_admission_evaluate`, so an undeclaring repository gets no dirty refusal today and will
  get no dirty warning either. `context/standards/git-workflow-narrative.md` already states this
  explicitly ("Both refusals arm ONLY when `integration_branch` is declared"). Widening the
  warning to undeclaring repositories would change behavior where no refusal existed, which the
  description does not ask for; the fail-open default for an unset declaration is preserved.
- **D2 — "computed once on the first cycle" and "carried into every dispatch file of that
  invocation" are both honored, via the batch record.** These two requirements look opposed:
  a later cycle must not re-derive the warning, yet every dispatch file of the invocation must
  carry the do-not-stage paths. They are reconciled by persisting the first-cycle-computed
  warning in that invocation's one batch record (an additive field, schema unchanged) and
  replaying it verbatim on later cycles with explicit first-cycle-snapshot framing. The
  prohibition the description states is against inheriting a stale warning *as if it were fresh*
  — a labeled snapshot replay is not that. No later cycle ever re-reads the tree for this
  purpose.
- **D3 — `isolation_unimplemented` moves early alongside `off_integration_branch`.** The
  description names only `off_integration_branch` in deliverable (e), and research flagged the
  choice as one to make explicitly. Both are decided here as moving: isolation is step 1 of the
  predicate order, needs no git and no `session_id`, has the identical session-free precondition,
  and a repository declaring an unimplemented isolation mode is exactly as doomed as one on the
  wrong branch — leaving it behind would make a guaranteed-refusal invocation still pay a full
  session mint plus Move 4/Move 5 pass.
- **D4 — `cycle_plan_admission()` is not reused for the early refusal.** It requires a
  `session_id` (used only for the dirty-tree record read, irrelevant to a branch check) and
  calls `emit_and_exit`, a cycle-plan-local control-flow primitive that does not exist in
  `commands/orchestrate.md`'s shell context. The early check instead calls
  `batch_admission_worktree_isolation` / `batch_admission_integration_branch` directly and
  builds its message through the SAME message helper Phase 1 factors out of the predicate, so
  the refusal text has one source rather than two maintained copies.
- **D5 — the shared verdict reaches the presenting surfaces as an up-front banner, not a
  twelfth per-candidate class.** `orchestrate-predispatch-review.sh`'s eleven classes (A-K) are
  all per-candidate. The whole-invocation verdict is not a property of any candidate, and
  deliverable (a) requires the surface to "say so up front". It is therefore a preamble emitted
  before the class walk, not `Class L`.
- **D6 — deliverable (f) is fixed by classifying the omission reason, not by moving Check 13.**
  `build_ready_set()` already reads every fact needed to say *why* a task is not ready; a
  parallel `READY_REASON` associative array populated in the same loop costs one assignment per
  task and no extra `jq` pass. Wiring `validate-state.sh` into a dispatch-time surface was
  rejected: Check 13 was not designed to run inside the suggester, and the render fix also
  satisfies "the render states ... why each omitted member is omitted" directly.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 4 | 1 |
| 3 | 5, 6 | 3 (5); 2, 3 (6) |
| 4 | 7 | 4, 5, 6 |

Phases within the same wave can execute in parallel.

**Plan-wide note on the deployed-vs-source drift gates.** `scripts/gate-registry.data` declares
gates **3** (doc-lint), **5** (manifest parity / content-hash equality) and **13** (whole-tree
orphan detection) with an `input_corpus` naming both `@extensions` and `.claude` — i.e. they
structurally compare the deployed tree against the source store. Phases 1-6 commit correct
source-store edits that are not yet deployed, so those three gates are expected to report drift
until Phase 7's redeploy. No phase before Phase 7 asserts a clean pass on gates 3, 5 or 13; each
defers them **by name to Phase 7**, and Phase 7 is where they are legitimately asserted.

---

### Phase 1: Warn-and-Proceed Conversion and the Warning Object [COMPLETED]

**Goal**: `batch_admission_evaluate` stops refusing for `dirty_primary_tree` and instead admits
with a structured warning object, computed once on the first cycle, persisted in the batch
record, and replayed with snapshot framing on later cycles. The refusal-message construction is
factored into one helper the early check in Phase 4 will share.

**Tasks**:
- [x] Re-read `scripts/lib/batch-admission-lib.sh` immediately before editing (concurrent sibling on the shared tree). *(completed)*
- [x] Add a new result variable `BATCH_ADMISSION_DIRTY_WARNING` (compact JSON object, or the empty string when there is nothing to warn about), documented in the library's "Public surface" header block alongside `BATCH_ADMISSION_VERDICT`/`REASON`/`MESSAGE`, and initialized to empty at the top of `batch_admission_evaluate` exactly as the other three are. *(completed)*
- [x] Replace step 5's refusal branch: on first cycle with non-empty `batch_admission_dirty_paths` output, build the warning object (`{computed_at, first_cycle: true, count, state_territory, paths: [...]}`, with the per-path `cause` slots left for Phase 3 to populate) and leave the verdict at `admit`. Remove `dirty_primary_tree` from the reason vocabulary in the header's predicate-order comment and from the `BATCH_ADMISSION_REASON` enumeration, keeping `isolation_unimplemented` and `off_integration_branch`. *(completed)*
- [x] Persist the warning in the batch record as one additive `dirty_tree_warning` field (schema stays `1`), written by `_bal_write_record` on the first cycle only, following the header's own stated precedent for `isolation` as an additive field write. *(completed)*
- [x] On a later cycle (a record already exists), read `dirty_tree_warning` back from the record into `BATCH_ADMISSION_DIRTY_WARNING` without re-reading the working tree, and set a `replayed: true` marker so the renderer can frame it as a first-cycle snapshot rather than a fresh read (see Decisions D2). *(completed)*
- [x] Add `batch_admission_dirty_warning_render <warning_json> <audience>` with `audience` in `{operator, dispatch}` — the single home of the warning's prose, including the do-not-stage sentence ("these paths were already modified before this dispatch began; this dispatch did not create them; they must never be staged by this dispatch's own commits") and the snapshot-framing clause for a replayed warning. Compose with, never restate, `context/standards/git-staging-scope.md`'s under-stage direction and `rules/git-workflow.md`'s `git add -A` / glob-pathspec prohibitions, citing both by name. *(completed)*
- [x] Factor the isolation and branch refusal-message construction out of `batch_admission_evaluate` into one internal helper (`_bal_refusal_message <reason> ...`) that both the predicate and Phase 4's early check call, so the refusal text has one source. *(completed)*
- [x] Preserve exactly: the state-territory exemption (`BATCH_ADMISSION_STATE_TERRITORY` unchanged); the first-cycle-only computation window; `off_integration_branch` as a refusal tested every cycle; and the arming rule that the dirty path is reached only when `integration_branch` is declared (Decisions D1). *(completed)*
- [x] Rewrite the six fixtures in `scripts/tests/test-batch-admission-lib.sh` that currently pin `dirty_primary_tree` as a refusal to the new admit-plus-warning contract. Each asserts BOTH `verdict == "admit"` AND that the warning is non-empty and names the specific dirty path the fixture created (mitigating R5). *(completed)*
- [x] Add fixtures for: state-territory-only dirt yields an EMPTY warning and an admit; a clean tree yields an empty warning and output unchanged; a second cycle of the same session replays the recorded warning with `replayed: true` and performs no fresh tree read; a fresh session over the same dirt computes a fresh first-cycle warning; `--dry-run` reports the warning and writes no record; an undeclared `integration_branch` over a dirty tree yields no warning at all (D1); `off_integration_branch` and `isolation_unimplemented` still refuse with their messages unchanged. *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` covers this edit, running the suites the selector returns for these two paths — test-batch-admission-lib.sh, test-force-phases.sh, test-orchestrate-conclusion-roadmap.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-unwind-dispatch.sh and test-task-landing-verify.sh — which together reach the one enumerated direct dependent of the changed `BATCH_ADMISSION_*` contract, `scripts/orchestrate-cycle-plan.sh`.

**Scope Hypothesis**: Exactly six assertions in `scripts/tests/test-batch-admission-lib.sh` pin `dirty_primary_tree` as a refuse verdict (re-measured at plan authoring time: lines 172, 181, 190, 359, 377 and the reason-enumeration loop at 433), and exactly three in `scripts/tests/test-orchestrate-cycle-plan.sh` (lines 6737, 6751, 6760 — rewritten in Phase 5, not here). Confirm before editing with `git grep -n 'dirty_primary_tree' -- agent-system/extensions/core/scripts/tests/`; if the count has moved, rewrite what is actually there rather than the asserted six.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` - new BATCH_ADMISSION_DIRTY_WARNING result variable; warning construction and record persistence/replay; the batch_admission_dirty_warning_render renderer; the _bal_refusal_message factoring; header contract update
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` - six refusal fixtures rewritten to admit-plus-warning, plus the new direction fixtures above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` exits 0 with zero failures. This path is the SOURCE-STORE copy of the suite, which resolves `LIB_PATH` relative to its own location and therefore reads the edited source-store library directly — the true read this phase needs before any redeploy.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` reports a green narrowed pass.
- `bash -n agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` and `shellcheck` on both files report no new findings.
- Gates 3, 5 and 13 (deployed-vs-source drift) are NOT asserted here; they are deferred by name to Phase 7's redeploy.

---

### Phase 2: Readiness-Reason Classifier and the Authored-Batch Render [COMPLETED]

**Goal**: An authored roadmap batch's rendered command states exactly why each omitted member is
omitted — terminal, or waiting on a named predecessor — so the presented command equals the
runnable command. An in-batch-ordered member stays includable.

**Tasks**:
- [x] Re-read all four files immediately before editing. *(completed)*
- [x] In `scripts/lib/task-readiness-lib.sh`, add a script-global `READY_REASON` associative array populated in `build_ready_set()`'s existing single loop — no second `jq` pass — with one of: `ready`, `terminal:<status>`, `status:<hold|implementing|blocked|partial>`, or `waiting:<predecessor>(<predecessor status>)` naming the FIRST unsatisfied dependency. Add `task_readiness_reason <task_num>` printing that value, or `absent` for a task number not in `active_projects` at all (the stale-roadmap-member case `task_is_ready()` already handles as false). *(completed)*
- [x] Keep `build_ready_set()`/`task_is_ready()`/`build_ready_pool()` behaviorally identical — the new array is purely additive, so the lint's existing consumption is untouched. Preserve the `if/then` (never `&&`) `set -e` footgun fix the library's own header documents as load-bearing. *(completed)*
- [x] In `orchestrate-suggest-next-batch.sh`'s `suggest_from_roadmap_batches()`, replace the undifferentiated `(omitting not-ready member(s): ... -- rendering only the ready subset)` line with one line per omitted member naming its reason via `task_readiness_reason`, followed by an explicit statement of the exact command that will run. A terminal member in an AUTHORED batch is additionally called out as a finding that names it, satisfying deliverable (f)'s first disjunct at this surface. *(completed)*
- [x] Verify the ordered-member case stays includable: a member ordered behind another member of the SAME batch by a dependency edge is reported as `waiting:<predecessor>` and remains eligible for inclusion in a later invocation, never dropped from the batch definition. *(completed)*
- [x] Add fixtures to `scripts/tests/test-task-readiness-lib.sh` for every `READY_REASON` value, including `absent`, and confirming `build_ready_pool()`'s output contract (one ascending number per line) is byte-identical to before. *(completed)*
- [x] Add fixtures to `scripts/tests/test-orchestrate-suggest-next-batch.sh` for an authored batch containing a terminal member (flagged by name), a member waiting on a named predecessor, and an in-batch-ordered member (present in the reason list, still includable). *(completed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `task-readiness-lib.sh` gains a new exported array and function consumed across files, so the changed library plus its enumerated direct dependents (`orchestrate-suggest-next-batch.sh` and `lint/lint-roadmap-batch-proposals.sh`, the only two sourcers) must be checked together — covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared paths.

**Scope Hypothesis**: `scripts/lib/task-readiness-lib.sh` has exactly two sourcing consumers (`orchestrate-suggest-next-batch.sh` and `lint/lint-roadmap-batch-proposals.sh`), measured at plan authoring time by reading each file's source block. Confirm with `git grep -ln 'task-readiness-lib.sh' -- agent-system/extensions/` before editing; a third consumer means its behavior must be checked too.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` - additive `READY_REASON` array and `task_readiness_reason` accessor
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - per-member omission reasons and the exact-command statement in `suggest_from_roadmap_batches()`
- `agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` - fixtures for every reason value
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - authored-batch terminal / waiting / in-batch-ordered fixtures

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh` exits 0 with zero failures. This suite resolves its subject in `source-store` mode, so it reads the edited library directly — no staging needed.
- **True read for the suggester suite (declared mechanism).** `test-orchestrate-suggest-next-batch.sh` resolves its subject in `deploy-tree-first` mode and would otherwise test the STALE deployed copy. Before running it, stage the edited source with a targeted single-file copy to its deployed path (`cp agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh .claude/scripts/orchestrate-suggest-next-batch.sh` and likewise for `scripts/lib/task-readiness-lib.sh`), then run `bash agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` and require exit 0 with zero failures. This is a deliberate overwrite-then-supersede: `.claude/**` is gitignored, nothing is staged by it, and Phase 7's whole-tree redeploy regenerates both copies authoritatively. If `common_test_resolve_subject` warns that it resolved a deployed copy older than the source-store copy, the staging was missed — redo it before reading the result.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared paths reports a green narrowed pass.
- Gates 3, 5 and 13 deferred by name to Phase 7.

---

### Phase 3: Three-Layer Cause Guess and the `/meta` Suggestion [COMPLETED]

**Goal**: Each dirty path in the warning carries a best-effort attribution built in strict cost
order, each layer optional and falling back to empty rather than spending time; a layer-2
attribution additionally produces a `/meta` follow-up suggestion naming the writer and its
source-store path.

**Tasks**:
- [x] Re-read `scripts/lib/batch-admission-lib.sh` immediately before editing. *(completed)*
- [x] **Layer 1 (always runs, never fails).** Add `_bal_classify_path <project_root> <path>` printing exactly one of `source-store`, `slice-plan-dir`, `repo-declaration`, `test`, `deliverable`, `unknown`, plus the generic remedy for that shape. Pure string work: resolve source-store membership against the per-extension `source_dir` values from `.claude-extensions.json` (one `jq` pass, reusing `_bal_declared`), the declared slice-plan directory against the existing `batch_admission_slice_plan_dir`, and the declaration file by literal name. No subprocess beyond what admission already runs. `unknown` is a valid classification, never an error. *(completed)*
- [x] **Layer 2 (cheap lookups only).** Add a static one-row table mapping the declared `slice_plan_dir` shape to `/slice --plan`'s STEP 4a as the writer that leaves its output uncommitted, consulted by lookup. No scan, no discovery mechanism, no registration convention, no lint requiring registration. An unmatched path classifies at layer 1 and produces no suggestion — the table's value is that it stays correct when empty, not that it stays complete. *(completed)*
- [x] **Layer 3 (strictly bounded, strictly optional).** One single `git log` invocation over the WHOLE dirty-path set, wrapped in `timeout` with a hard `--max-count`, giving the last commit touching each path. No retry, no loop, no per-path fan-out — the call count must not vary with the dirty-path count. Any non-zero exit, timeout, or empty output is the normal empty result and renders as nothing, never as an error. *(completed)*
- [x] Compose the three layers into the per-path `cause` slot of the warning object Phase 1 created, and extend `batch_admission_dirty_warning_render` to emit one short line per dirty path. A path with no attribution says so plainly; the renderer never invents an attribution to fill the slot. *(completed)*
- [x] **Deliverable (d).** When layer 2 attributes a path, the renderer additionally emits a suggested follow-up naming the writer and its source-store path, phrased so the operator can file it in the global source store (`$CLAUDE_AGENT_GLOBAL_ROOT`, default `~/.config/nvim`) with `/meta`. SUGGESTS ONLY — creates no task, writes no `specs/state.json` entry, dispatches nothing. A path with no layer-2 attribution produces no suggestion block at all. *(completed)*
- [x] Add fixtures to `scripts/tests/test-batch-admission-lib.sh`: every layer-1 class including `unknown`; layers 2 and 3 both yielding nothing (still admits, warning still renders, no suggestion block, no error); a path matching the known-writer table (suggestion block names that writer and its source-store path); layer 3's call count invariant under a 1-path and a 10-path dirty set; a forced layer-3 failure rendering as nothing rather than an error. *(completed)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/batch-admission-lib.sh agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` covers this edit, running the suites the selector returns for these two paths — test-batch-admission-lib.sh, test-force-phases.sh, test-orchestrate-conclusion-roadmap.sh, test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-unwind-dispatch.sh and test-task-landing-verify.sh — which is sufficient because every edit is confined to the one library and its own suite, populating a warning-object slot whose only consumer at this point is that same suite.

**Scope Hypothesis**: Layer 2's table has exactly one row today — the declared `slice_plan_dir` mapped to `/slice --plan` STEP 4a. This figure is CARRIED from the task description's own WRITER SWEEP, measured 2026-12-04, and is not re-derived here. Confirm cheaply before building the table with `git grep -n 'batch_admission_slice_plan_dir' -- agent-system/extensions/` (expect the resolver, its test, the declaration doc, and exactly one producing consumer under `git/commands/slice.md`); if a second producing consumer has appeared, add its row rather than over-building a registry.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` - `_bal_classify_path` (layer 1), the one-row known-writer table (layer 2), the single bounded git-provenance call (layer 3), per-path cause composition, and the `/meta` suggestion block in the renderer
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` - per-layer fixtures, the empty-layer fixture, the known-writer suggestion fixture, and the layer-3 call-count invariant

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` exits 0 with zero failures (source-store copy, true read as in Phase 1).
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the two declared paths reports a green narrowed pass.
- A 10-dirty-path fixture issues the same number of `git` subprocesses as a 1-dirty-path fixture (R7), asserted mechanically rather than by inspection.
- Gates 3, 5 and 13 deferred by name to Phase 7.

---

### Phase 4: Early Refusal Before Session Mint [COMPLETED]

**Goal**: `off_integration_branch` and `isolation_unimplemented` refuse before session mint,
Pre-Dispatch Review, `queue-check`, `session-register` and `queue-register`, so a doomed
invocation costs one line rather than a full Move 4 / Move 5 pass.

**Tasks**:
- [x] Re-read `commands/orchestrate.md` immediately before editing. *(completed)*
- [x] Add a small, session-free isolation-and-branch check to `commands/orchestrate.md`'s STAGE 0, placed **before** the "Session mint (moved earlier)" block — i.e. ahead of `batch_session_id`'s mint, ahead of Pre-Dispatch Review, and ahead of the blocking `queue-check`. The block sources `.claude/scripts/lib/batch-admission-lib.sh` and calls `batch_admission_worktree_isolation` and `batch_admission_integration_branch` directly, building its refusal text through Phase 1's `_bal_refusal_message` helper so the wording has one source (Decisions D4). *(completed)*
- [x] On a refusal, print the reason and the remedy and `exit 1`, matching the existing `queue-check` failure path's shape. Nothing is minted, registered or reviewed first. *(completed)*
- [x] Leave `cycle_plan_admission()`'s own refusal branches in place unchanged: the branch test must still run every cycle (a mid-invocation branch switch is exactly what the every-cycle test exists to catch), so the early check is an additional cheap pre-filter, never a replacement. *(completed)*
- [x] Preserve the fail-open default: an undeclared `integration_branch` produces no early refusal, and the existing one-advisory-per-session behavior stays with the predicate rather than being duplicated into the early check. *(completed)*
- [x] Update `commands/orchestrate.md`'s own narrative of the STAGE 0 order so the documented sequence matches the new one. *(completed)*
- [x] Add a fixture to `scripts/tests/test-orchestrate-cycle-plan.sh`'s Group 39 confirming the every-cycle branch test still refuses on a later cycle of an already-admitted session (the existing case (e) assertion must keep passing, proving the early check did not displace it). *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/commands/orchestrate.md agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` covers this edit, running the suites the selector returns for these two paths — test-orchestrate-cycle-plan.sh, test-batch-gate-pending-marker.sh, test-deploy-baseline-lib.sh, test-deploy-ledger-lib.sh, test-double-loading-check.sh, test-force-phases.sh, test-gate-out-self-attribution.sh, test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-churn.sh, test-orchestrate-context-growth.sh, test-orchestrate-cycle-postflight.sh, test-orchestrate-record-decision.sh, test-orchestrate-retract-blocked-phase.sh, test-resume-scan-nonconformance.sh, test-session-registry.sh, test-session-runtime-files.sh and test-verify-deploy-context-budget.sh — which is sufficient because the functional edit is confined to one command file plus one additive regression fixture, and the library functions it calls are unchanged by this phase.

**Files to modify**:
- `agent-system/extensions/core/commands/orchestrate.md` - the new pre-mint isolation-and-branch check and the updated STAGE 0 order narrative
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - regression fixture that the every-cycle branch test is still armed in the predicate

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` exits 0 with zero failures. The suite copies its subject from `$CORE_DIR` into a fixture workdir, so it reads source-store content — a true read before redeploy.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over the two declared paths reports a green narrowed pass.
- The new check's refusal text is byte-identical to the predicate's for the same reason, demonstrated by extracting both from `_bal_refusal_message` rather than by eye.
- Gates 3, 5 and 13 deferred by name to Phase 7.

---

### Phase 5: Thread the Warning Into Every Dispatch File [COMPLETED]

**Goal**: `orchestrate-cycle-plan.sh` carries the invocation's warning through
`orchestrate-build-dispatch.sh` into an additive `## Dirty Tree Warning` section on every
dispatch file composed for that invocation, byte-identical to today when there is no warning.

**Tasks**:
- [x] Re-read both scripts immediately before editing — `scripts/orchestrate-cycle-plan.sh` is also in concurrent sibling 776's declared `file_scope` this cycle (R3), so confine edits to `cycle_plan_admission()` and the `build_args` assembly block in section `(l)`, and stage only those hunks by explicit file list. *(completed)*
- [x] In `cycle_plan_admission()`, capture `BATCH_ADMISSION_DIRTY_WARNING` into an invocation-scoped variable after the predicate call, and echo the operator-facing render (`batch_admission_dirty_warning_render ... operator`) to stderr when non-empty. Keep the refusal branch for the two surviving reasons exactly as it is. *(completed)*
- [x] Add `dirty_tree_warning` as an additive top-level key on `emit_and_exit()`'s `plan_json` (the object, or `null`), following the same additive-field convention the existing ledger keys use. Confirm no consumer rejects unknown keys before relying on this. *(completed)*
- [x] Add `--dirty-warning <json>` to `orchestrate-build-dispatch.sh`'s flag parsing and usage line, following the empty-value-skips-flag convention every other flag in that file already uses. *(completed)*
- [x] Emit an additive `## Dirty Tree Warning` section from `orchestrate-build-dispatch.sh` when the flag is non-empty, rendered via `batch_admission_dirty_warning_render ... dispatch` so the do-not-stage wording has one source. Follow the `## Outstanding Gate Finding` precedent exactly: byte-identical output when the flag is absent. *(completed)*
- [x] In `orchestrate-cycle-plan.sh`'s `build_args` block, append `--dirty-warning "$invocation_dirty_warning"` under the same empty-value-skips-flag convention, for EVERY dispatch row of the invocation — including rows composed on cycles after the first, which replay the recorded snapshot Phase 1 persisted (Decisions D2). Mirror it into the `--dry-run` row builder so a dry run shows what a real dispatch would carry. *(completed)*
- [x] Rewrite the three `dirty_primary_tree` assertions in `scripts/tests/test-orchestrate-cycle-plan.sh`'s Group 39 (cases (b), (c), (d)) to the new admit-plus-warning contract: the dirty tree ADMITS and dispatches, `.dirty_tree_warning` is non-null and names `src/g39.txt`, and the composed dispatch file contains the do-not-stage instruction naming that path. Case (e)'s `off_integration_branch` refusal and case (f)'s `isolation_unimplemented` refusal stay refusals, unchanged. *(completed)*
- [x] Add fixtures: a second cycle of the same session carries the SAME warning text, framed as a first-cycle snapshot, with no fresh tree read; state-territory-only dirt produces no `## Dirty Tree Warning` section at all; a clean tree produces a dispatch file byte-identical to one built before this flag existed. *(completed)*
- [x] Add a corresponding `--dirty-warning` section-rendering fixture to `scripts/tests/test-orchestrate-build-dispatch.sh`, including the absent-flag byte-identity case. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `--dirty-warning` is a new interface between `orchestrate-cycle-plan.sh` and `orchestrate-build-dispatch.sh` and `plan_json` gains a key, so both changed scripts and their enumerated direct dependents must be built together — covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared paths.

**Scope Hypothesis**: `scripts/orchestrate-cycle-plan.sh` makes exactly one `orchestrate-build-dispatch.sh` invocation for real dispatch rows (the `run_capture_stdout` call in section `(l)`), so one `build_args` append site covers every dispatch row; the `--dry-run` row builder is a separate second site. Confirm with `git grep -n 'orchestrate-build-dispatch.sh' -- agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` and check each hit is a comment rather than a second invocation before assuming one append suffices.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - warning capture and stderr render in cycle_plan_admission(); additive dirty_tree_warning key on plan_json; the --dirty-warning append in the build_args block and in the --dry-run row builder
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - --dirty-warning flag parsing; usage line; header contract paragraph; the additive "## Dirty Tree Warning" section
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - Group 39 cases (b)(c)(d) rewritten to admit-plus-warning, plus second-cycle snapshot, state-territory, and clean-tree byte-identity fixtures
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - `--dirty-warning` section-rendering and absent-flag byte-identity fixtures

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` and `bash agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` each exit 0 with zero failures. Both resolve their subject from source-store content (the former copies from `$CORE_DIR` into a fixture workdir; the latter uses explicit `source-store` mode), so both are true reads before redeploy.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared paths reports a green narrowed pass.
- A dispatch file composed over a clean-tree fixture is byte-identical to one composed before this phase (diff empty).
- Gates 3, 5 and 13 deferred by name to Phase 7.

---

### Phase 6: One Shared Verdict Across Every Batch-Presenting Surface [COMPLETED]

**Goal**: The next-batch suggester, the roadmap batch-proposal lint and the pre-dispatch review
all read the SAME whole-invocation verdict the live cycle uses, through one shared presentation
wrapper. A refusal is stated up front with its reason and remedy instead of "admit" /
"verified admissible"; the dirty-tree warning renders alongside an otherwise-unaffected admit.

**Tasks**:
- [x] Re-read all five files immediately before editing. *(completed)*
- [x] Add `batch_admission_present_verdict <project_root> <specs_dir> <session_id> [task_numbers_json]` to `scripts/lib/batch-admission-lib.sh`. It calls `batch_admission_evaluate` with `dry_run` hardcoded `"true"` INTERNALLY and takes no `dry_run` parameter at all, so no call site can get it wrong (R1). It prints the up-front refusal banner (reason + remedy) on a refusal, the warning render on an admit carrying a warning, and nothing on a clean admit. Document the unconditional write-suppression and its reason in the library header's public-surface block. *(completed)*
- [x] Wire `scripts/orchestrate-predispatch-review.sh` to call the wrapper as an up-front preamble emitted BEFORE the Class A-K walk — not as a twelfth class (Decisions D5). Leave Class J exactly as it is: its narrower per-candidate `file_scope` meaning is preserved and is NOT merged into the new warning. *(completed)*
- [x] Wire `scripts/orchestrate-suggest-next-batch.sh` to call the wrapper before rendering any batch. When the verdict refuses, say so up front and do not print the `/orchestrate ...` command line or the "verified admissible when suggested" parenthetical as though the invocation would be admitted. When it admits with a warning, render BOTH the command and the warning — suppressing neither. *(completed)*
- [x] Wire `scripts/lint/lint-roadmap-batch-proposals.sh` to the same wrapper, with the same refuse-up-front / admit-plus-warning disposition. Keep its existing deferral of terminal-member integrity to `validate-state.sh` Check 13 by name; Phase 2 already added the terminal-member call-out at the suggester surface. *(completed)*
- [x] Add a fixture asserting that a presentation call against a clean, `integration_branch`-declared, record-free fixture leaves the batch-record directory EMPTY — the direct mechanical check on R1. *(completed)*
- [x] Add per-surface fixtures: a refusing verdict is stated up front with its reason and remedy and no "admit"/"verified admissible" text appears; an admitting verdict with a dirty warning renders both; a clean admit leaves each surface's output byte-identical to before this phase. *(completed)*

**Timing**: 2 hours

**Depends on**: 2, 3

**Verification Tier**: interface

**Tier Justification**: One new library function gains three call sites in three previously non-consuming scripts, so the library plus its three enumerated new dependents must be checked together — covered by `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths.

**Scope Hypothesis**: Exactly three batch-presenting surfaces need wiring, and none of them sources `batch-admission-lib.sh` today — re-measured at plan authoring time by reading each file's source block (`orchestrate-predispatch-review.sh`, `orchestrate-suggest-next-batch.sh`, `lint/lint-roadmap-batch-proposals.sh`). Confirm with `git grep -ln 'batch-admission-lib.sh' -- agent-system/extensions/core/scripts/` before wiring; a fourth presenting surface means a fourth call site, not a different design.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` - `batch_admission_present_verdict` wrapper with internally hardcoded `dry_run="true"`, plus its header contract paragraph
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh` - up-front whole-invocation verdict preamble before the Class A-K walk
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - refuse-up-front gating of the rendered command and the "verified admissible" parenthetical; warning rendered alongside an admit
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - same wrapper call and disposition
- `agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` - wrapper fixtures including the record-directory-stays-empty assertion
- `agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` - preamble fixtures (refuse up front, admit-plus-warning, clean byte-identity)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - refusal-suppresses-command and admit-plus-warning fixtures
- `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` - same two dispositions at the lint surface

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh` and `bash agent-system/extensions/core/scripts/tests/test-orchestrate-predispatch-review.sh` each exit 0 with zero failures — both read source-store content directly (the former resolves `LIB_PATH` relative to itself; the latter copies from `$CORE_DIR` into a fixture workdir).
- **True read for the two `deploy-tree-first` suites (declared mechanism).** `test-orchestrate-suggest-next-batch.sh` and `test-lint-roadmap-batch-proposals.sh` both resolve their subject deployed-first and would otherwise test stale copies. Before running them, stage the edited sources with targeted single-file copies to their deployed paths (`scripts/orchestrate-suggest-next-batch.sh`, `scripts/lint/lint-roadmap-batch-proposals.sh`, `scripts/lib/batch-admission-lib.sh`), then require exit 0 with zero failures from each. Deliberate overwrite-then-supersede: `.claude/**` is gitignored, nothing is staged by it, and Phase 7's whole-tree redeploy regenerates all copies authoritatively. A `common_test_resolve_subject` warning about an older deployed copy means the staging was missed — redo it before reading the result.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths reports a green narrowed pass.
- The record-directory-stays-empty fixture passes (R1).
- Gates 3, 5 and 13 deferred by name to Phase 7.

---

### Phase 7: Documentation, Redeploy, and the Complete Gate Set [COMPLETED]

**Goal**: Every prose surface describing the old refuse-on-dirty behavior states the new
warn-and-proceed behavior and the new refusal timing; the deployed tree is regenerated from the
edited source store; and the invocation's complete gate obligation is discharged.

**Tasks**:
- [x] Re-read each prose file immediately before editing. *(completed)*
- [x] Update `context/standards/repo-level-declarations.md`'s "Declaring the key is what arms admission" subsection: the two-row stop-reason table keeps `off_integration_branch` as a refusal and replaces the `dirty_primary_tree` row with the non-blocking warning, stating that the warning is computed on the first cycle only, carried into every dispatch file of the invocation, and replayed on later cycles as a labeled snapshot. Keep the state-territory enumeration and the tracked-changes-only paragraph exactly as they are. *(completed)*
- [x] Update `context/standards/git-workflow-narrative.md`'s "The Hot-Path Branch" section, which currently says admission "can refuse an invocation two ways" and names `dirty_primary_tree` as one of them. State the one surviving refusal plus the new warning, and keep the "Both refusals arm ONLY when `integration_branch` is declared" rule — now scoped to the one refusal and the one warning (Decisions D1). *(completed)*
- [x] Update `rules/git-workflow.md`'s Branch section sentence ("An invocation off that branch, or with a dirty state territory, is refused at admission before any dispatch is composed") so it names the surviving refusal, the new warning, and the new pre-mint refusal timing. *(completed)*
- [x] Add a short subsection to `context/standards/repo-level-declarations.md` naming every consumer of `batch_admission_evaluate`, the presentation-only `batch_admission_present_verdict` wrapper and its unconditional write-suppression, and the distinction from `orchestrate-batch-admit.sh`'s narrower per-candidate `dirty_scope_advisory` — the research report's Context Extension Recommendation, so a future reader need not re-grep the tree. *(completed)*
- [x] Update `context/standards/orchestrator-runtime-files.md`'s batch-record row to document the additive `dirty_tree_warning` field (schema unchanged at `1`). *(completed)*
- [x] **Correction-target existence, confirmed at authoring time.** Every prose target named above exists on disk and was read during this plan's authoring; `docs/architecture/batch-admit-schema.md` was checked and deliberately EXCLUDED — it documents `orchestrate-batch-admit.sh`'s per-candidate NDJSON contract and contains zero references to `batch_admission_evaluate` or `dirty_primary_tree`, so it needs no edit. `context/contracts/batch-gate-stage.md` is excluded because a concurrent sibling owns it this cycle (R3). If any named target turns out absent or already rewritten when the phase runs, record the deviation and update whichever file actually carries the claim rather than inventing a target. *(completed)*
- [x] No task-number references and no record-versioning language in any file landing under `agent-system/**` — state the current design only, cite durable anchors (filenames, section headings), and never phrase a change relative to an unstated past. *(completed)*
- [x] Regenerate the deployed tree: `bash .claude/scripts/deploy-headless.sh`. This also auto-repairs `index-entries.json`'s `line_count` entries for the two edited `context/standards/**` files as a side effect of regeneration, so no separate `generate-context-line-counts.sh --write` step is needed; run it explicitly only if the regeneration leaves a Rule R finding. *(completed)*
- [x] Verify the whole plan's behavior end to end against a synthetic dirty-tree fixture: admission admits, one warning is emitted naming every dirty path with a layer-1 classification for each, and the composed dispatch file carries the do-not-stage instruction. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 4, 5, 6

**Verification Tier**: full

**Files to modify**:
- `agent-system/extensions/core/context/standards/repo-level-declarations.md` - stop-reason table, warn-and-proceed description, and the new verdict-consumer subsection
- `agent-system/extensions/core/context/standards/git-workflow-narrative.md` - "The Hot-Path Branch" refusal/warning narrative
- `agent-system/extensions/core/rules/git-workflow.md` - Branch section sentence naming the surviving refusal, the warning, and the pre-mint timing
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - batch-record row documenting the additive `dirty_tree_warning` field
- `agent-system/extensions/core/index-entries.json` - `line_count` entries for the two edited `context/standards/**` files, coupled to those edits and reconciled by this phase's own regeneration
- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, regenerating the entire deployed tree

**Verification**:
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this phase's own touched paths reports a green narrowed pass, and `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` reports a clean pass on the three deployed-vs-source drift gates now that the redeploy has run — these are the gates Phases 1-6 deferred here by name.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch-gate stage), not run independently here. Under a standalone, non-orchestrated run with no such close to defer to, run `bash .claude/scripts/verify-deploy.sh` in full instead.
- `bash .claude/scripts/check-extension-docs.sh` reports no Rule R `line_count` finding for either edited `context/standards/**` file.
- `bash .claude/scripts/check-task-references.sh` reports no new finding under `agent-system/**`.
- The end-to-end synthetic dirty-tree fixture confirms: admit, one warning, every dirty path named with a layer-1 classification, and the do-not-stage instruction present in the composed dispatch file.

---

## Testing & Validation

Every direction deliverable (g) requires, mapped to where it is pinned:

- [ ] Dirty tree outside the state territory -> admission ADMITS (Phase 1; Phase 5 at the cycle level)
- [ ] The warning is emitted exactly once per invocation and names every dirty path (Phase 1)
- [ ] Each named path carries a layer-1 classification, `unknown` included (Phase 3)
- [ ] The dispatch file composed for that invocation contains the do-not-stage instruction (Phase 5)
- [ ] Same fixture with layers 2 and 3 yielding nothing -> still admits, warning still renders, no suggestion block, no error (Phase 3)
- [ ] A path matching the known-writer table -> the suggestion block names that writer and its source-store path (Phase 3)
- [ ] Second cycle of the same invocation -> no re-derivation, no stale warning presented as fresh; the recorded snapshot is replayed with snapshot framing (Phases 1 and 5)
- [ ] State-territory-only dirt -> no warning at all (Phases 1 and 5)
- [ ] Clean tree -> output unchanged; dispatch file byte-identical to one built before the flag existed (Phases 1 and 5)
- [ ] Wrong branch -> still refuses, and now before session mint (Phase 4), with the every-cycle predicate test still armed (Phase 4)
- [ ] `isolation_unimplemented` -> still refuses, and now before session mint (Phase 4; Decisions D3)
- [ ] Authored batch with a terminal member -> flagged by name; a waiting member names its predecessor; an in-batch-ordered member stays includable (Phase 2)
- [ ] A presentation-only verdict call writes no batch record (Phase 6; R1)
- [ ] Layer 3's subprocess count does not grow with the dirty-path count (Phase 3; R7)
- [ ] Each presenting surface states a refusal up front with reason and remedy, and never prints "admit"/"verified admissible" for a refusing verdict (Phase 6)

Suites that must be green at the end: `test-batch-admission-lib.sh`,
`test-orchestrate-cycle-plan.sh`, `test-orchestrate-build-dispatch.sh`,
`test-task-readiness-lib.sh`, `test-orchestrate-suggest-next-batch.sh`,
`test-orchestrate-predispatch-review.sh`, `test-lint-roadmap-batch-proposals.sh`. All seven were
measured green at the baseline commit (see Measured Baseline), so each criterion above is
absolute rather than baseline-relative.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` - the warning object, the
  three cause-guess layers, the `/meta` suggestion, the shared renderer, the shared
  refusal-message helper, and the presentation wrapper
- `agent-system/extensions/core/scripts/lib/task-readiness-lib.sh` - the omission-reason classifier
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` and
  `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - the dispatch-file
  warning plumbing
- `agent-system/extensions/core/scripts/orchestrate-predispatch-review.sh`,
  `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh`,
  `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - shared-verdict
  consumption
- `agent-system/extensions/core/commands/orchestrate.md` - the pre-mint refusal
- Six updated test suites plus `scripts/tests/test-orchestrate-build-dispatch.sh`
- Four updated prose surfaces plus `index-entries.json`
- A regenerated deployed `.claude/` tree

## Rollback/Contingency

Each phase commits independently, so reverting is a per-phase `git revert` of that phase's own
commit(s), newest first, followed by a `bash .claude/scripts/deploy-headless.sh` to bring the
deployed tree back into agreement with the reverted source store.

Should a rollback need to discard uncommitted working-tree changes rather than revert a commit,
take a snapshot first using the rollback-rung invocation shape in
`context/contracts/recovery.md` (including its out-of-scope override flag for the deliberate
whole-tree case) — never a bare precautionary `git-snapshot.sh` in its reverting default mode,
and never while a concurrent sibling is live on this shared tree (R3). For an ordinary defensive
checkpoint before a risky edit, use `git-snapshot.sh --no-revert`, which is durable without
reverting the working tree.

The highest-risk single revert is Phase 1: it flips the dirty verdict, so reverting it alone
while Phase 5 remains in place would leave `orchestrate-cycle-plan.sh` passing a
`--dirty-warning` value that is never populated. Because the flag follows the
empty-value-skips-flag convention, that state degrades to today's behavior rather than breaking —
but revert Phases 5 and 3 before Phase 1 if a full unwind is needed.
