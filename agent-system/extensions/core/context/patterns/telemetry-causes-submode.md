# Sub-Mode: causes

This file is the COMPLETE and ONLY specification for skill-telemetry's `--causes` sub-mode execution. It MUST be followed exactly -- there is no fuller version of this content anywhere else. The `Sub-Mode: causes` section of `skill-telemetry/SKILL.md` is a pointer here, per `context/patterns/mode-gated-section-loading.md`, and sends an agent to this file whenever `--causes` is dispatched.

A read-only report that turns the issue ledger's recorded clashes into causes. Every ledger
entry is assigned to one of six falsifiably defined delivery causes, to a named residue, or to
the not-delivery-shaped total; each cause is aggregated; and each cause is shown as answered by a
named task, standing on a stated ground, or as the gap. Follows the Shared Sub-Mode Skeleton in
`skill-telemetry/SKILL.md`, with the exemptions stated explicitly below.

**Strictly read-only, and it files nothing.** `--causes` renders. It creates no task, proposes
no task, writes no file, and appends to no log. A cause shown as the gap is filed by a person,
through `/task` or `/telemetry --meta`; this sub-mode names those two surfaces and invokes
neither. No count this sub-mode renders is a gate: friction is a signal to explain, not a thing
to block on, and nothing may refuse, defer or fail on a cause count.

## MANDATORY STOP Exemption (Stated, Not Omitted)

Because `--causes` mutates nothing, it needs no `AskUserQuestion` mutation gate. This is a
sanctioned deviation from the Shared Sub-Mode Skeleton's Interactive Selection (MANDATORY STOP)
step, stated here explicitly: there is nothing to confirm before writing, because nothing is
written.

## The Source Is Outside the Four Tiers

`context/standards/telemetry-guardrails.md` defines four telemetry source tiers. The issue ledger
is not one of them. It is a fifth, separate source -- `specs/central-errors.jsonl` (the
cross-repo log), its rotated generation, and the owning repository's own
`specs/*/issues.jsonl` task logs -- and `--causes` is the only sub-mode that reads it. It is read
through `scripts/delivery-cause-report.sh` exclusively: never by a hand-rolled `jq` over the
ledger files, because the cause taxonomy, the rule table and the provenance rule live in
`scripts/lib/delivery-cause.jq` and a second reading would drift from them. `--causes` consults
none of the four tiers.

## Edge Case Checks

```
1. --causes takes no argument of its own. Any free text after it is ignored, with one line
   saying so.
2. If the reader exits non-zero, display its stderr verbatim and return early. Its only
   non-zero exits are a usage error and a rule module that could not be loaded; an absent or
   empty ledger is NOT an error and renders six causes with zero rows.
```

## Candidate Identification: The One Invocation

There is no candidate set to compute. The sub-mode makes exactly one script call, in the
chained relative form `context/standards/telemetry-guardrails.md`'s cross-repo invocation
discipline requires (the script resolves its repository root from its own invocation path, and
the cross-repo ledger lives in the repository that owns the source store):

```bash
GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"
cd "$GLOBAL_ROOT" && bash .claude/scripts/delivery-cause-report.sh --format text
```

Display the output verbatim. Do not summarise a count without its provenance split, do not
re-sort the causes, and do not drop a zero-row cause: the fixed order and the always-present six
are part of what the report says.

## Dry-Run

`--dry-run` is a no-op for `--causes`: the sub-mode never writes, so there is nothing a dry run
would additionally suppress. It is accepted for CLI consistency with every other sub-mode.

## Verbose

`--verbose` adds two things the text rendering only summarises, both taken from the reader's
JSON form (`--format json`, the default). The JSON object carries every evidencing entry of
every cause and can run to megabytes, so select from it rather than reading it whole:

```bash
GLOBAL_ROOT="${CLAUDE_AGENT_GLOBAL_ROOT:-$HOME/.config/nvim}"
cd "$GLOBAL_ROOT" && bash .claude/scripts/delivery-cause-report.sh \
  | jq '{class_cross_tab, evidence: [.causes[] | {id, evidence}]}'
```

- **The class cross-tab**: one row per normalised class that reached at least one cause, with
  its row count per cause and residue, and `straddling: true` where the class reached more than
  one cause. Classification is made per entry, because one class is recorded for several
  different causes; the cross-tab is the per-class view of that.
- **Full evidence**: every evidencing entry id per cause, with its source, `origin_repo`,
  `task_dir` and the name of the rule that assigned it. An id beginning `cen_` is a
  `central_id` in the cross-repo log; an id beginning `iss_` is an `entry_id` in a task log.

## Execution: How to Read the Report

Present the reader's text output, then -- only if the user asks what a figure means -- explain
it from the points below. Each is a property of the report, not an interpretation to add.

- **Incidents lead.** A count line reads incidents, events, rows. An incident is a distinct
  (`origin_repo`, `task_dir`) pair; an event weights a row by its `tags.occurrence.count`; a row
  is a ledger line. One task that wrote a thousand rows is one incident, so compare causes by
  incidents and treat a row count as a measure of how much was written.
- **Every count carries three provenance labels**, splitting its rows by what their
  `resolution` field rests on:
  - `recorded by an agent` -- an agent wrote the row and set a resolution. It is that agent's
    own report about one row.
  - `constant written by the emitter` -- a script wrote the row. Its resolution is a value the
    script always writes, or a null the script never sets, and says nothing about what was done.
  - `silent` -- an agent wrote the row and set no resolution. Silence means unknown. It never
    means resolved.
- **`undisposed in the ledger's own record`** marks a cause whose agent-written rows are all
  silent. Never restate it as fixed, settled or quiet.
- **The thin-evidence note** marks a cause with fewer rows than the stated floor. The delivery
  tools that hit such a cause do not write to the ledger, so a row appears only when a
  dispatched agent happened to narrate the clash. A small count there is an absence of
  recording, not an absence of the cause.
- **A disposition comes only from the dispositions record**,
  `specs/telemetry/cause-dispositions.json`, which is hand-maintained and which this sub-mode
  never creates or edits. It is never derived from a row's resolution.
  - `answered` -- at least one listed task resolves to a task that is not abandoned. The task is
    shown with its live status, so an answer that is on hold or not started reads as exactly
    that. For a completed answering task the report also shows the rows recorded after its
    completion, with the caveat that another repository receives a fix only on its next
    redeploy.
  - `grounded` -- no task answers, and the record states the ground on which the cause is
    accepted as it stands.
  - `gap` -- neither. This is the report's finding, not a failure of the report. Every cause is
    the gap when the record is absent or does not parse, and the header says which.
- **The record's review status is in the header.** `operator_reviewed: false` means the links
  are a proposal the operator has not confirmed; read every `answered` under it as provisional.
- **Residues are not causes.** They are named, counted places an entry lands when no cause
  claims it, and are never disposed. The size of `delivery surface named, cause unassigned` is
  the honest measure of what the rule table does not yet explain.

**Funnel rule, stated explicitly**: `--causes` performs no follow-on action itself. For a cause
shown as the gap it names the two surfaces that can file -- `/task` for a task a person
describes, `/telemetry --meta` for an agent-system improvement proposal -- and stops. Recording
that a task now answers a cause is a hand edit to the dispositions record, made by a person.

## Batch Index Regeneration

Not applicable -- `--causes` performs no mutation of any kind, so there is no batch to
regenerate an index over.

## Log Entry

None. `--causes` writes no log entry of any kind, under `specs/telemetry/` or anywhere else, and
has no log schema. The optional log another read-only sub-mode may keep does not apply here: a
report that states it writes nothing must leave the tree byte-identical.
