# Implementation Plan: Task #781

- **Task**: 781 - Divide, probe and hold-until moves wired end to end
- **Status**: [IMPLEMENTING]
- **Effort**: 10 hours
- **Dependencies**: 780 (landed)
- **Research Inputs**: specs/781_divide_probe_hold_moves/reports/01_divide-probe-hold-moves.md
- **Artifacts**: plans/01_divide-probe-hold-moves.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Fill the three refused-by-name slots in `apply_route_verdict_policy()` (`probe`, `divide`,
`hold_until`) with real behavior, reusing the machinery that already exists for each: the
aux-dispatch builder's closed-kind pattern for `probe`, `/spawn`'s live-parent/`blocked`-discharge
pattern for `divide`, and the existing `hold` status plus `previous_status` discharge routing for
`hold_until` — extended with a new, bounded per-cycle condition evaluator. Three new storage
surfaces are added first (two documented-optional route-verdict payload keys, an inherited
`split_depth` counter, and a pending `hold_until_condition` field), because every downstream arm
reads them. Definition of done: each move has end-to-end fixtures, the `human_only` hold surfaces
in Needs Attention, a dependent of a live split parent still waits, the six touched suites and
gates 1-4 stay green, and the redeploy is clean.

### Research Integration

The report's four load-bearing findings were each re-confirmed at this plan's starting commit
(`b35b05372`), after all five sibling tasks (777, 778, 779, 780, 784) had landed:

- The three refusal arms are still the complete and only set, now at
  `scripts/orchestrate-cycle-plan.sh:2202`, `:2206`, `:2210`, each a bare
  `route_verdict_policy_refuse` + `return 0`.
- `scripts/orchestrate-build-aux-dispatch.sh` is still a closed four-kind
  (`drift-inspection|blocker-research|plan-revision|divergence-audit`) fixed-agent builder with a
  carrier-JSON-file convention; adding a fifth kind is in-pattern.
- `/spawn`'s live-parent mechanism is intact: Stage 2 writes `status: blocked` with
  `previous_status` preserved, Stage 13 appends child numbers to the parent's own `dependencies[]`
  with `kind: semantic` rationale, and `orchestrate-triage-classify.sh`'s `elif $status ==
  "blocked"` arm discharges via `previous_status` once every dependency reads `completed`.
- `depth_budget` / `route_verdict_usage.overrides` is confirmed per-task and not lineage-inherited,
  so it genuinely cannot bound split depth. `projectEntry` carries `additionalProperties: false`,
  so the new fields are mandatory schema additions, not optional documentation.

One report claim needed correction; see Decision 6.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation was
performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:
- `probe`: one bounded aux dispatch answering a single named question, producing no plan artifact,
  with its answer threaded into the following plan dispatch.
- `divide`: child tasks created with dependency edges from a LIVE parent (status `blocked`, never
  `expanded`), bounded by an inherited split-depth counter.
- `hold_until`: a pending machine-checkable condition stored on the task entry, evaluated once per
  cycle, auto-re-admitting the task when met; `human_only` surfaces in Needs Attention instead.
- Keep `command_exits_zero` from becoming an arbitrary-command-execution surface.
- Keep every existing suite and gate green and keep siblings 782 and 783 unblocked.

**Non-Goals**:
- Injecting divide's newly created children into the running invocation's own batch (`task_args`
  is CLI-fixed; see Decision 6).
- Unifying `hold_until`'s condition schema with `clears_when` or with SF-1's `done_when` —
  `route-verdict.md` already rules both non-unifications and this plan does not revisit them.
- Implementing SF-1's AT9 no-dispatch integration check. This repository has no `done_when` field
  and no artifact ledger; the local `previous_status` re-dispatch approximation is the target.
- Touching `orchestrate-cycle-plan.sh`'s batch-admit defer loop / `file_scope_collision` arm —
  sibling 783's declared region.
- Editing `skill-spawn/SKILL.md`'s Stage 11 task-creation write — sibling 782's declared region.
  Divide composes its own child-creation call in `orchestrate-cycle-plan.sh` rather than
  refactoring Stage 11 into a shared helper.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `command_exits_zero` becomes arbitrary command execution driven by an agent's own proposal | H | H without a bound | Decision 3: the condition names a script under a fixed allowlist root, invoked as `bash "$resolved"` with no shell interpolation, no arguments, canonicalized and regex-validated, `timeout 10`, never evaluated under `--dry-run`. A value failing validation degrades to `human_only` handling and never executes |
| Amending the `hold` status contract to allow machine lifting breaks an operator's bare hold | H | L | The amendment is conditioned on `hold_until_condition` being present; a bare operator hold carries no such field and stays human-lift-only. Stated in `status-markers.md` and the merged CLAUDE.md, with a fixture asserting a bare hold is untouched by the evaluator |
| Phases 3-5 all edit `orchestrate-cycle-plan.sh`, colliding with each other and with sibling 783 | M | M | Phases 3, 4, 5 are serialized (each depends on the previous) rather than placed in one parallel wave; each targets `apply_route_verdict_policy` and the aux-emission loop, never 783's batch-admit defer loop; explicit-file-list staging per phase |
| Probe's answer is produced but never reaches the plan round that asked | M | M | Phase 3 threads it through `orchestrate-build-dispatch.sh --probe-answer`, mirroring 780's `--spec-from-report`/`--plan-tier` precedent, with a fixture asserting the composed plan dispatch carries the answer |
| A `divide` verdict naming no children silently does nothing | M | M | Named refusal `route_verdict_policy:divide_without_children`, the same advisory shape `revise_without_plan` and `implement_direct_no_report` already use, with a fixture |
| Doc edits move `index-entries.json` `line_count` values, turning gate 3 red | M | H | Every doc-editing phase declares `index-entries.json` in its own `Files to modify` and runs `generate-context-line-counts.sh --write --only` in that same phase (gate 3 is commit-blocking and measured green at the starting commit) |
| The probe dispatches one cycle later than the verdict is accepted | L | H (by design) | Accepted and documented: the aux-emission loop runs at ~line 1490, well before `apply_route_verdict_policy` at ~line 2150. This is `blocker-research`'s own confirm-then-clear latency, not a new defect; reordering the script would be a far larger and riskier change |

## Decisions

### Decision 1: `probe`'s question text — a documented-optional `question` key with a `rationale` fallback

The research recommended reusing `rationale` specifically to avoid a same-cycle collision with
then-concurrent edits to `route-verdict.md`. That collision is gone, so this is re-decided purely
on the merits, and the merits point the other way — but not all the way to a required key.

Bare `rationale` reuse is rejected: `rationale` is contractually "why this verdict", required on
every verdict in both sets, and consumed by the refusal audit trail and every
`route_verdict_history` entry. A probe's question is a different thing with a different consumer —
it becomes the aux dispatch prompt's actual payload. Overloading one field means the prompt text
is whatever justification sentence the planner happened to write, with no contract telling it to
double as a question and no validator able to tell when it did not.

A newly *required* key is also rejected: making `question` required-iff-`probe` would tighten
`validate-return-meta.sh` Check 7, `validate-handoff.sh` Check 3c, and `state-schema.json`'s
`required` array simultaneously, so a plan round emitting a `probe` verdict without it would fail
validation outright rather than degrade.

Adopted: `question` is a **documented-optional** payload key, permitted only on a `probe` verdict
(the permitted-only-on half of `condition`'s existing rule, which Check 7 already implements for
`condition`), with the consumer reading `.question // .rationale`. This buys the clarity of a
dedicated field, keeps absence recoverable, and adds no new refusal case to any of the three
validators. `route_verdict` itself carries no `additionalProperties` constraint, so the key is
already tolerated at HEAD; the schema addition documents it rather than enabling it.

