# Research Report: Pre-dispatch surfaces share dirty-tree admission verdict

**Task**: 753 - pre_dispatch_surfaces_share_dirty_tree_admission_verdict
**Started**: 2026-12-06
**Completed**: 2026-12-06
**Effort**: large (7 deliverables, two scripts' test suites, one command-flow re-sequencing)
**Dependencies**: None
**Sources/Inputs**: Codebase (`agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`,
`orchestrate-cycle-plan.sh`, `orchestrate-predispatch-review.sh`, `orchestrate-suggest-next-batch.sh`,
`task-readiness-lib.sh`, `lint/lint-roadmap-batch-proposals.sh`, `validate-state.sh`,
`git-commit-scoped.sh`, `commands/orchestrate.md`, `skills/skill-orchestrate/SKILL.md`,
`scripts/tests/test-batch-admission-lib.sh`, `scripts/tests/test-orchestrate-cycle-plan.sh`)
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `batch_admission_evaluate` (the whole-invocation gate the dispatch description calls "the live
  cycle uses") has **exactly one production call site**: `orchestrate-cycle-plan.sh:869`
  (`cycle_plan_admission()`). `orchestrate-batch-admit.sh`, `orchestrate-predispatch-review.sh`,
  `orchestrate-suggest-next-batch.sh`, and `lint/lint-roadmap-batch-proposals.sh` never source
  `batch-admission-lib.sh` at all — they consult a *different* predicate
  (`orchestrate-batch-admit.sh`'s per-candidate verdict, which carries only the narrower
  `dirty_scope_advisory` field keyed on each candidate's own `file_scope`). This confirms the
  defect's half (i) exactly as described; no corpus search is needed to prove it, the grep is
  conclusive.
- `--dry-run` **already** reports both `off_integration_branch` and today's `dirty_primary_tree`
  refusal, via the same `cycle_plan_admission()` call `orchestrate-cycle-plan.sh` makes on the
  live path (`dry_run` only gates *writing* the batch record, not the evaluation) — so deliverable
  (e)'s "research must establish whether `--dry-run` already reports it" resolves to **yes, for
  `--dry-run` itself**. The real gap is the **live** path's refusal *timing*: `batch_admission_evaluate`
  runs only inside Move 1 (`orchestrate-cycle-plan.sh`), which is reached only after
  `commands/orchestrate.md`'s STAGE 0 has already minted `batch_session_id`, run Pre-Dispatch
  Review, and passed the blocking `queue-check`, and after `skill-orchestrate/SKILL.md`'s Setup
  has already called `task-lock.sh session-register` and `queue-register`. Moving
  `off_integration_branch`'s refusal earlier means adding a new, cheap, session-free branch check
  at `commands/orchestrate.md` around the existing `queue-check` block (lines 217-223), not
  reusing `cycle_plan_admission()` as-is (it needs a `session_id` purely for the dirty-tree
  record read, which the branch check does not).
- `git-commit-scoped.sh`'s **V10** check already drops (WARN, not refuse) a positive pathspec
  outside the dispatching task's own declared `file_scope` — a real, pre-existing mechanical
  protection against a dispatch accidentally staging a pre-existing dirty path. It is **not** a
  substitute for the new warning's do-not-stage instruction, because V10 (a) fails open
  unconditionally when `--task` is omitted or `file_scope` is missing/empty/malformed, and
  (b) is *drop-and-warn*, never a hard refuse, so a caller that ignores the warning and force-adds
  anyway still succeeds. Conclusion for deliverable (b)'s open question: **belt-and-braces**, not
  the sole protection — the new warning text is still load-bearing.
- Deliverable (f)'s gap is real and precisely located: `scripts/lib/task-readiness-lib.sh`'s
  `build_ready_set()`/`task_is_ready()` conflates "terminal" and "waiting on an incomplete
  dependency" into one boolean, and `orchestrate-suggest-next-batch.sh:510`'s
  `"(omitting not-ready member(s): ...)"` line renders every omitted member identically regardless
  of which. A **separate** surface, `validate-state.sh` Check 13 (line ~1295), already WARNs by
  name when an authored `roadmap_batches` member is terminal — but Check 13 is not wired into any
  batch-presenting surface reached at `/orchestrate` dispatch time (it runs under `/task`/`/roadmap`
  commands, not `orchestrate-predispatch-review.sh`/`orchestrate-suggest-next-batch.sh`/`--dry-run`).
  So at the surfaces that actually matter for this task, the gap is live on both of (f)'s
  disjunctive remedies today.
- `orchestrate-build-dispatch.sh` already has the exact additive, byte-identical-when-absent
  precedent needed for threading the new warning into every dispatch file (`## Prior Decisions`,
  `--compare`/`--gate` flag-gated sections) — the mechanism to reuse for a new `## Dirty Tree
  Warning` section, computed once by `orchestrate-cycle-plan.sh` and passed through as a new flag
  on every `orchestrate-build-dispatch.sh` call for the invocation's dispatch rows.

## Context & Scope

Scope was research-only, confirming (not re-deriving) the dispatch description's own measured
incidents and the WRITER SWEEP it already performed, then closing the four explicit open
questions the description poses: (1) which surfaces actually consult the whole-invocation gate
today; (2) whether `--dry-run` already reports `off_integration_branch`; (3) whether
`git-commit-scoped.sh` already refuses an out-of-scope stage strongly enough to make the new
warning belt-and-braces; (4) the exact current shape of the authored-batch terminal/not-ready
rendering gap (f). The WRITER SWEEP (layer-2 table, declaration-table census) in the dispatch
description was taken as already measured and was spot-checked, not independently re-run.

## Findings

### Codebase Patterns

**The whole-invocation gate's one call site.** `grep -rln "batch_admission_evaluate\|batch-admission-lib.sh"`
across `scripts/`, `commands/`, `skills/` turns up fourteen files, but a second grep restricted to
the function call itself (`batch_admission_evaluate`) in non-test production scripts returns
exactly one line: `scripts/orchestrate-cycle-plan.sh:869`. The other library consumers
(`orchestrate-cycle-postflight.sh`, `task-landing-verify.sh`, `milestone-review-handoff.sh`, the
library itself) use only the record-path/record-lookup/landing-proof accessors, never the
predicate. `orchestrate-batch-admit.sh` (the per-candidate predicate every other batch-presenting
surface actually calls) has **no** reference to `batch-admission-lib.sh` at all — it is a wholly
separate script computing a wholly separate, narrower verdict (`dirty_scope_advisory`, keyed on a
candidate's own `file_scope` intersecting the dirty tree, independent of branch or the
state-territory distinction `batch-admission-lib.sh` owns). `orchestrate-predispatch-review.sh`'s
Class J is explicitly scoped to that narrower per-candidate field (its own header: "Class J
(dirty-worktree admission advisory, NEW): re-presents `orchestrate-batch-admit.sh`'s additive
`dirty_scope_advisory` field... Depends only on the candidate's OWN file_scope"). This is the
exact mechanism the First Incident's step 2 observed producing "0 findings" even on a genuinely
dirty tree: Class J is a correct, working check for a *different*, narrower question than the one
`batch_admission_evaluate` answers.

**`orchestrate-suggest-next-batch.sh` and `lint/lint-roadmap-batch-proposals.sh`** both establish
admissibility *exclusively* through `orchestrate-batch-admit.sh` (documented explicitly as
"binding constraint (a)" in the suggester's own header) — neither sources
`batch-admission-lib.sh`, so neither can see `off_integration_branch` or `dirty_primary_tree`
today. This matches the dispatch description's claim about the suggester precisely (Second
Incident: "the first orchestrate-batch-admit.sh call... printed 'admit'... verified admissible
when suggested").

**`cycle_plan_admission()`'s placement relative to `--dry-run`** (`orchestrate-cycle-plan.sh:862-876`):
called unconditionally, immediately after the plan-cache replay check and *before*
`orchestrate_cycle_plan_main` (the self-overwrite-hazard-wrapped body containing the inter-cycle
redeploy checkpoint and all dispatch composition). The call passes `"$dry_run"` straight to
`batch_admission_evaluate`, whose only use of that parameter is to skip the record *write* on
admit (`_bal_write_record` is gated on `[ "$dry_run" != "true" ]`); the *refusal* branches
(isolation, branch, dirty) run identically regardless of `dry_run`. The header comment at line
862 confirms this explicitly: "under `--dry-run` the verdict is still evaluated and reported but
nothing is written." So `--dry-run` already surfaces `off_integration_branch` correctly today —
there is no dry-run-specific gap to close for deliverable (e)'s first half.

**The live path's actual refusal-timing gap.** `commands/orchestrate.md`'s STAGE 0 sequence,
read top to bottom: parse args -> per-task status validation (terminal/hold skip) -> **"Session
mint (moved earlier)"**, `batch_session_id="$(common_session_id)"` -> Pre-Dispatch Review
(`orchestrate-predispatch-review.sh`, advisory) -> **blocking `queue-check`**
(`task-lock.sh queue-check`, lines 217-223, nonzero exit aborts) -> dependency-graph build ->
MAX_TASKS guard -> (continues to the Skill tool call). `skill-orchestrate/SKILL.md`'s own Setup,
reached only after all of the above, then runs `task-lock.sh session-register` and
`queue-register` before Move 1 (`orchestrate-cycle-plan.sh`, the only place
`batch_admission_evaluate` actually runs) is ever invoked. So today, on the live path, a tree
that is simply on the wrong branch pays for: a session mint, a full Pre-Dispatch Review pass, a
`queue-check` pass, a dependency-graph build, a `session-register`, a `queue-register`, and
reconcile calls per task — all before Move 1 ever gets a chance to refuse it. This is the exact
"Move 4/Move 5 had to run to completion for a run that could never dispatch" cost pattern the
dispatch description measures, generalized from `dirty_primary_tree` (now fixed by (b)'s
warn-and-proceed) to `off_integration_branch` (deliverable (e), which stays a refusal and must
instead be moved earlier).

Because `off_integration_branch` needs no `session_id`, no `specs_dir`, and no dirty-tree walk —
only `batch_admission_worktree_isolation()` and `batch_admission_integration_branch()` plus a
`git symbolic-ref` read, all synchronous, cheap, and already factored as standalone library
functions — a thin new check can run at the "same site as the blocking `queue-check`" (i.e.,
immediately adjacent to it in `commands/orchestrate.md`, logically *before* `batch_session_id` is
even minted) without waiting for a full `batch_admission_evaluate` call. This is a **different**
code shape than reusing `cycle_plan_admission()` verbatim: that function's signature requires
`$session_id` (used only for the dirty-tree record path, irrelevant to the branch check) and
calls `emit_and_exit`, a cycle-plan-local control-flow primitive that does not exist in
`commands/orchestrate.md`'s shell context. The isolation check (step 1 of the predicate order,
`isolation_unimplemented`) is cheap in the same way and has the identical "should also refuse
before session mint" argument, though the dispatch description only names `off_integration_branch`
explicitly in (e) — worth deciding explicitly in planning whether `isolation_unimplemented` moves
with it (same cost shape, same already-admit-free precondition) or is left where it is.

**`git-commit-scoped.sh` V10, the belt-and-braces question.** V10 (comment block starting line
~247) drops a positive pathspec that resolves inside the repository but outside the dispatching
task's own effective `file_scope` (the declared array widened by the task's own directory, the
two fixed `specs/TODO.md`/`specs/state.json` literals, and declared derived-output prefixes).
Disposition is explicit: "Posture is drop-and-warn, never refuse" plus a non-fatal
`issue-record.sh --class "scope excursion"` call. It **fails open unconditionally** when: `--task`
is omitted; there is no `specs/state.json` entry for that task number; `file_scope` is
missing/empty/null/malformed; or any internal error occurs resolving the task directory or
derived-output prefixes — in every such case the containment set is left empty, disabling the
check entirely. Two consequences for deliverable (b): (1) V10 already protects, independently of
this task's new warning, against the *specific* shape where a dispatch's own `git add`/commit
call accidentally reaches outside its task's declared scope and happens to hit one of the
pre-existing dirty paths named in the warning — so the new warning is not inventing a check that
does not exist. (2) V10 is scoped to the *dispatching task's own* `file_scope`, not specifically
to "paths this dispatch did not create" — it would not catch a dirty path that happens to fall
*inside* the dispatching task's own declared `file_scope` (a real, if narrow, scenario: a sibling
task's leftover dirt under a shared directory one task's `file_scope` also claims), and it is
drop-and-warn rather than a hard stop, so a caller that force-stages past the warning still
succeeds. The research-mandated verdict: **belt-and-braces, not the sole protection** — the
warning's own operator-facing "never stage these paths" instruction remains load-bearing, and V10
is the second, independent, already-live layer behind it.

**Deliverable (f)'s current shape, precisely.** `scripts/lib/task-readiness-lib.sh`'s
`build_ready_set()` populates one associative set from three criteria collapsed into a single
boolean: not terminal, not in `{hold, implementing, blocked, partial}`, and every dependency
either absent-from-`active_projects` or `completed`. `task_is_ready()` is a pure membership test
against that set — it cannot distinguish *why* a task failed, only that it did.
`orchestrate-suggest-next-batch.sh`'s `suggest_from_roadmap_batches()` (lines ~465-513) filters an
authored batch's `task_ids` through `task_is_ready()` and renders every failure identically:
`"  (omitting not-ready member(s): ${omitted[*]} -- rendering only the ready subset)"` — a
terminal member (done, nothing to run) and a member merely waiting on an incomplete predecessor
(will become ready later) are reported in the exact same clause. This is the literal mechanism
behind the dispatch description's measured First Incident step 5 (`"omitting not-ready
member(s): 501,513,524"` lumping completed 501, not-ready 513, and dependency-ordered 524
together). Separately, `validate-state.sh` Check 13 (`scripts/validate-state.sh:~1295`) already
emits a correctly-worded, differently-shaped WARN finding naming a terminal `roadmap_batches`
member by its own project number ("...names task_ids member N, which is already terminal
(completed/abandoned/expanded)"). `lint/lint-roadmap-batch-proposals.sh`'s own header explicitly
defers this exact case to Check 13 by name ("NOT A FINDING HERE: a terminal or unresolvable batch
member. `validate-state.sh` Check 13 owns member integrity"). Neither
`orchestrate-predispatch-review.sh`, `orchestrate-suggest-next-batch.sh`, nor
`orchestrate-cycle-plan.sh --dry-run` invokes `validate-state.sh` — a repo-wide grep for
`validate-state.sh` callers lists `commands/task.md`, `commands/roadmap.md`,
`orchestrate-batch-gate.sh` (Move 4, well after dispatch has already happened), `update-task-status.sh`,
and `skill-base.sh`, but none of the three batch-*presenting* surfaces this task is scoped to.
So Check 13's existing terminal-member WARN never reaches the surface an operator actually reads
before a batch dispatches — (f)'s first disjunctive remedy ("the lint flags...") is not satisfied
at the right surface even though a lint with that exact finding shape already exists elsewhere;
the second remedy (the render itself distinguishing terminal from waiting-on-predecessor) is also
unsatisfied, per the `task_is_ready()` analysis above.

### Generated/Derived Companion Surfaces

None identified. This task edits source-store shell scripts and their own test suites directly;
no generated/derived companion file (a rendered doc, a generated table, a compiled artifact) is
forced stale by the anticipated edits. `specs/TODO.md` is unaffected (this is not a task-metadata
change), and `context/contracts/batch-gate-stage.md`/`docs/architecture/batch-admit-schema.md`
are hand-authored reference docs, not generated from the scripts — they would need a manual prose
update (noted under Recommendations) but are not mechanically regenerated from source.

## Recommendations

1. **Deliverable (a), shared verdict**: add one new, clearly-named wrapper in
   `batch-admission-lib.sh` (or a thin call convention documented at each call site) that lets
   `orchestrate-predispatch-review.sh`, `orchestrate-suggest-next-batch.sh`, and
   `lint/lint-roadmap-batch-proposals.sh` call `batch_admission_evaluate` **with `dry_run="true"`
   unconditionally**, regardless of whether the real invocation is a dry-run — these surfaces run
   either before a session truly exists (predispatch review's session may be a different,
   earlier-minted id than the eventual live cycle's) or in a context where writing the one
   per-session batch record would be premature/wrong (writing it here could make a later real
   Move 1 call see a stale `first_cycle="false"` and silently skip the dirty-tree warning or the
   branch re-check it still needs to run on its own first cycle). This write-suppression
   requirement is not explicit in the dispatch description and is easy to miss; flag it loudly in
   the plan. Each surface then renders "ADMISSION WOULD REFUSE (`$BATCH_ADMISSION_REASON`):
   `$BATCH_ADMISSION_MESSAGE`" up front (per (a)'s wording) instead of printing "admit"/"verified
   admissible", and renders the dirty-tree warning object (once (b) exists) alongside an
   otherwise-unaffected admit, never suppressing either.
2. **Deliverable (b), warning plumbing**: extend `batch_admission_evaluate`'s admit path to set a
   new result variable (parallel to `BATCH_ADMISSION_VERDICT`/`REASON`/`MESSAGE`, e.g.
   `BATCH_ADMISSION_DIRTY_WARNING`, a JSON object or empty string) computed only on `first_cycle
   = true` with non-empty `batch_admission_dirty_paths` outside the state territory. Thread it
   through `orchestrate-cycle-plan.sh`'s per-row `orchestrate-build-dispatch.sh` calls as a new
   flag (e.g. `--dirty-warning-json <json>`), and add a new, additive, byte-identical-when-absent
   `## Dirty Tree Warning` dispatch-file section following the exact precedent already established
   by `## Prior Decisions` / the `--compare`/`--gate` sections in `orchestrate-build-dispatch.sh`'s
   own header. State explicitly in that section's text: these paths predate this dispatch, this
   dispatch did not create them, and they must never be staged by this dispatch's own commits —
   composing with, not restating, `git-staging-scope.md`'s under-stage-not-over-stage direction.
3. **Deliverable (c)/(d), cause guess and suggestion**: Layer 1 (path-shape heuristic) and Layer 2
   (the one-row `slice_plan_dir` -> `/slice --plan` STEP 4a table) are straightforward additions
   to `batch-admission-lib.sh` given the dispatch description's own WRITER SWEEP census (already
   measured, not re-derived here) — resolve source-store membership against each loaded
   extension's own `source_dir` in `.claude-extensions.json` (confirmed present and readable via
   `jq -r '.extensions.<name>.source_dir'`, as demonstrated live for the `core` extension during
   this research). Layer 3 (bounded git-provenance guess) should reuse whatever single-call,
   no-retry git invocation pattern this codebase already uses elsewhere for "last commit touching
   a path" (e.g. the batch record's own `tip` resolution via `git rev-parse` is the right
   complexity class to imitate, not a new pattern).
4. **Deliverable (e), early branch refusal**: do not reuse `cycle_plan_admission()` as-is. Add a
   small, session-free, isolation+branch-only check (calling
   `batch_admission_worktree_isolation`/`batch_admission_integration_branch` directly, sourcing
   only `batch-admission-lib.sh`) in `commands/orchestrate.md`, placed immediately adjacent to the
   existing blocking `queue-check` block (lines 217-223) and *before* the "Session mint (moved
   earlier)" line — i.e., ahead of `batch_session_id`'s own mint, Pre-Dispatch Review, and
   `queue-check` itself. On an `off_integration_branch`-shaped refusal, exit the command the same
   way the existing `queue-check` failure path does (print the reason+remedy, `exit 1`), before
   any session-register/queue-register ever runs. Decide explicitly whether `isolation_unimplemented`
   moves to the same early site (same cost argument, not named in (e) but structurally identical).
