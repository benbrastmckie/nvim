# Sub-Mode: meta

This file is the COMPLETE and ONLY specification for skill-telemetry's `--meta` sub-mode execution. It MUST be followed exactly -- there is no fuller version of this content anywhere else. The `Sub-Mode: meta` section of `skill-telemetry/SKILL.md` was extracted here per `context/patterns/mode-gated-section-loading.md`; the pointer at that section's former location in `SKILL.md` sends an agent here whenever `--meta` is dispatched.

Cross-repo agent-system improvement proposals. `--meta` surfaces recurring friction signal
pointing at a named skill, hook, rule, or lifecycle stage/checkpoint, resolves cross-repo targets
via the existing `$GLOBAL_ROOT` mechanism, and delegates task creation to `meta-builder-agent`
rather than reimplementing the `/task` primitive inline. Follows the Shared Sub-Mode Skeleton in
`skill-telemetry/SKILL.md`; deltas below.

## Edge Case Checks

```
1. Resolve target_root (see Target Resolution below)
2. If BOTH discovery sources are empty at target_root -- zero deviation/blocker/reflection
   signal from Source 1, AND conclusion-promotion-candidates.sh returns [] from Source 2:
   Display: "No agent-system improvement signal found in this repo's specs/events.jsonl or
   reflections (deviation/blocker/reflection signal), and no channel (b) promotion candidates
   recorded. Nothing to propose this run."
   Return early.
   -- Either source alone being empty is NOT the early-return condition; a repo with zero
   deviation/blocker signal but a nonempty channel (b) history still proposes candidates, and
   vice versa.
```

## Target Resolution (Consumes, Does Not Invent)

`--meta` consumes the existing global-root mechanism verbatim. **It does not invent a parallel
resolver.**

```bash
GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"
target_root="$GLOBAL_ROOT"
# --local opts out of the cross-repo default, scoping to the invoking repo instead:
if [ -n "${TELEMETRY_META_LOCAL:-}" ] || [[ " $* " == *" --local "* ]]; then
  target_root="$(pwd)"
fi
cd "$target_root" && bash .claude/scripts/events-query.sh --format summary-counts
```

Running `--meta` from a session already inside `$GLOBAL_ROOT` is a genuine no-op for this step
(`target_root` resolves to the same directory the session is already in), not a special branch
requiring its own handling.