### Decision 2: `split_depth` — a new inherited field, not `depth_budget`

Ruled explicitly: `depth_budget` and `route_verdict_usage.overrides` are the wrong counter, as the
research found and as a direct re-read of `state-schema.json` confirms. Both count accepted
route-verdict overrides **for one task**, incremented per-task. A task with zero overrides of its
own can be an arbitrarily deep grandchild of grandchildren, so reusing them would not implement a
split-depth bound at all.

Adopted: a new `split_depth` integer on `projectEntry`, written as `parent.split_depth + 1` on each
child at divide-creation time, absence meaning 0. It goes in `state-schema.json`'s `projectEntry`
alongside task 780's three fields **but as its own top-level field, not inside
`route_verdict_usage`** — it measures a divide-lineage property, not route-verdict budget
consumption, and burying it in the budget object would invite exactly the conflation this decision
rejects. Its schema description cross-references why `depth_budget` is not it.

Deriving depth by walking the existing `parent_task` chain was considered and rejected on two
grounds: an archived parent leaves `active_projects` entirely, breaking the walk; and `parent_task`
is also written by `/spawn` and `/task --expand` for non-divide lineages, so a walk would
over-count. Bound: `MAX_SPLIT_DEPTH=3`, refused by name as
`route_verdict_policy:split_depth_exhausted`.

### Decision 3: `command_exits_zero` is an allowlisted script invocation, never a command string

Treated as a first-class design question, per the research's own risk entry and this dispatch's
direction. A per-cycle evaluator running an arbitrary command string chosen by a plan-round agent
is a genuine hazard surface, and the fix is to remove the agent's choice of *what code runs* while
keeping its choice of *which condition to wait on*:

1. The `command` value is resolved against a fixed allowlist root,
   `.claude/scripts/hold-conditions/` (source store:
   `agent-system/extensions/core/scripts/hold-conditions/`). Nothing outside that directory is
   reachable.
2. The value must match `^[A-Za-z0-9_.-]+$` (a bare basename — no slashes, so no traversal is
   expressible), and the `realpath`-canonicalized result must be a regular, readable file whose
   parent is exactly the allowlist root.
3. Invocation is `timeout 10 bash "$resolved"` — one argv, no arguments passed, no shell
   interpolation of any agent-supplied text anywhere on the path.
4. Evaluated at most once per cycle per held task; never under `--dry-run`.
5. A value failing any check does **not** execute and does **not** clear the hold. It degrades to
   `human_only` handling, surfacing in Needs Attention with the rejected value named — inert rather
   than executed, and loud rather than silent.

The agent therefore selects one of a fixed set of operator-authored condition scripts by name. A
hostile or malformed string is a refusal, not an execution.

### Decision 4: `hold_until` reuses `status: hold` plus a new pending-condition field

The research correctly warned against reusing `[HOLD]` *verbatim*, because a bare operator hold is
lifted only by a human. This plan reuses the status while adding a machine-liftable discriminator,
which is not verbatim reuse, and settles the storage/evaluation question the research deliberately
left open.

