# Interactive Selection Standard

This standard defines patterns for interactive user prompts using AskUserQuestion.

## Overview

Commands that require user input for selection use AskUserQuestion for consistent UX. This standard covers question formatting, option construction, threshold handling, and selection patterns.

## AskUserQuestion Schema

The tool's real call shape has two capacity axes, both measured directly against the installed
`@anthropic-ai/claude-code` package's `AskUserQuestionInput` type (see "Re-deriving These Limits"
below): a call carries 1-4 **questions**, and each question carries 2-4 **options**. Every
threshold rule in this document is built on these two numbers together, not on the option count
alone.

```json
{
  "questions": [
    {
      "question": "string (required, ends with '?')",
      "header": "string (max 12 chars, displayed as a chip/tag)",
      "multiSelect": "boolean (default: false, set per question)",
      "options": [
        {
          "label": "string (action phrase or descriptive noun)",
          "description": "string (consequence, details, or count)",
          "preview": "string (optional, single-select only — see ## Preview Field)"
        }
      ]
    }
  ]
}
```

- `questions`: 1-4 entries per call (`@minItems 1 / @maxItems 4`).
- Each question's `options`: 2-4 entries (`@minItems 2 / @maxItems 4`). The tool supplies its own
  "Other" option automatically — an authored option list MUST NOT add one.
- `header`: hard-capped at 12 characters by the schema itself (see `## Header Format
  Guidelines` — the document previously stated this as a word count, which is not what the
  schema enforces).

### Re-deriving These Limits

These caps are measured, not invented, and can shift on a client version bump. Re-verify them
against the installed package rather than trusting this document:

1. Locate the installed `@anthropic-ai/claude-code` package's `sdk-tools.d.ts` (a global npm
   install, or an npx cache directory such as
   `~/.npm/_npx/<hash>/node_modules/@anthropic-ai/claude-code/sdk-tools.d.ts`).
2. Run: `grep -n -A 45 "AskUserQuestionInput" <path-to-package>/sdk-tools.d.ts`
3. Confirm `questions` still carries `@minItems 1 / @maxItems 4`, each question's `options` still
   carries `@minItems 2 / @maxItems 4`, and `header` is still documented as a 12-character cap.

## Question Format Guidelines

### Question Types

| Type | Format | Example |
|------|--------|---------|
| Confirmation | "Should {action}?" | "Should these 5 tasks be archived?" |
| Selection | "Which {items} should {action}?" | "Which task types should be created?" |
| Choice | "How should {items} be {action}?" | "How should TODO items be grouped?" |
| Filter | "Select {items} to {action}:" | "Select TODO items to create as tasks:" |

### Question Best Practices

- Start with action verb or question word
- Include count when relevant (e.g., "these 5 tasks")
- Keep under 80 characters
- Avoid jargon or technical terms

## Header Format Guidelines

Headers appear above the question in the UI.

### Format Rules

- **Length**: max 12 characters — a hard schema cap, not a word count (the tool's own prose:
  "Very short label displayed as a chip/tag (max 12 chars)").
- **Case**: Title Case — a project convention, not a tool limit.
- **Content**: Noun phrase describing the selection type

### Header Examples

| Good | Bad | Reason |
|------|-----|--------|
| Task Types | Select the task types you want | Too long (exceeds 12 chars) |
| TODO List | todos | Not Title Case |
| Confirm | Are you sure? | Question, not noun |
| Orphans | Orphaned Directories Found in Specs | Too long (exceeds 12 chars) |
| Doc Updates | claude suggestions | Not Title Case |

## Label Format Guidelines

Labels are the clickable/selectable options.

### Label Patterns

| Pattern | Use Case | Example |
|---------|----------|---------|
| Action phrase | Single actions | "Track all orphans" |
| Descriptive noun | Item types | "fix-it task (8 tags)" |
| [Group] prefix | Grouped items | "[Group] Bimodal fixes (3 issues)" |
| [Individual] prefix | Single items | "[Individual] Fix parser error" |

### Label Best Practices

- Keep under 60 characters — a **project readability convention**, not a tool limit; the tool
  schema's only guidance on `label` is "concise (1-5 words)" and carries no character count.
- Include count in parentheses when relevant
- Use consistent verb forms (imperative: "Track", "Skip", "Create")
- Add prefixes for mixed group/individual lists

