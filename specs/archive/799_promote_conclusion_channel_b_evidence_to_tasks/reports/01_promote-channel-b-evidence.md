# Research Report: Turn recorded conclusion channel (b) evidence into open tasks, ranked by recurrence

**Started**: 2026-12-10T21:46Z
**Completed**: 2026-12-10T22:30Z
**Effort**: medium
**Dependencies**: None (task carries a serialization dependency on another in-flight task's edit
to the same file; no research input dependency)
**Sources/Inputs**: Codebase (`agent-system/extensions/core/`), live measurement of
`specs/events.jsonl`, live measurement of `specs/*/issues.jsonl`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `/telemetry --meta` is the correct consumer to extend, not a new review step. It is already a
  user-invoked, foreground, `AskUserQuestion`-gated command that delegates task creation to
  `meta-builder-agent` — exactly the "separate, deliberately-batched foreground invocation" shape
  `docs/reference/standards/multi-task-creation-standard.md`'s "Requesting a Proposal Packet, Not
  Filing, From an Autonomous Dispatch" subsection requires, and it already has a discovery step,
  an interactive multi-select, a confirmation gate, and a log schema to extend rather than invent.
- Cross-invocation recurrence is directly countable today with no new storage: each
  `conclusion_proposal_recorded` event already represents one invocation's aggregated proposal
  for a class (the per-invocation grouping conclusion-stage already performs), so counting how
  many such events share a class **is** the cross-invocation recurrence count. No new ledger,
  no new field on `events.jsonl`.
- De-duplication against existing tasks needs no new mechanism at all: `audit-task-proposals.sh`
  (the standalone, no-`project_number`-required backlog-reconciliation matcher) and
  `backlog-prompt-filter.sh` (the Corroboration Bar) already implement exactly "refuse with the
  existing record named" for an arbitrary proposed title/description, independent of
  `meta-builder-agent`. Running a promotion candidate through this pair before the operator ever
  sees it satisfies the de-duplication requirement with the same machinery every other
  task-creation surface already uses.
- Live measurement of channel (b)'s 711 recorded proposals across the full `specs/events.jsonl`
  history: 427 distinct raw `class` spellings; case/separator folding (the fold already built
  into `orchestrate-conclusion-aggregate.sh` and `issue-record.sh`) collapses that to 390 — a
  small win. The classes that actually recur strongly (`scope excursion` 35×, `stale deploy or
  source-store boundary` 34×, `infrastructure/transport unavailable` 33×, `gate collision` 30×)
  are already seed-enum classes recorded with near-exact spelling; the long fragmented tail is
  almost entirely singletons that recurrence-ranking will not surface anyway. This means the
  existing fold is already sufficient for ranking purposes; the curated, currently-empty
  `CLASS_ALIASES_JSON` semantic-alias table is the correct, already-built mechanism for a human
  to fold near-miss families (e.g. `gate collision`/`gate-collision`/`verification gate
  collision`, 47 occurrences across spellings) later, deliberately, rather than inventing
  automatic semantic merging now.
- The one real gap needing new work: no code today reads `conclusion_proposal_recorded` events
  across the full event history and groups them by class for ranking — `--aggregate` only groups
  within one invocation's own touched-task set. This is a bounded, net-new discovery step inside
  `--meta`'s existing Candidate Identification stage, not a new subsystem.

## Context & Scope

Scope: design the promotion path from recorded conclusion-stage channel (b) evidence
(`specs/events.jsonl`, `event_type: "conclusion_proposal_recorded"`, `detail.channel: "b"`) to an
open task, gated by an explicit operator decision, ranked by cross-invocation recurrence, robust
to free-text `class` fragmentation, and de-duplicated against the existing backlog. Channel (c)
promotion, fixing any named defect, and changing channel semantics are explicitly out of scope
per the task description.