Grounds: `route-verdict.md`'s own mapping table already maps `hold_until` onto the live kernel's
`hold` group; `orchestrate-triage-classify.sh` already has a `hold` arm that excludes held tasks
from dispatch; `update-task-status.sh` already implements `preflight hold` / `preflight unhold`,
and `unhold` is explicitly a *dynamic* resting state that restores `prior_status` — exactly the
auto-re-admission primitive needed. The alternative (a pending condition on a task left in
`planning`/`planned`) would create a second, parallel exclusion mechanism running alongside `hold`
for the same purpose.

Cost, declared rather than absorbed silently: the `[HOLD]`-is-human-lift-only sentence in
`status-markers.md` and the merged CLAUDE.md must be amended, narrowly — a hold carrying
`hold_until_condition` is machine-liftable by the evaluator; a bare operator hold is not. Phase 1
makes that amendment and Phase 5 carries a fixture asserting a bare hold is untouched.

### Decision 5: `divide`'s children come from the verdict payload, not from a model call

A plan-round `divide` verdict today names no children, which is the gap the research surfaced
without resolving. `/spawn`'s proposal pipeline cannot be reused inside the cycle planner: its
Stage 9.7 proposal review is an interactive `AskUserQuestion` stage, and the cycle planner contains
no model call anywhere today and must not gain one.

Adopted, symmetric with Decision 1: a documented-optional `children` array on the route-verdict
payload, permitted only on a `divide` verdict, each entry `{title, description, task_type?,
effort?}`. `divide` with `children` absent or empty is refused by name
(`route_verdict_policy:divide_without_children`) — the same advisory shape as `revise_without_plan`.
The proposing agent is thereby responsible for naming the children it wants, and divide stays
purely mechanical.

### Decision 6: a divide parent's own out-of-batch surfacing is accepted, and the research's claim is narrowed

The research reported that a task depending on a `blocked` split parent "takes the silent-continue
path". A direct read of `compute_dependency_verdict` (`orchestrate-cycle-plan.sh:1759-1808`)
narrows that: a live non-terminal predecessor is classified by **batch membership**. In-batch means
silent wait; out-of-batch with no in-batch predecessor appends an `out_blocked_rows` entry.

So the DONE WHEN bar — "a task depending on a split parent waits instead of being handed to a
person" — holds when the split parent is in the same invocation, which is the normal case, and
holds for free provided `divide` writes `blocked` rather than `expanded`. But the divide parent's
own children are never in `task_args` (CLI-fixed, never appended at runtime), so on later cycles of
the same run the parent itself emits an out-of-batch blocked row naming them.

Ruled: that surfacing is accepted and documented, not suppressed and not fixed with
batch-injection machinery. The existing row's reason text is already the right operator guidance
("add them to the invocation … complete them first, or drop the edge"), the parent is genuinely not
advanceable this run, and appending to `task_args` mid-run would reach into the admission machinery
that is sibling 783's declared region. Phase 4 adds a fixture asserting the parent's row names the
children, and Phase 4 sets `triage_group[parent]="skip"` on the divide cycle itself so the parent is
not also dispatched the moment it is divided.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. Every wave here holds exactly one phase: the
schema/contract surfaces must land before the validators that check them and the arms that read
them, and phases 3, 4 and 5 all edit the same two files (`orchestrate-cycle-plan.sh` and
`test-orchestrate-cycle-plan.sh`), so they are serialized to width 1 by design rather than placed
in one nominally parallel wave.

**Baseline, measured at this plan's starting commit `b35b05372`** (every phase criterion below is
phrased absolutely because every one of these was green):

- `bash .claude/scripts/verify-deploy.sh --only-gate 1,2,3,4 <repo_root>`: PASS, 12 checks, 0
  failures — including gate 2's deployed-vs-source drift check (`STRICT_CORE_DEPLOY reports no
  undeployed event files`), gate 3 doc-lint, and gate 4 task-reference lint.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh
  --only test-orchestrate-cycle-plan.sh,test-orchestrate-build-aux-dispatch.sh,test-route-verdict-vocabulary.sh,test-validate-return-meta.sh,test-validate-handoff.sh,test-validate-state.sh`:
  6 passed, 0 failed, 0 skipped.
- `bash .claude/scripts/validate-context-index.sh`: 322 entries, 0 errors, 0 warnings.
- `bash .claude/scripts/check-extension-docs.sh`: all extensions PASS.

The unfiltered `verify-deploy.sh` run reported `DEFERRED` because a batch-gate-pending marker
exists for this orchestration — the complete gate set is owed to the orchestration close, which is
why Phase 6 defers to it rather than invoking the full battery itself.

**True-read mechanism for every pre-redeploy phase** (phases 1-5): direct source-store suite
invocation — `CORE_TEST_SUBJECT_MODE=source-store` with
`agent-system/extensions/core/scripts/tests/run-all.sh`. `scripts/verify-touched.sh` resolves the
stale **deployed** subject under test and must not be relied on for a true read before Phase 6.
`generate-context-line-counts.sh --write` is the one deployed-tree tool each doc phase does invoke:
it reads and rewrites only the **source** `index-entries.json`, so it needs a pre-existing deployed
`scripts/` tree and not a redeploy of that phase's own edits.

---

### Phase 1: Contract and schema surfaces for the three moves [COMPLETED]

**Goal**: Land every new storage surface and its documentation, so phases 2-5 have fields to write
and a contract to point at.

**Tasks**:
- [x] `route-verdict.md`: add a `### The probe question field` subsection documenting `question` as
      documented-optional, permitted only on a `probe` verdict, with the `question // rationale`
      consumer fallback stated explicitly (Decision 1). *(completed)*
