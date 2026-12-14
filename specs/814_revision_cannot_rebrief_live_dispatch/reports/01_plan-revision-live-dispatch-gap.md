# Research Report: Task #814

**Task**: 814 - Revision cannot re-brief a live dispatch
**Started**: 2026-12-14T02:44:35Z
**Completed**: 2026-12-14T03:10:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/agents/reviser-agent.md`, `commands/revise.md`,
  `skills/skill-reviser/SKILL.md`, `context/patterns/plan-revision-notification.md`,
  `context/contracts/dispatch-freshness-precheck.md`, `scripts/orchestrate-cycle-postflight.sh`,
  `scripts/git-commit-phase.sh`, `agents/general-implementation-agent.md`,
  `scripts/task-lock.sh`, `scripts/orchestrate-build-aux-dispatch.sh`,
  `scripts/orchestrate-cycle-plan.sh`, `context/reference/artifact-numbering-and-versioning.md`
- No web search was needed; this is a closed-system defect fully explained by code already on disk.
**Artifacts**:
- This report: `specs/814_revision_cannot_rebrief_live_dispatch/reports/01_plan-revision-live-dispatch-gap.md`
**Standards**: report-format.md, source-store-deploy-boundary.md, no-task-references-in-deliverables.md, no-record-versioning-in-deliverables.md

## Executive Summary

- A mitigation for this exact hazard class already exists (`.plan-revised.json` sentinel +
  per-phase pre-edit re-read, see `context/patterns/plan-revision-notification.md`) and already
  covers a revision landing cleanly between two phases. The gap the task description measured is
  narrower and more specific than "no mechanism exists": the existing re-read fires once, at the
  first edit of a phase, and never again inside that phase — a revision landing **mid-phase**
  (after that one check already passed) is invisible until the next phase boundary, which may
  never arrive before the live dispatch finishes the current phase.
- A second, independent gap is more serious: `general-implementation-agent`'s own
  "Commit-Per-Green-Substep Mandate" means each sub-step's work is **already committed to git**
  (via `scripts/git-commit-phase.sh`) before the dispatch ever returns and before
  `orchestrate-cycle-postflight.sh` runs. A check placed only at postflight (after the dispatch
  returns) is a detector, not a preventer, for work landed this way — it can flag the commit
  after the fact but cannot stop it from having landed.
- `scripts/git-commit-phase.sh` already has the right shape for a stronger, mechanized check: it
  runs a "Phase-Commit Containment Self-Check" against `specs/state.json`'s declared
  `file_scope` on every commit, fails open on missing/malformed state, and warns + records a
  non-fatal issue rather than hard-refusing. The exact same pattern — read
  `specs/state.json`'s **currently linked plan artifact** (`artifacts[] | select(.type=="plan")`,
  which is a same-type-superseded, single-pointer field per `state-management.md`) and compare
  it against the `--plan-path` value the caller already passes on every commit — would detect a
  revision landing mid-phase at the one place sub-step work actually lands, not only at the end
  of the whole dispatch.
- Both the user-invoked `/revise N` path and the orchestrator's own `plan-revision` aux-row path
  create a **new plan file** with an incremented round number on every revision (confirmed in
  `skill-reviser/SKILL.md` Stage 3a and `reviser-agent.md`'s artifact-numbering rule) — the
  revised plan is never written in place under the old file's path. This makes a plan-path
  string comparison a reliable, cheap identity check: a dispatch's baked-in `plan_path` and
  `specs/state.json`'s current plan-artifact path are byte-identical if and only if no revision
  has landed since the dispatch was built.
- The existing `dispatch_seq` superseded-seq guard (`dispatch-freshness-precheck.md`) is a
  sibling of, not a substitute for, what this task needs: a plan revision never advances
  `dispatch_seq` (confirmed: no `next_artifact_number`/`dispatch_seq` coupling anywhere in
  `orchestrate-build-aux-dispatch.sh`'s plan-revision arm), so the counter-keyed check at Stage 0
  of every dispatch structurally cannot fire on a plan-only revision. A plan-identity check is a
  genuinely new axis, not a variant of the existing seq axis.
- `/revise N`'s own `task-lock.sh acquire-retry` call, and `orchestrate-cycle-plan.sh`'s
  `task-lock.sh acquire` held across a whole cycle, together make it unlikely that a *separate,
  standalone* `/revise` invocation can race a live dispatch undetected for very long (the lock
  would make it wait) — the far more plausible mechanism for the measured case is the
  **already-documented** co-dispatch of a `plan-revision` aux row alongside the `implement` row
  inside the same orchestrator session/cycle, which `plan-revision-notification.md` states
  explicitly has **no mutual exclusion** against the implement row for the same task. This
  reframes decision #1 in the task description: "refuse while live" is not a fresh policy choice
  but a reversal of an existing, deliberate decision (no mutual exclusion between a
  `plan-revision` aux row and a same-task `implement` row) that was made when the sentinel
  pattern was built.

## Context & Scope

Researched: why the existing plan-revision-awareness mechanism (sentinel + per-phase re-read +
dispatch_seq superseded-seq guard) does not prevent the measured failure, what mechanical hook
points already exist that a stronger check could reuse without new plumbing, and what the
concrete trade-offs are for the three open decisions the task description poses (refuse vs.
invalidate; where to place the invalidation check; what happens to already-landed work). This is
a research round only — no code was changed. The task names `agent-system/extensions/core/**` as
the edit target for any follow-on implementation; this round only read files there plus the
corresponding deployed mirror under `.claude/**` (read-only, to confirm current deployment
parity was not relevant to the research question).

## Findings

### Codebase Patterns

**The sentinel + per-phase re-read already exists and is correctly scoped to a different part of
the hazard.** `context/patterns/plan-revision-notification.md` documents, in full:
- **Writer**: `reviser-agent` unconditionally writes `{task_dir}/.plan-revised.json`
  (`revised_at`, `dispatch_seq`, `reason`, `plan_path`, `summary`) after writing a revised plan —
  wired at `reviser-agent.md` Stage 5c and inside `orchestrate-build-aux-dispatch.sh`'s
  `plan-revision` prompt arm (both branches share one prompt clause, line ~249).
- **Reader**: `general-implementation-agent` and `lean-implementation-agent` re-read "that
  phase's own section of the plan file" and check the sentinel for a freshness hit
  (`revised_at >= dispatch_start_ts`) **immediately before writing the first edit of a phase** —
  deliberately once per phase, not a full-plan re-read and not a per-sub-step check.
- The pattern's own "Which remedy carries which guarantee" section states the design honestly:
  the re-read is the correctness guarantee for a tear landing *before* any sentinel exists; the
  sentinel is only the awareness/latency layer. Neither claims mid-phase coverage.

This is exactly the measured gap. The task description's lean4 case had the implement dispatch
already *inside* phase 6 (its third task) when both revisions landed — the one phase-boundary
check for phase 6 had already fired and passed (against plan `01`, before either revision), and
nothing re-arms it until phase 7's boundary, which the task never reached before the stale work
continued.

**Work lands in git before the dispatch returns, not only at postflight.**
`git-workflow.md`'s "Commit-Per-Green-Substep Mandate": "Every verified-green sub-step is
committed as it happens — this is a mandate, not an optional-when-convenient practice." Both the
per-objective and per-phase-closing commit call sites in `general-implementation-agent.md` go
through `scripts/git-commit-phase.sh`, during the dispatch's own run. `orchestrate-cycle-postflight.sh`
only runs after the dispatch has already returned — by which point every sub-step commit from a
long-running phase (the observed "local control sweep," a build/solve step that can run for a
long time) is already in git history. A check that exists *only* at
`orchestrate-cycle-postflight.sh` is therefore a late detector for this specific failure mode,
not a preventer — consistent with the task's own decision #3 framing ("a revision landing
mid-phase will not be free").

**`git-commit-phase.sh` already has the exact shape needed for a mechanized, per-commit check.**
Its header documents the "PRECEDENT FOR MECHANIZING OVER INSTRUCTING" principle directly: a
check that used to be agent prose (remember to verify X before committing) was moved inside the
one script every phase-commit call site must already invoke, and its fire rate went from
unreliable to 16/16. It already runs a structurally identical "Phase-Commit Containment
Self-Check": read the task's declared `file_scope` from `specs/state.json`, compare each
candidate commit path against it, drop-and-warn (never hard-refuse) on a mismatch, record a
non-fatal `issue-record.sh` entry, and fail OPEN on any missing/malformed/unreadable state. The
script already receives `--plan-path PATH` on every call (both per-objective and
per-phase-closing commits, per `general-implementation-agent.md` lines ~1090-1091) — this is the
dispatch's own baked-in `plan_path` from its Stage 1 delegation context, never re-derived mid-run.

**`specs/state.json`'s plan artifact link is a single, same-type-superseded pointer, not an
accumulating list.** `state-management.md`'s "Artifacts Are Append-Only (With Same-Type
Supersession)" section: every current writer removes all existing entries of an incoming
artifact's `type` before adding the new one. For `type: "plan"` this means exactly one entry
exists at any time, and its `.path` is unambiguously "the currently linked plan" — the same value
`commands/revise.md`'s own "Previous: / New:" output narrates to the user as a plan revision's
before/after. This is the exact value a per-commit or per-postflight check would compare against.

**Both revision call sites create a new file with an incremented round number; neither rewrites
the old plan path in place.** `skill-reviser/SKILL.md` Stage 3a: "Revision uses the current
counter directly... each revision is a new planning attempt that advances the sequence" and
increments `next_artifact_number` in its own postflight. `orchestrate-build-aux-dispatch.sh`'s
`plan-revision` arm dispatches `reviser-agent` with the identical full contract (no separate,
in-place-rewrite code path was found for the aux row) — the orchestrator-composed prompt text
differs (what to revise for), not the artifact-numbering mechanism. This resolved one apparent
inconsistency in `reviser-agent.md`'s own Stage 5a text ("the revised plan replaces the previous
plan (new file, same round number)") — read in context, that sentence is about never deleting a
prior version, not about reusing the old round number; the round number genuinely advances on
every revision this round of research could find. `context/reference/artifact-numbering-and-versioning.md`
confirms this independently for the general case ("Previous plan versions are preserved for
history (never deleted on revision)"). **Consequence**: a dispatch's own baked-in `plan_path` and
`specs/state.json`'s current plan-artifact path will differ, as plain strings, if and only if a
revision has landed since the dispatch's `plan_path` was resolved — a cheap, reliable identity
check with no new state to introduce.

**The `dispatch_seq` superseded-seq guard is a documented sibling, not an overlapping
mechanism.** `dispatch-freshness-precheck.md`'s own "Defect This Closes" section is explicit:
freshness there is keyed on the live `dispatch_seq_counter` strictly exceeding a dispatch's own
seq, or the task's persisted status going terminal. Neither condition is touched by a plan
revision: no script in `orchestrate-build-aux-dispatch.sh`'s `plan-revision` arm, nor
`reviser-agent.md`, mints or advances a `dispatch_seq`. The precheck itself is also structurally
unable to help here even if it were somehow triggered mid-revision: it runs once, at a dispatch's
own Stage 0, before that dispatch's own early-metadata write — an *already-running* dispatch
never re-invokes it.

**No mutual exclusion exists today between a `plan-revision` aux row and the same task's
`implement` row.** `plan-revision-notification.md`'s own "## The hazard" section states this
directly: "mutual exclusion is asserted between aux *kinds* (`drift-inspection` vs.
`divergence-audit`), never between an aux row and the implement row for the same task." Given
`orchestrate-cycle-plan.sh` holds `task-lock.sh acquire` for the whole cycle and `/revise N`
itself calls `task-lock.sh acquire-retry` (which would contend with, not silently bypass, a
held lock from a live cycle for the same task), the most plausible mechanism for the measured
case is this already-permitted co-dispatch inside one orchestrator session/cycle structure —
not an entirely separate, lock-evading `/revise` invocation. This was not independently
re-verified against the external repository named in the task's `ORIGIN` line (out of scope for
a codebase-only research round over this repository's own source store), so it is reported as
the best-supported mechanism given the code read, not a confirmed external fact.

### Generated/Derived Companion Surfaces

None identified. The likely edit targets (`git-commit-phase.sh`, `reviser-agent.md`,
`commands/revise.md`, `orchestrate-cycle-postflight.sh`, their deployed `.claude/**` mirrors) are
themselves the source-store files, not generated from some other input; the deployed mirror is
regenerated by `deploy-headless.sh` from the source store, which is the existing, already-known
source/deploy boundary (`rules/source-store-deploy-boundary.md`) rather than a new coupling this
task's edits would discover.

## Decisions

- **Decision needed, not made in this round (task description item 1 — refuse vs. invalidate)**:
  research found no evidence that "refuse" is currently implemented or was ever the deliberate
  choice for the `plan-revision` aux-row path — the opposite was found: `plan-revision-notification.md`
  explicitly documents proceeding (co-dispatch, no mutual exclusion) as the existing design.
  Choosing "refuse" for that path is therefore a reversal of a documented decision, not a
  greenfield choice, and should be weighed against the stated reason that design was chosen
  (plan drift/blocker correction usefully happening *while* a long-running implement dispatch is
  still mid-flight). For the separate `/revise N` command path, no live-dispatch awareness exists
  at all today (only the generic task-lock contention, which blocks on an already-held lock
  rather than consulting dispatch liveness as a deliberate signal) — "refuse" there would be new
  behavior, not a reversal.
- **Decision needed, not made in this round (task description item 2 — what makes invalidation
  effective)**: research narrows this to the commit-time check rather than the postflight-only
  check, because of the Commit-Per-Green-Substep finding above — a postflight-only check cannot
  prevent a sub-step commit that already landed during the dispatch's own run. The precise
  placement (inside `git-commit-phase.sh` itself, mirroring its existing Containment Self-Check;
  or as a new, separate pre-commit check called by the same agents at the same call sites) is a
  plan-phase design choice, not resolved here.
- **Decision needed, not made in this round (task description item 3 — disposition of
  already-landed work)**: research found no existing precedent in this codebase for retracting or
  annotating a git commit made against a superseded plan (the closest analog,
  `orchestrate-retract-blocked-phase.sh`, retracts a `[BLOCKED]` phase heading, not a commit, and
  is unrelated to plan supersession). Whether a detected-after-the-fact stale commit should be
  left as-is with a recorded issue, reverted, or require a follow-up phase re-doing the affected
  work is an open design question for the plan phase.

## Recommendations

- Treat the mid-phase gap as the primary target: extend `scripts/git-commit-phase.sh`'s existing
  Containment Self-Check pattern with a parallel "Plan Linkage Self-Check" that compares the
  caller's `--plan-path` argument (already passed on every commit call site) against
  `specs/state.json`'s current `type: "plan"` artifact path for the same task, using the same
  fail-open-on-missing-or-malformed-state posture the Containment check already uses. This reuses
  an established, tested mechanism rather than introducing a second, differently-shaped check.
- Independently of the commit-time check, extend the per-phase sentinel re-read
  (`plan-revision-notification.md`'s Reader obligation) from "once, before the first edit of a
  phase" to "before each sub-step's own commit" in `general-implementation-agent.md` and
  `lean-implementation-agent.md` — this closes the mid-phase blind spot at the agent-prose layer
  as a cheap complement to the mechanized commit-time check, not a replacement for it (agent
  prose alone was already shown, by this same pattern's own motivating incident, to be
  unreliable without mechanization backing it).
  This recommendation proposes narrowing an existing mechanical rule (the once-per-phase
  re-read) to a tighter grain; its soundness was checked directly against the two call sites that
  currently carry the obligation (`general-implementation-agent.md`'s Stage 4,
  `lean-implementation-agent.md`'s "Before Starting a Phase" section) rather than deferred, and
  both already call a commit helper once per sub-step, so attaching the check there adds no new
  call site.
- Do not attempt to make the `dispatch_seq` counter carry this signal (e.g. by advancing it on
  revision): the counter-based precheck is read only once, at a dispatch's own Stage 0, so
  advancing it after a dispatch has already started cannot reach that dispatch at all. This
  candidate from the task description's item 2 is not viable as stated; the commit/postflight
  verification candidate is the one with a real mechanism to attach to.
- Resolve decision #1 explicitly and record the rationale in the implementation plan, since it
  reverses `plan-revision-notification.md`'s documented no-mutual-exclusion choice if "refuse" is
  selected for the aux-row path — a silent reversal would leave two contradictory canonical
  documents in the tree.

## Risks & Mitigations

- **Risk**: a commit-time refusal (hard-blocking the commit outright) could strand a dispatch
  mid-phase with no path to make progress, trading a correctness bug for an availability one.
  **Mitigation**: mirror the Containment Self-Check's own posture (warn + record + either drop
  the affected paths or force a `partial`/`blocked` return with a clear remediation pointer)
  rather than a bare non-zero exit with no recovery story, consistent with
  `git-commit-phase.sh`'s own stated "never refuse the whole commit over this" design philosophy
  for its sibling check.
- **Risk**: fail-open-on-missing-state (needed for safety against a malformed or legacy
  `state.json`) means a sufficiently broken state file defeats the new check silently, the same
  known and accepted limitation the existing Containment Self-Check already carries. **Mitigation**:
  none beyond what is already accepted for the sibling check; worth stating explicitly in the
  plan so it is a recorded trade-off, not a rediscovered one.
- **Risk**: scope creep into redesigning `plan-revision-notification.md`'s sentinel mechanism
  wholesale, when the measured gap is narrowly the per-phase-boundary granularity.
  **Mitigation**: the plan phase should treat the sentinel/reread pattern as correct and
  unchanged in its design, and scope edits to (a) the new commit-time Plan Linkage Self-Check and
  (b) tightening the reread's trigger granularity — not a rewrite of the writer side
  (`reviser-agent.md` Stage 5c), which already behaves correctly for both call paths.

## Context Extension Recommendations

- **Topic**: Plan Linkage Self-Check (the recommended new mechanism above) has no home yet in
  `context/patterns/` or `context/contracts/`.
- **Gap**: `plan-revision-notification.md` documents the sentinel/reread pattern in full but
  explicitly scopes itself to that one mechanism; there is nowhere that documents a commit-time
  plan-identity check once it exists.
- **Recommendation**: once implemented, add a short section to
  `context/patterns/plan-revision-notification.md` itself (e.g. "Which remedy carries which
  guarantee" already exists as the natural place to extend) describing the new commit-time check
  as a third guarantee layer, rather than creating a wholly separate pattern file — the hazard is
  the same one this file already owns.

## Appendix

- Search queries used: `grep -rl "invalidate_superseded_inflight_dispatch|superseded-seq|SUPERSEDED"`,
  `grep -rn "dispatch_seq" scripts/orchestrate-cycle-postflight.sh`,
  `grep -n "plan_path|plans/" scripts/git-commit-phase.sh scripts/git-commit-scoped.sh`,
  `grep -rln "plan identity|plan version|plan_version|linked plan|stale plan"`.
- References: `agent-system/extensions/core/context/patterns/plan-revision-notification.md`,
  `agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md`,
  `agent-system/extensions/core/scripts/git-commit-phase.sh`,
  `agent-system/extensions/core/agents/reviser-agent.md`,
  `agent-system/extensions/core/commands/revise.md`,
  `agent-system/extensions/core/skills/skill-reviser/SKILL.md`,
  `agent-system/extensions/core/scripts/orchestrate-build-aux-dispatch.sh`,
  `agent-system/extensions/core/scripts/task-lock.sh`,
  `agent-system/extensions/core/context/reference/artifact-numbering-and-versioning.md`,
  `.claude/rules/state-management.md`.
