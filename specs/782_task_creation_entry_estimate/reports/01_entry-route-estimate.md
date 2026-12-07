# Research Report: Task #782

**Task**: 782 - Task creation entry route estimate
**Started**: 2026-12-06
**Completed**: 2026-12-06
**Effort**: medium-high (multi-file, dependency-ordered)
**Dependencies**: None declared; territory overlaps sibling task 783 (concurrent this cycle) on `orchestrate-cycle-plan.sh` and `skill-orchestrate/SKILL.md` — see Risks.
**Sources/Inputs**: Codebase read (agent-system/extensions/core/**: scripts, agents, skills, context/contracts, context/reference, docs/architecture)
**Artifacts**: - specs/782_task_creation_entry_estimate/reports/01_entry-route-estimate.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The five landed predecessor tasks (777-781) built a route-verdict pipeline whose **consumption
  side already tolerates a creation-time verdict almost by accident**: `apply_route_verdict_policy`
  in `orchestrate-cycle-plan.sh` reads `route_verdict`/`route_verdict_history` straight off the
  task entry with no phase gate of its own, and its "unresolvable verdict_seq" guard treats a
  history entry's `dispatch_seq: 0` as resolvable (jq's `//` only substitutes on `null`/`false`,
  never on `0`). A creation-time write carrying a one-entry history with `dispatch_seq: 0` would
  therefore already be picked up and acted on for `light_plan`/`phased_plan` with **zero changes**
  to that function.
- `implement_direct` is the one case the existing mechanism actively **refuses**, not merely
  ignores: the policy's own `implement_direct_no_report` admission gate (`orchestrate-cycle-plan.sh`)
  counts `.md` files under `{task_dir}/reports/` and refuses the verdict when that count is zero —
  which is always true at creation time, since no research round has run and the task directory
  itself does not exist yet (`commands/task.md` creates it lazily on first artifact). Making
  `implement_direct` actually work at creation (the case the task's own evidence calls out as most
  valuable — "often wasted when the description is a self-contained spec") requires either
  relaxing that gate for a `phase == "creation"` verdict or teaching `orchestrate-build-dispatch.sh`'s
  `--spec-from-report` to fall back to the task **description itself** as the spec when no report
  exists, since its downstream prose ("## Spec (No Plan)" / `spec_report_path`) currently assumes
  a report file always exists.
- `needs_more_research` at creation time is a safe no-op: it maps to the same `research` default
  the triage classifier already applies to every `not_started` task, so emitting it changes
  nothing. `divide` is in-vocabulary but outside the GOAL's own worked examples and not pursued
  here as in-scope for the three creation writers.
- The research-round verdict vocabulary (`needs_more_research | implement_direct | light_plan |
  phased_plan | divide`) is exactly the right set to reuse — the GOAL's own two examples
  ("starts at research" / "may start at light_plan or implement_direct") map directly onto it, so
  no new vocabulary values are needed, only a new **producer** of the existing shape.
- The vocabulary's wrong-set validator (`is_route_verdict_value_for_phase` in
  `scripts/lib/route-verdict-vocabulary.sh`) accepts only the literal phases `"research"` and
  `"plan"` — a creation-time write using `phase: "creation"` is not validated against either arm
  today (falls through to the fail-closed default). Nothing currently enforces this at write time
  either way, because creation bypasses `update-task-status.sh --route-verdict` (restricted to
  `operation==postflight`) entirely and writes `state.json` directly, the same way `topic`/
  `declared_abandon_*` are already written inline in `commands/task.md` Step 6.
- Recommended shape: a new, explicit **creation-safe write primitive** (most naturally a
  `state-write.sh` flag, e.g. `--route-verdict-creation=<json>`) that validates the verdict
  against the research set only, synthesizes `dispatch_seq: 0`, `phase: "creation"`,
  `disposition: "accepted"`, and writes `route_verdict` + the one-entry `route_verdict_history` in
  the same call — mirroring `update-task-status.sh --route-verdict`'s already-established
  same-call two-field write, but exposed where the three creation sites can actually reach it
  (none of them call `update-task-status.sh`).

## Context & Scope

Researched what the five landed predecessor tasks in this series (route-verdict contract,
research-side `next` emission, plan tiers, orchestrator route policy, divide/probe/hold moves)
actually give a creation-time estimate to build on, and what gap remains between that landed
state and this task's GOAL: having `/task`, `/meta`, and `/spawn` record an initial route
estimate at creation, honored by the orchestrator's existing route policy as the first move.

## Findings

### Codebase Patterns

**The three creation write sites** (all confirmed by direct read, all already in scope per the
dispatch's Territory block and task 781's explicit Non-Goal exclusions):

- `commands/task.md` Step 6 (`### Steps`, "Create Task Mode"): writes the new task's
  `active_projects` entry via a single `state-write.sh` jq filter call, with `topic`,
  `declared_abandon_on_completion`, and `declared_abandon_reason` already following a
  conditionally-included, `del`-when-absent pattern — the precedent an added `route_verdict`
  field would follow. This write runs in the primary session (no dispatched agent), so the
  "cheap signal" judgment has to be made inline here, from the description text alone, by
  whatever is driving `/task` (the command's own LLM turn).
- `agents/meta-builder-agent.md` (its per-task `state-write.sh --allocate-into` loop, "For each
  task" section): one call per task in topological order, same single-call pattern
  (`active_projects += [{...}]`), already carrying `topic`/`dependencies`/`dependency_rationale`
  conditionally. `meta-builder-agent` is itself an LLM agent with the full task list and
  dependency graph in hand at this point, so it is well positioned to judge the rubric's signals
  per task without a dispatched research round.
- `skills/skill-spawn/SKILL.md` Stage 11 ("Update state.json with New Tasks"): writes each
  spawned child with `status: "researched"` (not `not_started`) and an `artifacts: [{"type":
  "report", ...}]` entry pointing at the **parent's** research/spawn-analysis report — spawned
  children start one status step past where `/task`/`/meta` children start, because spawn-agent's
  own blocker analysis already did research-shaped work. Task 781's plan explicitly carved this
  site out as "sibling 782's declared region" and did not touch it.

**The consumption side, already landed (780/781), re-verified at HEAD**:

- `route_verdicts[$t]` / `route_verdict_histories[$t]` / `route_verdict_usages[$t]`
  (`orchestrate-cycle-plan.sh`, declared ~line 1495) are populated straight from the task entry's
  own `.route_verdict` / `.route_verdict_history` / `.route_verdict_usage` fields — there is no
  gate on *how* those fields got there (postflight write vs. a hand-authored creation write both
  look identical to this read).
- `apply_route_verdict_policy()` (same file, ~line 2341) is called unconditionally for every
  eligible task after triage classification (~line 2678 `for t in "${eligible_tasks[@]}"; do
  apply_route_verdict_policy "$t"; done`), including a fresh `not_started` task that triage just
  defaulted to `research` (or `plan` under `--fast`). Its no-verdict short-circuit
  (`[ "$rv" = "null" ] && return 0`) is the only thing standing between "task has no
  `route_verdict`" and "function runs its full accept/refuse logic" — a `not_started` task with
  a populated `route_verdict` is **not** treated specially or excluded.
- The "unresolvable verdict_seq" refusal (`[ "$verdict_seq" = "null" ] || [ -z "$verdict_seq" ]`)
  reads `hist[-1].dispatch_seq` via `jq -r '(.[-1].dispatch_seq // "null")'`. A history entry
  carrying `dispatch_seq: 0` (JSON number zero) is **not** substituted by jq's `//` — that
  operator only fires on `null`/`false` — so `0` survives as the literal string `"0"`, which is
  neither `"null"` nor empty. **A creation-time history entry with `dispatch_seq: 0` already
  passes this guard with no code change.** `consumed_seq` on a fresh task's absent
  `route_verdict_usage` reads as `"null"` (per the Budget Fields' own absence-means-default
  rule), so the once-only-consumption check (`consumed_seq != null && consumed_seq >= verdict_seq`)
  is also false on first encounter — the verdict is not treated as already-consumed.
- The verdict-to-group `case` statement (same function) already spans **both** closed sets in one
  switch (`needs_more_research|research) to_group="research"`, `implement_direct)
  to_group="implement"; spec_from_report="true"`, `light_plan)/phased_plan) to_group="plan"` with
  a tier, `divide)/probe)/hold_until) to_group="skip"` with their own payload). None of this needs
  a new `to_group` mapping for a creation-time verdict — the five research-round values already
  resolve correctly through the existing switch.
- **The one place the existing mechanism actively blocks a creation-time verdict**: the
  `implement_direct` admission gate inside the same function —
  ```
  _rvp_report_count=$(find "${_rvp_task_dir_abs}/reports" -maxdepth 1 -name '*.md' ...)
  if [ "$_rvp_report_count" -eq 0 ]; then
    route_verdict_policy_refuse "$t" "route_verdict_policy:implement_direct_no_report" ...
  fi
  ```
  counts `.md` files under the task's `reports/` directory and refuses when zero. At creation
  time this directory does not exist (`commands/task.md`'s own Step 8 output note: "Artifacts
  path: specs/{NNN}_{SLUG}/ (created on first artifact)"), so the count is always zero and
  `implement_direct` is always refused — the task silently falls back to its default group
  (`research`, or `plan` under `--fast`), which is a *safe* failure (never breaks anything) but a
  *silent* one (the whole point of the feature — skipping a wasted research round for a
  self-contained spec — does not fire for exactly the case the task's own evidence paragraph
  calls out as highest-value).
- `--spec-from-report` (`orchestrate-build-dispatch.sh`) resolves `spec_report_path` from either
  a state.json artifact of `type == "report"` or the newest `${TASK_DIR}/reports/*.md`; its
  downstream prose ("## Spec (No Plan)", `echo "- spec_report_path: ${spec_report_path}"`)
  unconditionally assumes a report path is present. A creation-time `implement_direct` therefore
  needs either (a) the admission gate relaxed for `phase == "creation"` combined with a spec
  source that is the **task description** rather than a report file, or (b) both — a gate
  relaxation with no usable spec source is as broken as no relaxation at all.
- `light_plan`/`phased_plan` need no analogous fix: the `plan` phase's `research_artifact`
  resolution already defaults to `""` when no report-type artifact exists (the exact shape the
  existing `--fast` plan-first path already exercises today for every `--fast`-routed
  `not_started` task), so a creation-time `light_plan`/`phased_plan` dispatches to `planner-agent`
  exactly as a `--fast` dispatch already does, just with `--plan-tier` set from the creation
  verdict rather than left unset.

### Vocabulary / contract gap

- `scripts/lib/route-verdict-vocabulary.sh`'s `is_route_verdict_value_for_phase <phase> <value>`
  accepts only the literal phases `"research"` and `"plan"`, defaulting to `return 1` (fail
  closed) for anything else, including a hypothetical `"creation"`. No existing caller feeds it
  `"creation"` today, so this is latent, not actively broken — but it means nothing currently
  validates a creation-time verdict's value against the research set specifically. `Check 15` in
  `validate-state.sh` is advisory-only and checks **union** membership (research OR plan), which
  a creation-time `light_plan`/`implement_direct`/etc. already satisfies, but it would equally
  pass a wrong-phase value like a bare `"implement"` or `"revise"` written by creation-time
  mistake, since it never gates by phase.
- `update-task-status.sh --route-verdict` is the sole current producer and is explicitly
  "restricted to `operation==postflight`" with validation performed eagerly at write time
  (`route-verdict.md`'s Producer section, `state-management-schema.md`'s Route Verdict Field
  section). None of the three creation sites call `update-task-status.sh` at all — they write
  `state.json` directly via `state-write.sh`, the same way `topic`/`declared_abandon_*` already
  do. A creation-time `route_verdict` therefore needs its **own** validated write path; reusing
  `update-task-status.sh --route-verdict` as-is is not an option without loosening its
  postflight restriction, which the schema doc states deliberately.

### Territory / Risk signal

- The Territory block for this dispatch names sibling task 783 as concurrently dispatched this
  cycle, with a file_scope that includes `scripts/orchestrate-cycle-plan.sh` and
  `skills/skill-orchestrate/SKILL.md` — both files this task's plan will also need to touch (the
  `implement_direct_no_report` gate and `apply_route_verdict_policy` live in the former; any
  phase-grouping doc update affecting Stage MT-4 lives in the latter per
  `orchestrate-triage-classify.sh`'s own four-site-must-change-together header). This is the
  rubric's Signal 5 (shared territory with a concurrently-dispatched sibling) firing directly —
  flagged for the plan to either declare a dependency edge on 783 or re-verify 783 has landed
  before this task's own implementation phase edits those two files.

### Generated/Derived Companion Surfaces

- None identified. `index-entries.json` and `.claude-extensions.json`'s `installed_files` lists
  are regenerated by the deploy pipeline from source-store contents, not hand-maintained per-file
  entries that this task's edits would need to touch individually beyond the ordinary
  deploy-headless.sh step the dispatch's own DONE WHEN already names.

## Recommendations

1. **Reuse the research-round verdict set verbatim** for creation-time estimates — no new
   vocabulary values. The GOAL's own two worked cases (`research` for a current-code-asserting
   description, `light_plan`/`implement_direct` for a self-contained spec) are already exactly
   `needs_more_research` (degenerate no-op) and `light_plan`/`implement_direct` from the existing
   five-member set.
2. **Add a creation-safe write primitive**, most naturally a new `state-write.sh` flag (e.g.
   `--route-verdict-creation=<verdict-json>`) rather than three independently hand-rolled jq
   filters: validates `verdict` against `is_route_verdict_research_value` (not the phase-gated
   wrapper, since `"creation"` is not one of its two accepted phases — either teach the wrapper a
   third phase or call the research-set check directly), and writes, in the same call, both
   `route_verdict` (the bare object) and a one-entry `route_verdict_history` carrying
   `{verdict, phase: "creation", dispatch_seq: 0, timestamp, disposition: "accepted"}` — the
   `dispatch_seq: 0` sentinel is load-bearing (see Findings: it is what lets the existing
   `apply_route_verdict_policy` unresolvable-seq guard already accept it with no change to that
   function). Centralizing this in one flag avoids three divergent inline implementations across
   `commands/task.md`, `meta-builder-agent.md`, and `skill-spawn/SKILL.md`.
3. **Fix the `implement_direct` admission gate for the creation case**, the one place the
   existing mechanism actively (if safely) defeats the feature's highest-value case. Two sub-parts,
   both needed: relax `implement_direct_no_report`'s refusal when the route-verdict history's
   `phase == "creation"` (or more narrowly, when `dispatch_seq == 0`), and extend
   `orchestrate-build-dispatch.sh`'s `--spec-from-report` path (or add a sibling
   `--spec-from-description` flag) so the "## Spec (No Plan)" prose has something to point at when
   no report exists — the task's own description text, read straight from `state.json`'s
   `.description` field for that task number.
4. **Document the third producer** in `context/contracts/route-verdict.md` (Producer section) and
   `context/reference/state-management-schema.md` (Route Verdict Field section): a creation-time
   write is a second, narrower producer alongside `update-task-status.sh --route-verdict`, scoped
   to the research set only, writing `dispatch_seq: 0`/`phase: "creation"` as a fixed, documented
   sentinel rather than a real dispatch sequence number.
5. **Keep `/spawn`'s Stage 11 write distinct from `/task`/`/meta`'s**: a spawned child already
   starts at `status: "researched"` with the parent's analysis as its report-type artifact, so
   its creation-time estimate (when spawn-agent's own blocker analysis makes the signals legible)
   is really asking whether the already-`researched` child can skip straight to `implement_direct`
   or a specific plan tier, not whether it can skip research (already skipped). The rubric
   applies the same way; only the triage starting point differs.
6. **Flag the territory overlap with task 783** for the eventual plan — both tasks' scopes reach
   `orchestrate-cycle-plan.sh` and `skills/skill-orchestrate/SKILL.md`; recommend a dependency
   edge or an explicit re-read/landed-check before this task's implementation phase edits either
   file.
7. **`needs_more_research` and `divide` need no new handling** for a creation-time estimate.
   `needs_more_research` already degrades to the existing default (`research`) with no behavior
   change; `divide` is in-vocabulary but outside the GOAL's two worked examples and not exercised
   by the DONE WHEN criterion's two named fixtures (self-contained-spec, code-claim) — leave it
   reachable through the shared vocabulary without building dedicated creation-time divide
   support in this task.

## Decisions

- The creation-time estimate reuses the existing research-round vocabulary and the existing
  `apply_route_verdict_policy` dispatch mechanism rather than inventing a parallel "creation
  verdict" type or a separate consumption path — the mechanism already generalizes correctly for
  three of the five values, and the two that do not (`implement_direct`'s report-gate,
  `needs_more_research`'s inert overlap with the default) are narrow, nameable fixes rather than
  evidence the whole approach needs rethinking.
- `phase: "creation"` and `dispatch_seq: 0` are the recommended sentinel pair for the synthesized
  history entry — chosen because `dispatch_seq: 0` is independently confirmed (by direct reading
  of the jq `//` semantics and a mental trace of the guard) to already satisfy the existing
  "unresolvable verdict_seq" guard with zero changes to `apply_route_verdict_policy`, and because
  every real dispatch's own `dispatch_seq` is minted starting from 1 upward (this very dispatch
  carries `dispatch_seq: 21`), so `0` can never collide with a genuine dispatch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Implementation phase edits `orchestrate-cycle-plan.sh` / `skill-orchestrate/SKILL.md` concurrently with sibling 783's own edits to the same files | M | M (both scheduled this cycle per Territory block) | Declare a dependency edge on 783, or re-read both files immediately before editing and confirm 783 has landed |
| A creation-time write using the wrong phase string or a plan-round-only verdict value slips past validation, since Check 15 only checks union membership | L | L-M | New write primitive (Recommendation 2) validates against the research set specifically at write time, not just advisory post-write |
| `implement_direct` relaxation at creation time ships without the description-as-spec fallback, leaving `spec_report_path` empty in the dispatch prompt | H if shipped alone | L (named explicitly here) | Recommendation 3's two sub-parts are coupled — do not land the gate relaxation without the spec-source fallback in the same phase |
| Three independently hand-authored inline jq writers (task.md, meta-builder-agent.md, skill-spawn SKILL.md) drift in shape over time | M | M | Centralize in one `state-write.sh` flag (Recommendation 2) rather than three copies |

## Context Extension Recommendations

- **Topic**: Creation-time route-verdict producer contract
- **Gap**: `context/contracts/route-verdict.md`'s Producer section and
  `context/reference/state-management-schema.md`'s Route Verdict Field section currently
  document exactly one producer (`update-task-status.sh --route-verdict`, postflight-only); once
  this task lands, both need a second producer entry for the creation-time path with its
  `dispatch_seq: 0`/`phase: "creation"` sentinel documented as a deliberate, fixed convention
  rather than an oddity.
- **Recommendation**: add the second-producer paragraph to both files as part of this task's own
  implementation phase (not deferred), since the Cross-Harness Safety Ground and Verdict-History
  Bound sections of `route-verdict.md` already reference "the producer" in the singular and would
  otherwise go stale the moment a second one lands.

## Appendix

### Search queries / commands used

- `grep -n "not_started\|route_verdict" scripts/orchestrate-triage-classify.sh`
- `grep -n "apply_route_verdict_policy\|not_started" scripts/orchestrate-cycle-plan.sh`
- `grep -n "spec-from-report\|spec_from_report" scripts/orchestrate-build-dispatch.sh scripts/orchestrate-cycle-plan.sh`
- `grep -n "route_verdict" context/reference/state-management-schema.md scripts/validate-state.sh`
- Direct reads: `context/contracts/route-verdict.md`, `context/contracts/research-route-rubric.md`,
  `scripts/lib/route-verdict-vocabulary.sh`, `commands/task.md` (Steps 1-8), `agents/meta-builder-agent.md`
  (per-task write loop), `skills/skill-spawn/SKILL.md` (Stage 11), `scripts/orchestrate-cycle-plan.sh`
  (triage fallback table, `apply_route_verdict_policy` in full), `scripts/orchestrate-build-dispatch.sh`
  (`--spec-from-report` resolution and prose)

### References

- `context/contracts/route-verdict.md`
- `context/contracts/research-route-rubric.md`
- `context/reference/state-management-schema.md` (Route Verdict Field, Route Verdict Budget Fields)
- `scripts/lib/route-verdict-vocabulary.sh`
- `scripts/orchestrate-cycle-plan.sh` (`apply_route_verdict_policy`, triage fallback table)
- `scripts/orchestrate-triage-classify.sh`
- `scripts/orchestrate-build-dispatch.sh` (`--spec-from-report`)
- `scripts/validate-state.sh` (Check 15)
- `commands/task.md`, `agents/meta-builder-agent.md`, `skills/skill-spawn/SKILL.md` (Stage 11)
