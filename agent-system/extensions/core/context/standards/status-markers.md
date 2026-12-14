# Status Markers Convention

**Status**: Active  
**Created**: 2026-01-05  
**Purpose**: Single source of truth for status markers across TODO.md and state.json

---

## Overview

This document defines the complete set of status markers used throughout this agent system for tracking task and phase progress. It serves as the authoritative reference for:

- **Status Marker Definitions**: All valid status markers and their meanings
- **TODO.md Format**: How markers appear in TODO.md task entries
- **state.json Format**: How status values appear in state.json
- **Valid Transitions**: Which status changes are allowed
- **Command Mappings**: Which commands trigger which status changes

### Single source

The task-level status enum itself has exactly one machine-readable pair of anchors:
`context/schemas/state-schema.json`'s `definitions.taskStatus.enum` and the sourced shell library
`scripts/lib/status-vocabulary.sh` (kept byte-equal by `scripts/tests/test-status-vocabulary.sh`'s
drift assertion). This document is the authoritative **human-readable gloss** over that pair --
prose explaining meaning, transitions, and required fields -- not an independent third source. If
this document and the schema/library ever disagree, the schema/library wins.

---

## Status Marker Definitions

### Standard Status Markers

#### `[NOT STARTED]`
**TODO.md Format**: `- **Status**: [NOT STARTED]`  
**state.json Value**: `"status": "not_started"`  
**Meaning**: Task or phase has not yet begun.

**Valid Transitions**: Any command (research, plan, implement, revise) can run from this status.

#### `[RESEARCHING]`
**TODO.md Format**: `- **Status**: [RESEARCHING]`  
**state.json Value**: `"status": "researching"`  
**Meaning**: Research is actively underway.

**Valid Transitions**: Non-terminal; any command can run. Normally completes to `[RESEARCHED]`.

**Timestamps**: Always include `- **Researched**: YYYY-MM-DD` when started

**Two producers**: `preflight:research` (an ordinary research dispatch — `/orchestrate`'s own
research-first default for a `not_started` task, or its own `--research` forcing it) is the
original producer. Under `/orchestrate`'s `--fast`-only escape hatch
(see "The Effort-Conditional Default with a `--fast` Escape Hatch" below), this resting state
also has a SECOND producer: `postflight:needs_research`, written when a planner declines to plan
and returns a `needs_research` verdict. Both producers resolve to the identical `researching`
resting state — the second reuses it rather than minting a new one — so the state itself carries
no signal about which producer wrote it; consult the task's `research_questions` field
(non-empty only on the `needs_research` path) or the dispatch history to tell them apart.

#### `[RESEARCHED]`
**TODO.md Format**: `- **Status**: [RESEARCHED]`  
**state.json Value**: `"status": "researched"`  
**Meaning**: Research completed, deliverables created.

**Valid Transitions**: Any command (research, plan, implement, revise) can run from this status.

**Required Artifacts**: Research report linked in TODO.md

#### `[PLANNING]`
**TODO.md Format**: `- **Status**: [PLANNING]`  
**state.json Value**: `"status": "planning"`  
**Meaning**: Implementation plan is being created.

**Valid Transitions**: Non-terminal; any command can run. Normally completes to `[PLANNED]`.

**Timestamps**: Always include `- **Planned**: YYYY-MM-DD` when started

#### `[PLANNED]`
**TODO.md Format**: `- **Status**: [PLANNED]`  
**state.json Value**: `"status": "planned"`  
**Meaning**: Implementation plan completed, ready for implementation.

**Valid Transitions**: Any command (research, plan, implement, revise) can run from this status.

**Required Artifacts**: Implementation plan linked in TODO.md