5. **Deliverable (f)**: the cleanest fix is in the render, not a new lint — `task-readiness-lib.sh`
   already computes enough information to classify an omission; extend it (or add a thin sibling
   classifier reusing `is_terminal_status()` plus the existing per-dependency status loop) to
   return *why* a task is not ready (terminal vs. waiting-on-predecessor, naming the predecessor),
   and have `orchestrate-suggest-next-batch.sh:510`'s omission line render that distinction instead
   of the undifferentiated "not ready" clause. This also naturally satisfies "the render states...
   why each omitted member is omitted" without requiring `validate-state.sh` Check 13 to be wired
   into a dispatch-time surface it was never designed to run inside of.
6. Update `docs/architecture/batch-admit-schema.md` and `context/contracts/batch-gate-stage.md`'s
   prose by hand once the new warning/suggestion fields exist on `batch_admission_evaluate`'s
   output contract — they are hand-authored reference docs that will describe the old
   refuse-on-dirty behavior until edited; this is not mechanical regeneration (see Generated/Derived
   Companion Surfaces above) but it is a real drift risk worth a plan step.

## Decisions

- Confirmed, not re-litigated: the dirty-tree gate's warn-and-proceed disposition and the
  layer-1-guaranteed/cheap-layers-2-3 cause-guess shape are settled by the dispatch description
  itself (MUST NOT RE-LITIGATE); this research did not revisit either.