Constraints honored throughout this research: the conclusion stage itself must keep firing
nothing beyond channel (a)'s own gated execution; no file under `agent-system/**` may carry a
task-number reference or record-versioning language; the source store
(`agent-system/extensions/core/`) is the edit target for any follow-on implementation, with
`deploy-headless.sh` as the redeploy step.

## Findings

### Codebase Patterns

**The conclusion stage's own boundary** (`context/contracts/conclusion-stage.md`): channels (b)
and (c) do nothing but append one `conclusion_proposal_recorded` event per classified proposal
(Steps 4b/4c) and commit `specs/events.jsonl` alone. The per-event `detail` shape already carries
everything a promotion path needs: `channel`, `class`, `citations[] = [{task, entry_id}]`,
`citations_remainder`, `severity_max`, `suggested_channel_hints[]`, `orchestrator_channel`,
`override_rationale`. This is the sole payload surface; no other store carries channel (b)/(c)
evidence.

**`orchestrate-conclusion-aggregate.sh`'s grouping is per-invocation, not cross-invocation.**
`--aggregate --tasks "N N N"` reads only the `issues.jsonl` logs of the tasks one `/orchestrate`
invocation touched, groups by `class` after a case/separator fold (`fold_class`/`canon_class`,
lines 324-325) plus a curated, **currently empty** `CLASS_ALIASES_JSON` semantic-alias table
(lines 253-260), and emits one proposal per group — which is what Step 4b then writes as one
`conclusion_proposal_recorded` event. Nothing in this script, or anywhere else, reads back across
multiple invocations' worth of already-recorded `conclusion_proposal_recorded` events. This is
the literal gap WORK item (2) in the task description names: "that requires reading across
invocations, which nothing does today" — confirmed by code inspection, not merely by the task
description's own claim.

**`issue-record.sh`'s bash twin** (`issue_fold_class()`, `scripts/issue-record.sh:428-447`) folds
case/separators identically to the jq-side `fold_class` — the header comment at
`orchestrate-conclusion-aggregate.sh:318-323` already flags this as "SHARED FRAGILITY: a change
to either requires a matching change to the other." A promotion-path reader that needs the same
folding (to group cross-invocation events the same way the per-invocation aggregator groups
within-invocation entries) would be a **third** copy of this exact logic unless it is factored
out — see Recommendations.

**`/telemetry --meta` is already the right shape.** `skills/skill-telemetry/SKILL.md`'s Shared
Sub-Mode Skeleton gives every sub-mode six steps: Edge Case Checks, Candidate Identification,
Dry-Run, Interactive Selection (MANDATORY STOP — multi-select `AskUserQuestion`), Execution
(delegation to `meta-builder-agent`), Log Entry. `context/patterns/telemetry-meta-submode.md`'s
"Candidate Identification: Discovery" section currently surfaces candidates from exactly one
source: a three-strikes (`target_churn_count[target]` reaching 3, per
`context/contracts/convergence.md`) deviation/blocker signal, read via `events-query.sh`.
`conclusion_proposal_recorded` carries `category: "milestone"`, not `deviation` or `blocker` —
today's `--meta` candidate identification does not read it at all. Adding a second discovery
source inside the same stage (rather than a new flag or a new skill) reuses every downstream step
unchanged: the same `AskUserQuestion` multi-select, the same per-candidate "Create as
task"/"Note in report only"/"Skip" choice, the same confirmation gate, the same delegation
contract to `meta-builder-agent`, the same `specs/telemetry/meta-log.json` schema.

