# Milestone Assignment Pattern

**Created**: 2026-12-17
**Purpose**: Canonical reference for proposing, inheriting, and recording a milestone at
task-creation time
**Audience**: Commands and skills that create tasks

## Overview

Membership in a milestone has exactly one home: `roadmap_milestones[].batches[].task_ids` in
`specs/state.json`. This document is the one home of the *judgment* that decides what goes
there at creation time — the ranking, the evidence, the three answers, the inheritance rule, the
non-interactive default, and the bounds on the write.

Every task-creation surface reaches this file by path and carries no copy of its rules. A
surface carries at most a reference, a capture variable, and the step that renders the result
into a confirmation it already shows. The ranking rules below appear nowhere else.

Before this pattern existed, batch membership was written only by `roadmap-agent` in a separate
`/roadmap` pass, so a newly created task sat outside every milestone until someone ran one. An
unplaced task counts towards no milestone's completion, is reached by the next-batch walk only
through its mechanical fallback, and belongs to no slice.

The `AskUserQuestion` schema used in this document (`question`, `header`, `multiSelect`,
`options: [{label, description}]`) is a copy, not the source of truth — see
`context/standards/interactive-selection.md` for the authoritative tool schema definition.

### Milestone assignment is NOT mandatory

**`none` is a first-class recorded answer.** Unlike topic assignment — whose
`context/patterns/topic-assignment-pattern.md` carries a Mandatory Assignment Guarantee and
permits no creation-time bypass — a task may legitimately belong to no milestone, and that
answer is *recorded* rather than inferred from silence. Do not import the topic pattern's
guarantee here by analogy; it does not apply.

The distinction this buys is the point of the design: `milestone_disposition` present with
`disposition: "none"` means **decided**, and the field absent means **never asked**. Later
counts over the open backlog can tell one from the other, which a bare absence cannot express.

No gate anywhere refuses a task for having no milestone. There is no "every task must be in a
milestone" rule, and this pattern must not grow one.

### Three Assignment Modes