- Decided during research: `cycle_plan_admission()` must not be reused verbatim for deliverable
  (e)'s early refusal — a new, smaller, session-free check is the correct shape, for the concrete
  reason given in Findings (no `session_id` dependency, no `emit_and_exit` control-flow
  availability in `commands/orchestrate.md`'s shell context).
- Decided during research: any non-`orchestrate-cycle-plan.sh` caller of `batch_admission_evaluate`
  (deliverable (a)'s shared-verdict callers) must pass `dry_run="true"` unconditionally, to avoid
  writing or pre-empting the one per-session batch record outside of Move 1's own first-cycle
  write site.

## Risks & Mitigations

- **Risk**: a shared-verdict caller added under deliverable (a) accidentally passes `dry_run`
  conditioned on the *invocation's* `--dry-run` flag rather than unconditionally `"true"`, causing
  `orchestrate-predispatch-review.sh` or the suggester to write/claim the per-session batch record
  on a live invocation before Move 1 ever runs. **Mitigation**: make the unconditional-`dry_run="true"`
  requirement an explicit, named line item in the implementation plan and a dedicated test-suite
  fixture (none of the existing surfaces write today, since none call the predicate at all — a new
  regression specifically for this is warranted).
- **Risk**: moving `off_integration_branch` out of `batch_admission_evaluate`'s call site and into
  a new early check in `commands/orchestrate.md` creates two places that must stay in agreement on
  wording/reason strings. **Mitigation**: the early check and `cycle_plan_admission()`'s own
  refusal should both call the *same* `batch_admission_integration_branch`/
  `batch_admission_worktree_isolation` library functions and ideally share one message-building
  helper, so a future reader sees one source of the refusal text, not two maintained copies — note
  for the planner: `batch_admission_evaluate`'s own refusal-message construction (lines ~358-380)
  could be factored into a small internal helper both the early check and the predicate call.
- **Risk**: the existing test suites (`test-batch-admission-lib.sh`, `test-orchestrate-cycle-plan.sh`)
  pin `dirty_primary_tree` as a `refuse` verdict in at least six named fixtures (lines ~172, 181,
  190, 359, 377, 433 of `test-batch-admission-lib.sh`); every one of these must be rewritten to
  the new admit-plus-warning contract, not merely extended — a mechanical, not conceptual, risk,
  but a large enough rewrite surface that it is worth sizing as its own implementation phase
  rather than folding into the library-code phase.

## Context Extension Recommendations

- **Topic**: shared admission-verdict consumption pattern.
- **Gap**: `context/standards/repo-level-declarations.md` documents what `integration_branch`/
  `worktree_isolation`/`slice_plan_dir` mean, but there is no standing doc describing which
  *surfaces* are expected to consult `batch_admission_evaluate` versus `orchestrate-batch-admit.sh`,
  or the dry-run-write-suppression convention this task's deliverable (a) depends on.
- **Recommendation**: once this task's implementation lands, add a short subsection to
  `context/standards/repo-level-declarations.md` (or a new file it points to) naming every
  consumer of `batch_admission_evaluate`, the unconditional-`dry_run="true"` convention for
  presentation-only callers, and the distinction from `orchestrate-batch-admit.sh`'s narrower
  per-candidate `dirty_scope_advisory` — so a future reader does not have to re-grep the whole
  tree (as this research did) to answer "does surface X see the whole-invocation verdict?".

## Appendix

- Search queries used: `grep -n "batch_admission_evaluate\|BATCH_ADMISSION_VERDICT..." scripts/lib/batch-admission-lib.sh`;
  `grep -rln "batch_admission_evaluate\|batch-admission-lib.sh" scripts/ commands/ skills/`;
  `grep -rn "batch_admission_evaluate" scripts/*.sh scripts/tests/*.sh | grep -v tests/`;
  `grep -n "batch_admission\|BATCH_ADMISSION\|admit\|dirty" scripts/orchestrate-predispatch-review.sh`;
  `grep -n "batch_admission\|batch-admission-lib" scripts/orchestrate-batch-admit.sh scripts/orchestrate-suggest-next-batch.sh scripts/lint/lint-roadmap-batch-proposals.sh`;
  `grep -n "omitting\|not-ready\|terminal\|task_is_ready\|build_ready_set" scripts/orchestrate-suggest-next-batch.sh`;
  `grep -n "Check 13\|check_13\|terminal" scripts/validate-state.sh`;
  `grep -rln "validate-state.sh" .` (filtered to non-self, non-test files);
  `grep -n "out.of.pathspec\|refuse\|pathspec\|outside" scripts/git-commit-scoped.sh`;
  `grep -n "dirty_primary_tree\|dirty_paths\|BATCH_ADMISSION_STATE_TERRITORY" scripts/tests/test-batch-admission-lib.sh`;
  `grep -n "^##\|Prior Decisions" scripts/orchestrate-build-dispatch.sh`.
- Direct reads: `scripts/lib/batch-admission-lib.sh` (full), `scripts/orchestrate-cycle-plan.sh`
  (header; lines 1-120, 840-960), `commands/orchestrate.md` (lines 1-260),
  `scripts/orchestrate-suggest-next-batch.sh` (header; lines 280-520),
  `scripts/lib/task-readiness-lib.sh` (full), `scripts/git-commit-scoped.sh` (comment block,
  lines ~250-300), `context/standards/repo-level-declarations.md` (grep-only), `.claude-extensions.json`
  (`core` extension's `source_dir`).
- References: `context/contracts/dispatch-freshness-precheck.md` (precheck run first, verdict
  `FRESH`); `context/standards/git-staging-scope.md` and `rules/git-workflow.md` (under-stage
  direction this task's warning composes with, per dispatch description (b)); related closed
  work named in the dispatch description (409, 669, 739, 643) — read only by reference, not
  re-verified independently, since the dispatch description cites them as context, not as
  dependencies.
