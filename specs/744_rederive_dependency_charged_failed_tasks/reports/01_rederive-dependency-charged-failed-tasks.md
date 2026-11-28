# Research Report: Task #744

**Task**: 744 - Re-derive dependency-charged failed_tasks entries instead of trusting them for the life of a session
**Started**: 2026-11-28T16:51:39Z
**Completed**: 2026-11-28T17:30:00Z
**Effort**: medium
**Dependencies**: None (no declared dependency edge; shared-territory siblings noted below)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`, `orchestrate-cycle-postflight.sh`, `orchestrate-triage-classify.sh`, `skills/skill-orchestrate/SKILL.md`, `docs/architecture/orchestrate-state-machine.md`
- Codebase: `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh`, `suite-classification.data`
- `specs/state.json` (sibling task descriptions #609, #577)
**Artifacts**: this report (`specs/744_rederive_dependency_charged_failed_tasks/reports/01_rederive-dependency-charged-failed-tasks.md`)
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Confirmed the defect exactly as measured: `orchestrate-cycle-plan.sh`'s eligibility loop (section
  (c)) and the all-terminal check (section (b)) both treat `failed_tasks` membership as a
  permanent, untrusted-worthy fact and `continue`/skip BEFORE reaching the dependency
  recomputation that would re-derive it — even though the data needed to re-derive it
  (`dependency_lists[$t]`, read fresh from `specs/state.json` every cycle) is already loaded for
  every task in the batch at section (a), strictly before the skip.
- There are exactly **five** `.failed_tasks` write sites in the source store (cross-checked with
  two independently-shaped greps), not three: `orchestrate-cycle-plan.sh:1758` (dependency
  verdict — the one this record targets), `orchestrate-cycle-plan.sh:2122` (`needs_human` triage
  bucket), `orchestrate-cycle-postflight.sh:2590` (off-schema halt, or failed/blocked dispatch
  status without an `ask_user` verdict), and two more inside `skills/skill-orchestrate/SKILL.md`'s
  own Move 3 prose (`:290` infra-failure-cap-via-defer, `:305` generic `verdict == "failed"`).
  Classification below (Findings) sorts these into exactly one re-derivable site and four that
  are judgments about this session's own history and must stay permanent.
- `failed_tasks` today is a bare array of task numbers with **no cause/provenance field** — this
  is why a blanket "re-check and retract" rule is unsafe: a task charged for an unrelated,
  non-dependency reason (e.g. `needs_human`, a generic dispatch failure) would be wrongly
  un-charged by a dependency-only re-check that happens to also pass (e.g. it has no
  dependencies at all). Provenance tagging at the one re-derivable charge site is a load-bearing
  prerequisite for a safe fix, not an optional refinement.
- Two sibling task records already exist in this repository's own backlog and share real file
  territory with this one (`orchestrate-cycle-plan.sh`, `docs/architecture/orchestrate-state-machine.md`):
  task #609 (`pending_ask_user_charged_to_failed_tasks`, mostly already remedied in the source
  code — the `ask_user` exemption at `orchestrate-cycle-postflight.sh:2588` is live) and task #577
  (`AUX_REVISION_CANNOT_CLEAR_HANDOFF_BLOCKER`, targeting the `needs_human`/triage charge site).
  Both are still `not_started`. Neither is in this cycle's `concurrent_siblings` territory block
  and neither is a declared dependency of #744, so no edge is strictly required now, but planning
  should be aware of the overlap before scheduling concurrent work on those two files.
- The all-terminal check's silence (part (b) of the dispatch) is best closed by emitting a
  `blocked[]` row every cycle a `failed_tasks` exclusion persists — mirroring the THREE other
  exclusion mechanisms in the same script (`MAX_INFRA_FAILURES`, the per-run cycle-budget pool,
  and the identical-dispatch convergence guard) that already re-emit a reasoned `blocked[]` row
  every cycle rather than going silent — rather than renaming or splitting the `all_terminal`
  `stop_reason` value, which has several external consumers (`SKILL.md`, two other scripts, and
  the architecture doc) and would be a larger, less-contained change for no added clarity once a
  `blocked[]` row exists.
- Found an existing within-session reconsideration precedent to study, not copy directly:
  `pending_stall_reprompt[]` (SKILL.md Move 3, `:300-305`) already defers a `failed_tasks` charge
  by one cycle to give a suspected stall/strand one re-prompt before committing to the charge.
  It is a *delay-then-charge* pattern, not a *charge-then-retract* pattern, but it is evidence
  this codebase already accepts a non-monotonic failed_tasks decision within one session when the
  underlying signal can meaningfully change.

## Context & Scope

Scope is exactly what the dispatch's `## Description` states: re-derive a `failed_tasks` entry
whose charging cause is dependency-derived at the top of each cycle (instead of trusting a
once-written entry for the rest of the session), and stop the all-terminal check from reporting a
false success verdict while silently dropping a live, non-terminal, non-charged task. Both halves
are scoped to the measured sequence: a two-task batch, one task's dependency edge made it
`has_failed_pred=true` (a predecessor in a non-completed terminal status), the task was charged
into `failed_tasks`, the blocking dependency edge was then removed from `specs/state.json`, and
the next cycle of the SAME session still dropped the task with no row anywhere.