| Mode | Used by | Question shown? | State written |
|------|---------|-----------------|---------------|
| **A: Propose** | `/task` create (Step 5.8), `/meta` interview Stage 4.9, `/fix-it` Step 8.2d | Only `/task`, and only on an `ambiguous` verdict; `/meta` and `/fix-it` render into a confirmation they already show | `roadmap_milestones[].batches[].task_ids`, or `milestone_disposition` on the `none` branch |
| **B: Inherit** | `/spawn` Stage 10.6; any task filed from a member | No | Same as Mode A, with the parent's milestone |
| **C: Non-Interactive Default** | Any caller with no human available (`orchestrator_mode`, a programmatic creation, `/fix`'s pre-set bindings) | No, never | Same as Mode A, or `milestone_disposition` plus a visible notice |

---

## Mode A: Propose

### Part (i): Probe the store first

A repository with no milestone layer behaves exactly as it did before this pattern existed.
Probe before anything else, and on `none` skip the entire step **silently** — no notice, no
binding, no question:

```bash
source .claude/scripts/lib/roadmap-entries-lib.sh
shape=$(roadmap_entries_shape specs/state.json)
if [[ "$shape" == "none" ]]; then
  : # no milestone layer in this store; skip milestone assignment entirely
fi
```

`roadmap_entries_shape` prints `milestones`, `flat`, or `none`. Both `milestones` and `flat`
proceed; only `none` skips.

### Part (ii): The `propose` procedure

**Input**: `{dependencies, file_scope, audit_verdicts, topic}` for the task being created, plus
the non-closed milestones from `roadmap_entries_batches specs/state.json` (which already filters
to milestones whose `progress.status` is not `"closed"`).

**Output**: `{candidates[], evidence[], verdict}` where `verdict` is one of `clear`,
`ambiguous`, `none`.

**Ranked signals.** Evaluate in order and **stop at the first non-empty rank**. A later rank is
never consulted once an earlier one yields anything:

| Rank | Signal | Source |
|------|--------|--------|
| (a) | A declared dependency on a task that is a member of a non-closed milestone | the new task's own `dependencies[]` |
| (b) | A file path shared with a member | `shared_paths` on the open-side verdicts of `audit-task-proposals.sh`, which every creation surface already runs; falling back to a direct `file_scope` overlap where the surface declares one |
| (c) | The task's topic, where that topic resolves to **exactly one** non-closed milestone | the new task's `topic` |

**Verdict rule.** Map the first non-empty rank's hits to the set of distinct milestones they
point at:

- exactly one milestone -> `clear`
- two or more milestones -> `ambiguous` (**never** `clear`, no matter how strong the signal)
- every rank empty -> `none`

A non-unique topic is therefore `ambiguous`, not `clear`. This matters in a repository with one
dominant topic: `agent-system` alone spans eight open milestones in this store, so rank (c)
there is almost always ambiguous rather than decisive.

### Part (iii): Never on wording alone

**A milestone is never proposed on wording alone.** Lexical similarity between a task's
description and a milestone's `title`, `aim`, or `gate` is not a signal and does not appear in
the table above. There is no rank (d). A task whose description merely sounds like a milestone,
with no dependency, no shared path, and no uniquely-resolving topic, gets the `none` verdict and
is offered `none` first.

### Part (iv): The question, on `ambiguous` only

The `ambiguous` verdict is the one case that asks. Exactly one three-option `AskUserQuestion`,
within the 2-4 option ceiling in `context/standards/interactive-selection.md`:

```json
{
  "question": "Assign this task to a milestone?",
  "header": "Milestone",
  "multiSelect": false,
  "options": [
    {"label": "<top candidate id and title>", "description": "<the evidence line, see below>"},
    {"label": "A different open milestone...", "description": "Free-text follow-up to name another non-closed milestone"},
    {"label": "None", "description": "Recorded as a deliberate disposition, not left unasked"}
  ]
}
```

The "A different open milestone..." branch is resolved by a free-text follow-up in the next
conversational turn, exactly as the topic pattern's "New topic..." branch is — `AskUserQuestion`
has no `freeText` variant. Validate the answer against the non-closed milestone ids from
`roadmap_entries_batches`; re-prompt on an unrecognized id.

On the **`none` verdict**, offer `None` **first** in the options array. A task with no evidence
for any milestone is offered none first, not last.

On the **`clear` verdict**, ask nothing. Bind the milestone and state the assignment in the
surface's own output with the way to change it.

**Every rendered label routes through `scripts/lib/option-render.jq`'s `label_width: 60`** for
word-boundary truncation — never a bare character slice. A markdown-authored call site with no
execution engine follows the equivalent prose convention in
`context/standards/interactive-selection.md`'s "## Option Rendering Helper" section.
`lint-option-rendering.sh` (gate 32) scans `context/workflows/meta-interview.md`,
`skills/skill-fix-it/SKILL.md` and `skills/skill-spawn/SKILL.md`, three of this pattern's own
callers.

### The evidence line

The proposal **prints** the evidence beside the candidate, so the evidence is shown and not
merely consulted. One line, naming the signal, the concrete thing, and the member it came from:

| Rank | Evidence line |
|------|---------------|
| (a) | ``depends on #559, a member of M22`` |
| (b) | ``shares `scripts/lib/roadmap-entries-lib.sh` with #862, a member of M22`` |
| (c) | ``topic `slice-workflow` resolves to M22 alone`` |
| none | ``no dependency, shared path, or uniquely-resolving topic`` |

A proposal with no evidence line is a defect. The line is what makes the verdict checkable by
the reader, and it is what distinguishes this from a wording match.

---

## Mode B: Inherit

A task spawned or filed from a member of a milestone takes **that member's milestone**, because
the milestone cannot close without it. No ranking cascade runs and no question is asked.

**Caller locations**:
- `/spawn N` — the spawned unblock task inherits the blocked parent's milestone
- any surface that files a follow-up task from a member

### Canonical bash

```bash
source .claude/scripts/lib/roadmap-entries-lib.sh

parent_milestone=$(roadmap_entries_batches specs/state.json \
  | jq -r --argjson p "$parent_task_num" \
      'select(.task_ids | index($p)) | .milestone // empty' \
  | head -1)

if [[ -n "$parent_milestone" ]]; then
  : # inherit: write the new task into that milestone (see "The Write" below)
else
  : # parent is itself unplaced: fall back to Mode C's deterministic default
fi
```

`roadmap_entries_batches` emits one compact JSON object per line carrying `milestone`,
`task_ids`, `description`, `rationale` and `flags`, in milestone-then-batch order, for every
batch of every non-closed milestone. In the flat store shape `milestone` is `null`, so a flat
store inherits the parent's *batch* rather than a milestone id.

When the parent is itself unplaced, Mode C applies — never a silent no-op.

---

## Mode C: Non-Interactive Default

When no human is available to answer an `AskUserQuestion` — `orchestrator_mode == true`, a
programmatic creation, or a caller that has pre-set its own bindings — **the caller never
blocks**. No `AskUserQuestion` is invoked for milestone assignment on this path.

**Deterministic default** (apply in order, stop at the first that resolves):

1. **Inherit** — if a parent/source milestone exists (Mode B), use it.
2. **Take the clear candidate** — else, run Mode A's `propose` procedure and use its result if
   and only if the verdict is `clear`. An `ambiguous` verdict is **not** resolved by taking the
   top candidate; it falls through to step 3.
3. **Record `none` plus a notice** — else, write `milestone_disposition` (see below) and emit a
   visible `[milestone:auto]` notice to the transcript naming which of inherit/clear-candidate
   did not resolve. This is never a silent no-op.

Step 3's notice is the non-interactive analogue of offering `none` first: the disposition is
recorded as decided, and the transcript says it was decided mechanically rather than by a human.

### The non-interactive escape valve

A surface's milestone step begins by checking whether a `$milestone_choice` (or
`$milestone_disposition_json`) binding is **already set non-empty**. If it is, a programmatic
caller has resolved the question in its own flow: skip the judgment and the `AskUserQuestion`
entirely and use the pre-set value. This is the mechanism that satisfies "a non-interactive
creation completes without a prompt", and the mechanism by which `/fix` inherits `/task`'s step
without carrying a copy of it.