### Standard Option Labels

| Label | Use Case |
|-------|----------|
| "Select all N items" | Fixed triage-gate option whenever `N > 4` (see `## Threshold Guidelines`'s "The >4 Verdict") — independent of how large `N` is, not gated on a specific bracket |
| "Narrow by {axis}" | Triage-gate option when a grouping axis exists |
| "Choose specific items" | Triage-gate option that proceeds to the packing or batched-calls tier |
| "Skip" / "Skip all" / "Cancel" | Decline selection without action |
| "Keep as grouped tasks" | Preserve groupings |
| "Expand into individual tasks" | Break down groups |
| "Show issues and select manually" | Third-tier drill-down |

## Description Format Guidelines

Descriptions provide context for each option.

### Description Patterns

| Pattern | Use Case | Example |
|---------|----------|---------|
| Consequence | Actions with effects | "Move to archive/ and add state entries" |
| Item details | Grouped selections | "Critical: 1, High: 2 \| Files: Soundness.lean" |
| Count summary | Bulk operations | "Creates 5 tasks (one per selected group)" |
| Source reference | Filtered items | "From: Bimodal fixes group" |

### Description Best Practices

- Keep under 100 characters — a **project convention**; the tool schema places no length
  guidance of any kind on `description` (it is documented only as free-form "explanation of what
  this option means or what will happen if chosen").
- Use `|` as visual separator for multiple info types
- Start with most relevant info
- Avoid redundancy with label

## Option Rendering Helper

A code call site (shell or jq) renders every option through
`scripts/lib/option-render.jq` — the single executable definition of the rules below.
A markdown-authored call site (an agent-read skill or workflow document has no execution engine
to call into) follows this section by citation instead of restating these values inline; cite
the section by name rather than repeating a width or vocabulary literal at the call site.

**Severity vocabulary.** Title Case, exactly four values: `Critical`, `High`, `Medium`, `Low`.
An upstream token outside this set is never passed through silently — the module's
`severity_label` renders it as `Unknown(<token>)` so a drifted or misspelled token is noticed
rather than hidden.

**Two location shapes, deliberately not unified.** An item-level location is
`{file}:{line}` (collapsing to bare `{file}` when `line` is absent, and to empty when both are
absent) — the module's `item_location`. A group-level summary is the separate
`Files: a, b, c...` shape — the first three files joined with `, `, with an ASCII ellipsis
appended only when more remain — the module's `group_file_list`. These stay separate because
they answer different questions: `item_location` names the one file a single item belongs to;
`group_file_list` names representative files across many items in a group-level summary. Do not
collapse one into the other.

**Truncation: word-boundary only, at one width.** The named width is **60** characters
(`label_width` — the one place this number exists in executable form). Truncation breaks at the
last whitespace at or before the limit, appending an ASCII `...`; it falls back to a hard
character break only when a single token with no whitespace at all exceeds the width on its own.
A bare character slice (`text[:N]`, `.[0:N]`, or equivalent with no word-boundary check) is
prohibited at every site — this is exactly the defect class a mechanical lint
(`scripts/lint/lint-option-rendering.sh`) exists to catch.

**Description: one clause, never restating the label.** A description adds the detail the label
does not already carry — severity, location, or (in the multi-group case only) which group an
item came from. It is not a second rendering of the label's own content.

**Group label: stated once, not per option.** When a selection has narrowed to exactly one
group, that group is fully determined and belongs in the question text — a per-option `From:
{group}` clause on every option is pure redundancy and is dropped. When a selection spans more
than one group, a per-item group tag is the only way an operator can tell which group a
flattened item came from, so it is kept, compacted to `From: {group}` rather than removed. The
module's `render_option` takes this as its `include_group_label` option (false by default).

**Follow-up not built here**: once ceiling adoption reaches `tier-selection.sh`'s own
packed-call chunking, a chunk whose contents span several groups could instead name its
dominant group once in that chunk's own `question`/`header`, removing even the compacted
per-item tag. This depends on a ceiling-adoption change outside this section's scope and is
recorded here as a forward pointer only, not designed or built.

**Cross-reference for a code call site**: `scripts/lib/option-render.jq` defines
`severity_label`, `item_location`, `group_file_list`, `truncate_label(width)`, and
`render_option(item; opts)` — the five functions implementing every rule stated above. A reader
checking the two surfaces for agreement should find this section's prose and that module's
constants in lockstep; if they diverge, the module is normative for a code call site and this
section needs correcting.

## Preview Field

`preview` is an optional per-option field, rendered side-by-side with the question (content is
either markdown in a monospace box, or a self-contained HTML fragment — the variant depends on
the client build, so a consumer adopting `preview` must confirm which one its client renders).

- **Single-select only.** The tool documents it as unavailable for a `multiSelect: true`
  question — "previews are only supported for single-select questions (not multiSelect)".
- **Good fit**: the triage-gate and narrowing-axis questions this standard's corrected model
  introduces (`## Threshold Guidelines`) are single-select, making them the natural home for a
  richer side-by-side preview of what each triage choice means.
- **Not a substitute for `description`.** `description` remains the only per-item detail channel
  available inside a `multiSelect` question — `preview` cannot stand in for it there.

## Threshold Guidelines

Selection UI behavior is keyed to the two capacity axes in `## AskUserQuestion Schema`: 4 options
per question, and 1-4 questions per call — a single call's real ceiling is 4 questions x 4
options, not one question x 4 options.

| Item Count (N) | Behavior |
|---|---|
| N <= 4 | Direct selection: one question, no batching, no grouping |
| 5 <= N <= 16 | Single-call packing: partition into up to 4 chunks of up to 4 items and issue ONE call carrying up to 4 independent `multiSelect` questions, each `header` naming its chunk within the 12-character cap |
| N > 16, a natural grouping axis exists | Triage-gate narrowing first, then recurse into the packing tier above on the narrowed set |
| N > 16, no grouping axis | Batched successive calls, each itself using the packing tier, carrying an explicit "N of M" progress statement in the question text |

This model is stated once, here. It must not be re-derived or restated at a consumer — see
`specs/580_interactive_selection_option_ceiling/records/consumer-handoff.md` for every consumer
this model obliges to change.

### The >4 Verdict

For any `N > 4`, the first call issued is always a single-select triage gate of at most 4
options: **"Select all N items"**, **"Narrow by {axis}"** (included only where a grouping axis
genuinely exists), **"Choose specific items"**, and **"Cancel"**. The triage gate's answer then
routes per the table above:

- **"Select all N items"** — no further question is asked; treat the entire set as selected.
- **"Narrow by {axis}"** — narrow the set by the chosen axis, then re-apply this same decision
  (the table above) to the narrowed set, recursing through another triage gate if the narrowed
  set is still `> 4`.
- **"Choose specific items"** — the full, unnarrowed set of size `N` proceeds through the
  packing tier (`5 <= N <= 16`) or the batched-calls tier (`N > 16`), whichever the table's
  `Item Count` column selects.
- **"Cancel"** — see "Abandonment Rule" below.

This settles the strategy for every `N > 4` on one mechanism (triage gate, then route), rather
than forcing a choice between narrowing-first and batching: the tool's own runtime validator
documents the remedy for "more than 4" as *group or split if you have more* — both halves are
used, in sequence, not one or the other.

### Accumulation Rule

Each call's `multiSelect` answers are unioned into one running selection set keyed by a **stable
item identifier** — carried in the option's `description`, or an out-of-band index map — never by
array position. Position is not stable: it shifts between a group list and a per-item list
rebuilt from a filtered subset, so a position-keyed union silently selects the wrong items after
narrowing.

### Answer-Map Constraint

The call's `answers` output is a map keyed by **question text** (`question text -> answer
string`). Two questions packed into the same call therefore MUST carry distinct question text —
identical question text collides in that map and silently drops one question's answer.

### Abandonment Rule

When the operator skips a question, dismisses the card, or replies in chat instead of answering,
stop issuing further calls, **keep every selection already accumulated**, and report the partial
result explicitly (e.g. "selected 11 of 34 before stopping"). Detect this from the text actually
delivered in `answers`/`response` — the output's `unanswered` field is explicitly documented as
not visible to the model ("The model does not see this field; put the text it should read in
`answers`"), so an agent structurally cannot branch on it. The `afkTimeoutMs` field is a distinct
outcome (the dialog auto-resolved after operator idle time) and is not itself an abandonment
signal — see `## Error Handling`.

### Threshold Implementation

```
if items.length <= 4:
    ask_single_question(items)
else:
    choice = ask_triage_gate(items)   # <=4 options; see "The >4 Verdict" above
    if choice == "Cancel":
        abandon()                     # see "Abandonment Rule" above; keep accumulated selections
    elif choice == "Select all N items":
        select_all(items)
    elif choice == "Narrow by {axis}":
        narrowed = narrow_by(items, axis)
        apply_threshold(narrowed)     # recurse through this same decision
    elif choice == "Choose specific items":
        if items.length <= 16:
            chunks = partition(items, max_chunks=4, max_per_chunk=4)
            ask_packed_call(chunks)           # one call, up to 4 multiSelect questions
        else:
            for i, batch in enumerate(batched(items, size=16)):
                chunks = partition(batch, max_chunks=4, max_per_chunk=4)
                ask_packed_call(chunks, progress=f"{i+1} of {total_batches}")
```

### Single-Pick From an Open-Ended Candidate Set

`### The >4 Verdict` above is an **inclusion-selection** mechanism: it answers "which subset of
N items." It does not apply when the question is "which ONE of N candidates" — its "Select all
N items" arm is meaningless when exactly one item is ever chosen, and bending the triage gate to
fit would produce a nonsensical option on every call. A consumer picking exactly one item from
an open-ended, externally-sourced candidate set (more candidates may exist than any one call can
show, and the set size is not known in advance) uses the shape below instead, stated once here
rather than re-derived at each call site.

**The shape.** One single-select question, filling the four-option ceiling exactly:

- Up to 3 authored candidate options, ranked (see "Ranking rule" below).
- Exactly 1 authored decline option (e.g. "Skip" / "None").

No other option is authored for this question. With fewer than 3 candidates, the question
carries only as many candidate options as exist, plus the one decline option — it is never
padded to a fixed count.

**Free entry is not authored.** `## AskUserQuestion Schema` already states the tool supplies its
own "Other" option automatically and that an authored list MUST NOT add one. A requirement that
free entry always be reachable is satisfied by the tool itself, not by a fifth authored option —
authoring one would violate the schema. The question text names free entry as the route for a
candidate not among the options shown (e.g. "not listed? type a login").

**Overflow is stated, never selectable.** When the full candidate set is larger than the 3 shown,
the omitted count is reported as text, not as an option — a "more..." option would consume one of
the four slots while answering nothing. State it in the question or description text in the
shape `"{shown} of {total} shown, most-corroborated first"` (e.g. "3 of 9 shown, most-corroborated
first"). Print the whole candidate set in full before the question is asked, so the operator can
see every candidate the four slots cannot show, even though only 3 are offered as options.

**Ranking rule.** Rank by corroboration first: a candidate attested by more than one source
outranks a candidate attested by only one. Recency is the tie-break among candidates with equal
corroboration. This is the mechanical form of preferring an actually-active candidate over one
that merely appears on a single, possibly stale, source.

**Zero-candidate case.** When no source yields any candidate at all, the schema's own two-option
minimum still applies, so the question carries exactly two authored options — a decline option
and a "stop, attach by hand later" option — relying on the tool's own free entry for anyone who
wants to type a value directly rather than decline or stop.

**Rendering.** Every option in this shape follows `## Option Rendering Helper` by citation: the
per-candidate source tag belongs in the `description` field, word-boundary truncation stays at
that section's one named width, and no width or vocabulary literal is restated inline at the call
site.

## Selection Patterns

### Confirmation Pattern

Single yes/no decision with consequences.

```json
{
  "question": "Found 3 orphaned directories. Track them in state files?",
  "header": "Orphans",
  "multiSelect": false,
  "options": [
    {
      "label": "Yes, track all",
      "description": "Move to archive/ and add state entries"
    },
    {
      "label": "No, skip",
      "description": "Only archive tracked tasks"
    }
  ]
}
```

### Multi-Selection Pattern

User selects from multiple items.

```json
{
  "question": "Select TODO items to create as tasks:",
  "header": "TODO Selection",
  "multiSelect": true,
  "options": [
    {
      "label": "Add LSP configuration",
      "description": "src/config/server.ext:67"
    },
    {
      "label": "Implement helper function",
      "description": "utils/helpers.lua:23"
    }
  ]
}
```

### Tiered Selection Pattern

Progressive refinement of selection.

**Tier 1: Group selection** (shown with one option for brevity; the full `options` array holds
at most 4 — if there are more than 4 groups, Tier 1 itself is an `N > 4` case and must go through
`## Threshold Guidelines`'s triage gate before this question is asked)
```json
{
  "question": "Which task groups should be created?",
  "header": "Task Groups",
  "multiSelect": true,
  "options": [
    {
      "label": "[Group] Bimodal fixes (3 issues)",
      "description": "Critical: 1, High: 2 | Files: Soundness.lean"
    }
  ]
}
```

**Tier 2: Granularity selection**
```json
{
  "question": "How should selected groups be created?",
  "header": "Granularity",
  "multiSelect": false,
  "options": [
    {
      "label": "Keep as grouped tasks",
      "description": "Creates 2 tasks (one per selected group)"
    },
    {
      "label": "Expand into individual tasks",
      "description": "Creates 6 tasks (one per issue)"
    }
  ]
}
```

### Packed-Call Example (5 <= N <= 16 tier)

A single call carrying multiple `multiSelect` questions, each covering one chunk of up to 4
items. Question text MUST differ across the packed questions (`answers` is keyed by question
text — see "Answer-Map Constraint" above), and each `header` names its chunk within the
12-character cap:

```json
{
  "questions": [
    {
      "question": "Which items in chunk 1 of 3 should be selected?",
      "header": "Chunk 1/3",
      "multiSelect": true,
      "options": [
        { "label": "Add LSP configuration", "description": "src/config/server.ext:67" },
        { "label": "Implement helper function", "description": "utils/helpers.lua:23" }
      ]
    },
    {
      "question": "Which items in chunk 2 of 3 should be selected?",
      "header": "Chunk 2/3",
      "multiSelect": true,
      "options": [
        { "label": "Fix parser error", "description": "parser/lex.lua:14" }
      ]
    }
  ]
}
```

## Decision Tree: Confirmation vs Selection

```
Is there exactly one choice to make?
├── Yes → Confirmation Pattern
│   └── Use multiSelect: false with Yes/No options
└── No → Selection Pattern
    ├── Can user select multiple? → multiSelect: true
    └── Must choose one? → multiSelect: false with options
```

## Implementation Examples

### Reference Implementation: /meta

The `/meta` command demonstrates the full multi-task creation standard with interactive selection:
- Stage 5 (ReviewAndConfirm): Confirmation pattern
- Uses proper header/label/description formatting
- Implements dependency visualization

### Reference Implementation: /fix-it

The `/fix-it` command demonstrates tiered selection (task types -> individual items -> topic
grouping) and empty selection handling (no tasks created). Its threshold handling still
prescribes the retired ">20 items" bracket (see
`specs/580_interactive_selection_option_ceiling/records/consumer-handoff.md`) and is **not yet
conformant** with this standard's triage-gate model — it is cited here for the tiered pattern
only, not as a reference implementation of the corrected threshold handling.

## Empty Selection Behavior

When user makes no selection or selects "Skip":

1. **Do not create any tasks/items**
2. **Do not prompt again**
3. **Report clearly**: "No tasks created (user selected none)"
4. **Continue to next step** if in multi-step flow

## Error Handling

| Error | Response |
|-------|----------|
| Empty options array | Log error, skip prompt, continue |
| All options filtered | Show "No items match criteria" message |
| Selection timeout (`afkTimeoutMs` present — dialog auto-resolved after operator idle time) | Preserve state, allow retry; distinct from an operator-driven skip, dismissal, or chat reply, which is handled by the Abandonment Rule in `## Threshold Guidelines` |
| Invalid selection index | Re-prompt with error message |

## Related Standards

- [command-output.md](../formats/command-output.md) - Output formatting for command results
- [multi-task-creation-standard.md](../../docs/reference/standards/multi-task-creation-standard.md) - Full multi-task workflow
- `scripts/lib/option-render.jq` - the executable definition the `## Option Rendering Helper` section above documents for a code call site
- `scripts/lint/lint-option-rendering.sh` - mechanical enforcement catching a drifted width literal, a bare character-slice label, or a lowercase severity token
