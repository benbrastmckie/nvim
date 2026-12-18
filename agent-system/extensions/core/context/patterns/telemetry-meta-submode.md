# Sub-Mode: meta

This file is the COMPLETE and ONLY specification for skill-telemetry's `--meta` sub-mode execution. It MUST be followed exactly -- there is no fuller version of this content anywhere else. `skill-telemetry/SKILL.md`'s `### Sub-Mode: meta` pointer sends an agent here whenever `--meta` is dispatched, per `context/patterns/mode-gated-section-loading.md`.

Cross-repo agent-system improvement proposals. `--meta` surfaces recurring friction signal
pointing at a named skill, hook, rule, or lifecycle stage/checkpoint, resolves cross-repo targets
via the existing `$GLOBAL_ROOT` mechanism, and delegates task creation to `meta-builder-agent`
rather than reimplementing the `/task` primitive inline. Follows the Shared Sub-Mode Skeleton in
`skill-telemetry/SKILL.md`; deltas below.

Which candidates are itemised, when one attaches to an open task instead of becoming a new one,
and what a proposal must state are governed by `context/standards/cause-first-response.md`. READ
it before Candidate Identification. This file cites it and restates none of it.

## Edge Case Checks

```
1. Resolve target_root (see Target Resolution below)
2. If BOTH discovery sources are empty at target_root -- zero recurring deviation/blocker
   signal from Source 1, AND conclusion-promotion-candidates.sh returns [] from Source 2:
   Display: "No agent-system improvement signal found in this repo's specs/events.jsonl
   (deviation/blocker signal), and no channel (b) promotion candidates recorded. Nothing to
   propose this run."
   Return early.
   -- Either source alone being empty is NOT the early-return condition.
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

**Single-repo signal limitation**: `events.jsonl` is a per-repo file. `--meta` invoked against
`$GLOBAL_ROOT` sees only `$GLOBAL_ROOT`'s own event store, not aggregated signal from every other
repo this agent system runs in, and `events-query.sh`'s `--repo` filter does **not** close this
gap. State it in the output. See `context/standards/telemetry-guardrails.md`'s Cross-Repo Signal
Limitation.

## Candidate Identification: Discovery

Two independent discovery sources feed the candidate list. Both are run every invocation.

**Source 1: Deviation/Blocker Signal.** A candidate is surfaced when deviation or blocker events
pointing at one named skill, hook, rule, or lifecycle stage/checkpoint have been recorded in at
least the standard's threshold of distinct sessions. Read the value from its owner; never write
it here:
```bash
cd "$target_root" && sed -n 's/^RECURRENCE_THRESHOLD=\([0-9][0-9]*\)$/\1/p' \
  .claude/scripts/conclusion-promotion-candidates.sh
```

**Source 2: Conclusion-Stage Channel (b) Promotion Candidates.** The conclusion stage
(`context/contracts/conclusion-stage.md`) records every channel (b) proposal as a
`conclusion_proposal_recorded` event. The promotion reader groups them by cause across
invocations and applies the gate (mandatory chained-relative form):
```bash
cd "$target_root" && causes_json="$(mktemp)" \
  && bash .claude/scripts/delivery-cause-report.sh --format json > "$causes_json" \
  && bash .claude/scripts/conclusion-promotion-candidates.sh --causes-json "$causes_json"