**De-duplication machinery already exists, standalone, and needs no new ledger.**
`scripts/audit-task-proposals.sh` is explicitly documented as callable in two shapes: (a)
creation-time with a `--project-number`, and (b) **"Proposal-time, over a SET, rendered before
any task exists"** — `--proposals-file FILE` accepting objects with only `title`,
`description`, and optional `file_scope`, **no** `project_number` and **no** task directory
required. It compares against the full backlog corpus (open `active_projects`, completed-but-
unarchived entries, and the archive's completed/archived/abandoned arrays) via a mechanical pass
(directory-prefix file-footprint overlap) and a semantic pass (recall-biased token-overlap over
title+description), emitting a closed verdict vocabulary
(`context/patterns/backlog-reconciliation.md`): `genuinely-new`, `duplicate-of-open`,
`subset-of-open`, `superset-of-open`, `narrow-open`, `covered-by-closed`, `overlaps-open`,
`scope-blind`. `scripts/backlog-prompt-filter.sh` applies the Corroboration Bar to decide which
verdicts get a full confirmation-table row versus a compact collapsed count.
`docs/reference/standards/multi-task-creation-standard.md`'s Component 4b and its Component 7
Summary Table Format (`### 7. User Confirmation`) already define the exact render convention:
`covered-by-closed` names the discharging artifact's path (never a bare archived number, per
`.claude/rules/no-task-references-in-deliverables.md`'s same durable-anchor rule), and
`duplicate-of-open`/`subset-of-open`/etc. name the open record and are **never auto-applied** —
the row is shown and the operator decides. This is precisely "a promotion attempt against an
already-open or already-closed defect is refused with the existing record named" (the task's own
DONE WHEN clause), with zero new code: running each promotion candidate's synthesized
title/description through `audit-task-proposals.sh --proposals-file` (standalone, no task
directory needed yet) *before* the `AskUserQuestion` presentation reuses this exactly.

**One existing gap in `--meta`'s own delegation contract, found while tracing this reuse.**
`context/patterns/telemetry-meta-submode.md`'s "Execution: Delegation Contract to
`meta-builder-agent`" payload (lines 122-136) does not include `backlog_audit_result`, yet
`meta-builder-agent.md` (lines 316-322) expects that field verbatim from its delegation context
to populate `BACKLOG_AUDIT_VERDICT_FILE` for its own `state-write.sh --audit-verdict` call.
`skills/skill-meta/SKILL.md`'s own field table (line 143) marks the field "Empty/omitted for
analyze mode" — so an omission is tolerated, but it means `--meta`'s *existing* deviation-based
candidates today pass no real backlog-audit evidence into task creation at all; this task's own
promotion candidates would be a natural place to start actually populating it, rather than
inheriting the same gap silently. This is reported as a finding, not fixed here — fixing it is
in scope for whichever implementation plan this research feeds, since a promotion path that
*doesn't* wire `backlog_audit_result` through would under-deliver on the task's own DONE WHEN
clause.

**Measured fragmentation** (live `jq` measurement over `specs/events.jsonl`, this session):

| Metric | Count |
|---|---|
| Channel (b) `conclusion_proposal_recorded` events, all time | 711 |
| Distinct raw `class` spellings | 427 |
| Distinct spellings after case/separator fold | 390 |
| Classes recurring (count >= 2) across invocations, by raw string alone | 78 |

