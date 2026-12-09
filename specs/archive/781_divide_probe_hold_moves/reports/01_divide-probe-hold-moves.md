# Research Report: Task #781

**Task**: 781 - Divide, probe and hold-until moves wired end to end
**Started**: 2026-12-06T22:52:00Z
**Completed**: 2026-12-06T23:30:00Z
**Effort**: phased (see Recommendations)
**Dependencies**: 780 (landed)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`,
  `orchestrate-build-aux-dispatch.sh`, `orchestrate-triage-classify.sh`,
  `skills/skill-spawn/SKILL.md`, `context/patterns/task-expand-mode.md`,
  `context/contracts/route-verdict.md`, `context/contracts/research-route-rubric.md`,
  `context/schemas/state-schema.json`, `scripts/tests/test-orchestrate-cycle-plan.sh`,
  `context/patterns/orchestrate-batch-results-template.md`
- External: `/home/benjamin/Projects/Sapience/sf1-engine/vision/design/adaptive-tasks.md`
  (rulings AT1-AT12)
- `specs/state.json` live entries for tasks 781, 782, 783
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The three "refused-by-name" slots this task must fill are exactly three `case` arms in
  `apply_route_verdict_policy()` in `orchestrate-cycle-plan.sh:2198-2212` (`probe`, `divide`,
  `hold_until`), each currently calling `route_verdict_policy_refuse` unconditionally and
  returning. There is nothing else named "refused-by-name" for these three moves anywhere else
  in the codebase.
- **Divide's hard part is already built.** The live-parent/waiting-dependent semantics
  (sf1-engine's AT8/AT9) are the exact behavior `skill-spawn/SKILL.md` + `orchestrate-triage-
  classify.sh`'s `blocked`-status discharge arm already produce today for `/spawn`: parent status
  `blocked` (non-terminal), `previous_status` preserved, dependency edges onto the children, and
  a dependent task waiting on a `blocked` (not `expanded`) predecessor silently `continue`s in
  `orchestrate-cycle-plan.sh`'s eligibility loop rather than being routed to a person. The new
  work for `divide` is almost entirely composition (building children + edges from a route
  verdict instead of from a human-invoked `/spawn`), not new waiting/discharge machinery.
- **Probe's hard part is also already built**, as a pattern: `orchestrate-build-aux-dispatch.sh`
  is a closed four-kind (`drift-inspection|blocker-research|plan-revision|divergence-audit`)
  fixed-agent, carrier-JSON-file dispatch builder, explicitly designed for exactly "one cheap,
  bounded dispatch that answers a single named question and produces no plan artifact" (aux
  dispatches are never postflighted and never touch `.return-meta.json`'s research/plan
  pipeline). Adding `probe` as a fifth kind is in-pattern. The open design question is where the
  probe's own question text comes from — the `route-verdict.md` payload has no field for it today
  (see Findings).
- **`hold_until` has no existing analog.** Its condition vocabulary (`route-verdict.md`'s five
  closed kinds) is explicitly modeled on, but deliberately NOT unified with,
  `transient-blocker-lib.sh`'s `clears_when` — and `clears_when` executes nothing while
  `hold_until`'s `command_exits_zero` kind must. No code anywhere stores a `hold_until` condition
  on a task entry, evaluates one, or re-admits a task when one clears. This move needs genuinely
  new storage + a new per-cycle evaluation pass + new `needs_human`/`Needs Attention` wiring for
  the `human_only` kind.
- Sibling task 783 (`rolling_dispatch_and_shared_record_scope`, already `planned`) shares direct
  file territory with 781 on `orchestrate-cycle-plan.sh` and `test-orchestrate-cycle-plan.sh`,
  touching a *different* region (the batch-admit defer loop / `file_scope_collision` arm) than
  781's own target region (`apply_route_verdict_policy`, lines ~2088-2330). This looks like
  ordinary same-file deconfliction, not a semantic ordering need — see Findings and
  Recommendations for the full assessment, including why 782's overlap is even weaker.

## Context & Scope

Researched what already exists for each of the three named moves (`divide`, `probe`,
`hold_until`), where exactly the "refused-by-name" slots live, what sf1-engine's compatibility
record requires of `divide`'s live-parent semantics, and what new storage/plumbing each move
needs beyond what task 780 already landed (`apply_route_verdict_policy`, the three budget
fields, `--spec-from-report`/`--plan-tier`). Scope was bounded to: locating and reading the exact
refusal call sites; confirming or refuting the description's premise that existing machinery
(`/spawn`, aux-dispatch) can be reused rather than rebuilt; reading the SF-1 compatibility record
cited by name; and surfacing genuine gaps and file-territory risk for the plan phase. Scope did
NOT include drafting the aux-dispatch prompt text, the exact jq for a `hold_until` evaluation
pass, or the `Needs Attention` section's new bullet-class prose — those are plan-phase and
implementation-phase work.

## Findings

### Codebase Patterns

**1. The three refusal call sites, confirmed read at HEAD** (`orchestrate-cycle-plan.sh:2152-
2308`, function `apply_route_verdict_policy`):

```
probe)
  route_verdict_policy_refuse "$t" "route_verdict_policy:probe_unsupported" "$verdict" "$rphase"
  return 0
  ;;