- [x] `route-verdict.md`: add a `### The divide children field` subsection documenting `children`
      as documented-optional, permitted only on a `divide` verdict, entry shape `{title,
      description, task_type?, effort?}`, and the `divide_without_children` refusal (Decision 5). *(completed)*
- [x] `route-verdict.md`: add a `### Divide lineage depth` subsection naming `split_depth`, its
      inheritance rule, `MAX_SPLIT_DEPTH`, and why `depth_budget` is not it (Decision 2). *(completed)*
- [x] `route-verdict.md`: replace the "Nothing in this task builds the evaluator … shape validation
      only" sentence in `## The hold_until Condition Vocabulary` with a pointer to the evaluator
      and to Decision 3's allowlist bound, keeping the `clears_when` non-unification ruling intact. *(completed)*
- [x] `state-schema.json`: add `route_verdict.properties.question` (string) and
      `route_verdict.properties.children` (array of objects), leaving `required` unchanged. *(completed)*
- [x] `state-schema.json`: add `projectEntry.properties.split_depth` (integer, documented-optional,
      absence means 0) and `projectEntry.properties.hold_until_condition` (object, documented-
      optional, carrying the condition plus provenance). `projectEntry` has
      `additionalProperties: false`, so both are required additions, not documentation. *(completed)*
- [x] `state-management-schema.md`: field documentation for `split_depth` and
      `hold_until_condition`, each cross-referencing `route-verdict.md`. *(completed)*
- [x] `status-markers.md`: amend the `[HOLD]` resting-state paragraph with Decision 4's narrow
      machine-liftable carve-out. *(completed)*
- [x] `merge-sources/claudemd.md`: make the matching amendment to the Status Markers `[HOLD]` line. *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write --only` over the five
      edited doc paths, then confirm `validate-context-index.sh` reports 0 errors. *(completed: 4 of the 5 doc paths carry a line_count entry in index-entries.json -- claudemd.md is a merge-source, not an index-entries.json-tracked context doc, so it is not an --only target)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over
this phase's whole declared `Files to modify` set is the covering check; the blast radius is a
schema-field addition read by several already-enumerable validators, which is precisely
`interface`'s one-hop dependent set rather than a cross-cutting runtime surface.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/route-verdict.md` - three new payload/lineage subsections; the evaluator-exists update
- `agent-system/extensions/core/context/schemas/state-schema.json` - two route_verdict properties; two projectEntry fields
- `agent-system/extensions/core/context/reference/state-management-schema.md` - field docs for the two new entry fields
- `agent-system/extensions/core/context/standards/status-markers.md` - the narrow [HOLD] machine-liftable amendment
- `agent-system/extensions/core/merge-sources/claudemd.md` - the matching Status Markers amendment
- `agent-system/extensions/core/index-entries.json` - line_count values for the edited docs (coupled generated surface; gate 3 is commit-blocking)

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-state.sh,test-route-verdict-vocabulary.sh,test-status-vocabulary.sh` passes.
- `bash .claude/scripts/validate-context-index.sh` reports 0 errors, 0 warnings.
- `python3 -c "import json; json.load(open('agent-system/extensions/core/context/schemas/state-schema.json'))"` succeeds and the four new properties are present.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` passes (gate 3 and gate 4 both measured green at `b35b05372`). Gate 2's deployed-vs-source drift check is deferred by name to Phase 6, which declares `` `__WHOLE_TREE__` `` — correct-but-undeployed source-store edits land in this phase and that gate cannot be clean until the redeploy.

---

### Phase 2: Validator shape checks and agent emission contracts [COMPLETED]

**Goal**: Make the two new payload keys shape-checked where they are already shape-checked for
`condition`, and tell the two plan-round agents to emit them.

**Tasks**:
- [x] `route-verdict-vocabulary.sh`: add `route_verdict_children_shape_ok`, modelled on the
      existing `route_verdict_hold_condition_shape_ok` (non-empty array; every entry an object with
      non-empty string `title` and `description`). *(completed)*
- [x] `validate-return-meta.sh` Check 7: add the permitted-only-on half for both keys — `question`
      permitted only when `verdict == "probe"`, `children` permitted only when `verdict ==
      "divide"`, each a `log_fail` otherwise, mirroring the existing `condition`-on-wrong-verdict
      line. Neither key becomes required (Decision 1). *(completed: also fixed a dormant bug in the
      existing `condition`-permitted-only-on jq filter, found while copying its pattern -- it piped
      an already-.next-scoped value back through a redundant `.next.` prefix and always evaluated
      false, so that rejection path was never reachable; a regression fixture now covers it)*
- [x] `validate-handoff.sh` Check 3c: the same two additions, so the handoff and return-meta checks
      stay mirrored. *(completed)*
- [x] `return-metadata-file.md`: document both keys in the `### next (optional)` section. *(completed)*
- [x] `planner-agent.md` Stage 6b: instruct emission of `question` on a `probe` verdict and
      `children` on a `divide` verdict, with the entry shape. *(completed)*
- [x] `reviser-agent.md`: the matching emission instruction. *(completed)*
- [x] Regenerate `index-entries.json` `line_count` values for the three edited docs. *(completed:
      only return-metadata-file.md carries an index-entries.json entry -- planner-agent.md and
      reviser-agent.md live under agents/, which index-entries.json does not track)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over
