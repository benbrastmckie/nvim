# Research Report: Task #794

**Task**: 794 - Reduce orchestrate per phase overhead
**Started**: 2026-12-14T02:44:35Z
**Completed**: 2026-12-14T03:39:20Z
**Effort**: 4-6 hours
**Dependencies**: Task 795, Task 796, Task 809
**Sources/Inputs**: Codebase exploration (agent-system/extensions/core/), two current-repo
  phased plans sampled as a corpus spot-check
**Artifacts**: specs/794_reduce_orchestrate_per_phase_overhead/reports/01_phase-overhead-and-sizing.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The 1-2 hour phase-size ceiling and "organize by feature/component" grouping advice in
  `agents/planner-agent.md` and `context/workflows/task-breakdown.md` actively push toward
  *more* phases, with no stated requirement that a phase boundary correspond to a real ordering
  or file-territory constraint. This is the direct cause of the measured 9-phase/7-wave outcome
  against a single genuine ordering edge. **Disposition: change the guidance.**
- Single-phase-per-dispatch is an emergent habit, not a hard contract.
  `context/contracts/phase-closure.md` already permits and intends closing multiple phases in
  one dispatch; it stops only at a genuine remaining-budget boundary. The real blocker is that
  per-phase scaffolding (a progress file, a self-review, an unconditional phase-end handoff, a
  phase commit) consumes enough of a dispatch's budget that a second phase rarely fits.
  **Disposition: no contract change needed to enable multi-phase dispatch; keep as-is.**
- Of the per-phase artifacts named in the task description, the phase-end handoff
  (`agents/general-implementation-agent.md` Stage 4D-iii) is the one genuinely produced "because
  the template asks for it" rather than because crash recovery mechanically reads it — no
  production script parses `handoffs/phase-*.md`; only a successor *agent's own judgment* reads
  it, and only when a dispatch actually ends. It currently fires unconditionally after every
  phase close, including when the same agent is about to continue straight into the next phase
  within the same dispatch. **Disposition: narrow — make it conditional on the dispatch actually
  ending, not fire on every phase close.**
- The "prediction record" and `records/phaseN-logs/` directory named in the task description do
  not correspond to anything mandated by current core templates or contracts (zero matches
  anywhere in `agent-system/` or `.claude/` for either pattern). **Disposition: no action —
  nothing in this codebase currently produces them; the measured run's figures for these two
  items cannot be attributed to a core-mandated artifact.**
- The 11-cycle admission/routing cost is a derived consequence of phase count times
  single-phase-per-dispatch, not an independent defect in `orchestrate-cycle-plan.sh` itself.
  **Disposition: no independent script change; it falls out of fixing the two items above.**

## Context & Scope

This research investigated, without accepting from the task description, each of its four
listed investigation targets: (1) which per-phase artifacts are load-bearing for crash recovery
versus template-driven, (2) whether phase-sizing guidance needs an explicit floor or
ordering/territory rule, (3) whether single-phase-per-dispatch is a hard contract or a habit, and
(4) whether the per-cycle `orchestrate-cycle-plan.sh` admission/routing cost is independently
addressable. The non-goals from the task description were respected: no change proposed here
touches the postflight boundary, the context-flatness guarantee, or handoff validation, and no
artifact removal is proposed without first confirming it is not read by crash recovery.