**Single-repo signal limitation** (stated here, in this flag's own description, not only in
commentary): `events.jsonl` is a per-repo file. `--meta` invoked against `$GLOBAL_ROOT` sees only
`$GLOBAL_ROOT`'s own event store, not aggregated signal from every other repo this agent system
runs in. `events-query.sh`'s `--repo` filter operates within a single file and does **not** close
this gap. Cross-repo aggregation is an explicit out-of-scope follow-up (see
`context/standards/telemetry-guardrails.md`'s Cross-Repo Signal Limitation).

## Candidate Identification: Discovery

Two independent discovery sources feed the candidate list below. Both are run every invocation;
neither replaces the other.

**Source 1: Deviation/Blocker and Reflection Signal.** A proposal candidate is surfaced when
either:
- A recurring (three-strikes, per `context/contracts/convergence.md`'s `## Three-Strikes Rule`
  -- `target_churn_count[target]` reaching 3) deviation/blocker event points at a named skill,
  hook, rule, or lifecycle stage/checkpoint, or
- A recurring `what_was_hard` / `what_was_missed` phrase appears across reflection events for the
  same or related task types (producer-status note: the `reflection` event type has exactly one
  historical record in this repo and no live producer -- see `context/formats/events-format.md`
  -- so this signal must not be presented as a live input; it is limited to historical rows
  written before that retirement).

**Source 2: Conclusion-Stage Channel (b) Promotion Candidates.** The orchestration conclusion
stage (`context/contracts/conclusion-stage.md`) records every channel (b) ("agent-system
change") proposal as a `conclusion_proposal_recorded` event, once per invocation, and nothing
reads back across invocations by default -- a reproducible defect recorded as channel (b)
evidence in two separate sessions is two separate, un-linked events, and recurrence (the whole
reason the evidence is worth keeping) is otherwise invisible. `--meta` closes that gap by running
the cross-invocation reader, using the mandatory chained-relative form:
```bash
cd "$target_root" && bash .claude/scripts/conclusion-promotion-candidates.sh
```
Each element of the returned JSON array (one per canonical class, ranked by recurrence count
descending, ties broken by `severity_max` descending then canonical class ascending) is a
candidate. **Recurrence count is the ranking signal** -- a class recorded across two or more
invocations surfaces ahead of a one-off. **No suppression**: a count-1 (non-recurring) group is
still a candidate, ranked lowest, never dropped from the list -- matching
`audit-task-proposals.sh`'s own stated no-suppression posture. This source is read-only and
foreground: it never fires anything of its own accord, and it is never invoked from inside the
conclusion stage itself (see "Relationship to the Conclusion Stage" below).

**Extension targeting**: `meta-builder-agent` is expected to decide which of this system's
extension directories (`agent-system/extensions/{core,cslib,email,epidemiology,filetypes,formal,
founder,latex,lean,literature,memory,nix,nvim,present,python,slidev,solver,typst,web}/`) a proposal
should contribute to. **Do not write new detection logic here.** Delegate entirely to
`meta-builder-agent` (see `meta-builder-agent.md`) and rely on the delegation contract's own
`AskUserQuestion` selection/modification step (below) for a human to correct a mistargeted
proposal, rather than re-deriving a detection heuristic in this file. A future change to
`meta-builder-agent`'s own targeting behavior benefits `--meta` automatically with no change
needed here.

## Dry-Run

When `--dry-run` is active, display the full candidate list (summary, evidence citations, and the
`meta-builder-agent`-resolved affected area where available, or "core (default -- verify manually)"
when `meta-builder-agent` could not resolve one) and perform **zero task creation**:

```
[DRY RUN] Improvement proposal candidates ({count}):
  - {candidate.summary} (evidence: {event_id_1}, {event_id_2}, {event_id_3}; affected area:
    {affected_area or "core (default -- verify manually)"})
  - ...

No tasks created.
```

## BacklogReconciliation (Component 4b)

Mirrors `context/workflows/meta-interview.md`'s Interview Stage 4.6 shape exactly, rather than
inventing a parallel one -- this is the SAME shared matcher, the SAME Corroboration Bar filter,
and the SAME non-silence posture that stage already implements; only the proposal-synthesis step
below is specific to `--meta`. This step applies to the candidates from **both** discovery
sources above -- the pre-existing deviation/blocker candidates (Source 1) start carrying real
audit evidence here for the first time, rather than inheriting an unpopulated
`backlog_audit_result` field, exactly as Source 2's (channel (b)) candidates do.

**Synthesize one proposal object per candidate** (from either source), foreground, before any
`AskUserQuestion`:
- `title`: names the recurring class (Source 2) or the recurring target (Source 1).
- `description`: composed from the CITED ENTRIES' OWN `what_happened` text -- read each citation's
  `{task, entry_id}` pair back from that task's own `issues.jsonl`, and concatenate the distinct
  `what_happened` strings -- plus the citation list itself, rendered as `{task N, entry_id}`
  pairs. The bare class label alone is never a sufficient description; it tells the operator
  nothing a title did not already say, and it is also what makes the created task useful as a
  standalone record once a task exists.
- `file_scope`: **omitted** for a Source 2 (channel (b)) candidate -- that evidence does not
  reliably name a file footprint, and declaring one anyway would mislead the matcher's own
  specificity test. A Source 1 candidate keeps whatever `file_scope` it already carries.
- `id`: the slug `meta-builder-agent.md`'s own Create-slug-from-title step computes
  (`agents/meta-builder-agent.md:328-331`'s derivation) from this same `title`, following
  `context/workflows/meta-interview.md`'s `project_name_candidate` convention verbatim -- computed
  here, before any task number is allocated, so the verdict's `proposal.id` matches the
  `project_name` `state-write.sh`'s audit-evidence gate will look for.

**Run the shared matcher over the whole batch**, foreground (this skill's own execution, never
inside the dispatched `meta-builder-agent`):
```bash
echo "$proposals_json" | bash .claude/scripts/audit-task-proposals.sh --proposals-file - \
  > "$WORKDIR/backlog-audit-${SESSION_ID}.json"
```
Capture the resulting NDJSON as `backlog_audit_result` (one line per proposed task) unchanged --
this is the exact document the Execution section below forwards to `meta-builder-agent` as
`backlog_audit_result`, and `meta-builder-agent`'s own `state-write.sh --audit-verdict` call
(never re-run or re-judged by `meta-builder-agent`) is what actually checks coverage. Without this
step, EVERY `--meta` task creation -- old Source 1 candidates included -- fails
`state-write.sh`'s audit-evidence gate with exit 5, since that gate refuses a write introducing a
new `active_projects` entry with no covering `--audit-verdict` entry and no `--audit-override`.

**Route through the shared filter** before rendering, exactly as Interview Stage 4.6 does:
```bash
backlog_filtered=$(jq -c --argjson props "$proposals_json" '
  . as $line |
  ($props[] | select(.id == $line.proposal.id) | .file_scope // []) as $fs |
  ($line | .proposal.file_scope = $fs)
' "$WORKDIR/backlog-audit-${SESSION_ID}.json" | bash .claude/scripts/backlog-prompt-filter.sh)
```

**This runs automatically (no separate `AskUserQuestion` gate of its own)** -- the rendered
Backlog Check cell (see Interactive Selection below) is what the EXISTING confirmation question
covers; this step does not invent a second interactive gate.

## Interactive Selection (MANDATORY STOP)

**Presentation**: `AskUserQuestion` `multiSelect`, one row per candidate:

```json
{
  "question": "meta surfaced {N} recurring agent-system improvement candidates at {target_root}. What should happen with each?",
  "header": "Improvement Proposals",
  "multiSelect": true,
  "options": [
    {
      "label": "{candidate.summary}",
      "description": "Evidence: {event_id_1} ({message_1}), {event_id_2} ({message_2}), {event_id_3} ({message_3}) -- recurring at checkpoint '{checkpoint}'"
    }
  ]
}
```

**Backlog Check cell**: each option's description additionally carries the Backlog Check cell
BacklogReconciliation (above) derived for that candidate, per the Multi-Task Creation
Standard's Component 4b/Component 7 convention:
- `genuinely-new` -- no corroborated match in the backlog corpus.
- `covered-by-closed` -- names the discharging artifact's path.
- `duplicate-of-open` / `subset-of-open` / `superset-of-open` / `narrow-open` -- names the open
  record. **Never auto-applied**: the row is shown and the operator decides at this same
  selection step, exactly as every other verdict here.
- Every weakly-corroborated or uncorroborated verdict (not promoted past the Corroboration Bar)
  collapses to a compact count rather than an expanded row -- the full verdict data is still
  present in `backlog_audit_result`, never dropped, only the row is narrowed.

For each selected candidate, a second `AskUserQuestion` (or a combined per-row selector) offers:
- **Create as task** -- delegated to `meta-builder-agent` (see Execution below)
- **Note in report only** -- recorded in the meta-log but no task created
- **Skip** -- discarded entirely

**MANDATORY STOP (Shared Sub-Mode Skeleton, Interactive Selection step). Do NOT delegate task
creation for any candidate without explicit user selection at this step.** This is the
evaluator-outside-the-loop rule from `context/standards/telemetry-guardrails.md`. This stop
applies identically to a Source 2 (channel (b)) candidate: promotion from recorded evidence to an
open task is deliberate and operator-gated, never automatic, matching the conclusion stage's own
load-bearing invariant that only channel (a) executes and only on its own explicit approval.

**Confirmation gate**: before any task is actually created, show the full list of confirmed
"Create as task" candidates and require an explicit "Yes, create tasks" confirmation (Multi-Task
Creation Standard Component 7) -- mirroring every other multi-task creator in this codebase,
including the user's opportunity to select and modify the proposed tasks before anything is
created.

## Execution: Delegation Contract to `meta-builder-agent`

**Task creation delegates to `meta-builder-agent` via the Agent tool. Do not reimplement the
`/task` primitive inline.**

**What is passed** -- every confirmed proposal (from either discovery source) now also carries
the two fields BacklogReconciliation (above) produced, alongside the pre-existing fields:
```json
{
  "proposal_set": [
    {
      "summary": "{candidate.summary}",
      "evidence_event_ids": ["evt_..."],
      "evidence_issue_citations": [{"task": 0, "entry_id": "iss_..."}],
      "checkpoint": "{checkpoint}",
      "affected_area_hint": "{meta-builder-agent-resolved area, or null}"
    }
  ],
  "backlog_audit_result": "{the unchanged NDJSON from BacklogReconciliation, one line per proposal}",
  "target_root": "{resolved target_root}",
  "orchestrator_mode": false
}
```
`evidence_issue_citations` (`agents/meta-builder-agent.md`'s own documented field; see that
file's "Evidence Issue Citations" subsection) is present on a Source 2 (channel (b)) proposal --
the `{task, entry_id}` array the candidate's own `citations[]` carried -- and absent on a Source
1 (deviation/blocker) proposal, which continues to supply only `evidence_event_ids[]`; never
merged into that field, never coerced into one shape. `backlog_audit_result` is the SAME NDJSON
document BacklogReconciliation captured, forwarded unchanged -- closing the gap that would
otherwise make every `--meta` task creation (both sources) fail `state-write.sh`'s
audit-evidence gate with exit 5.

**What comes back**: one created (or user-modified/declined) `task_type: "meta"` task entry per
confirmed proposal, each with its own task number, `file_scope` (seeded by `meta-builder-agent`
from the paths the triggering events implicate, or omitted for a Source 2 proposal per
BacklogReconciliation above), and TODO.md/state.json entries -- all via `meta-builder-agent`'s own
existing Stage 0-N pipeline (interactive review, component selection, multi-task creation
standard compliance), not reinvented here.

**What `--meta` does with it**: records the returned task numbers in the meta-log (below) and
reports them to the user; performs no further mutation of `specs/state.json` or `TODO.md` itself
-- `meta-builder-agent` owns that write.

**Doc-edit-proposal rule**: a proposal whose remedy is "edit file X's prose" (rather than create a
new task) is a **report-only finding**. `--meta` MUST NOT edit any file itself. Recommending a doc
edit is always surfaced as a finding for the user to act on, never applied automatically.

**Cross-repo invocation discipline**: any `events-query.sh` (or other event script) call this
sub-mode makes uses the mandatory chained relative form --
`cd "$target_root" && bash .claude/scripts/{name}.sh ...` in a single Bash tool call. Absolute-path
invocation is prohibited; a `cd` from an earlier, separate tool call must never be assumed to
persist. See `context/standards/telemetry-guardrails.md`'s cross-repo invocation discipline --
not restated further here.

## Relationship to the Conclusion Stage

Nothing in Source 2's discovery, BacklogReconciliation, or this Execution step changes the
conclusion stage (`context/contracts/conclusion-stage.md`) in any way: its recording shape, its
three channels' existing semantics, and the load-bearing invariant that **only channel (a)
executes, and only on its own explicit approval**, are all unchanged. This promotion path is a
LATER, SEPARATE, user-invoked foreground command (`--meta`), reachable only after its own
`AskUserQuestion` selection (Interactive Selection, above) and its own confirmation gate -- it is
never a fourth channel firing inside the stage, and the stage itself never calls into this path.
A task created through this promotion path still carries its citations as durable anchors
(`evidence_issue_citations`, above), never as an assertion that the conclusion stage itself filed
the work -- the existing prohibition against a task description naming the conclusion stage as
the filer of channel (b) or (c) work is unaffected by this path existing.

## Batch Index Regeneration

Not applicable to `--meta` in the vault-index sense -- this sub-mode mutates no knowledge-store
index. Its "batch" write is the set of `meta-builder-agent`-created tasks, which regenerate their
own `TODO.md`/`state.json` via `meta-builder-agent`'s existing pipeline, not via any JSON Index
Maintenance procedure this step otherwise refers to.

## Meta Log Schema

Operations are logged to `specs/telemetry/meta-log.json`:

```json
{
  "version": "1.0.0",
  "operations": [
    {
      "id": "meta_{timestamp}",
      "timestamp": "ISO8601",
      "type": "meta",
      "session_id": "sess_...",
      "target_root": "/home/user/.config/nvim",
      "proposals": {
        "surfaced": 0,
        "created_as_task": 0,
        "noted_only": 0,
        "skipped": 0,
        "task_numbers_created": []
      },
      "notes": ""
    }
  ],
  "summary": {
    "total_meta_runs": 0,
    "total_proposals_created": 0,
    "last_operation": null
  }
}
```