this phase's whole declared `Files to modify` set is the covering check; a validator and
agent-contract change reaches only its own enumerable one-hop consumers, with no runtime,
proof, or elaboration surface a cheaper tier would miss and none a `full` run would add.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` - route_verdict_children_shape_ok
- `agent-system/extensions/core/scripts/validate-return-meta.sh` - Check 7 permitted-only-on lines for question and children
- `agent-system/extensions/core/scripts/validate-handoff.sh` - the mirrored Check 3c lines
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - document both keys under ### next (optional)
- `agent-system/extensions/core/agents/planner-agent.md` - Stage 6b emission instruction
- `agent-system/extensions/core/agents/reviser-agent.md` - the matching emission instruction
- `agent-system/extensions/core/index-entries.json` - line_count values for the three edited docs

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-validate-return-meta.sh,test-validate-handoff.sh,test-route-verdict-vocabulary.sh,test-lint-agent-contracts.sh` passes, with new assertions for `question`-on-non-probe and `children`-on-non-divide each failing validation and for the permitted combinations passing.
- `bash .claude/scripts/validate-context-index.sh` reports 0 errors.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` passes. Gate 2's deployed-vs-source drift check is deferred by name to Phase 6.

---

### Phase 3: The probe move [COMPLETED]

**Goal**: A `probe` verdict dispatches one bounded aux question, produces no plan artifact, and its
answer reaches the following plan dispatch.

**Tasks**:
- [x] `orchestrate-build-aux-dispatch.sh`: add `probe` as a fifth kind — update the header's kind
      list, the `usage()` text, the kind validation `case`, and the fixed-agent `case` (`probe ->
      fork`, matching the other two single-question kinds). Add a `--probe-question` flag, required
      for `kind=probe`, rejected with exit 2 when absent. *(completed)*
- [x] `orchestrate-build-aux-dispatch.sh`: add the `probe` prompt, instructing the fork to answer
      the one named question and write compact JSON to `${TASK_DIR_ABS}/.probe-result.json` with
      `{verdict, answer, evidence}`, carrying the same unconditional-write insistence clause
      `blocker-research` already uses (the carrier is the only channel a later cycle reads). *(completed)*
- [x] `orchestrate-cycle-plan.sh`: add `MAX_PROBES=1` beside `MAX_BLOCKER_ESCALATIONS` /
      `MAX_DRIFT_INSPECTIONS`. *(completed)*
- [x] `orchestrate-cycle-plan.sh`: replace the `probe)` refusal arm — read the question as
      `.question // .rationale` (Decision 1), refuse by name as
      `route_verdict_policy:probe_budget_exhausted` once `probe_count[$t]` reaches `MAX_PROBES`,
      otherwise write `aux_pending[$t] = {kind: "probe", question: ...}`, bump `probe_count[$t]`,
      set `triage_group[$t]="skip"` with a reason naming the question, and record the accepted
      disposition through the existing accept path. *(completed: the probe-count cap is checked and
      bumped once, inside this policy arm only -- NOT re-checked in the aux-emission loop, since a
      second check there against the same already-bumped counter would immediately cancel the one
      probe just admitted; caught and fixed during implementation)*
- [x] `orchestrate-cycle-plan.sh`: in the aux-emission loop's carrier-priority block (alongside the
      `.blocker-research.json` and `.drift-inspection.json` branches), add a `.probe-result.json`
      branch that reads `{verdict, answer}`, sets `route_probe_answer[$t]`, marks the file for
      deletion in the live-only half, and clears `aux_pending[$t]`. *(completed)*
- [x] `orchestrate-cycle-plan.sh`: add a `probe)` arm to the `case "$aux_kind"` block emitting the
      aux row with `--probe-question`, using confirm-then-clear (leave `aux_pending` set at
      emission, exactly as `blocker-research` does). *(completed)*
- [x] `orchestrate-build-dispatch.sh`: add `--probe-answer "..."` which, when present and
      `phase == plan`, emits a `## Probe Answer` section into the dispatch file — modelled
      line-for-line on the existing `--plan-tier` handling. *(completed)*
- [x] `orchestrate-cycle-plan.sh`: forward `--probe-answer` in the `build_args` block beside the
      existing `--spec-from-report` / `--plan-tier` forwarding. *(completed)*
- [x] `test-orchestrate-build-aux-dispatch.sh`: fixtures for the `probe` kind — agent resolves to
      `fork`, the prompt names the question and the carrier path, a missing `--probe-question` exits
      2. *(completed)*