Out of scope, per the dispatch's own "WHY THE EXISTING RECORDS DO NOT COVER IT" and "WHAT TO
SETTLE" sections: the charging RULES themselves for non-dependency causes (task #609's and #577's
territory), and whether to invent new remedies for those other causes. This report classifies them
only enough to answer "which causes are safely re-derivable."

## Findings

### The exact code path for the measured defect

`agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`:

1. **Section (a), "Status refresh"** (~line 1324-1349): for every task in `task_args` — the full
   batch, independent of `failed_tasks` membership — `dependency_lists[$t]` is read fresh from
   `lookup_project "$t"` (i.e. live `specs/state.json`) every cycle. This is the data the dispatch
   calls "already re-derived fresh every cycle"; it is true, and it is computed *before* any
   `failed_tasks` filtering happens.
2. **Section (b), "All-terminal check"** (lines 1680-1692): loops `task_args` and treats
   `in_json_array "$t" "$failed_tasks_json"` as equivalent to terminal — `continue`s past it
   without inspecting anything else. If every task is terminal-or-failed-or-deploy-deferred,
   `stop_reason=all_terminal` fires with the generic message `"Every task is terminal, failed, or
   excluded by the redeploy checkpoint; nothing left to do."` — a message that never names the
   specific task or its specific (now possibly stale) cause. This is the exact "no row anywhere
   named the task" symptom from the measured run.
3. **Section (c), "Eligibility"** (lines 1699-1830): the per-task loop that actually computes
   `has_failed_pred` from `dependency_lists[$t]` begins with `if in_json_array "$t"
   "$failed_tasks_json"; then continue; fi` (line 1701) — **before** the dependency recomputation
   block (lines 1711-1761) that contains the very `has_failed_pred` logic the dispatch calls
   re-derivable. A task already in `failed_tasks` never reaches that block again, for the rest of
   the session, regardless of what `dependency_lists[$t]` would now say.
4. The charge itself, line 1758: `mt_set --arg t "$t" '.failed_tasks = ((.failed_tasks +
   [($t|tonumber)]) | unique)'`, fired when `has_failed_pred=true` (a dependency resolved in
   `active_projects`/archive to a non-completed terminal status, or is itself a member of
   `failed_tasks`). This is the ONE write site that is a pure, current-state function of
   `specs/state.json` plus the current `failed_tasks` set — nothing about it depends on anything
   that happened earlier in the session.

Net effect: the defect is a **placement** bug, not a missing capability. The re-derivation logic
already exists and already runs every cycle on fresh data for every *other* task in the batch;
it simply never runs again on a task once that task is in `failed_tasks`, because of where the
`continue` sits relative to where the recomputation happens.

### Complete enumeration of `.failed_tasks` write sites (cross-checked, two grep shapes agree)