```
Each returned group with `actionable: true` is a candidate, in the reader's own order (recurrence
count descending). The groups that are not actionable are **not itemised**: print one line with
their count ("{N} further causes are recorded below the gate") and carry that count into the
meta log. Nothing is dropped from the event store or from the reader's output; a cause that
recurs passes the gate on a later run. This source is read-only and foreground, and is never
invoked from inside the conclusion stage.

**Extension targeting**: `meta-builder-agent` decides which of this system's extension
directories (`agent-system/extensions/*/`) a proposal should contribute to. **Do not write new
detection logic here.** Rely on the selection step below for a human to correct a mistargeted
proposal.

## Dry-Run

When `--dry-run` is active, display the full candidate list (summary, evidence citations, and the
`meta-builder-agent`-resolved affected area where available, or "core (default -- verify manually)"
when none could be resolved), the below-the-gate count line, and perform **zero task creation**:

```
[DRY RUN] Improvement proposal candidates ({count}):
  - {candidate.summary} (evidence: {event_id_1}, {event_id_2}, {event_id_3}; affected area:
    {affected_area or "core (default -- verify manually)"})
  - ...
{N} further causes are recorded below the gate.

No tasks created.
```

## BacklogReconciliation (Component 4b)

Mirrors `context/workflows/meta-interview.md`'s Interview Stage 4.6 shape exactly: the SAME
shared matcher, the SAME Corroboration Bar filter, and the SAME non-silence posture; only the
proposal-synthesis step below is specific to `--meta`. It applies to candidates from **both**
discovery sources.

**Synthesize one proposal object per candidate**, foreground, before any `AskUserQuestion`:
- `title`: names the recurring cause (Source 2) or the recurring target (Source 1).
- `description`: composed from the CITED ENTRIES' OWN `what_happened` text -- read each citation's
  `{task, entry_id}` pair back from that task's own `issues.jsonl`, and concatenate the distinct
  `what_happened` strings -- plus the citation list itself, rendered as `{task N, entry_id}`
  pairs. The bare class label alone is never a sufficient description. The description then
  states the response in the standard's terms: the ladder rung it stops at, what the change
  removes, and its standing cost.
- `file_scope`: **omitted** for a Source 2 candidate -- that evidence does not reliably name a
  file footprint, and declaring one anyway would mislead the matcher's own specificity test. A
  Source 1 candidate keeps whatever `file_scope` it already carries.
- `id`: the slug `agents/meta-builder-agent.md`'s own Create-slug-from-title step computes from
  this same `title`, following `context/workflows/meta-interview.md`'s `project_name_candidate`
  convention -- computed here, before any task number is allocated, so the verdict's
  `proposal.id` matches the `project_name` `state-write.sh`'s audit-evidence gate will look for.

**Run the shared matcher over the whole batch**, foreground (this skill's own execution, never
inside the dispatched `meta-builder-agent`):
```bash
echo "$proposals_json" | bash .claude/scripts/audit-task-proposals.sh --proposals-file - \
  > "$WORKDIR/backlog-audit-${SESSION_ID}.json"
```
Capture the resulting NDJSON as `backlog_audit_result` (one line per proposed task) unchanged --
this is the exact document the Execution section forwards to `meta-builder-agent`, whose own
`state-write.sh --audit-verdict` call (never re-run or re-judged by that agent) checks coverage.
Without it, every `--meta` task creation fails `state-write.sh`'s audit-evidence gate.

**Route through the shared filter** before rendering, exactly as Interview Stage 4.6 does:
```bash
backlog_filtered=$(jq -c --argjson props "$proposals_json" '
  . as $line |
  ($props[] | select(.id == $line.proposal.id) | .file_scope // []) as $fs |
  ($line | .proposal.file_scope = $fs)
' "$WORKDIR/backlog-audit-${SESSION_ID}.json" | bash .claude/scripts/backlog-prompt-filter.sh)
```

This runs automatically, with no `AskUserQuestion` gate of its own: the rendered Backlog Check
cell is what the existing confirmation question covers.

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
BacklogReconciliation derived for that candidate, per the Multi-Task Creation Standard's
Component 4b/Component 7 convention:
- `genuinely-new` -- no corroborated match in the backlog corpus.
- `covered-by-closed` -- names the discharging artifact's path.
- `duplicate-of-open` / `subset-of-open` -- names the covering open task, and the row is marked
  "attach to task {N}".
- `superset-of-open` / `narrow-open` -- names the open record.
- Every weakly-corroborated or uncorroborated verdict (not promoted past the Corroboration Bar)
  collapses to a compact count rather than an expanded row -- the full verdict data is still
  present in `backlog_audit_result`, never dropped, only the row is narrowed.

For each selected candidate, a second `AskUserQuestion` (or a combined per-row selector) offers:
- **Create as task** -- delegated to `meta-builder-agent` (see Execution below). Not offered for a
  `duplicate-of-open` or `subset-of-open` row unless the operator asks for it by name.
- **Attach to task {N}** -- offered, and listed first, for a `duplicate-of-open` or
  `subset-of-open` row: the candidate's findings are folded into the covering task by
  `context/patterns/backlog-reconciliation.md`'s "Fold Into Existing" procedure, and no task is
  created.
- **Note in report only** -- recorded in the meta-log but no task created
- **Skip** -- discarded entirely

No verdict is applied without the operator's selection at this step, an attach included.

**MANDATORY STOP (Shared Sub-Mode Skeleton, Interactive Selection step). Do NOT delegate task
creation for any candidate without explicit user selection at this step.** This is the
evaluator-outside-the-loop rule from `context/standards/telemetry-guardrails.md`, and it applies
identically to a Source 2 candidate: promotion from recorded evidence to an open task is
deliberate and operator-gated, never automatic.

**Confirmation gate**: before any task is actually created, show the full list of confirmed
"Create as task" candidates and require an explicit "Yes, create tasks" confirmation (Multi-Task
Creation Standard Component 7), including the user's opportunity to select and modify the
proposed tasks before anything is created.

## Execution: Delegation Contract to `meta-builder-agent`

**Task creation delegates to `meta-builder-agent` via the Agent tool. Do not reimplement the
`/task` primitive inline.**

**What is passed**: the one input shape `agents/meta-builder-agent.md` accepts (its Stage 1):
```json
{
  "mode": "prompt",
  "target_root": "{resolved target_root}",
  "collected_answers": {
    "confirmed": true,
    "domain": "agent-system improvements",
    "batch_topic": "{topic chosen per context/patterns/topic-assignment-pattern.md, Mode A batch variant}",
    "task_list": [
      {
        "title": "{proposal.title}",
        "description": "{proposal.description}",
        "evidence_event_ids": ["evt_..."],
        "evidence_issue_citations": [{"task": 0, "entry_id": "iss_..."}]
      }
    ],
    "dependency_map": {},
    "external_dependencies": {},
    "backlog_audit_result": "{the unchanged NDJSON from BacklogReconciliation, one line per proposal}"
  }
}
```
`confirmed` is set to `true` only after this sub-mode's own confirmation gate above; the agent
creates nothing without it. `task_list` holds one entry per confirmed "Create as task"
candidate, built from the proposal object BacklogReconciliation synthesized, title unchanged so
that the agent's slug equals the audit's `proposal.id`. `evidence_issue_citations` (see
`agents/meta-builder-agent.md`'s "Evidence Issue Citations" subsection) is present on a Source 2
entry -- the `{task, entry_id}` array the candidate's own `citations[]` carried -- and absent on
a Source 1 entry, which supplies only `evidence_event_ids[]`; the two are never merged into one
shape. `backlog_audit_result` is the SAME NDJSON document BacklogReconciliation captured,
forwarded unchanged.

**What comes back**: one created `task_type: "meta"` task entry per confirmed proposal, each
with its own task number and TODO.md/state.json entries -- all via `meta-builder-agent`'s own
existing pipeline.

**What `--meta` does with it**: records the returned task numbers and the attached rows in the
meta-log (below) and reports them to the user; performs no further mutation of `specs/state.json`
or `TODO.md` itself.

**Doc-edit-proposal rule**: a proposal whose remedy is "edit file X's prose" (rather than create a
new task) is a **report-only finding**. `--meta` MUST NOT edit any file itself.

**Cross-repo invocation discipline**: every script call this sub-mode makes uses the mandatory
chained relative form -- `cd "$target_root" && bash .claude/scripts/{name}.sh ...` in a single
Bash tool call. See `context/standards/telemetry-guardrails.md`'s cross-repo invocation
discipline.

## Relationship to the Conclusion Stage

Nothing here changes the conclusion stage (`context/contracts/conclusion-stage.md`): its
recording shape and its invariant that **only channel (a) executes, and only on its own explicit
approval**. This promotion path is a LATER, SEPARATE, user-invoked foreground command, reachable
only after its own selection and confirmation gates -- never a fourth channel firing inside the
stage, and the stage never calls into it. A task created through it carries its citations as
durable anchors (`evidence_issue_citations`), never as an assertion that the conclusion stage
itself filed the work.

## Batch Index Regeneration

Not applicable: this sub-mode mutates no knowledge-store index. Its "batch" write is the set of
`meta-builder-agent`-created tasks, which regenerate their own `TODO.md`/`state.json` via that
agent's existing pipeline.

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
        "below_gate": 0,
        "created_as_task": 0,
        "attached": 0,
        "noted_only": 0,
        "skipped": 0,
        "task_numbers_created": [],
        "task_numbers_attached_to": []
      },
      "notes": ""
    }
  ],
  "summary": {
    "total_meta_runs": 0,
    "total_proposals_created": 0,
    "total_proposals_attached": 0,
    "last_operation": null
  }
}
```