Top raw classes by occurrence (all are seed-enum classes with near-exact canonical spelling,
confirming the fold is not where the real work is needed): `scope excursion` 35, `stale deploy or
source-store boundary` 34, `infrastructure/transport unavailable` 33, `gate collision` 30. A
`scope` family search found 17 distinct spellings under 71 total occurrences, most singletons
(`scope widened`, `scope/premise drift`, `scope hypothesis miss`, `scope/file scope mismatch`,
etc.) — each describes a genuinely different situation, not a spelling accident, which is why
`CLASS_ALIASES_JSON` is shipped empty by deliberate design (`orchestrate-conclusion-aggregate.sh`
lines 257-259: "Decision D1 for why no automatic semantic merge ... is applied here today") and
should stay a human-curated, one-line-at-a-time edit rather than an automatic collapse. A
`gate-collision` family search found 6 spellings under 47 occurrences
(`gate collision`/`gate-collision`/`verification gate collision`/`verification/gate collision`/
`verification-cost`/`verification/gate-collision`) where a human reviewing the alias table would
plausibly fold the `verification[- /]gate[- ]collision` variants into the seed `gate collision` —
exactly the kind of deliberate, evidenced promotion `context/formats/issue-log.md`'s "Promoting a
Class" subsection already documents a procedure for (it also documents the live precedent: `scope
excursion` itself was promoted into the seed enum this way, after 8 occurrences across 5 tasks in
one invocation).

**Session-level recurrence corroborates the task description's own motivating claim.** The
`scope excursion`/`stale deploy or source-store boundary`/`infrastructure/transport unavailable`/
`gate collision` classes each occur in 29-35 distinct `session_id`s (near 1:1 with their raw
occurrence counts), confirming these are genuinely cross-invocation recurring classes, not one
invocation's internal multi-task grouping inflating the count.

### External Resources

None consulted — this is a purely internal design question over this repository's own
`agent-system/extensions/core/` machinery; no external library or documentation applies.

### Generated/Derived Companion Surfaces

None identified. `specs/events.jsonl` and `specs/*/issues.jsonl` are append-only data stores, not
generated/derived from a separate generator with a hand-authored sub-region; `TODO.md` is
regenerated from `state.json` but no anticipated edit here touches `state.json`'s schema itself
(a promotion-created task is an ordinary `active_projects` entry, written through the existing
`state-write.sh`/`meta-builder-agent` path, which already keeps `TODO.md` in sync).

## Recommendations

1. **Extend `--meta`'s Candidate Identification (Discovery), do not add a new sub-mode or
   flag.** Add a second discovery source in
   `context/patterns/telemetry-meta-submode.md` alongside the existing three-strikes
   deviation/blocker source: query `events-query.sh --event-type conclusion_proposal_recorded
   --format json-array` (the existing, mandated access path — no hand-rolled `jq` against the
   raw file), filter to `detail.channel == "b"`, group by the same `canon_class` transform
   (case/separator fold + the curated alias table) the per-invocation aggregator already applies,
   and rank groups by occurrence count descending (ties broken by `severity_max`). A group with
   count 1 is not suppressed, only ranked lower — satisfying the task's "ranking ahead of a
   single occurrence" requirement without discarding anything, consistent with this codebase's
   fail-open, no-suppression posture elsewhere (`audit-task-proposals.sh`'s own header: "NO
   SUPPRESSION").
2. **Factor `fold_class`/`canon_class`/`most_frequent_raw` and `CLASS_ALIASES_JSON` out of
   `orchestrate-conclusion-aggregate.sh` into one shared location** (a small sourced jq library
   or a shared data file) consumed by both the existing per-invocation aggregator and the new
   cross-invocation promotion reader. The aggregator's own header already names the
   bash/jq-twin duplication as "SHARED FRAGILITY" for exactly this reason; adding a third
   independent copy for promotion-time grouping would make a future alias-table edit require
   three synchronized changes instead of two. This is the single piece of genuinely new
   normalization logic this task needs — everything else is reuse.
3. **Reuse `audit-task-proposals.sh --proposals-file` (standalone, no task directory) for
   de-duplication, before the `AskUserQuestion` presentation, never after.** Synthesize one
   proposal object per ranked class group — `title` naming the recurring class, `description`
   composed from the citations' `what_happened` text (read from each cited task's own
   `issues.jsonl`) plus the citation list itself, `file_scope` omitted (channel (b) evidence does
   not reliably name a file footprint) — and run it through the matcher exactly as any other
   creation surface does. Render the result with the existing Component 4b / Component 7
   "Backlog Check" column convention, naming the discharging artifact or open record. This is
   what mechanically discharges the task's "refused with the existing record named" DONE WHEN
   clause.
4. **Carry `{task, entry_id}` citations into the created task's own description, not into any
   `agent-system/**` file.** The created task lives under `specs/{NNN}_{SLUG}/`, which is the
   stated exemption in both `.claude/rules/no-task-references-in-deliverables.md` and
   `.claude/rules/no-record-versioning-in-deliverables.md` — citing `{task N, entry_id}` pairs
   there is the durable-anchor citation requirement the conclusion-stage contract already states
   ("The Citation Requirement"), and is exactly how the existing `--meta` deviation-candidate path
   already threads `evidence_event_ids` into created tasks. Extend `meta-builder-agent`'s accepted
   delegation payload to also accept this `{task, entry_id}[]` citation shape alongside its
   existing `evidence_event_ids[]` (the two evidence shapes are structurally different — one
   points at `issues.jsonl` entries, the other at `events.jsonl` event ids — and should be passed
   as two distinct fields, not coerced into one).
5. **Thread `backlog_audit_result` through `--meta`'s existing delegation contract when
   implementing this**, closing the gap found in Findings above, rather than letting the new
   promotion candidates inherit an unpopulated field the way the pre-existing deviation
   candidates apparently do today. This keeps `meta-builder-agent`'s `state-write.sh
   --audit-verdict` gate meaningful for every `--meta`-created task, not only promotion ones.
6. **Leave `CLASS_ALIASES_JSON` a human-curated, zero-code-change data edit.** Do not build
   automatic semantic merging (embedding similarity, fuzzy string match) for this task. The
   measured fragmentation shows the classes that matter for ranking (count >= 2) are already
   near-exact seed spellings; the long singleton tail does not need grouping because recurrence
   ranking never surfaces a singleton above a count-2+ group in the first place. A future
   dedicated pass, informed by the `gate collision` family example measured above, can add alias
   entries deliberately — this is a documentation-style data edit per `issue-log.md`'s own
   "Promoting a Class" procedure, never an enforcement change.
7. **Do not touch the conclusion stage itself.** No change to
   `context/contracts/conclusion-stage.md`, `orchestrate-conclusion-aggregate.sh`'s Steps 4b/4c,
   or the approval ledger is needed or permitted — recording stays exactly as it is; only a new,
   separate, later, foreground reader is added. This preserves "only channel (a) executes...no
   channel may fire on another's approval" without any new carve-out.

## Decisions

- **Consumer chosen: extend `/telemetry --meta`, not a new review step.** Rejected alternative: a
  dedicated new command/skill. Rejected because `--meta` already satisfies the Foreground
  Requirement, already owns the exact `AskUserQuestion` multi-select + confirmation-gate +
  `meta-builder-agent` delegation + log-schema shape this task needs, and
  `multi-task-creation-standard.md`'s "Requesting a Proposal Packet" subsection already names
  this as the correct chain (dispatch records evidence -> conclusion stage classifies -> "a
  separate, deliberately-batched foreground invocation" creates). Building a second such
  invocation would duplicate machinery for no behavioral gain.
- **Recurrence signal: count of `conclusion_proposal_recorded` events sharing a canonical class,
  not a new per-session dedup pass.** Because the per-invocation aggregator already collapses
  same-class entries within one invocation into one proposal event, one event already
  corresponds to one invocation's worth of recurrence for that class; counting events IS counting
  invocations, with no additional session-identity bookkeeping required.
- **Class normalization: read-time fold + curated alias table, not write-time enum
  enforcement.** Rejected alternative: normalizing `class` at `issue-record.sh` write time against
  the seed enum. Rejected because the task's own instruction and `issue-log.md`'s Extensibility
  Rule both require the field to stay open ("must not break the deliberately open and extensible
  nature of the field"), and the measured fragmentation shows the fold (already built, already
  shared-fragility-flagged) already does the useful collapsing; a write-time closed-enum
  rewrite would be the exact "closed-enum-refuses-loudly" posture `issue-log.md` explicitly says
  not to apply here by analogy to `system-defect-record.sh`.
- **De-duplication: reuse `audit-task-proposals.sh`/`backlog-prompt-filter.sh` verbatim, not a
  new comparison.** Rejected alternative: a bespoke "is this class already an open task" check
  scoped to channel-b evidence specifically. Rejected because the general matcher already handles
  the open/closed/archived corpus, the semantic-vs-mechanical two-pass design, and the render
  convention every other creation surface in this codebase already follows — a bespoke check
  would diverge from that convention for no reason the task's own instruction supports ("the
  backlog-audit machinery this store already runs at task creation is the precedent to reuse
  rather than reimplement").

## Risks & Mitigations

- **Risk**: a promotion candidate's synthesized `title`/`description` is too generic (e.g. just
  the bare class name) for `audit-task-proposals.sh`'s semantic pass to find a real match, letting
  a genuine duplicate through as `genuinely-new`. **Mitigation**: compose the description from the
  cited entries' own `what_happened` text (already free-text, specific), not only the class label;
  this is also what makes the eventual created task's description useful on its own.
- **Risk**: extending `--meta`'s delegation payload to carry both `evidence_event_ids[]` (existing)
  and `{task, entry_id}[]` (new) citation shapes risks `meta-builder-agent` rendering them
  inconsistently in the created task's description. **Mitigation**: scope this as an explicit,
  separate field with its own rendering instruction in `meta-builder-agent.md`, reviewed alongside
  the existing `evidence_event_ids[]` rendering rather than reusing its code path by coincidence.
- **Risk**: threading `backlog_audit_result` through `--meta` for the first time (Recommendation
  5) touches a path that currently works (if silently under-delivering) for the pre-existing
  deviation-based candidates; a careless change could regress that path while fixing the
  promotion path. **Mitigation**: treat this as its own reviewable step in the implementation
  plan, verified against `--meta`'s existing deviation-candidate flow (not only the new
  channel-b flow) before considering it done.
- **Risk**: the curated `CLASS_ALIASES_JSON` table lives inside
  `orchestrate-conclusion-aggregate.sh` today; factoring it out (Recommendation 2) touches a
  script this task's `file_scope` does not currently list. **Mitigation**: the task's declared
  `file_scope` already includes `orchestrate-conclusion-aggregate.sh`, so this is in scope as
  written; flag it explicitly in the implementation plan rather than discovering it mid-phase.

## Context Extension Recommendations

- **Topic**: cross-invocation recurrence reading over `events.jsonl`.
- **Gap**: no existing context file documents a pattern for "group append-only event-store rows
  by a folded free-text field across the full history," even though this is now the second place
  (after the per-invocation conclusion-stage aggregator) this exact fold/group shape is needed.
- **Recommendation**: once Recommendation 2's shared fold/alias library exists, add a short
  pattern file under `context/patterns/` documenting it as the canonical cross-invocation
  grouping primitive, so a third future consumer (e.g. a channel (c) promotion path, explicitly
  left out of this task) finds a library to call rather than a precedent to copy.

## Appendix

Search queries / commands used (all live, this session):
- `jq -r 'select(.event_type=="conclusion_proposal_recorded" and .detail.channel=="b") | .detail.class' specs/events.jsonl` (raw/unique/folded counts, family breakdowns for `scope`/`gate collision`)
- `jq -r 'select(...) | .session_id' specs/events.jsonl | sort -u | wc -l` (per-class session-recurrence corroboration)
- Read: `agent-system/extensions/core/context/contracts/conclusion-stage.md`,
  `scripts/orchestrate-conclusion-aggregate.sh`, `context/formats/issue-log.md`,
  `context/patterns/telemetry-meta-submode.md`, `skills/skill-telemetry/SKILL.md`,
  `scripts/audit-task-proposals.sh`, `docs/reference/standards/multi-task-creation-standard.md`
  (Component 4b/7), `agents/meta-builder-agent.md`, `scripts/issue-record.sh`,
  `scripts/events-query.sh`.
- Grep: `backlog_audit_result` across `agents/meta-builder-agent.md`,
  `skills/skill-telemetry/SKILL.md`, `context/patterns/telemetry-meta-submode.md`,
  `agents/spawn-agent.md` (found the delegation-payload gap in Findings).