| # | Site | Trigger | Judged on | Re-derivable from current state? |
|---|------|---------|-----------|-----------------------------------|
| A | `orchestrate-cycle-plan.sh:1758` | `has_failed_pred` (a dependency is itself failed/charged, or reached a non-completed terminal status) | `specs/state.json` dependency graph, recomputed every cycle already | **Yes — this record's target.** The only missing piece is that the recomputation never runs again once already charged. |
| B | `orchestrate-cycle-plan.sh:2122` | `effective_group == needs_human` (triage classification: `blocked` with unresolved handoff `blockers[]` or unresolved dependency, `partial` with blockers and no continuation, etc.) | `orchestrate-triage-classify.sh`'s read of `specs/state.json` + the task's own `.orchestrator-handoff.json` — also recomputed fresh every cycle in principle | Partially — but this is the explicit, already-claimed territory of sibling task #577 (below). Its remedy is entangled with an aux-revision timing problem (a successful plan-revision cannot retract the stale handoff `blockers[]` that caused the charge), not just a placement fix. Recommend NOT duplicating #577's scope here. |
| C | `orchestrate-cycle-postflight.sh:2590` | `offschema_dispatch_status == true`, OR (`dispatch_status` in `{failed, blocked}` AND `verdict != ask_user`) | This cycle's own dispatch outcome (a historical fact about what the just-run agent reported) | **No.** Nothing in `specs/state.json` encodes "did this dispatch report failed/blocked/halt." The `ask_user` exemption here is task #609's already-landed fix; the remaining failed/blocked/halt charge is intentional (documented in `orchestrate-state-machine.md`'s "What may be charged to failed_tasks" section) and correctly permanent for the session. |
| D | `skills/skill-orchestrate/SKILL.md:290` | `verdict == defer` AND `infra_exempt_cycle == true` AND the task's `infra_failures` counter has reached `MAX_INFRA_FAILURES` | A monotonically-increasing per-session counter of corroborated transport/API failures | **No.** By design this is a permanent-for-the-session exhaustion, matching `MAX_CYCLES`' own "re-invoke /orchestrate to continue" posture; the counter never decreases, so "re-deriving" it would always reaffirm the same charge. |
| E | `skills/skill-orchestrate/SKILL.md:305` | `verdict == failed` AND not off-schema AND not eligible for a stall/strand re-prompt | This cycle's own dispatch outcome (same class as C) | **No**, same reasoning as C. Note the adjacent `pending_stall_reprompt[]` branch (lines 300-304) is a *delay*, not a retraction — it withholds the charge for one cycle to allow a re-prompt, rather than reconsidering an already-written entry. |

Only site **A** is a pure function of durable repository state (`specs/state.json`) with no
dependency on this session's own dispatch history. That is the dispatch's own intuition
("A dependency verdict is recomputed from state.json every cycle and is clearly re-derivable...
An off-schema halt, a transport-failure count reaching its cap, or an identical-dispatch halt are
judgments about THIS session's own history and are probably not") confirmed against the literal
code, extended to cover two more SKILL.md-embedded sites the dispatch's own enumeration did not
name (D and E), and further confirmed that the `needs_human` site (B) is correctly left to its
own dedicated existing record rather than folded into this one.

### Why a blanket "re-check dependency and retract" rule is unsafe without provenance

`failed_tasks` is `jq`-typed as a flat array of task numbers (`.failed_tasks: [1024, 1030]`) —
there is no parallel field recording *why* each entry was charged. A naive fix that simply
re-runs the dependency check against every `failed_tasks` member every cycle, and retracts the
entry whenever that check now passes, would incorrectly retract an entry charged by site B, C, D,
or E whenever that task happens to have no outstanding dependency problem (e.g. a task with
`dependencies: []` that was charged by `needs_human` or a generic `verdict == failed` would be
unconditionally un-charged the next cycle, even though the actual charging cause — unresolved
handoff blockers, or a reported implementation failure — never resolved). The fix therefore needs
to record, at charge time, that an entry's cause was site A specifically (a lightweight tag is
sufficient — a boolean/array of task numbers is enough; the full structured-reason text already
exists transiently in the `out_blocked_rows` entry built at the same line and could be persisted
alongside the task number instead of discarded). Re-derivation logic should then only ever
re-examine entries carrying that tag.

### Precedent for where to put the fix

Section (a) of `orchestrate-cycle-plan.sh` already computes `dependency_lists[$t]` fresh, for
every task in the batch, strictly before the `failed_tasks` filter in section (c) ever runs. The
cheapest, lowest-drift fix is therefore **inline, in `orchestrate-cycle-plan.sh` itself**, not a
separate reconcile script:
- A new small step between sections (a) and (c) — or a widened section (c) loop that no longer
  `continue`s immediately on `failed_tasks` membership for a dependency-tagged entry — that
  re-runs exactly the existing `has_failed_pred` logic (lines 1711-1761 already contain it; it
  does not need to be rewritten, only reached again) against a dependency-tagged `failed_tasks`
  member, and either retracts the tag+entry (dependency problem resolved: no non-completed
  terminal predecessor, no dangling predecessor, no predecessor itself in `failed_tasks`) or
  reaffirms it (dependency problem persists) while ALSO emitting a `blocked[]` row in the
  reaffirmed case — closing part (b) of the defect in the same code path, for free, rather than
  as a second patch.
- This matches the dispatch's own stated preference in "WHAT TO SETTLE" item 2 ("Prefer whichever
  keeps a single source of truth for the dependency verdict; deriving it in two places is the
  drift surface this defect already demonstrates") and matches how `orchestrate-triage-classify.sh`
  is already the single shared source of truth for the OTHER re-derivable judgment (`needs_human`
  discharge via `dependencies[]`), rather than being duplicated inline in both the single-task and
  multi-task engines.
- A SEPARATE reconcile step (a new script called once per cycle, or once per `/orchestrate`
  invocation) was considered and is not recommended: it would need its own copy of the
  `has_failed_pred` predicate (predecessor terminal-status / dangling / failed-tasks-membership
  logic currently living at lines 1719-1757), which is exactly the two-copies drift surface the
  dispatch explicitly warns against, for no benefit — the data and the only consumer of the
  retraction decision (`orchestrate-cycle-plan.sh`'s own eligibility computation) are already in
  the same process and already in the right order.

### The all-terminal silence (part (b)) — existing precedent for the fix

Three OTHER exclusion mechanisms in this same script already solve the identical "exclude a task
from dispatch, but never go silent" problem, and all three use the same pattern — re-emit a
reasoned `blocked[]` row every cycle the exclusion persists, rather than a one-time row at charge
time:
- `MAX_INFRA_FAILURES` (lines 1787-1799): emits `{task, reason: "MAX_INFRA_FAILURES reached
  (n/m...)"}` every cycle the counter stays at/above the cap.
- The per-run shared cycle-budget pool (lines 1812-1826): emits `{task, reason: "MAX_CYCLES
  reached (...)"}` every cycle the pool stays exhausted.
- The identical-dispatch convergence guard (lines 1703-1709): emits `{task, reason:
  "identical-dispatch convergence guard: ..."}` every cycle `identical_dispatch_halted_json`
  contains the task.

A `failed_tasks` exclusion is currently the ONLY one of the four exclusion mechanisms in this
script that does not follow this pattern — it is also the only one checked in the all-terminal
check at all (section (b) never consults `identical_dispatch_halted_json`, the infra-failure
counters, or the budget pool, because none of those three can cause an `all_terminal` false
success by themselves: a task they exclude is still accounted for by a `blocked[]` row the SAME
cycle, keeping `dispatch`/`deferred`/`blocked` non-empty, so the measured "every array empty"
symptom cannot arise from them). Making `failed_tasks` follow the same convention — a `blocked[]`
row every cycle an exclusion persists, keyed off whichever cause tag the entry carries when no
re-derivation retracted it — closes part (b) without inventing a new `stop_reason` value.

**Why NOT rename/split `all_terminal`**: the value has several outside-this-script consumers —
`skills/skill-orchestrate/SKILL.md` (treats it as a success stop), `orchestrate-conclusion-roadmap.sh`
(reports it alongside `no_eligible_stuck`/`max_cycles`/`partial`), and
`docs/architecture/orchestrate-state-machine.md` (several sections name it verbatim as the
unforced-and-fully-terminal exit). Renaming or splitting it is a larger, more invasive change
touching a public contract, for no benefit once a `blocked[]` row already exists naming the
specific excluded task and cause — an operator reading the consolidated output already sees the
excluded task explicitly instead of inferring it from the word "failed" buried in the generic
`all_terminal` stop message.

### Operator-visible escape hatch (item 3) — likely unnecessary once re-derivation is correct

No existing `--clear-failed`/`--retry`/`--reset-failed` flag exists on `/orchestrate` today
(confirmed by search). The measured incident's actual workaround was "mint a fresh session id,"
which is already the documented, general-purpose escape hatch for every one of the four
non-retractable charge causes (`MAX_CYCLES`'s own stop message literally says "re-invoke
/orchestrate to continue"). Once site A re-derives correctly, the specific case this record was
opened to fix (a fixed blocker inside a live session) no longer needs a new flag — the next
cycle of the SAME session already un-charges it. A new escape hatch would only matter for sites
C/D/E, which are deliberately permanent-for-the-session by design (not an oversight — see the
"What may be charged to failed_tasks" section of `orchestrate-state-machine.md`), so inventing one
here would be solving a problem the dispatch does not report and the existing design deliberately
avoids.

### Shared territory with sibling backlog records (both `not_started`, neither a declared dependency)

- **Task #609** (`pending_ask_user_charged_to_failed_tasks`): the code-level fix (gate the
  postflight charge on `verdict != ask_user`, preserving the off-schema exemption) is **already
  landed** — confirmed live at `orchestrate-cycle-postflight.sh:2587-2592`. Task #609 remains open
  for its OTHER deliverables: the regression test, the documented rule (already partly present —
  `orchestrate-state-machine.md` lines 897-914 state it), the never-answered-question safety-net
  verification, and the stranded-`[BLOCKED]`-phase-marker retraction half. No code overlap with
  this record's site A fix is expected, but both records touch `orchestrate-state-machine.md`'s
  "What may be charged to failed_tasks" section and `orchestrate-cycle-plan.sh` generally.
- **Task #577** (`AUX_REVISION_CANNOT_CLEAR_HANDOFF_BLOCKER`): targets site B (`needs_human`
  charging) and `orchestrate-triage-classify.sh`+`orchestrate-cycle-plan.sh`'s triage branch
  specifically — a different charge site than this record's target (A), but the same two files.
  Its own description independently proposes "stop charging `needs_human` into `failed_tasks` in
  the SAME cycle that prepares its own aux remedy" — structurally the same *reconsideration before
  permanence* principle this record applies to site A, just for a different cause. Both records'
  "## Recommendations" sections, once written (by planning), should state the position that
  `failed_tasks` has no single uniform reconsideration rule — each cause is reconsidered (or not)
  according to its own re-derivability, matching this report's Findings table — rather than let
  the two records converge on a blanket rule that would reintroduce the provenance-blindness
  problem described above.
- Neither #609 nor #577 appears in this dispatch's `concurrent_siblings` territory block (both are
  `not_started`, not scheduled this cycle), and #744 has no declared `dependencies[]` edge onto
  either. No edge is required to proceed with THIS record's research/plan/implement sequence, but
  if an `/orchestrate` batch later schedules #744 alongside #577 or #609 concurrently, the
  "Batching Is the Default" guardrail's sequencing (not exclusion) should be invoked at that time.