---

## The Write

**Membership goes into the SAME `state-write.sh` filter that creates the task** — one jq filter,
one mutex, one atomic write — so `task_ids` never names a not-yet-existing task.
`validate-state.sh` Check 13(a) is what this protects. A separate helper script cannot give that
guarantee, which is why none exists.

Read every binding through `$ARGS.named.*` and `del` it when absent, following the
`route_verdict` / `dependency_rationale` precedents already in each surface's filter, so the one
filter compiles and runs whether or not the milestone step produced a value. A bare `$milestone`
reference is a jq compile error when the flag was not passed.

### Join or form a batch

**Prefer joining an existing batch to forming one**, and join only when **both** hold:

1. the evidence that produced the candidate points at **that specific batch's own members**, and
2. the batch holds **fewer than 8** task ids (`MAX_TASKS = 8`, `lint/lint-roadmap-batch-proposals.sh`
   finding (c)).

Otherwise append a **new batch at the END** of that milestone's `batches` array, where array
position is priority (`context/formats/roadmap-entry-template.md`). A newly formed batch needs a
non-empty `description` of **at most 100 characters** (Check 13(c)); author a plain factual one
naming the evidence, for example ``Filed at creation; shares roadmap-entries-lib.sh with #862``.
State in the surface's output that `roadmap-agent` owns replacing it.

A task id may appear in **at most one batch across all milestones** (Check 13(b)), so the write
is single-shot and idempotent: a task already present in a batch is never added to a second one.

### What stays with roadmap-agent

`roadmap-agent` keeps the judgment over **order, batch shape, and descriptions**, and **may move
the task later**. Creating a milestone, reordering milestones, and re-describing one stay with
it entirely. This pattern places a new task; it never reshapes the roadmap.

### The `none` disposition

On the `none` branch — and **only** on the `none` branch — write `milestone_disposition` to the
task's own `active_projects[]` entry:

```json
{
  "disposition": "none",
  "decided_at": "2026-12-17T10:30:00Z",
  "decided_by": "/task",
  "rationale": "no dependency, shared path, or uniquely-resolving topic"
}
```

`rationale` is optional and capped at 140 characters. `disposition` is a single-value enum,
`"none"`.

**Never write a positive duplicate of batch membership.** The positive answer already has
exactly one home in `roadmap_milestones[].batches[].task_ids`, and a second copy would diverge on
`roadmap-agent`'s first move. Absent means never asked; present means decided.

### Regeneration and commit

After any membership write — and only then — regenerate the rendered roadmap and carry its
output path into the surface's own commit pathspec:

```bash
source .claude/scripts/lib/roadmap-entries-lib.sh
bash .claude/scripts/roadmap-integration.sh --regenerate
roadmap_out=$(roadmap_entries_output_path specs/state.json)
# append "$roadmap_out" to the surface's existing commit pathspec
```

Resolve the path through `roadmap_entries_output_path`, which honours
`roadmap_context.output_path`, never a hardcoded `specs/ROADMAP.md`.

A `milestone_disposition`-only write touches `specs/state.json` alone and needs no regeneration.

---

## State Update Reference

| Call | Role |
|------|------|
| `bash .claude/scripts/state-write.sh` | The write — fused into the surface's own task-creation filter, never a separate call |
| `bash .claude/scripts/roadmap-integration.sh --regenerate` | The render, after a membership write |
| `roadmap_entries_shape specs/state.json` | The store probe (`milestones` / `flat` / `none`) |
| `roadmap_entries_batches specs/state.json` | The non-closed milestones and their batches |
| `roadmap_entries_output_path specs/state.json` | The rendered roadmap's own path |

The three accessors are sourced from `.claude/scripts/lib/roadmap-entries-lib.sh`. Never write
jq against `roadmap_milestones` inline; the two store shapes are that library's problem, not a
caller's.

---

## Related Documentation

- `.claude/context/patterns/topic-assignment-pattern.md` — the sibling creation-time assignment
  pattern this one is structured on; note its Mandatory Assignment Guarantee does NOT apply here
- `.claude/context/formats/roadmap-entry-template.md` — milestone and batch entry shape, the
  100-character `description` bound, and array-position-is-priority
- `.claude/context/standards/interactive-selection.md` — the authoritative `AskUserQuestion`
  schema and the Option Rendering Helper convention
- `.claude/rules/state-management.md` — state write patterns and the append-only artifact rule
- `.claude/context/patterns/jq-escaping-workarounds.md` — jq safety (Issue #1132)
- `.claude/docs/reference/standards/multi-task-creation-standard.md` — Component 9 and the
  per-surface compliance record