All source-of-truth files are under `agent-system/extensions/core/` (the source store resolved
from `.claude-extensions.json`'s `extensions.core.source_dir`), per
`.claude/rules/source-store-deploy-boundary.md`; this report cites source-store paths throughout,
not the deployed `.claude/` mirror.

## Findings

### Codebase Patterns

**Phase-sizing guidance is the direct cause of over-fragmentation.** `agents/planner-agent.md`
Stage 4 ("Decompose into Phases") instructs: "Each phase should be 1-2 hours max" and "Identify
Major Phases" by asking "What are the logical groupings?" with no accompanying requirement that
a boundary track a real dependency edge. `context/workflows/task-breakdown.md` (the guideline
`planner-agent.md` explicitly applies) repeats the same ceiling ("Each task should be 1-2 hours
max") and under "Best Practices" adds "Group Related Work — Organize by feature or component...
Make phases logical and cohesive." Nowhere in either file is a phase boundary gated on an actual
ordering or file-territory constraint; the only gating concept present is time-boxing and
thematic cohesion. This is exactly what produces a plan with many phases and almost no real
concurrency: a plan can satisfy every instruction in these two files while splitting a single
ordering edge into nine sequential, thematically-named steps.

As a current-repo spot check (not an exhaustive sweep — see the `CORPUS-UNVERIFIED` mark on the
corresponding recommendation below), two live phased plans show exactly this pattern:
`specs/808_offload_remote_solve_slowdown_unaccounted/plans/01_reach-solve-variance-campaign.md`
and `specs/812_cross_task_warm_solving_queue/plans/01_cross-task-warm-solving-queue.md` each
declare 6 phases, and in both cases the phase sequence reads as a narrative pipeline ("quantify
-> capture -> redeploy -> campaign -> campaign -> restate"; "record -> define -> build -> merge
-> specify -> redeploy and close") rather than a wave structure with genuine parallel branches —
consistent with the measured-motivation claim that 9 phases across 7 waves is a pattern this
guidance produces repeatedly, not a one-off.

**Single-phase-per-dispatch is a habit, not a contract.** `context/contracts/phase-closure.md`
states plainly, under "Mode applicability": standard mode's Stage 4 loop ("For each phase
starting from resume point:") has "no cost-ordering and no stop condition other than 'all phases
complete.'" The contract's own "Stop-at-a-closed-phase-boundary" clause stops a dispatch only
"when a dispatch judges that it cannot finish the next eligible phase within its remaining
budget" — i.e., multiple phases closing in one dispatch is the designed-for path, and a single
phase per dispatch is what happens specifically when a dispatch's budget cannot stretch to a
second phase. The one hard prohibition in this file — "No fan-out to phase sub-agents" — is
unrelated to this question: it forbids delegating phase execution to child sub-agents, not
closing more than one phase serially within the same dispatch, and this report proposes no
change to it.

**The per-phase overhead is exactly what prevents the already-permitted multi-phase path from
being used.** `general-implementation-agent.md`'s Stage 4D-iii ("Progressive Handoff Update")
instructs: "At the end of each successfully completed phase, write or update a handoff
artifact." This fires unconditionally after every phase close — the one stated exception is "If
this is the last phase and Stage 5 is trivial, the phase-end handoff may be omitted," which
narrows the omission to the final phase only, not to any phase after which the same dispatch
continues straight on. A `grep -rl` across every script under `agent-system/extensions/core/`
for `handoffs/phase-` and `phase-.*-handoff` finds zero production-script consumers — only test
files (`scripts/tests/test-validate-handoff.sh`, `scripts/tests/test-handoff-reader-parity.sh`,
`scripts/tests/test-orchestrate-triage-classify.sh`) reference the pattern at all. The only
documented *reader* of a phase-end handoff is a successor dispatch's own Stage 3 instruction:
"Read the handoff artifact FIRST." When the same agent continues directly into the next phase
within one dispatch (the multi-phase case `phase-closure.md` already intends), there is no
successor to read it — the write is pure overhead in that case.

**What IS mechanically load-bearing for crash recovery**, confirmed by what a resuming dispatch
actually reads and what a script actually parses:
- The phase heading marker (`### Phase N: {name} [STATUS]`) — Stage 2's "Scan phases for first
  incomplete" resume-point logic reads this directly, and `scripts/lib/phase-heading-patterns.sh`
  mechanically parses it elsewhere in the system.
- `progress/phase-{P}-progress.json` — Stage 3.5 creates it and a resuming dispatch reads its
  `objectives`/`deviations`/`handoff_count` fields directly; `progress-file.md`'s own Design
  Principle states its purpose is "Resume point identification" and "Handoff context."
- The phase's closing git commit (and, under context pressure, `git-snapshot.sh --no-revert`'s
  patch/stash/untracked-backup artifacts) — `checkpoint-before-overflow.md` is explicit that the
  commit-or-snapshot step, not the handoff document, is what makes recovery possible on a RED or
  interrupted tree.

The phase-end handoff document is a convenience for a successor *agent's own orientation*, not a
mechanism any script or the resume-point scan depends on. Cutting its production when no
successor will exist (because the current dispatch is continuing) removes no recovery guarantee.

**"Prediction record" and `records/phaseN-logs/` are not reproducible against current core.** A
repository-wide `grep` for `records/phase`, `phaseN`, `phase.*-logs`, and `prediction record`
returns zero matches anywhere in `agent-system/` or `.claude/`. The task directory's own `records/`
subdirectory is documented in `progress-file.md`'s Directory Structure as "Durable, append-only
per-task evidence (e.g. `close-battery-red.jsonl`)" — a single flat directory scoped to the
*task*, not one subdirectory per *phase*. Nothing in the currently-loaded core templates or
contracts instructs an implement dispatch to create a `records/phaseN-logs/` subdirectory or a
"prediction record" file. Either this reflects agent-improvised structure specific to that one
measured run (not a reproducible cost under current guidance), or guidance that has since been
removed; either way there is no current mandate to narrow or remove, so this item is closed with
no action rather than forced into a disposition the evidence does not support.

**The cycle-level cost is derived, not independent.** `scripts/orchestrate-cycle-plan.sh` is a
single 4,654-line script that runs its full admission/routing pass (status refresh, eligibility,
the four defer gates, the self-modification tie-breaker, the identical-dispatch convergence
guard, dispatch-file composition) every time `/orchestrate` advances by one cycle, independent of
how much work the resulting dispatch will do. Under the current single-phase-per-dispatch habit,
one implement cycle maps to one phase; 9 phases plus a research cycle and a plan cycle land close
to the measured 11 cycles. Reducing phase count (the sizing-guidance fix) and letting a dispatch
legitimately close more than one phase (already permitted, blocked today mainly by per-phase
overhead) both shrink cycle count directly, in proportion, with no change needed inside
`orchestrate-cycle-plan.sh` itself.

### Generated/Derived Companion Surfaces

Two of the three files this task's landing target would edit are registered entries in
`agent-system/extensions/core/index-entries.json` (the source-store index `.claude/context/index.json`
is regenerated from on every redeploy):
- `context/workflows/task-breakdown.md` -> entry `path: "workflows/task-breakdown.md"`,
  currently `line_count: 312`.
- `context/contracts/phase-closure.md` -> entry `path: "contracts/phase-closure.md"`.

Editing either file's content changes its line count, which must be reconciled via
`bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write --only
agent-system/extensions/core/context/<path>` (the full repo-root-relative path is required; a
bare `entry.path` is refused with exit 2 — see the memory note recorded for this task). This
generator owns ONLY the `line_count` field per entry; `summary`, `keywords`, `domain`,
`subdomain`, `task_types`, and `commands` on the same entry are hand-authored and are left
untouched by a `--write --only` run — confirmed by reading `generate-context-line-counts.sh`'s
own header comment, which states the script "resolve[s] each entry's source file" only to
recompute `line_count` from `wc -l`.

`agents/planner-agent.md` and `agents/general-implementation-agent.md` are NOT registered in
`index-entries.json` (confirmed: no `"path"` entry under either file's basename in a grep over
the file) — agent definition files are not part of this generated-surface coupling, only
`context/**` documents are. No other coupled generated surface was identified for these three
files.

## Decisions

- Treat the `1-2 hours max` / thematic-grouping phase-sizing language in `planner-agent.md` and
  `task-breakdown.md` as the confirmed root cause of the measured phase-count problem, not a
  merely contributing factor, because it is the *only* instruction governing phase boundaries in
  either file, and it contains no ordering/territory gate at all.
- Treat `phase-closure.md`'s multi-phase-per-dispatch design as already correct and not in need
  of a contract change — the investigation target asked whether the habit is "a hard contract or
  an emergent habit," and the contract text itself answers this directly.
- Do not propose removing or narrowing the progress file, phase heading marker, or git
  checkpoint/commit mechanisms — each is confirmed mechanically load-bearing by what a resuming
  dispatch or script actually reads, satisfying the task's non-goal that no recovery artifact be
  cut.
- Do not propose any change for "prediction record" or `records/phaseN-logs/` — there is no
  current mandate producing either, so there is nothing in this codebase to narrow or remove.
- Do not propose any change to `orchestrate-cycle-plan.sh` under this task — its per-cycle cost
  is real but derived from phase count and dispatch granularity, both addressed elsewhere in this
  report; treating it as a fourth independent target would duplicate the fix.

## Recommendations

- **Tighten phase-sizing guidance in `agents/planner-agent.md` Stage 4 and
  `context/workflows/task-breakdown.md`**: replace the unconditional "each phase/task should be
  1-2 hours max" ceiling and "organize by feature or component" framing with an explicit rule
  that a phase boundary requires a stated ordering constraint (a real dependency edge: a later
  step genuinely cannot start, or cannot be verified, until an earlier one lands) or a stated
  file-territory constraint (non-overlapping ownership needed so two phases can be dispatched
  concurrently in the same wave). Absent either, additional work stays inside the current phase
  even when it is thematically distinct from what came before it. The existing "Dependency
  Analysis" wave-table mechanics in `plan-format.md` and `planner-agent.md` Stage 4 Step 6
  already compute waves from declared `Depends on:` values — this change does not touch that
  mechanism, only the upstream instruction that currently encourages drawing more phase
  boundaries than the mechanism would ever place into separate waves anyway.
  `[CORPUS-UNVERIFIED: specs/*/plans/*.md phased plans / whether tightening this rule would have
  changed the sampled plans' own phase counts, swept only against the two plans named in
  Findings above, not the full plan corpus]`
- **Make `general-implementation-agent.md` Stage 4D-iii's phase-end handoff conditional, not
  unconditional**: fire it only when this dispatch is actually about to end — the current final
  phase, or immediately ahead of a Stage 4C context-pressure stop — rather than after every
  single phase close. When the same agent is continuing directly into the next phase within the
  same dispatch (the multi-phase case `phase-closure.md` already permits), skip the write: there
  is no successor to read it, and the progress file plus phase heading marker already carry the
  mechanically-load-bearing resume state. This is the lever that lets the already-permitted
  multi-phase-dispatch path actually fit more than one phase inside a dispatch's tool-call/token
  budget, since the task description's own measured figures (32-82 tool calls, 186k-294k tokens
  per single-phase dispatch) show the current per-phase overhead already consumes most of a
  dispatch's available budget.
- **No change to `context/contracts/phase-closure.md`** — its multi-phase design is sound as
  written; the blocker was overhead, not contract wording.
- **No change to `orchestrate-cycle-plan.sh`** — its cost is real but falls out proportionally
  once phase count and per-dispatch phase-closing capacity both improve.
- **No action on "prediction record" / `records/phaseN-logs/`** — unreproducible against current
  core templates; nothing to narrow or remove.

## Risks & Mitigations

- **Risk**: tightening the phase-sizing rule could push some genuinely distinct work into one
  oversized phase, raising that phase's own blast radius and pushing it toward a stricter
  Verification Tier. **Mitigation**: the existing per-phase `**Verification Tier**:` mechanism in
  `plan-format.md` already scales the covering check to the phase's actual edit set regardless of
  phase size; a larger phase with low-risk, non-overlapping edits can still justify a cheaper
  tier with a stated `**Tier Justification**:`, so this is not a new risk the sizing change
  introduces, only one the existing tiering mechanism already absorbs.
- **Risk**: making the phase-end handoff conditional could leave a genuinely crash-prone
  multi-phase dispatch without a recovery document if it dies between the conditional checks
  (e.g., crashes mid-phase-3 without ever reaching the "about to end" branch). **Mitigation**:
  this is unchanged from today's exposure — Stage 4C's context-pressure monitoring and
  CHECKPOINT-BEFORE-OVERFLOW already cover the mid-phase crash case independently of 4D-iii; the
  conditional change only removes the *redundant* end-of-phase write that happens when the
  dispatch is healthy and continuing, not any crash-path coverage.
- **Risk**: a planner applying the tightened sizing rule inconsistently (treating "cohesive
  theme" as itself a territory constraint) could reproduce the same over-fragmentation under new
  wording. **Mitigation**: state the rule as an explicit negative — "a thematic or feature-based
  grouping alone is not sufficient grounds for a phase boundary" — rather than only adding a
  positive requirement, so the old habit cannot be satisfied by reinterpretation.

## Context Extension Recommendations

- none

## Appendix

### Search queries used

- `grep -rn -i "phase.sizing\|phase sizing\|phase count\|number of phases\|how many phases"` over
  `agent-system/extensions/core/{context,agents,skills,commands}`
- `grep -n -i "phase"` over `agents/planner-agent.md` and `context/formats/plan-format.md`
- `grep -rln "records/phase\|prediction record\|phaseN-logs"` over the whole repository
  (`agent-system/`, `.claude/`) — zero hits
- `grep -rln "handoffs/phase-\|phase-.*-handoff"` over `scripts/`, `context/`, `agents/`,
  `skills/` — only test files
- `grep -n "\"path\""` over `agent-system/extensions/core/index-entries.json` cross-referenced
  against the three candidate edit targets
- `grep -c "^### Phase"` / `grep -n "^### Phase\|Depends on:"` over
  `specs/808_offload_remote_solve_slowdown_unaccounted/plans/01_reach-solve-variance-campaign.md`
  and `specs/812_cross_task_warm_solving_queue/plans/01_cross-task-warm-solving-queue.md`

### References

- `agent-system/extensions/core/agents/planner-agent.md` (Stage 3-4)
- `agent-system/extensions/core/context/workflows/task-breakdown.md`
- `agent-system/extensions/core/agents/general-implementation-agent.md` (Stage 4, 4D-iii, 4C)
- `agent-system/extensions/core/context/contracts/phase-closure.md`
- `agent-system/extensions/core/context/patterns/checkpoint-before-overflow.md`
- `agent-system/extensions/core/context/formats/progress-file.md`
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`
- `agent-system/extensions/core/scripts/generate-context-line-counts.sh`
- `agent-system/extensions/core/index-entries.json`