### Verification path already exists for the needed test idiom

`agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` already contains:
- A directly-comparable fixture technique: Group 10 Case I (lines 1396-1420) pre-seeds
  `.orchestrator-multi-state-{session}.json` with `{"failed_tasks": [1002], ...}` via a literal
  `jq -n` write, then runs `run_sut --session g10_j -- 1002` and asserts
  `stop.reason == "all_terminal"` — this is the EXACT mechanism that reproduces the dispatch's
  "silence" symptom today, and is explicitly commented as a regression guard not to be disturbed
  by unrelated changes.
- A same-session, multi-cycle idiom already used elsewhere (Group 18, lines 2795-2869): the same
  `--session` name is reused across THREE separate `run_sut` invocations, with `write_state`
  rewriting `specs/state.json` and the persisted mt-state file directly edited with `jq` between
  calls to simulate an intervening state change (there: invalidating a plan cache; here: removing
  the blocking dependency edge) — exactly the "remove the blocking cause, run the next cycle in
  the SAME session" step the dispatch's VERIFY BY criterion calls for.
- `suite-classification.data` already classifies `test-orchestrate-cycle-plan.sh` as
  `integration` (line 171); adding cases to that EXISTING suite needs no new row in that file.
  A new row would only be needed if the fix instead lands in a brand-new, separate test file —
  the dispatch's "classified in suite-classification.data as a data edit" instruction covers that
  latter case; extending the existing suite (the natural choice, since it already has the fixture
  mechanics above) needs no action there at all.