- [x] `test-orchestrate-cycle-plan.sh`: rewrite Group 47 Fixture (d), which currently asserts the
      `probe_unsupported` refusal and carries `"phase": "research"` on a plan-round-only verdict —
      correct the phase to `plan` and assert acceptance, the `aux_pending` write, and the `skip`
      group. Add fixtures for the one-cycle emission latency, carrier consumption threading the
      answer into the composed plan dispatch, and the `MAX_PROBES` cap refusal. *(completed: also
      added Group 10 Case J/K covering the aux-emission mechanics directly; fixed a test-ordering
      hazard where an earlier case's write_state had dropped the fixture candidate from state.json)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: interface

**Scope Hypothesis**: Fixture (d) is asserted to be the only existing fixture that must change its
expected outcome in this phase (a grep at HEAD for `probe_unsupported|divide_unsupported|hold_until_unsupported`
across `scripts/tests/` returned matches only inside Fixture (d)). The implementer confirms at HEAD
with that same grep before editing, and treats any additional match as in scope for this phase.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over
this phase's whole declared `Files to modify` set is the covering check; a new aux-dispatch kind
and a new dispatch-builder flag are additive branches whose call sites are enumerable, so no
cross-cutting surface sits outside `interface`'s one-hop set.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh` - fifth kind probe, --probe-question, the carrier prompt
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - MAX_PROBES, the probe policy arm, the carrier branch, the aux-emission arm, --probe-answer forwarding
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - --probe-answer flag and its ## Probe Answer section
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-aux-dispatch.sh` - probe-kind fixtures
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - Fixture (d) rewrite plus new probe fixtures

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-plan.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh` passes, including the rewritten Fixture (d) and every new probe fixture.
- A probe-verdict fixture produces an `aux_dispatch[]` row and **no** `plans/` artifact, confirming "produces no plan" by construction.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` passes. Gate 2's deployed-vs-source drift check is deferred by name to Phase 6.

---

### Phase 4: The divide move [COMPLETED]

**Goal**: A `divide` verdict creates child tasks with dependency edges from a parent that stays
LIVE, bounded by `split_depth`.

**Tasks**:
- [x] `orchestrate-cycle-plan.sh`: add `MAX_SPLIT_DEPTH=3` beside the other caps. *(completed)*
- [x] `orchestrate-cycle-plan.sh`: replace the `divide)` refusal arm. Refuse by name as
      `route_verdict_policy:divide_without_children` when the payload's `children` is absent or
      empty (Decision 5), and as `route_verdict_policy:split_depth_exhausted` when the parent's
      `split_depth` already reaches `MAX_SPLIT_DEPTH` (Decision 2). *(completed)*
- [x] `orchestrate-cycle-plan.sh`: on acceptance, allocate child numbers from
      `next_project_number`, create each child's task directory, and write each child entry via
      `state-write.sh` with `status: "not_started"`, `parent_task` = the parent, `split_depth` =
      parent's + 1, inherited `topic` and `task_type`, and `dependencies: []`. *(completed: used
      state-write.sh's --allocate-into primitive, mirroring meta-builder-agent.md's own precedent,
      rather than reading next_project_number directly, so allocation stays mutex-safe; each
      child creation uses --audit-override naming the proposing agent's own duplicate-check
      responsibility per Decision 5, since no backlog-reconciliation audit call is in scope here)*
- [x] `orchestrate-cycle-plan.sh`: write the parent in the same accepted path — `status: "blocked"`,
      `previous_status` preserved from its current status, `dependencies[] += children`, and a
      `dependency_rationale` entry per child with `kind: "semantic"` — reproducing `/spawn`'s
      Stage 2 + Stage 13 shape without editing `skill-spawn/SKILL.md` (sibling 782's region).
      **Never** write `expanded`: `expanded` is terminal in 19+ call sites and writing it is what
      would hand a dependent task to a person. *(completed)*
- [x] `orchestrate-cycle-plan.sh`: set `triage_group[parent]="skip"` with a reason naming the
      created children, and bump `next_project_number`. Regenerate `TODO.md` via
      `generate-todo.sh` in the live-only half, non-blocking. *(completed: next_project_number is
      bumped automatically by state-write.sh's --allocate-into primitive, never hand-incremented)*
- [x] `test-orchestrate-cycle-plan.sh`: fixtures for the accepted divide (children created with the
      right `parent_task`/`split_depth`, parent `blocked` with `previous_status` preserved and the
      child edges plus `kind: semantic` rationale present, `expanded` written nowhere), the
      dependent-waits bar (an in-batch task depending on the `blocked` split parent gets no
      `needs_human` and no `blocked[]` row), the parent's own out-of-batch row naming the children
      on a later cycle (Decision 6), `divide_without_children`, and `split_depth_exhausted`.
      *(completed: Group 47 Fixtures (e)-(e5); caught and fixed an own-fixture-setup bug where
      Fixture (e2)'s write_state omitted the second child the later Fixture (e3) depended on)*

**Timing**: 2 hours

**Depends on**: 3

**Verification Tier**: interface

**Scope Hypothesis**: The `expanded`-is-terminal claim rests on the research's grep returning 19
files under `scripts/`. Nothing in this phase edits any of them — the claim is the reason divide
writes `blocked` instead, not a work item. The implementer re-runs `grep -rl 'expanded' agent-system/extensions/core/scripts/`
at HEAD and, if the count has moved, confirms only that none of the matches is on this phase's own
edit path before proceeding.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over
this phase's whole declared `Files to modify` set is the covering check; the blast radius is the
`blocked` + `previous_status` + `dependencies[]` discharge contract, whose consumers are
enumerable one-hop dependents rather than a global runtime surface.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - MAX_SPLIT_DEPTH, the two named refusals, child creation, the parent's live-blocked write, the skip group
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - divide fixtures

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-plan.sh,test-orchestrate-triage-classify.sh,test-validate-state.sh` passes, including every new divide fixture.
- A divide fixture's resulting `specs/state.json` validates against `state-schema.json` with
  `split_depth` present on each child and no `expanded` status anywhere.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` passes. Gate 2's deployed-vs-source drift check is deferred by name to Phase 6.

---

### Phase 5: hold_until storage, the bounded evaluator, and Needs Attention [COMPLETED]

**Goal**: A `hold_until` verdict stores its condition, the cycle plan re-admits the task
automatically when a machine-checkable condition is met, and a `human_only` condition surfaces in
Needs Attention instead.

**Tasks**:
- [x] Create the allowlist root `agent-system/extensions/core/scripts/hold-conditions/` with a
      `README.md` stating Decision 3's contract: an operator-authored, no-argument script exiting 0
      when its condition is met; nothing outside this directory is reachable from a
      `command_exits_zero` condition. *(completed)*
- [x] `orchestrate-cycle-plan.sh`: replace the `hold_until)` refusal arm — on acceptance write
      `hold_until_condition` (the condition object plus `{proposed_at, dispatch_seq}` provenance),
      `status: "hold"`, `previous_status` preserved, and `hold_reason` naming the condition kind,
      then set `triage_group[$t]="skip"` for this cycle. *(completed: used `prior_status`, not
      `previous_status` -- this task bullet's own wording slip; `previous_status` is the different
      field divide/`/spawn`'s `blocked` status uses, while `prior_status` is what
      `update-task-status.sh`'s `preflight:hold`/`unhold` and this task's own Phase 1 schema/doc
      additions already use for `hold`; Decision 4's own prose already says `prior_status`
      correctly)*
- [x] `orchestrate-cycle-plan.sh`: add `evaluate_hold_until_conditions()`, called once per cycle
      **before** the eligibility loop (so a cleared task is eligible in the same cycle) and
      **outside** `apply_route_verdict_policy` (so it fires on cycles with no new verdict). For each
      task carrying `hold_until_condition`: evaluate `task_status_is` and `date_after` from state
      and the clock, `path_exists` from the filesystem, and `command_exits_zero` strictly under
      Decision 3's five constraints. On a pass, clear `hold_until_condition` and `hold_reason` and
      restore `status` from `previous_status` — the same dynamic-resting-state restore
      `update-task-status.sh preflight unhold` implements. Never evaluate under `--dry-run`.
      *(completed: restores from `prior_status`, matching the correction above; confirmed via a
      standalone two-cycle reproduction that a lifted hold's candidate is also dispatched in the
      SAME cycle, exactly as intended)*
- [x] `orchestrate-cycle-plan.sh`: `human_only` never auto-clears; emit a row that renders as the
      new Needs Attention bullet class, carrying the condition's `note`. A `command_exits_zero`
      value failing allowlist validation takes the same path, with the rejected value named.
      *(completed: appends to the new mt_state field `held_on_condition_notices`, the same
      durable-notices pattern `redeploy_skip_notices`/`verify_deploy_baseline_notices`/
      `detected_defects` already use)*
- [x] `orchestrate-cycle-plan.sh`: leave a hold carrying **no** `hold_until_condition` entirely
      untouched by the evaluator (Decision 4's narrow carve-out). *(completed: confirmed via a
      byte-for-byte equality fixture)*
- [x] `orchestrate-batch-results-template.md`: add the **Held on a condition** bullet class and add
      it to the ordered list in the section's own gating parenthetical, which is part of the
      contract rather than commentary. *(completed)*
- [x] Create `context/patterns/hold-until-evaluation.md`: the storage/evaluation split, the
      evaluation-pass placement and why it sits outside `apply_route_verdict_policy`, Decision 3's
      allowlist contract, and the `human_only` surfacing path — the pattern doc the research's
      Context Extension Recommendation asked for. *(completed)*
- [x] `index-entries.json`: add the new pattern doc's entry and regenerate `line_count` values for
      it and for the edited template. *(completed)*
- [x] `test-orchestrate-cycle-plan.sh`: fixtures for the accepted `hold_until` write; one
      re-admission fixture per machine-checkable kind (`task_status_is`, `path_exists`,
      `date_after`, `command_exits_zero` against an allowlisted fixture script); a `human_only`
      fixture asserting it never clears and does surface; an allowlist-refusal fixture asserting a
      traversal or absolute-path `command` value neither executes nor clears; and a bare-hold
      fixture asserting an operator hold with no condition is untouched. *(completed: Group 47
      Fixtures (f)-(f7); each re-admission fixture also confirms the lifted candidate is dispatched
      in the SAME cycle once the earlier "planned" expectation was corrected to "!= hold")*

**Timing**: 2 hours

**Depends on**: 4

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over
this phase's whole declared `Files to modify` set is the covering check; every consumer of the
`hold`/`previous_status` contract this phase amends is an enumerable one-hop dependent, and the
one command-executing path it adds is bounded by Decision 3's allowlist rather than reaching any
shared runtime surface.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - the hold_until policy arm and evaluate_hold_until_conditions()
- `agent-system/extensions/core/scripts/hold-conditions/README.md` - the allowlist root and its contract
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - the new Needs Attention bullet class and the ordered-list parenthetical
- `agent-system/extensions/core/context/patterns/hold-until-evaluation.md` - new pattern doc
- `agent-system/extensions/core/index-entries.json` - new entry for the pattern doc; line_count for it and the template
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - hold_until fixtures

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-plan.sh,test-orchestrate-triage-classify.sh,test-status-vocabulary.sh,test-validate-state.sh` passes, including every new hold fixture.
- The allowlist-refusal fixture confirms that a `command` value containing `/` or `..` neither executes nor clears the hold, and that the rejected value is named in the surfaced row.
- `bash .claude/scripts/validate-context-index.sh` reports 0 errors with the new pattern-doc entry present.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>` passes. Gate 2's deployed-vs-source drift check is deferred by name to Phase 6.

---

### Phase 6: Redeploy and gate discharge [COMPLETED]

**Goal**: Regenerate the deployed tree from the source store and discharge the gates phases 1-5
deferred.

**Tasks**:
- [x] `timeout 540 bash .claude/scripts/deploy-headless.sh` (Bash tool `timeout` raised to 600000,
      per the bounded-wait idiom). *(completed: required two passes -- first landed_verify_red on 2
      findings, both fixed, second landed_verify_clean, 42/42)*
- [x] Discharge gate 2's deployed-vs-source drift check, deferred by name from phases 1-5: it is now
      assertable for the first time, because every one of those phases' source-store edits is
      deployed. *(completed: the actual deployed-vs-source drift sub-checks live under gate 3
      (check-extension-docs.sh), not gate 2 as phases 1-5's own verification text named -- gate 2
      is Hook Registrations; corrected in this phase's own issue log, same as the earlier
      gate-miscitation note. `verify-deploy.sh --only-gate 1,2,3,4` now passes 12/12 post-redeploy,
      the identical shape measured green at the starting commit)*
- [x] Re-run the scoped touched-path check over this task's whole touched-path set. *(completed:
      verify-touched.sh over the full 26-path touched set selected 101 suites, 101 passed; 2 pure-doc
      paths classified OWED (no suite coverage), recorded to records/full-sweep-owed.jsonl per the
      dispatch's own NO APPLICABLE NARROWING FORM contract, deferred to the once-per-batch close. One
      pulled-in suite, test-validate-handoff-location.sh, fails 4 content-check fixtures -- root-caused
      via direct A/B reproduction (old vs. new validate-handoff.sh, identical symptom) to a pre-existing
      gap predating this task (task 777's own commit never updated this test's fixture-copying list for
      the route-verdict-vocabulary.sh dependency it introduced); not fixed here since the test file is
      outside every phase's declared edit scope; recorded as an issue)*
- [x] Confirm `validate-context-index.sh` and `check-extension-docs.sh` are still clean against the
      regenerated tree. *(completed: validate-context-index.sh 323 entries (up from 322), 0 errors;
      check-extension-docs.sh clean after fixing the hold-conditions/README.md provides.scripts
      declaration gap it caught on the first deploy pass)*

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - deploy-headless.sh regenerates the entire deployed .claude/** tree from the source store

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 1,2,3,4 <repo_root>` passes with 0 failures — the same shape measured green at `b35b05372`, now including gate 2's deployed-vs-source drift check, which no earlier phase could assert.
- `bash .claude/scripts/verify-touched.sh` over this task's whole touched-path set passes against the regenerated deployed tree.
- Under `/orchestrate`, the complete gate set is explicitly DEFERRED to the orchestration close, which already owns it: the unfiltered `verify-deploy.sh` run at plan time reported `DEFERRED` because a batch-gate-pending marker exists for this invocation. This phase runs the scoped checks above and defers the full battery rather than invoking it independently.