divide)
  route_verdict_policy_refuse "$t" "route_verdict_policy:divide_unsupported" "$verdict" "$rphase"
  return 0
  ;;
hold_until)
  route_verdict_policy_refuse "$t" "route_verdict_policy:hold_until_unsupported" "$verdict" "$rphase"
  return 0
  ;;
```

Each refusal is recorded (durable `route_verdict_history` entry, `disposition:
refused:route_verdict_policy:<name>_unsupported`) but `triage_group[$t]` is left untouched, so the
task takes the default linear move every time one of these three verdicts is proposed. Filling
these slots means replacing each `return 0` with real behavior while keeping the existing budget
gates (effort/depth, both already general-purpose per task 780) that sit immediately below this
`case` block in the same function.

**2. Only `probe`'s refusal has a test fixture today.** `scripts/tests/test-orchestrate-cycle-
plan.sh` Group 47 has a dedicated Fixture (d) asserting `disposition ==
"refused:route_verdict_policy:probe_unsupported"` (lines ~8552-8565). No equivalent fixture
exists for `divide_unsupported` or `hold_until_unsupported` — not a defect, just an asymmetry to
be aware of: filling `probe`'s slot requires *replacing* an existing green fixture's expected
outcome, while `divide`/`hold_until` get net-new fixtures with no prior baseline to disturb.

**3. Divide's live-parent mechanism already exists, built for `/spawn`.**
`skill-spawn/SKILL.md` Stage 2 sets the parent's status to `blocked` (not `expanded`) and
preserves `previous_status`; Stage 13 appends the children's task numbers onto the parent's own
`dependencies[]` with `kind: semantic` rationale ("the parent consumes each child's resolution").
`previous_status` is already a documented field in `state-schema.json` specifically for this
discharge path. `orchestrate-triage-classify.sh`'s `elif $status == "blocked"` arm (lines ~556-
620) already does the SF-1 AT9 "integration check" in spirit: once every dependency in the
parent's own `dependencies[]` reads `completed`, it routes the parent directly to the phase
implied by its own `previous_status` (research/plan/implement) with no extra model call. Before
that point, `orchestrate-cycle-plan.sh`'s own `compute_dependency_verdict` (consumed in the
`eligible_tasks` build loop, ~line 1909) treats a non-terminal predecessor as "not yet done" and
simply `continue`s the dependent task — no `out_blocked_rows` entry, no `needs_human` routing.
This is confirmed, not assumed: `has_failed_pred` only fires for a predecessor that is itself
`failed` or reached a non-completed *terminal* status (`abandoned`/`expanded`); `blocked` is
non-terminal, so a task depending on a `blocked` split parent takes the silent-continue path —
exactly the DONE WHEN bar ("a task depending on a split parent waits instead of being handed to
a person"), already true today for free, *provided* `divide` reuses `blocked` rather than
writing `expanded`.

**4. `expanded` is load-bearing-terminal in 19+ other call sites.** A grep across
`scripts/*.sh` for `expanded` returns 19 files beyond the two read closely here
(`orchestrate-triage-classify.sh`'s `is_terminal` predicate and its `dep_terminal_bad` check,
`orchestrate-cycle-plan.sh`, `generate-task-order.sh`, `validate-state.sh`, etc.). This confirms
in this codebase the same thing AT8's own Ground paragraph states about the SF-1 kernel's 23
call sites: `expanded` is woven deep enough into "terminal" handling that the description's own
constraint ("keeping the parent LIVE (no `expanded` write)") is not just a style preference — it
is what makes every one of those sites correct for `divide` with zero code change to them.

**5. Probe's pattern is `orchestrate-build-aux-dispatch.sh`'s existing four-kind design,
confirmed read in full.** The script is explicitly `never task-type-routed`, resolves a FIXED
agent per kind (`drift-inspection|blocker-research` → `fork`; `plan-revision` → `reviser-agent`;
`divergence-audit` → the task's own research agent), builds one dispatch-file prompt per kind,
and is explicitly `never postflighted` — its own header states "runs with `orchestrator_mode:
false`; write no `.orchestrator-handoff.json`". The `blocker-research` kind is the closest
existing analog to `probe`: it writes a small carrier JSON file
(`${TASK_DIR_ABS}/.blocker-research.json`) at a fixed shape that a *later* cycle of
`orchestrate-cycle-plan.sh` reads once and deletes, inlining its summary into the next hop's
dispatch prompt. A `probe` kind following this exact shape (fixed agent — plausibly `fork`,
matching the other two single-question kinds — writing `.probe-result.json` with a verdict field
a later cycle reads once) satisfies "produces no plan" by construction: aux dispatches never
reach the plan/research pipeline at all.

**6. Gap: nothing carries a probe's own question text.** `route-verdict.md`'s payload is
`{verdict, rationale, evidence[], condition?}` — `condition` is required only for `hold_until`.
There is no analogous field for `probe` to carry the actual question to ask. Task 779's own
concurrent plan (Phase 4, read directly: `planner-agent.md` Stage 6b emits exactly this four-key
shape, `condition?` required only for `hold_until`) confirms no `question` field is being added
by that sibling task either — this gap is real and unaddressed by anything currently landing.
Two fixes were considered: (a) add a `probe`-only payload field (e.g. `question`, required when
`verdict == "probe"`, mirroring `condition`'s own required-iff rule) to `route-verdict.md`, or
(b) reuse the existing `rationale` field as the probe's question text (no schema change). Option
(b) avoids editing `route-verdict.md` at all — see the territory note below for why that matters
this cycle.

**7. Gap: `hold_until` has no storage, no evaluator, and no `Needs Attention` wiring.**
`route-verdict.md` itself states plainly: "nothing in this task builds the evaluator... shape
validation only" — confirmed true at HEAD; no script reads a `hold_until` condition kind and
decides whether it is met. `state-schema.json` has no task-entry field to hold a *pending*
`hold_until` condition (the `condition` object inside `route_verdict`/`route_verdict_history` is
the proposal/history record, not a live, per-cycle-checked pending-condition store). The existing
`[HOLD]` task status (per `.claude/CLAUDE.md`'s Status Markers table) is the wrong primitive to
reuse verbatim: it is lifted only by an explicit `/orchestrate --research|--plan|--implement`
override or an operator-run `unhold` — the opposite of "the cycle plan re-admits the task
automatically when the condition is met." `orchestrate-triage-classify.sh` does already have one
literal `"hold"` triage group (line ~626, for status `[HOLD]`) — a useful naming precedent to
avoid colliding with, not a reusable mechanism for the auto-clearing case. The `Needs Attention`
section (`context/patterns/orchestrate-batch-results-template.md`) has a closed, ordered list of
bullet classes (failed, skipped, still-deferred self-modifying, redeploy-checkpoint deferrals,
pre-existing deploy-verify failures, System Defects Detected, roadmap degrade, two D6 carve-outs)
with no slot today for "held on a human-only condition" — a new bullet class is needed there for
the `human_only` kind specifically.

**8. `depth_budget` (task 780) is the wrong counter for divide's split-depth bound.**
`state-schema.json`'s `depth_budget`/`route_verdict_usage.overrides` (confirmed by direct read)
count *any* accepted route-verdict override for one task, incremented per-task, not inherited
across a parent→child→grandchild split lineage. SF-1's AT10 ruling is specifically about bounding
*split-of-split recursion depth* — a property of a lineage chain, not of one task's own override
count. Reusing `depth_budget` as-is would not implement the description's "a split depth bound is
respected": a task with zero prior overrides of its own could still be an arbitrarily deep
grandchild of grandchildren. A genuinely new, inherited counter (e.g., a `split_depth` field a
child receives as parent's `split_depth + 1` at creation time, refused past a fixed bound at
proposal-validation time per AT10) is needed for `divide` specifically.

### External Resources

- `/home/benjamin/Projects/Sapience/sf1-engine/vision/design/adaptive-tasks.md`, rulings AT8-AT10
  (read in full): confirms the live-parent design this task's description cites — parent keeps
  ordinary status, gains real dependency edges, "nothing writes the `expanded` status under this
  operation, ever," a child's dispatch carries the parent's ledger "by reference... never inlined
  into the dispatch text," and the AT9 integration check is explicitly "no child session, no
  model call, nothing beyond reading state the kernel already holds" when the parent kept no
  work of its own. The local `blocked`-status discharge arm in `orchestrate-triage-classify.sh`
  matches this in outcome but not quite in mechanism: it still re-dispatches the parent for a
  real research/plan/implement round once children complete, rather than doing a pure,
  no-dispatch `done_when`-against-artifact-ledger check first. This repository has no `done_when`
  field and no artifact-ledger concept equivalent to AT6, so the local approximation (re-dispatch
  via `previous_status`) is likely the right pragmatic target for this task rather than AT9's
  fuller no-dispatch optimization — flagged as a scope decision for the plan, not resolved here.
- AT1's seven-member ruled move union (`research | plan | implement | pr | deliver | ask |
  split`) and the live kernel's actual five-kind `Move`/seven-kind `GROUPS` vocabularies, already
  fully reconciled against the local route-verdict vocabulary by `route-verdict.md`'s own mapping
  table — re-confirmed by direct read, no discrepancy found with this task's description.

### Generated/Derived Companion Surfaces

None identified. No generator produces a derived artifact from `orchestrate-cycle-plan.sh`,
`orchestrate-build-aux-dispatch.sh`, `skill-spawn/SKILL.md`, or `state-schema.json` whose own
output would go stale from this task's anticipated edits (no `TODO.md`-style render step keys
off any of these). `TODO.md`/`generate-todo.sh` renders from `state.json`'s existing fields only
and needs no change for any of the three moves' new fields, by the same no-field-lost
`passthrough` reasoning `route-verdict.md` already documents for its own fields.

## Decisions

- Treated `orchestrate-cycle-plan.sh:2198-2212`'s three `case` arms as the authoritative,
  complete location of "the refused-by-name slots" the description names — no other refusal site
  for these three verdict values was found anywhere in the codebase, confirmed by a targeted grep
  across `scripts/*.sh` for `probe_unsupported|divide_unsupported|hold_until_unsupported`.
- Did not attempt to design the exact `hold_until` evaluation pass (where in the cycle it runs,
  what it writes) or the aux-dispatch `probe` kind's exact prompt text — both are plan-phase
  design decisions that depend on choices this report surfaces as open (the question-field
  option, the evaluation-pass placement) but does not resolve.
- Confirmed, by direct read rather than by trusting the task description's own premise claim,
  that `divide`'s live-parent/waiting-dependent behavior is already correct today for a `blocked`
  predecessor — this premise in the description checked out cleanly and needed no correction.

## Recommendations

- **Route this task to `phased_plan`.** The work spans at least five files across three largely
  independent moves (`probe`: `orchestrate-build-aux-dispatch.sh` + `orchestrate-cycle-plan.sh`;
  `divide`: a new child-creation composition path + `orchestrate-cycle-plan.sh` + a new
  split-depth field in `state-schema.json`; `hold_until`: new storage in `state-schema.json`, a
  new per-cycle evaluator, and a new `Needs Attention` bullet class), with a clear phase
  dependency order (storage/schema fields before the evaluator that reads them; the aux-dispatch
  kind before the cycle-plan wiring that calls it) — exactly the `phased_plan` signal in
  `research-route-rubric.md`'s calibration guide (many files, clear dependency order, a shared
  redeploy step that must come last).
- **For `probe`'s question text, prefer reusing `rationale`** over adding a new `question` field
  to `route-verdict.md`. `route-verdict.md` is in sibling task 779's own declared, concurrent
  file_scope for this cycle (per this dispatch's own Territory block); avoiding any edit to that
  file removes a real same-cycle collision risk for no real cost, since a plan-round agent
  proposing `probe` can already phrase its one-line `rationale` as the question itself (e.g.
  "Need to confirm whether X exists before planning further" reads equally well as a question).
  If the plan phase judges a dedicated field clearer, it should still land, but only after
  confirming 779 has landed its own edits to that file (sequencing risk, not technical risk).
- **For `divide`'s split-depth bound, add a new, inherited field** (e.g. `split_depth`, written
  as `parent.split_depth + 1` on each child at creation, defaulting to 0 for a task with no
  `divide` ancestor) rather than reusing task 780's generic `depth_budget`/
  `route_verdict_usage.overrides`, which measures a different thing (per-task override count, not
  split-lineage depth) — see Findings item 8.
- **For `hold_until`, store the pending condition as a new task-entry field** (not by reusing
  `[HOLD]` status, which is lift-only-by-human) and add exactly one evaluation pass, run early in
  `orchestrate-cycle-plan.sh`'s per-cycle sweep (alongside, not inside, `apply_route_verdict_
  policy`, since this check must fire even on a cycle where no NEW route verdict was proposed):
  for each task carrying a pending condition, evaluate it (read-only for
  `task_status_is`/`path_exists`/`date_after`; the one command-executing case for
  `command_exits_zero`, mirroring `clears_when`'s own precedent of keeping the executing kind
  distinct); on a pass, clear the field and re-admit via the task's `previous_status` (reusing the
  `blocked`-discharge pattern's own mechanism rather than inventing a second one); a `human_only`
  condition never auto-clears and instead always classifies into whatever produces a `Needs
  Attention` bullet — add that bullet class to `orchestrate-batch-results-template.md`'s ordered
  list.
- **No new dependency edge needed for sibling 782** (`task_creation_entry_estimate`, touching
  `skill-spawn/SKILL.md`'s Stage 11 task-creation write): its concern (recording an entry route
  estimate at creation time) and 781's concern (Stage 2/13's status-and-dependency-edge wiring)
  sit at different stages of the same file with no logical coupling found — ordinary file-overlap
  deconfliction (already in effect per this dispatch's operational notes) suffices.
- **Flag, don't necessarily gate, sibling 783** (`rolling_dispatch_and_shared_record_scope`,
  already `planned`): it shares `orchestrate-cycle-plan.sh` and
  `test-orchestrate-cycle-plan.sh` with 781, but its own plan (read directly) targets the
  batch-admit defer loop / `file_scope_collision` case arm — a different region from 781's target
  (`apply_route_verdict_policy`, lines ~2088-2330). This repository's own self-modifying/territory
  collision detection (`orchestrate-batch-admit.sh`) already defers one same-file candidate behind
  another within a single cycle, so no new `dependencies[]` edge is strictly required on
  correctness grounds. That said, the task 781 description's own series ordering places
  `divide_probe_hold_moves` (781) BEFORE `rolling_dispatch_and_shared_record_scope` (783), and 783
  is further along (`planned`) than 781 (just starting research) with no edge pointing either
  way today — worth an explicit human call on whether to add `783 depends_on 781` purely to match
  the stated series order, even though nothing found here makes it a correctness requirement.

## Risks & Mitigations

- **Risk**: extending `route-verdict.md`'s payload for `probe` while task 779 concurrently edits
  the same file this cycle. **Mitigation**: the `rationale`-reuse recommendation above avoids
  touching the file at all; if a dedicated field is still wanted later, sequence it after 779
  lands.
- **Risk**: a `hold_until` evaluator that executes `command_exits_zero` on every cycle for every
  held task could be a cost/safety surface (arbitrary command execution driven by a plan-round
  agent's own proposal). **Mitigation**: this is exactly why `route-verdict.md` keeps
  `command_exits_zero` out of `clears_when` and in its own closed `hold_until` schema; the plan
  phase should bound what commands are acceptable (e.g. a repo-relative script path allowlist, or
  at minimum logging/auditing every execution) rather than running an arbitrary string.
- **Risk**: reusing the `blocked`-status discharge mechanism for both `/spawn`'s existing
  blocker-driven spawns AND the new route-verdict-driven `divide` could make the two code paths
  hard to tell apart in `orchestrate-triage-classify.sh`'s single `elif $status == "blocked"` arm
  if they ever need different handling (e.g. a different depth-budget check). **Mitigation**: the
  existing arm is already parameterized entirely on `previous_status` + `dependencies[]`
  completion, with no code that cares *why* a task is blocked — confirmed by direct read; no
  divergent handling is needed unless the plan phase introduces one, in which case a discriminator
  field (e.g. `blocked_reason: "spawn"|"divide"`) is the straightforward fix.
- **Risk**: adding a `split_depth` field inherited at child-creation time touches the same
  `state-write.sh` task-creation call that `/spawn`'s Stage 11 and `/task --expand`'s Step 3 both
  already use, and that sibling task 782 is also touching (Stage 11, for its own entry-estimate
  field) in the same file this cycle. **Mitigation**: both additions are independent new keys in
  the same jq object-construction literal; no overlap in the specific lines touched, provided
  both tasks follow the git-staging-scope discipline (explicit-file-list commits, re-read
  immediately before editing) this repository's own territory contract already requires.

## Context Extension Recommendations

- **Topic**: the `hold_until` condition-storage/evaluation design has no home yet in
  `context/`. **Gap**: `route-verdict.md` documents the condition *vocabulary* but explicitly
  defers the evaluator; there is no pattern doc analogous to `transient-blocker-lib.sh`'s own
  design note for how a `hold_until` pending condition should be stored on a task entry or how
  its evaluation pass should be sequenced relative to `apply_route_verdict_policy`.
  **Recommendation**: once the plan phase settles the design (per Recommendations above), add a
  short pattern doc (e.g. `context/patterns/hold-until-evaluation.md`) analogous to
  `context/patterns/dependency-edge-rationale.md`'s role for dependency-edge kinds, so a future
  reader does not have to re-derive the storage/evaluation split from this report or from the
  eventual implementation diff alone.

## Appendix

- Search queries / commands used: `grep -n "apply_route_verdict_policy\|route_verdict_policy_refuse\|probe\|divide\|hold_until" orchestrate-cycle-plan.sh`; targeted `sed -n` reads of `apply_route_verdict_policy` (lines 2080-2330) and `orchestrate-triage-classify.sh`'s blocked-status arm (lines 480-620); `grep -n "^#\|^##\|AT[0-9]" vision/design/adaptive-tasks.md` then full reads of sections 5 and 6; `grep -n "probe_unsupported|divide_unsupported|hold_until_unsupported" scripts/tests/test-orchestrate-cycle-plan.sh`; `jq` reads of `specs/state.json` entries 781/782/783; `grep -n "Needs Attention" -A 15 context/patterns/orchestrate-batch-results-template.md`.
- Key references: `context/contracts/route-verdict.md`, `context/contracts/research-route-rubric.md`, `context/patterns/task-expand-mode.md`, `context/schemas/state-schema.json` (`route_verdict`, `route_verdict_history`, `effort_budget`, `depth_budget`, `route_verdict_usage`, `previous_status`, `subtasks` fields), `/home/benjamin/Projects/Sapience/sf1-engine/vision/design/adaptive-tasks.md` (AT1, AT8, AT9, AT10).
