# Research Report: Task #709

**Task**: 709 - Declare the work branch and its maturity predicate
**Started**: 2026-11-25T00:00:00Z
**Completed**: 2026-11-25T00:00:00Z
**Effort**: medium
**Dependencies**: 699 (built, now in flight per the batch's own rationale)
**Sources/Inputs**: Codebase (agent-system/extensions/core), specs/decisions/, specs/state.json
**Artifacts**: - specs/709_declare_work_branch_and_maturity_predicate/reports/01_work-branch-and-maturity-predicate.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Part (a) of this record's own description is stale and must not be implemented as
  written.** `integration_branch`'s field, shape, and single reader are **already fully
  built** — ruled by `specs/decisions/branch-topology-and-landing-strategy.md`'s ruling R4 as a
  top-level string key in `.claude-extensions.json` (never `specs/state.json`), documented in
  `context/standards/repo-level-declarations.md`'s "The `integration_branch` Declaration"
  section, read by `scripts/lib/batch-admission-lib.sh`, and wired live into
  `scripts/orchestrate-cycle-plan.sh`'s admission gate. The actual, narrow gap is that this
  repository's own `.claude-extensions.json` has never set the key's value.
- Part (b), the "ready to cut" maturity predicate, is a genuine, unbuilt gap. No boolean "gate
  green" signal exists anywhere in `specs/state.json` today — `roadmap_milestones[].gate` is
  free-text prose (the closing criterion itself, "never a dated measurement"), with no stored
  computed verdict. The nearest usable proxy is `roadmap_milestones[].progress.status`, whose
  own documented semantics (`roadmap-agent.md`) already tie the `active -> closed` transition to
  "its gate is met" — but closing a milestone is also documented to trigger dropping completed
  members' `task_ids` from its batches, which would make a post-close completeness check
  vacuous. This tension is the central open design question this report surfaces for planning;
  it is not resolved here.
- The member-completion half of the predicate ("every member task is `[COMPLETED]`, archived or
  not") is exactly the done-ness rule already live in `scripts/roadmap-integration.sh`'s header
  comment and its `MS_RENDER_JQ` program — inline jq, not yet extracted to a shared library.
  Extracting it is real, scoped work; no shared helper for it exists yet.
- `scripts/validate-state.sh` is correctly excluded: it is currently claimed by two unrelated
  open tasks (480, 566) and plays no role in `/slice` admission.
- Recommended approach: (a) declare the already-built key's value in `.claude-extensions.json`
  (a one-line config change, no new mechanism, no `specs/state.json` field); (b) extract the
  done-ness rule to a new shared library function, consumed by both
  `scripts/roadmap-integration.sh` and a new predicate reader `/slice` calls, and settle the
  "gate green" question explicitly in planning rather than deferring it to implementation.

## Context & Scope

This is a research dispatch for a batch-territory task inside milestone M9 ("Cut slices from
milestones one at a time, verified, until the branch is covered"). The batch's own description
frames the intended lifecycle in five stages; stages 1-3 (declaring goals/milestones, building on
a long-lived branch, never pushing) are measured to already work. This record owns the admission
check that lets stage 4 (cutting a mature branch into slices) refuse to even start against an
immature branch. The record's own description explicitly instructs two declarations to land in
`specs/state.json`: `integration_branch` and a maturity predicate. Research was scoped to
verifying both halves of that instruction against the live repository and the binding decision
record governing branch topology, since the description's own premise for half (a) claimed a gap
that needed independent verification before being taken at face value.

## Findings

### Codebase Patterns

**`integration_branch` is already a live, documented, tested mechanism — just undeclared in this
repo.**

- `specs/decisions/branch-topology-and-landing-strategy.md`, ruling R4 (decided 2026-11-20 by the
  task that authored it): "The integration-branch declaration's key name and shape are fixed
  here: `integration_branch`, a plain string top-level key in `.claude-extensions.json` (per
  `repo-level-declarations.md`'s existing home for a per-repository declaration, alongside
  `derived_artifact_probes`, `coupled_generated_surfaces` and `verification_scope`) ... The
  schema row in `context/standards/repo-level-declarations.md` and the admission-time assertion
  that the checked-out branch matches the declared value belong to
  `branch_aware_orchestration_and_squash_landing`." That predecessor task, and the follow-on
  library task, both already landed:
  `agent-system/extensions/core/context/standards/repo-level-declarations.md`'s "The
  `integration_branch` Declaration" section documents the full schema, the fail-open-on-absence
  table, and the two admission refusal reasons (`off_integration_branch`,
  `dirty_primary_tree`), explicitly marked **Live**.
  `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh` implements
  `batch_admission_integration_branch`, the admission predicate `batch_admission_evaluate`, and
  the state-territory dirty-check, called from `scripts/orchestrate-cycle-plan.sh` before any
  dispatch is composed. A dedicated test file
  (`agent-system/extensions/core/scripts/tests/test-batch-admission-lib.sh`) exists and covers
  it.
- `commands/slice.md`'s own existing reference — "the operator (or an ordinary task, in a
  repository that declares `integration_branch`) makes that merge on the work branch" (STEP 6) —
  is therefore not prose with nothing behind it; the vocabulary it names already resolves to a
  real, working admission gate one layer up (orchestration admission), just not yet wired as a
  `/slice`-specific check (that is this record's actual job for part (b), not part (a)).
- Live check of this repository's own `.claude-extensions.json`: no `integration_branch`,
  `worktree_isolation`, or `review_base` key is present at all (`grep` returns nothing). The
  current checked-out branch is `master` (per the session's own git status). The mechanism is
  built; the *declaration* — the actual `"integration_branch": "master"` key/value pair in this
  repo's own file — has simply never been added. That is a one-line, repo-root config edit, not
  a design task, and it is **not** under `agent-system/**` (the source-store/deploy-boundary rule
  this dispatch's own description cites does not apply to it — `.claude-extensions.json` is a
  tracked, repo-root state file, not a deploy artifact).
- Re-declaring `integration_branch` inside `specs/state.json`, as this record's own description
  instructs, would create a second, competing declaration surface for the identical concept in a
  different file — directly contradicting ruling R4 and the "not a second declaration surface"
  principle `repo-level-declarations.md` states for its own sibling schemas (`project_gates`,
  `closing_gate` are reserved on the *same* object for exactly this reason). It would also
  leave the already-wired `batch_admission_integration_branch` reader pointed at the wrong file,
  silently.

**The maturity predicate's member-completion half is an existing, unextracted rule.**

- `agent-system/extensions/core/scripts/roadmap-integration.sh`'s header states it precisely: "A
  member counts as done when it is terminal in `active_projects`, or absent from
  `active_projects` and present in the sibling `archive/state.json`." The implementation lives
  inline inside `MS_RENDER_JQ`, a large jq program string (roughly lines 220-320), specifically
  the `$done` / `$open` derivation:
  ```jq
  ($arch[0] // {}) as $a
  | (.active_projects // []) as $ap
  | [ ($a.archived_projects // [])[], ($a.completed_projects // [])[], ($a.abandoned_projects // [])[] ] as $archived
  | [$ap[].project_number] as $apnums
  | ( [$ap[] | select(.status | IN($terminal[])) | .project_number]
      + [$archived[].project_number | select(IN($apnums[]) | not)] | unique ) as $done
  | [$ap[] | select(.status | IN($terminal[]) | not) | .project_number] as $open
  ```
  `$terminal` is `["completed","abandoned","expanded"]` (`TERMINAL_JQ`, line 151). No shared
  library function exists for this rule today — it is private to this one script. The dispatch's
  own instruction (extract to a shared helper, call from both sites; do not copy the jq, do not
  restate the rule in prose beside a reimplementation) is accurate and actionable.
- `agent-system/extensions/core/scripts/lib/status-vocabulary.sh` is the single source of truth
  for the 13-value status enum; the lowercase values relevant to the predicate's own two added
  clauses are `"partial"` and `"blocked"` (rendered `[PARTIAL]` / `[BLOCKED]` in `TODO.md`).
- A natural home for an extracted helper: `scripts/lib/roadmap-entries-lib.sh` already plays the
  "single accessor over `roadmap_milestones`/batches" role this codebase uses for adjacent
  concerns (`roadmap_entries_shape`, `roadmap_entries_batches`, `roadmap_entries_output_path`),
  sourced by every consumer that needs batch data rather than each keeping its own jq. A
  milestone-done-ness function is a natural sibling there, or a small dedicated
  `scripts/lib/milestone-maturity-lib.sh` if the planner prefers to keep the predicate's own
  additions (no-PARTIAL/BLOCKED, gate-green) out of the existing accessor file. Either choice
  needs to call the extracted done-ness rule rather than re-deriving it.

**"Gate green" has no existing computable signal — this is the real open question.**

- `roadmap_milestones[].gate` (schema: `context/reference/state-management-schema.md` line 79) is
  documented as "the closing criterion, never a dated measurement" — free prose, up to 400
  characters, with no paired boolean/enum field anywhere in the schema.
- `agent-system/extensions/core/agents/roadmap-agent.md` documents the only existing mechanism
  that reads `gate` as a judgment input: "`progress.status`: `planned` -> `active` when its first
  batch is dispatched or underway; `active` -> `closed` only when its gate is met, and then
  `progress.closed` carries the closure date." This is a **human/roadmap-agent judgment call**,
  made via `/roadmap`, not a mechanical derivation — there is no automated check anywhere that a
  milestone's `gate` text is actually satisfied.
- The same document states a closing convention that creates real tension with using
  `progress.status == "closed"` as the predicate's gate-green signal: "When closing a milestone,
  drop its completed members' batches — a closed milestone renders as one line, and stale ids
  left in state outlive the numbering they were written against." If closing a milestone also
  empties its `batches[].task_ids`, then checking "every member task is `[COMPLETED]`" against an
  *already-closed* milestone is vacuously true over an empty set — the predicate's two clauses
  would not actually compose the way the description implies, because by the time gate-green
  (read as `closed`) holds, the done-ness clause has nothing left to check.
- No other candidate boolean exists in the schema. `roadmap_milestones[].review.state` (none /
  prepared / in_review / changes_requested / approved / merged) is a *different* tracked
  concept — the stored git review/approval state for a milestone-ref landing flow
  (`specs/decisions/branch-topology-and-landing-strategy.md` ruling R2/R8,
  `milestone-review-handoff.sh`), set only on an explicit instruction naming the new value, never
  inferred from status. It is not documented anywhere as a proxy for "gate met," and conflating
  it with the gate criterion would import a second, unrelated review flow's semantics into this
  predicate.
- `orchestrate-batch-gate.sh`'s "gate" (the testing/verification battery run after a batch's
  implement dispatches) is a wholly different, unrelated sense of "gate" — repository-wide test
  verification, not a per-milestone closing criterion. Confirmed by ruling R7 and
  `batch-orchestration-guardrails.md`'s own gate catalogue, neither of which mention milestone
  closing criteria. A planner should not conflate the two.

**`scripts/slice-series.sh` has a closed three-subcommand surface.**

- The script's own header and its `ss_main` dispatcher accept exactly `check`, `build`, `status`;
  any other argument (including none) is a named refusal, and the test suite asserts this surface
  statically. Adding the maturity predicate as a fourth subcommand here is possible but would
  need that assertion updated; an equally valid alternative is a separate small script or inline
  `commands/slice.md` logic (the command already performs significant inline git/jq plumbing
  directly in its own bash blocks, e.g. STEP 1's resolution step) that calls a shared library
  function. This is a planning decision, not resolved here, but the constraint is worth carrying
  into planning explicitly so it is not discovered mid-implementation.

**`scripts/validate-state.sh` exclusion is correctly grounded.**

- Live query of `specs/state.json` confirms two open, unrelated tasks (480, 566) currently
  declare `scripts/validate-state.sh` in `file_scope`. Adding this predicate there would collide
  with both, exactly as the description states, and the validator has no role in `/slice`
  admission — it validates `state.json`'s own shape, not a branch's readiness to be sliced.

### External Resources

Not applicable — this is a pure in-repository design/implementation gap with no external
library or API dependency. No web research was performed.

## Recommendations

- **Part (a)**: do not create any new field, reader, or schema row. Declare the value directly:
  add `"integration_branch": "master"` (or whichever branch the operator confirms is the intended
  long-lived work branch) as a top-level key in this repository's own `.claude-extensions.json`.
  This arms the two admission refusals (`off_integration_branch`, `dirty_primary_tree`) that
  `batch_admission_evaluate` already implements. No code changes. The plan for this record should
  state this explicitly as "declare, don't design" to prevent duplicating R4's ruling.
- **Part (b)**, in two steps:
  1. Extract the done-ness rule from `roadmap-integration.sh`'s `MS_RENDER_JQ` into a shared
     function (e.g. in `scripts/lib/roadmap-entries-lib.sh` or a new, narrowly-scoped
     `scripts/lib/milestone-maturity-lib.sh`), call it from `roadmap-integration.sh` in place of
     the inline `$done`/`$open` derivation, and call it again from the new predicate reader. This
     satisfies the description's explicit "do not copy the jq" instruction and keeps the two call
     sites from silently disagreeing the first time a member is archived rather than marked
     terminal in place.
  2. Settle the gate-green question before implementation starts, as an explicit planning
     decision rather than an implementation-time guess. Two live options, both consistent with
     "computable from `state.json` alone, no git, no heuristic":
     - **Option A**: `progress.status == "closed"`. Simplest, reuses an existing field with
       documented "gate met" semantics, but is in tension with the batch-dropping-on-close
       convention (see Findings above) — a planner choosing this must also decide whether that
       convention is suspended for milestones going through `/slice`, or whether "closed" for a
       sliced milestone means something subtly different from "closed" for the milestone-ref
       landing flow R2/R8 describe.
     - **Option B**: treat "gate green" as `progress.status != "planned"` (i.e., the milestone has
       at least reached `active`) **combined with** the member-completion clause doing the real
       work — i.e., accept that there is no independent mechanical signal for "the `gate` prose is
       satisfied" beyond "the declared work is done," and document that explicitly rather than
       inventing a false precision. This keeps the predicate honest about what it can and cannot
       verify from declared state alone.
     Either choice should be written into the plan's own ruling, not left for the implementer to
     improvise, since it changes what the refusal message can truthfully say for the "gate
     unmet" clause.
- Keep the predicate's return shape exactly as the description specifies: a verdict plus the one
  unmet clause to name in a refusal — no score, no percentage, no cached field. This matches the
  codebase's existing pattern for `batch_admission_evaluate` (`BATCH_ADMISSION_VERDICT` /
  `BATCH_ADMISSION_REASON` / `BATCH_ADMISSION_MESSAGE`), which the predicate's own return
  contract can mirror directly for consistency with the one other admission predicate this
  codebase already has.
- Decide the predicate's siting (fourth `slice-series.sh` subcommand vs. a new small script vs.
  inline `commands/slice.md` logic) explicitly in planning, given the closed three-subcommand
  surface noted above.

## Decisions

- Part (a) of this record's description is confirmed stale against the live repository and the
  binding decision record `branch-topology-and-landing-strategy.md` (ruling R4): no new field,
  shape, or reader is to be built for `integration_branch`; only its value needs declaring, in
  `.claude-extensions.json`, not `specs/state.json`.
- The done-ness half of the predicate must reuse the existing rule via extraction, never a fresh
  reimplementation, per the description's own explicit instruction and this report's confirmation
  that no shared helper currently exists.
- `scripts/validate-state.sh` stays excluded from this record's `file_scope`, confirmed against
  live state (tasks 480, 566 currently claim it).

## Risks & Mitigations

- **Risk**: implementing part (a) as literally described (a new `specs/state.json` field) would
  ship a second, conflicting declaration for the same concept, silently diverging from the
  already-wired `.claude-extensions.json` reader. **Mitigation**: the plan phase must treat part
  (a) as "declare the existing key's value," not "design a new field" — this report's Findings
  section is the evidence trail for that correction.
- **Risk**: picking a gate-green signal implicitly (e.g. defaulting to `progress.status ==
  "closed"` without addressing the batch-dropping-on-close tension) could make the predicate
  either always-vacuously-true or silently unusable for any milestone still carrying open work.
  **Mitigation**: the plan must make an explicit, stated ruling on this (Option A or B above)
  rather than leaving it to implementation-time judgment.
- **Risk**: adding a fourth `slice-series.sh` subcommand would require updating that script's own
  static "exactly three subcommands" test assertion; missing that update would break the suite.
  **Mitigation**: the plan should decide siting up front and, if `slice-series.sh` is chosen,
  explicitly scope updating its subcommand-count assertion and test coverage as part of the same
  phase.

## Context Extension Recommendations

- **Topic**: milestone "gate" semantics and the `progress.status` closing convention's
  interaction with any future mechanical readiness check.
- **Gap**: `roadmap-agent.md` documents "gate met" as a pure human judgment call with no
  mechanical verification anywhere, and the batch-dropping-on-close convention is stated only in
  that one agent file, not cross-referenced from `repo-level-declarations.md` or any predicate
  documentation. A future reader designing any mechanical check against milestone gates will hit
  the same ambiguity this report surfaced.
- **Recommendation**: once this record's plan settles the gate-green ruling, add a short
  cross-reference note to `context/standards/repo-level-declarations.md` (or a new standard
  specifically for the maturity predicate, once built) naming the chosen interpretation of "gate
  green" and pointing back to `roadmap-agent.md`'s closing convention, so a future reader does not
  have to re-derive this tension from scratch.

## Appendix

- Search queries / commands used: `grep -rn "integration_branch"` across `agent-system` and
  `specs`; `git log --oneline -- context/standards/repo-level-declarations.md` and `-- scripts/lib/batch-admission-lib.sh`;
  direct reads of `commands/slice.md`, `scripts/slice-series.sh`, `scripts/roadmap-integration.sh`,
  `context/standards/repo-level-declarations.md`, `agents/roadmap-agent.md`,
  `specs/decisions/branch-topology-and-landing-strategy.md`,
  `specs/decisions/batch-worktree-isolation-and-task-squash-landing.md` (amendment check only);
  `jq` queries against live `specs/state.json` for the M9 milestone entry, `file_scope` holders
  of `scripts/validate-state.sh`, and `.claude-extensions.json`'s declared keys.
- References: `specs/decisions/branch-topology-and-landing-strategy.md`,
  `context/standards/repo-level-declarations.md`,
  `context/reference/state-management-schema.md`, `agents/roadmap-agent.md`,
  `scripts/lib/status-vocabulary.sh`, `scripts/lib/roadmap-entries-lib.sh`.