---

## Testing & Validation

- [ ] Divide: a fixture shows children created with `parent_task` and `split_depth` set, the parent
      LIVE at `status: blocked` with `previous_status` preserved and `kind: semantic` child edges,
      and `expanded` written nowhere.
- [ ] Divide: a task depending on the live split parent, in the same batch, waits — no `needs_human`
      group and no `blocked[]` row.
- [ ] Divide: `split_depth_exhausted` and `divide_without_children` each refuse by name and leave
      `triage_group` as the classifier set it.
- [ ] Probe: a probe verdict yields an `aux_dispatch[]` row and no `plans/` artifact; the carrier's
      answer reaches the following plan dispatch's `## Probe Answer` section; `MAX_PROBES` refuses
      by name.
- [ ] hold_until: one re-admission fixture per machine-checkable kind, each restoring
      `previous_status` and clearing the condition.
- [ ] hold_until: `human_only` never auto-clears and renders the new Needs Attention bullet.
- [ ] hold_until: an out-of-allowlist `command` value neither executes nor clears; a bare operator
      hold is untouched.
- [ ] `CORE_TEST_SUBJECT_MODE=source-store` run of the six baseline suites stays at 6 passed, 0
      failed through every phase.
- [ ] `verify-deploy.sh --only-gate 1,2,3,4` passes after Phase 6 (gates 1-4 all green at
      `b35b05372`).