## Decisions

- Scope this record strictly to charge site A (`orchestrate-cycle-plan.sh:1758`, the dependency
  verdict) for the actual re-derivation fix. Sites C/D/E are confirmed judgments about this
  session's own dispatch history and must remain permanent-for-the-session; no change is
  recommended to them here.
- Site B (`needs_human`, line 2122) is explicitly OUT of this record's scope — it is sibling task
  #577's claimed territory, and its remedy is entangled with the aux-revision timing problem, not
  a simple re-derivation placement fix.
- `failed_tasks` needs a provenance/cause tag at charge time (minimally: which entries were
  charged by site A) before any retraction logic can run safely — this is a load-bearing
  precondition for planning, not an optional enhancement.
- The fix belongs inline in `orchestrate-cycle-plan.sh`, reusing the existing
  `has_failed_pred`/dangling/out-of-batch predicate already computed at lines 1719-1757, not in a
  new separate reconcile script — single source of truth, no new drift surface.
- Part (b) (all-terminal silence) should be closed by emitting a `blocked[]` row every cycle a
  `failed_tasks` exclusion persists (dependency-tagged or not), mirroring the three other
  exclusion mechanisms in this same script that already do this, rather than by renaming or
  splitting the `all_terminal` `stop_reason` value.
- No new operator-facing escape-hatch flag is recommended; correct re-derivation at site A closes
  the measured gap, and the remaining non-retractable sites already have the existing
  fresh-session escape hatch documented elsewhere (`MAX_CYCLES`'s own stop message).

## Recommendations

1. Add a provenance marker for dependency-derived `failed_tasks` entries at the charge site
   (`orchestrate-cycle-plan.sh:1758`) — e.g. a sibling map `failed_tasks_cause: {"<task>":
   "dependency"}` (or an array `failed_tasks_dependency_derived: [...]`) on the multi-task state
   schema, written in the same `mt_set` call that writes the entry itself.
2. In section (c)'s eligibility loop, before the unconditional `continue` at line 1701, special-case
   a `failed_tasks` member whose cause is tagged `dependency`: fall through into the existing
   dependency-recomputation block (lines 1711-1761) instead of skipping it. On "no longer
   has_failed_pred and no longer dangling/out-of-batch-pending", retract both the `failed_tasks`
   entry and its provenance tag and admit the task into `eligible_tasks` normally. On "still
   failed", re-affirm (no-op on the entry) but emit the SAME `out_blocked_rows` entry the original
   charge produced, so the reason stays visible every cycle, not only on the charging cycle.
   A `failed_tasks` member with no `dependency` tag (sites B/C/D/E) keeps today's unconditional
   skip — unchanged behavior for those causes.
3. In section (b)'s all-terminal check, do not change the `all_done`/`continue` logic itself (a
   `failed_tasks` member legitimately contributes to "nothing left to do" when it is genuinely
   unretractable) — instead ensure a `blocked[]` row exists for every currently-excluded
   `failed_tasks` member by the time `emit_and_exit` runs, reusing recommendation 2's reaffirmation
   row for dependency-tagged entries and adding an equivalent one-line reaffirmation (e.g. "task
   previously failed this run; cause: {C|D|E}, see issue log") for the untagged causes so that NO
   exclusion mechanism in this script can ever produce a fully-empty `dispatch`/`deferred`/`blocked`
   triple while a non-terminal task exists — closing the dispatch's "silence is not an option"
   requirement for every cause, not only the dependency one.
4. Extend `test-orchestrate-cycle-plan.sh` (no `suite-classification.data` change needed) with a
   case built on the Group 10 Case I / Group 18 idioms already present: seed a two-task fixture,
   pre-seed or organically produce a dependency-derived `failed_tasks` charge on task B via a
   dangling/abandoned dependency on task A, remove the blocking edge from `specs/state.json` via a
   second `write_state` call under the SAME `--session`, run `run_sut` again, and assert B now
   appears in `dispatch`/is admitted to `eligible_tasks` rather than being silently dropped; assert
   additionally that a batch containing a genuinely live, non-terminal, non-dependency-charged
   task never reports `stop.reason == "all_terminal"` while that task remains undispatched.
5. Update `docs/architecture/orchestrate-state-machine.md`'s existing "What may be charged to
   `failed_tasks`, and by whom" section (lines 897-914) to add the re-derivation rule for the
   dependency cause alongside the already-documented `ask_user` exemption, stating explicitly
   which of the five charge sites are reconsidered and which are permanent-for-the-session, so a
   future reader does not have to re-derive the classification this report produced.
6. Do not add a new `--clear-failed`/`--retry` CLI flag; if planning disagrees, scope it narrowly
   to the non-retractable causes (C/D/E) only, since the dependency cause (A) no longer needs one
   once recommendation 2 lands.

## Risks & Mitigations

- **Risk**: a provenance tag added only at site A but checked loosely (e.g. by re-running the
  dependency check against every `failed_tasks` member regardless of tag) would silently
  un-charge entries from sites B-E that happen to have no outstanding dependency problem,
  reintroducing a different silent-wrongness bug while fixing this one. **Mitigation**: gate the
  re-derivation strictly on the provenance tag (recommendation 1+2); do not make the check
  unconditional.
- **Risk**: concurrent future work on tasks #577 and #609 touching the same two files
  (`orchestrate-cycle-plan.sh`, `orchestrate-state-machine.md`) could collide with this record's
  implementation phase. **Mitigation**: none required at research time (no concurrent dispatch
  this cycle), but planning/implementation should re-check `specs/state.json` for #577/#609's
  live status before editing those files, per the territory contract, and consider a dependency
  edge if a future `/orchestrate` batch schedules them together.
- **Risk**: adding a `blocked[]` row every cycle for every persisted exclusion could make a
  long-running batch's output noisier. **Mitigation**: this is the existing, accepted behavior for
  the three other exclusion mechanisms in this script already; no new noise class is introduced,
  only parity with precedent.

## Context Extension Recommendations

- **Topic**: `failed_tasks` provenance/cause tracking.
- **Gap**: `docs/architecture/orchestrate-state-machine.md`'s multi-task state schema description
  (~line 1509) enumerates `failed_tasks: []` as a bare array with no mention of a cause field,
  because none exists today. Once recommendation 1 lands, that schema description needs the new
  field documented in the same place.
- **Recommendation**: fold this into the same doc edit recommendation 5 already calls for, rather
  than opening a separate context file — the "What may be charged to `failed_tasks`" section and
  the schema enumeration are a few hundred lines apart in the same document and should stay
  consistent in one edit.

## Appendix

### Search queries / commands used

- `grep -n "failed_tasks" agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
- `grep -rn '\.failed_tasks[[:space:]]*(\+=|=)[^;]{0,80}' agent-system/extensions/ --include="*.sh" --include="*.md"` (completeness cross-check, two independently-shaped patterns, both yielding the same 5 sites; deployed `.claude/` tree grep count (5) confirms no drift beyond the already-known core-extension staleness noted in this dispatch)
- `jq -r '.active_projects[] | select(.project_number==609 or .project_number==577 or .project_number==744)' specs/state.json`
- Read `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` lines 855-930 ("What may be charged to `failed_tasks`, and by whom")
- Read `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` lines 1396-1420 (Group 10 Case I) and 2795-2869 (Group 18, multi-cycle same-session idiom)

### References

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh:1677-1830` (sections (b) and (c))
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:2564-2592` (WORK j)
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md:255-308` (Move 3 bookkeeping block)
- `agent-system/extensions/core/scripts/orchestrate-triage-classify.sh:1-150` (needs_human/blocked discharge table)
- `agent-system/extensions/core/scripts/tests/suite-classification.data:171`
- `specs/609_pending_ask_user_charged_to_failed_tasks/` and `specs/577_*` task descriptions (via `specs/state.json`)