> **Removal note**: the two intermediate plan-revision markers formerly documented here -- an
> in-progress marker (state.json value ending "-ing") and its completion counterpart (state.json
> value ending "-ed") -- were deleted from this document (and are not members of the closed enum
> in `state-schema.json` / `status-vocabulary.sh`) as dead vocabulary, not merely
> under-documented. Three independent pieces of evidence: `update-task-status.sh`'s
> `map_status()` has no case for the `/revise` target, so both values are unreachable through the
> one canonical status writer; `state-management-schema.md` never mentioned them; and
> `skill-reviser/SKILL.md` explicitly documents skipping the intermediate status by design ("No
> intermediate status update is needed mid-revision. The task transitions directly to 'planned'
> on success (via postflight). Skip preflight status update."). `/revise` remains a real command
> -- only the two intermediate status VALUES were removed, not the command itself. Do not
> silently reintroduce these values without re-reading `skill-reviser/SKILL.md`'s documented
> decision.

#### `[IMPLEMENTING]`
**TODO.md Format**: `- **Status**: [IMPLEMENTING]`  
**state.json Value**: `"status": "implementing"`  
**Meaning**: Implementation work is actively underway.

**Valid Transitions**: Non-terminal; any command can run. Normally completes to `[COMPLETED]` or `[PARTIAL]`.

**Timestamps**: Always include `- **Implemented**: YYYY-MM-DD` when started

#### `[PR READY]`
**TODO.md Format**: `- **Status**: [PR READY]`  
**state.json Value**: `"status": "pr_ready"`  
**Meaning**: `task_type == "pr"` only. Implementation complete; the PR is awaiting a
user-invoked `/slice` to submit it. This is a `task_type == "pr"`-only resting state — see the
"Target Arguments vs. Resting States" subsection below for what happens when `pr_ready` is passed
as a script argument for other task types.

**Valid Transitions**: To `[COMPLETED]` after `/slice` submits the PR; back to `[IMPLEMENTING]` if
PR review finds issues (re-dispatch).

**Confirmed unaffected by the consent-gated push mechanism** (`rules/pr-prohibition.md`'s
`/please` exception, `hooks/guard-git-push.sh`): a successfully granted-and-consumed push does
NOT change when or whether a task reaches `[PR READY]` — that marker is `task_type == "pr"`-only
and governs PR *submission* readiness, a separate concern from whether any individual `git push`
happened to be authorized along the way. A non-`pr` task that used `/please` to push mid-task
still terminates at `[COMPLETED]` exactly as before; it never passes through `[PR READY]`.

#### `[COMPLETED]`
**TODO.md Format**: `- **Status**: [COMPLETED]`  
**state.json Value**: `"status": "completed"`  
**Meaning**: Task is finished successfully.

**Valid Transitions**: Terminal state, with two sanctioned exceptions.

1. A postflight-synthesized demotion to `[PARTIAL]` when that same dispatch window's per-cycle
   scoped commit demonstrably did not land (`git-commit-scoped.sh` exit 2, 3, 4, or 5 at
   `orchestrate-cycle-postflight.sh`'s WORK (i) commit call site). The demotion carries a named
   handoff blocker and flips that cycle's verdict to `defer`, so the next cycle routes the task
   to `needs_human` rather than treating it as finished with its deliverable changes still
   uncommitted on disk. A landed-commit exit code (6 or 7) and every other outcome leave
   `[COMPLETED]` untouched. See `context/standards/git-staging-scope.md`'s exit-code table for
   what each commit exit code means.
2. A close-battery-synthesized demotion to `[PARTIAL]` when a task is the ATTRIBUTED CAUSE of a
   red once-per-invocation close battery (Move 4's batch gate stage,
   `context/contracts/batch-gate-stage.md`). Gated on a four-way conjunction, enforced by
   `scripts/orchestrate-close-status-bind.sh`: `batch_gate.gate_exit_code` nonzero, that task's
   own attributed finding set non-empty (i.e. the task is present in
   `batch_gate.close_red_roster`), the invocation is not `--dry-run`, and the task is present in
   this invocation's `completed_tasks`. The demotion names the close battery and the attributed
   findings as its reason, following the same shape as exception 1 above rather than inventing a
   new status value or a new writer. A task implicated only through the batch-level
   `unattributed` set, or whose own attribution is empty, is NEVER demoted by this exception —
   every other outcome leaves `[COMPLETED]` untouched. **Rejected alternative**: holding every
   implicated task's completion open pending a green close, rejected because it couples one
   task's completion to unrelated siblings' files under concurrency — the same attribution hazard
   `context/contracts/batch-gate-stage.md`'s Single-Capture Distinction section already argues
   against on a different axis. See that file's "Red-Close Per-Task Record" section for the
   record this demotion reads and `scripts/orchestrate-close-status-bind.sh`'s own header for the
   full gate.

**Required Information**:
- `- **Completed**: YYYY-MM-DD` timestamp
- Do not add emojis; rely on status marker and text alone

**Skeleton-plan terminus**: a strategic-sorry skeleton plan (the final implement handoff carries
`skeleton: true` — see `handoff-schema.md`'s `skeleton` field) reaches `[COMPLETED]` through this
same ordinary completion-claim gate as any other task, exactly like a plain `[COMPLETED]`
transition — never through `[PR READY]`. Its strategic `sorry_inventory[]` entries are not
auto-filed as tasks; instead `orchestrate-cycle-postflight.sh` surfaces each one in the cycle's
stderr report, appends a "Skeleton follow-ups" block to the task's `completion_summary`, and
records the entries on the task's `skeleton_follow_ups` array in state.json (append-only — see
`context/reference/state-management-schema.md`'s "Skeleton Follow-Ups Field" subsection). The
human files any follow-up with `/task`.

#### `[PARTIAL]`
**TODO.md Format**: `- **Status**: [PARTIAL]`  
**state.json Value**: `"status": "partial"`  
**Meaning**: Implementation partially completed (can resume).

**Valid Transitions**: Any command (research, plan, implement, revise) can run from this status.

#### `[BLOCKED]`
**TODO.md Format**: `- **Status**: [BLOCKED]`  
**state.json Value**: `"status": "blocked"`  
**Meaning**: Task is blocked by dependencies or issues.

**Valid Transitions**: Any command (research, plan, implement, revise) can run from this status.

**Required Information**:
- `- **Blocked**: YYYY-MM-DD` timestamp
- `- **Blocking Reason**: {reason}` or `- **Blocked by**: {dependency}`

**Structured Cause (`blocked_cause`, optional)**: a machine-branchable companion to the
free-text reason above, present only when `status == "blocked"` was written by one of the four
durable orchestration-failure charge sites — see
`docs/architecture/task-status-model.md`'s "A Durable Status for a Genuine Orchestration
Failure" section for the full account. An object carrying a closed `kind` enum (`needs_human`,
`offschema_failed_blocked`, `max_infra_failures`, `failed`) plus a required, non-empty free-text
`detail` — never bare prose alone. `scripts/validate-state.sh` refuses an orphaned cause (present
while `status != "blocked"`), an off-enum `kind`, or an empty `detail`. The `kind` enum
deliberately excludes the re-derivable dependency-edge cause — see `[DEPENDENCY-GATED]` /
"Derived BLOCKED" below — since that cause is recomputed fresh from the live graph every cycle
and must never be written durably. Written via
`update-task-status.sh postflight <N> blocked --blocked-cause-kind=<kind>
--blocked-cause-detail=<text>`, idempotently (a charge site writes it only once per task per
session, never re-stamping an already-recorded cause).

#### Dependency-Gated `[BLOCKED]` (a derivation, never a stored status)

Distinct from the stored `[BLOCKED]` value just above: a task whose `dependencies[]` names a
predecessor that has not reached a discharging disposition renders `[BLOCKED]` in TODO.md and in
`/orchestrate`'s own per-cycle output, computed fresh every time from the live dependency graph —
`state.json`'s own `status` field is never touched by this rendering, and there is no reconciler
that can fall out of sync. The marker is produced by overriding the rendered marker at the print
site, never by passing a synthetic value through the status-to-marker formatter (which has no
fallback branch and refuses on anything outside the closed enum). See
`docs/architecture/task-status-model.md`'s "Dependency-Gated BLOCKED" section for the shared
predicate both readers consult, and for why the rendering clears itself automatically the moment
the holding predecessor's disposition changes.

#### `[HOLD]`
**TODO.md Format**: `- **Status**: [HOLD]`
**state.json Value**: `"status": "hold"`
**Meaning**: An operator has deliberately PAUSED the task. `[HOLD]` is non-terminal — the task is
not finished, abandoned, or archival-eligible — **yet non-dispatchable**: the property no other
marker on this page has. `[BLOCKED]`'s own "Valid Transitions" line above states plainly that
"any command (research, plan, implement, revise) can run from this status" — a later
`/orchestrate` run resumes a blocked task anyway. `[HOLD]` is the deliberate exception: it is
excluded from `/orchestrate`'s default status-derived dispatch and from single-command gate-in
(research, plan, and implement dispatches) until a human lifts it. `/revise` remains exempt from the
hold guard (skill-reviser's documented contract is "no status-based ABORT rules"), identical to
its exemption from the terminal-status guard above.

**Valid Transitions**: Set via `preflight:hold` from ANY non-terminal status (never from
`[HOLD]` itself as a resting-state transition, though re-issuing `preflight:hold` on an
already-held task is supported — it updates `hold_reason` in place without disturbing the
recorded `prior_status`). Lifted via `preflight:unhold`, which restores the EXACT `prior_status`
recorded at hold time. No other command may move a task off `[HOLD]` — see "Forcing-Flag
Override" and "One-Acceptance Admission" below for the two deliberate exceptions that admit a
held task for one dispatch without lifting the hold, and "Machine-Liftable Carve-Out" immediately
below for the one other exception, narrowly scoped to a `hold_until_condition`-bearing hold.

**One-Acceptance Admission (the ordinary path, no forcing flag required)**: resuming a held task
costs the operator at most one interactive acceptance. Encountering a held, unforced task during
`/orchestrate`'s own admission pass pushes one batched `AskUserQuestion` entry — naming the task,
its `hold_reason`, and the phase an admission would run (derived from the recorded `prior_status`)
— with options "Admit for one dispatch" / "Keep held", recommended "Keep held". Answering "Admit"
calls `scripts/orchestrate-admit-held-task.sh`, which writes ONLY
`force_phases_remaining[<task>]` on the current invocation's own multi-task state file — never
`status`, never `hold_until_condition`, and never `forced_round_seeded` (that field's seeding
semantics are reserved for the CLI `--force-phases` path; leaving it untouched is what makes this
admission revert to ordinary hold routing the instant the seeded phase is consumed, with no
further bookkeeping). The question is asked and answered within the SAME `/orchestrate` loop
cycle body that decides whether to continue to another cycle, so the seeded phase is actually
dispatched within the same invocation. See `docs/architecture/task-status-model.md`'s Hold
Liftability section for the full mechanism, including why a held task must be ADMITTED into the
batch (not filtered out) for this path to ever be reached at all.

**Machine-Liftable Carve-Out (narrow, additive)**: a hold carrying `hold_until_condition` (set
by an accepted `hold_until` route verdict — see `context/contracts/route-verdict.md`) is lifted
automatically by `scripts/orchestrate-cycle-plan.sh`'s `evaluate_hold_until_conditions()` once
its condition is met, with no human action. This is the one case in which `[HOLD]` is
machine-liftable. A bare operator hold — `preflight:hold` with no `hold_until_condition` — is
untouched by that evaluator and stays human-lift-only exactly as described above; the carve-out
never widens to a hold that carries no such condition.

**Required Information** — unlike `[BLOCKED]`'s "Blocking Reason" above, which is TODO.md prose
only (no corresponding state.json field exists anywhere in this codebase), all three of these are
**machine-checked schema fields** (`context/schemas/state-schema.json`'s
`definitions.projectEntry.properties`, enforced by `scripts/validate-state.sh`):
- `hold_reason` — why the task is held (state.json field; required when status is `hold`)
- `- **Held**: YYYY-MM-DD` — the TODO.md rendering of `held_at`, the date the hold was set
  (rendered by `scripts/generate-todo.sh` from the `held_at` state.json field)
- `prior_status` — the status the task RETURNS TO when the hold lifts. This is what makes a hold
  **reversible** rather than a one-way pause: `preflight:unhold` reads this field, validates it
  against the closed status enum, and writes it back as the resting state. A hold with a missing
  or off-enum `prior_status` fails the lift loudly (`update-task-status.sh`'s `preflight:unhold`
  preamble) rather than falling back to `not_started` or any other default.

**Forcing-Flag Override (decision record)**: an explicit `/orchestrate N
--research|--plan|--implement` CAN admit a held task for **exactly one dispatch**, and the hold
status is PRESERVED afterward (`status` stays `"hold"`; only `hold_reason`/`held_at`/
`prior_status` would ever change, and only via `preflight:hold`/`preflight:unhold`, never as a
side effect of the forced dispatch itself). The rationale, recorded here rather than re-litigated
elsewhere: a human typing an explicit forcing flag at the command line **is** the human lifting
the hold for one dispatch, without needing a separate `unhold` round-trip. This reuses the
EXISTING `task_has_forced_phase()` predicate and `effective_group` precedence in
`orchestrate-cycle-plan.sh` — both already resolve a forced phase before `triage_group[$t]` is
even consulted, so no second override mechanism was minted. **This admission is honored
end-to-end**: the consumption-time dispatch-freshness precheck's own status axis narrows the
`hold` case (rather than bucketing it with the three genuinely terminal statuses) to read FRESH
only when the current dispatch's own sequence number matches a recorded, force-flagged pending
dispatch, failing closed on anything else — a held task reached without this exact signal still
reads SUPERSEDED, so ordinary routing can never reach it by accident. `scripts/command-gate-in.sh`
deliberately has NO such override: that gate serves one bare research, plan, or
implement dispatch with no forcing-flag plumbing of its own, so a held task simply ABORTs there
until lifted, or until routed through `/orchestrate`'s forcing-flag path instead. **Residue note
(recorded, not restructured here)**: `command-gate-in.sh` is sourced by `/revise` alone today
(see `context/patterns/task-lock.md`'s residue note on the same "SIX command files" count); a
bare single-command research/plan/implement call this paragraph describes as hitting that gate
may therefore be unreachable in practice. Re-verifying this is a restructure beyond this record's
per-site reword scope; flagged as a named follow-up. The actual
mechanism that keeps `status == "hold"` across a forced live dispatch is NOT the rank-based
`monotonic-max` clamp (`skill-base.sh`/`orchestrate-cycle-plan.sh`) — `hold` is deliberately
UNRANKED in `scripts/lib/status-vocabulary.sh`'s `STATUS_VOCABULARY_LIFECYCLE_RANK`, so that
clamp alone would let an ordinary forced write through unguarded. It is a dedicated hold-sticky
guard in `update-task-status.sh` that treats every operation except `preflight:hold`/
`preflight:unhold` as a no-op on the status field while a task is already held.

#### `[ABANDONED]`
**TODO.md Format**: `- **Status**: [ABANDONED]`  
**state.json Value**: `"status": "abandoned"`  
**Meaning**: Task was started but abandoned without completion.

**Valid Transitions**: Terminal state. No further transitions (use `/task --recover` to restart).

**Required Information**:
- `- **Abandoned**: YYYY-MM-DD` timestamp
- `- **Abandonment Reason**: {reason}`

---

### Plan-level vs. phase-level markers

The full marker set above is the **task-level** vocabulary (TODO.md / state.json). Plan artifacts
use a related but narrower vocabulary at two further grains, and the differences between all
three are intentional:

- **Plan-level Status field** (the single `- **Status**:` line in a plan artifact's metadata
  block) uses the subset `{NOT STARTED, IMPLEMENTING, PARTIAL, BLOCKED, ABANDONED, COMPLETED}`.
- **Phase-heading markers** (`### Phase N: {name} [STATUS]`) are scoped to a single phase within
  a plan and never include `ABANDONED` — see plan-format.md's Implementation Phases format.
  Alongside `[NOT STARTED]`, `[IN PROGRESS]`, `[COMPLETED]`, `[PARTIAL]`, and `[BLOCKED]`, the
  phase-heading vocabulary also includes `[COMPLETED WITH EXCLUSIONS]` (see below) — a
  phase-heading marker only, absent from both the task-level vocabulary above and the plan-level
  Status subset.

See plan-format.md's "Plan-level vs. phase-level markers" subsection (under Status Marker
Requirements) for the full rationale: `ABANDONED` is deliberately plan/task-level only (no code
path abandons a single phase while leaving siblings active), and plan-level `PARTIAL` is an
aggregate whole-document signal distinct from, and compatible with, an individual phase heading
carrying its own `[PARTIAL]`.

---

#### `[COMPLETED WITH EXCLUSIONS]` (phase-heading marker only)

A third terminal phase-heading outcome, distinct from both plain outcomes on either side of it:

- `[COMPLETED]` — nothing was excluded; every planned item was done.
- `[PARTIAL]` — work remains and is resumable; a future dispatch is expected to continue it.
- `[COMPLETED WITH EXCLUSIONS]` — every remaining item was **decided, justified, and will not be
  revisited**. Nothing is left for a future dispatch to pick up; the phase is closed, not stalled.

This outcome is a **generalization of the existing strategic-sorry mechanism**
(`context/contracts/anti-analysis.md`'s "Strategic sorries" section), not a second, competing
mechanism. Both are members of one documented family — "documented incompleteness that still
counts as success" — differing on exactly one axis: a strategic sorry is *deferred with a
tracked follow-up* (`sorry_inventory.follow_up_task` is non-null), while a reasoned exclusion is
*decided and will not be revisited* (no follow-up field exists at all). See
`context/contracts/anti-analysis.md` for the cross-reference in the other direction.

**Character-class constraint**: the phase-accounting TOTAL regex in
`scripts/update-task-status.sh`'s `count_plan_phases()` is `[A-Z][A-Z ]*` — uppercase letters and
spaces only. Any phase-heading marker text, including this one, must satisfy that class exactly;
a name containing a dash, digit, or parenthesis silently falls out of the denominator. This is
why the chosen marker text is `COMPLETED WITH EXCLUSIONS` rather than a hyphenated or
parenthetical variant.

**Admission test**: A phase may close as `[COMPLETED WITH EXCLUSIONS]` only when ALL five
conditions hold — this is a direct, mode-neutral and task-type-neutral generalization of the
five-condition strategic-sorry test in `context/contracts/anti-analysis.md`:

1. **Decision, not abandonment**: The exclusion is a deliberate decision that the remaining
   item(s) are not applicable — not a stuck or abandoned attempt.
2. **Tightly scoped**: The exclusion is scoped to specific, enumerated items — never "the rest of
   the phase."
3. **Documented reason**: Each excluded item carries a stated reason.
4. **Evidenced**: Each reason carries evidence — command output, a quoted match count, a diff
   excerpt, or an artifact reference confirming it.
5. **No residual work**: Nothing remains that a future dispatch would need to do. This is exactly
   why no follow-up task is recorded — there is nothing to hand off.

Failing any one of these five conditions means the phase is `[PARTIAL]`, not exclusion-closed.
See `context/formats/plan-format.md`'s `#### Reasoned Exclusions` record format for the required
per-item record, and `context/contracts/anti-analysis.md` for the strategic-sorry counterpart.

**Whole-phase exclusion is a valid, intended case, not a degenerate one**: the excluded set may
be a subset of a phase's remaining items or the *entire* remainder — the five-condition test above
is satisfied identically either way, since none of its conditions distinguish "some" from "all."
A plan author facing a whole-phase exclusion should reach for `[COMPLETED WITH EXCLUSIONS]` here,
not invent a fourth marker.

**The canonical whole-phase-exclusion shape is a decision-gate/contingency-branch plan**: a phase
whose verification measures a criterion that decides which of two downstream branches the rest of
the plan takes, where the criterion fails and the plan's own contingency branch runs instead of
the phases the gate would otherwise have unlocked. See `context/formats/plan-format.md`'s
"Decision gates and contingency branches" subsection for the full mapping and a worked seven-phase
example — the canonical worked example of this shape, cross-referenced rather than restated here
so the two files cannot drift.

**Do not leave the bypassed phases `[NOT STARTED]`.** That deadlocks the completion gate: a task
whose contingency branch has already run and will never revisit the bypassed branch is held open
forever, since `[NOT STARTED]` reads as "not yet begun, resumable" to every phase-accounting
consumer.

**`[DESCOPED]` is rejected as a phase-heading marker.** It is not a member of the closed
status-marker enum and must not be used, including for the whole-phase case above — use
`[COMPLETED WITH EXCLUSIONS]` with a full `#### Reasoned Exclusions` record instead. Admitting a
semantically-overlapping fourth marker would require re-touching every site
`[COMPLETED WITH EXCLUSIONS]` already wired for no expressive gain.

**A bounded-wait deadline reached with no result is not an admissible exclusion by itself.** An
agent that backgrounds a local verification/gate process via
`@.claude/context/patterns/bounded-build-waiter.md`'s canonical idiom and reaches its outer
`timeout` with no result does not thereby earn `[COMPLETED WITH EXCLUSIONS]`. While the detached
writer is still alive (`kill -0 "$pid"` still succeeds), the result is genuinely outstanding and
condition 5 above ("no residual work") fails — the phase is `[PARTIAL]`, not exclusion-closed.
Once the writer is dead and its log/exit status can be read directly, the result is simply known
and used normally; no exclusion is needed at all, admissible or otherwise. See
`agents/general-implementation-agent.md`'s "Local Long-Running Command Discipline" subsection for
the operational three-way fork at the deadline — this note states only the admission ruling, the
agent contract states the mechanism.

---

#### `[EXPANDED]`
**TODO.md Format**: `- **Status**: [EXPANDED]`
**state.json Value**: `"status": "expanded"`
**Meaning**: Parent task has been expanded into subtasks; work continues in subtasks.

**Valid Transitions**: Terminal state. No further transitions (work continues in subtasks).

**Note**: Any non-terminal status can transition to `[EXPANDED]` when task is divided.

**Required Information**:
- `- **Subtasks**: {list}` in TODO.md
- `"subtasks": [...]` array in state.json

---

## TODO.md vs state.json Mapping

| TODO.md Marker | state.json Value | Description |
|----------------|------------------|-------------|
| `[NOT STARTED]` | `not_started` | Task not begun |
| `[RESEARCHING]` | `researching` | Research in progress |
| `[RESEARCHED]` | `researched` | Research completed |
| `[PLANNING]` | `planning` | Planning in progress |
| `[PLANNED]` | `planned` | Plan created |
| `[IMPLEMENTING]` | `implementing` | Implementation in progress |
| `[PR READY]` | `pr_ready` | `task_type == "pr"` only; implementation complete, awaiting `/slice` |
| `[COMPLETED]` | `completed` | Task fully completed |
| `[PARTIAL]` | `partial` | Implementation partially complete |
| `[BLOCKED]` | `blocked` | Task blocked (stored; optionally carries a structured `blocked_cause`) |
| `[BLOCKED]` (dependency-gated) | *(no stored value — a derivation)* | A live predecessor still holds the edge; `state.json` keeps the task's own resting status, rendered as a derivation only |
| `[HOLD]` | `hold` | Task deliberately paused by an operator; non-terminal yet non-dispatchable |
| `[ABANDONED]` | `abandoned` | Task abandoned |
| `[EXPANDED]` | `expanded` | Task expanded into subtasks |

**Conversion Rules**:
- TODO.md uses uppercase with underscores in brackets: `[NOT STARTED]`
- state.json uses lowercase with underscores: `"not_started"`
- Conversion: Remove brackets, convert to lowercase

---

## Phase/Command → Status Mapping

| Phase/Command | Preflight Status | Postflight Status | Notes |
|---------|------------------|-------------------|-------|
| research dispatch | `[RESEARCHING]` | `[RESEARCHED]` | Creates research report |
| plan dispatch | `[PLANNING]` | `[PLANNED]` | Creates implementation plan |
| `/revise` | N/A (preflight status update skipped by design) | `[PLANNED]` | Creates new plan version; `skill-reviser/SKILL.md` documents skipping the intermediate mid-revision status entirely (see the removal note above) |
| implement dispatch | `[IMPLEMENTING]` | `[COMPLETED]` or `[PARTIAL]` | Executes implementation |
| `/review` | N/A | N/A | Creates new tasks |
| `update-task-status.sh preflight ... hold` | `[HOLD]` | N/A (preflight-only) | Operator-initiated pause; sets `hold_reason`/`held_at`/`prior_status` |
| `update-task-status.sh preflight ... unhold` | `[{prior_status}]` | N/A (preflight-only) | Lifts the hold; restores the recorded `prior_status` exactly, clears the three hold fields |

**Preflight**: Status updated BEFORE work begins  
**Postflight**: Status updated AFTER work completes

### The Effort-Conditional Default with a `--fast` Escape Hatch

The table above describes each command's OWN preflight/postflight status pair in isolation.
`/orchestrate`'s own routing decision for a fresh (`not_started`) task is a separate concern. The
default `/orchestrate` lifecycle is `research → plan → implement`: a `not_started` task
dispatches straight to research, before any planner assessment runs at all. Passing `--fast`
inverts this for that one invocation, reverting to the pre-research-first `plan → implement`
lifecycle: the task dispatches straight to the planner instead, which itself decides whether
research is needed anyway (an opening assessment step in `agents/planner-agent.md`) and requests
a research phase on demand — via the `needs_research` verdict noted under `[RESEARCHING]`'s "Two
producers" above — only when its own assessment says the description does not suffice. `--hard`
does NOT skip research (only the literal effort value `fast` alters routing); `--research` (the
phase-forcing flag) still runs the research phase unconditionally first, independent of and overriding
this default, even under `--fast`. See `docs/architecture/orchestrate-state-machine.md`'s "The
`needs_research` Fork" section for the full routing narrative, the worked-example flows, and the
state table detail — this document only notes the status-marker-level consequence (a second
producer for `[RESEARCHING]`), not the routing mechanics themselves.

---

### Target Arguments vs. Resting States

The status value passed to `update-task-status.sh` as `$target_status` is a **request**, not a
guarantee. `update-task-status.sh`'s own `map_status()` function resolves the actual persisted
status from the target argument AND the `preflight`/`postflight` operation together — the same
target argument can resolve to different resting states depending on which operation it is paired
with. The value that is actually written to `state.json` and `TODO.md` is the **resting state**;
the two are not always equal.

**Concrete instance**: `postflight:pr_ready` resolves to a `completed` resting state
(`STATE_STATUS="completed"`), regardless of task type. A non-`pr` task can therefore pass
`pr_ready` as the target argument to a `postflight` call — using `--allow-pr-ready` to pass the
script's guard — and still come to rest at `[COMPLETED]`, never at `[PR READY]`. The `[PR READY]`
resting state defined above is reachable only via a `preflight:pr_ready` call, which the guard
permits unconditionally only for `task_type == "pr"`.

---

## Valid Transition Diagram

```
                    ┌─────────────────────────────────────────┐
                    │         Any Non-Terminal Status          │
                    │                                         │
                    │  NOT STARTED, RESEARCHING, RESEARCHED,  │
                    │  PLANNING, PLANNED, IMPLEMENTING,       │
                    │  PARTIAL, BLOCKED                       │
                    └──────────────┬──────────────────────────┘
                                   │
              ┌────────────────────┼────────────────────┐
              │                    │                     │
              ▼                    ▼                     ▼
   research dispatch     plan dispatch, /revise   implement dispatch
              │                    │                     │
              ▼                    ▼                     ▼
        [RESEARCHING]        [PLANNING]           [IMPLEMENTING]
              │                    │              ┌──────┴──────┐
              ▼                    ▼              ▼             ▼
        [RESEARCHED]         [PLANNED]      [COMPLETED]   [PARTIAL]

    Note: /revise skips the intermediate status update on preflight by design (see the
    removal note above) and lands directly on [PLANNED] via postflight, same as a plan dispatch.

    Terminal states (no further transitions):
    [COMPLETED], [ABANDONED], [EXPANDED]
```

**`[HOLD]` is deliberately drawn OUTSIDE the "Any Non-Terminal Status" box above, not added as a
member of it.** That box's whole premise is "research, plan, and implement dispatches all work from here" —
precisely false for `[HOLD]`, which is excluded from ordinary dispatch by design. Two edges exist,
neither of which the diagram above can express without misrepresenting it as just another
resumable non-terminal state:

```
   Any Non-Terminal Status  ──(preflight:hold)──▶  [HOLD]  ──(preflight:unhold)──▶  {prior_status}
   (the box above)                                   │
                                                        │
                              (explicit /orchestrate --research|--plan|--implement
                               forcing flag -- ONE dispatch, status stays [HOLD])
                                                        │
                                                        ▼
                                         research / plan / implement dispatch
```

The forcing-flag edge is a **dispatch-time override, not a status transition**: `status` stays
`"hold"` through and after the forced dispatch (the hold-sticky guard in `update-task-status.sh`
makes the forced phase's own preflight/postflight status write a no-op on the status field — see
the `[HOLD]` section above). Only an explicit `preflight:unhold` afterward actually moves the
task off `[HOLD]`. See the `[HOLD]` section above ("Forcing-Flag Override (decision record)")
for the full reasoning, including why this reuses `task_has_forced_phase()` rather than minting a
second override concept, and why `command-gate-in.sh` deliberately carries no such override.

---

## Status Update Protocol

Status updates are performed by `skill-base.sh` functions that all workflow skills source:

- `skill_preflight_update()` -- called BEFORE work begins. Sets the in-progress status variant (e.g., `[RESEARCHING]`, `[IMPLEMENTING]`) in both `state.json` and `TODO.md`.
- `skill_postflight_update()` -- called AFTER work completes. Sets the final status variant (e.g., `[RESEARCHED]`, `[COMPLETED]`) and links artifacts.

Both functions delegate to `update-task-status.sh` for the actual atomic file updates.

For manual corrections and recovery operations outside the normal workflow, use the `skill-status-sync` skill, which provides standalone preflight, postflight, and artifact-link operations.

### Preflight Status Update

**When**: BEFORE work begins  
**Path**: `skill_preflight_update()` in `skill-base.sh` -> `update-task-status.sh`  
**Purpose**: Signal work has started  
**Example**: a research dispatch calls `skill_preflight_update()` to set `[RESEARCHING]` before beginning research

### Postflight Status Update

**When**: AFTER work completes  
**Path**: `skill_postflight_update()` in `skill-base.sh` -> `update-task-status.sh`  
**Purpose**: Signal work has finished and link artifacts  
**Example**: a research dispatch calls `skill_postflight_update()` to set `[RESEARCHED]` after creating research report

---

## Atomic Synchronization

`update-task-status.sh` performs updates atomically in this order:
1. `state.json` (status field, timestamps, artifact_paths)
2. `TODO.md` (status marker, timestamps, artifact links)
3. Plan file (phase status markers, if plan exists)

All files are updated via temp-file + atomic rename so no partial state is written on failure.

---

## Validation Rules

### Status Transition Validation

**Permissive Rule**: Any command can run from any non-terminal status.

**Terminal States** (block all ordinary command transitions):
- `[COMPLETED]` - No further transitions via any ordinary command. Two sanctioned, narrowly-gated
  exceptions: `orchestrate-cycle-postflight.sh`'s own WORK (i) commit-landing status correction
  demotes to `[PARTIAL]` when that same dispatch window's per-cycle scoped commit demonstrably did
  not land; and `scripts/orchestrate-close-status-bind.sh`'s close-battery status correction
  demotes to `[PARTIAL]` when the task is the attributed cause of a red once-per-invocation close
  battery — see this file's `[COMPLETED]` subsection above for the full gate and rationale on
  both.
- `[ABANDONED]` - No further transitions (use `/task --recover` to restart)
- `[EXPANDED]` - No further transitions (work continues in subtasks)

### Required Fields Validation

**For `[BLOCKED]` status**:
- MUST include `blocking_reason` or `blocked_by` parameter
- MUST include `- **Blocked**: YYYY-MM-DD` timestamp in TODO.md

**For `[ABANDONED]` status**:
- MUST include `abandonment_reason` parameter
- MUST include `- **Abandoned**: YYYY-MM-DD` timestamp in TODO.md

**For `[EXPANDED]` status**:
- MUST include `subtasks` array with subtask numbers
- MUST include `- **Subtasks**: {list}` in TODO.md

**For completion statuses** (`[RESEARCHED]`, `[PLANNED]`, `[COMPLETED]`):
- MUST include `validated_artifacts` array with artifact paths
- Artifacts MUST exist on disk and be non-empty

---

## References

- **state-management.md**: Complete state management standard
- **skill-base.sh**: Source for `skill_preflight_update()` and `skill_postflight_update()` functions
- **update-task-status.sh**: Atomic status update script called by skill-base.sh functions
- **skill-status-sync/SKILL.md**: Standalone skill for manual status corrections and recovery

---

**Last Updated**: 2026-01-05