- [ ] `validate-context-index.sh` reports 0 errors at every doc-editing phase.

## Artifacts & Outputs

- `agent-system/extensions/core/context/patterns/hold-until-evaluation.md` (new pattern doc)
- `agent-system/extensions/core/scripts/hold-conditions/README.md` (new allowlist root)
- Four new fields across `state-schema.json` (`route_verdict.question`, `route_verdict.children`,
  `projectEntry.split_depth`, `projectEntry.hold_until_condition`)
- A fifth aux-dispatch kind (`probe`) and a new `--probe-answer` dispatch-builder flag
- `evaluate_hold_until_conditions()` in `orchestrate-cycle-plan.sh`
- A new Needs Attention bullet class in `orchestrate-batch-results-template.md`
- New fixtures in `test-orchestrate-cycle-plan.sh` and `test-orchestrate-build-aux-dispatch.sh`
- Regenerated deployed `.claude/**` tree

## Rollback/Contingency

Each phase is one scoped commit over an explicit file list, so reverting a phase is
`git revert <sha>` followed by Phase 6's redeploy — no working-tree discard is needed and none
should be attempted. If a genuine rollback of uncommitted work becomes necessary, use
`context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag; do not emit a bare precautionary `git-snapshot.sh 781`.

The three moves are independently revertible by design: each occupies its own `case` arm plus its
own fixtures, and every new storage field is documented-optional with absence meaning the
pre-existing behavior. Reverting phases 3, 4 or 5 individually restores the corresponding
refused-by-name slot without disturbing the other two; reverting Phase 1's schema additions
requires reverting phases 2-5 first, since they write the fields it declares.
