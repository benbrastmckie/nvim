# Task Creation Standard

## Purpose

Defines **landing target**, the one concept that gives a research-only task a reachable
lifecycle terminus, and states the two places that concept is wired in: a creation-time gate on
report-only descriptions, and a research-phase completion contract naming where findings will
land. Every other file that touches either half points at this file by path and section name
rather than restating the definition.

It also states the **description budget**: what a task description holds and how long it may
be.

## Core Principles

1. **One definition, many pointers**: "landing target" is stated exactly once, in this file.
   `commands/task.md`, `context/workflows/meta-interview.md`,
   `context/formats/report-format.md`, and `context/formats/return-metadata-file.md` each
   reference this section by name rather than repeating the four kinds or the gate contract.
2. **A report is a vehicle, not a destination.** A task whose only declared deliverable is a
   report, a verdict, an investigation, or a recommendation has no durable outcome — it has no
   *declared* destination for its findings, which is the gap this standard closes, not an
   absolute claim that no such task can ever reach completion.
3. **Exactly one escape hatch, declared on the task itself.** A task may be marked, at creation,
   as one that will be abandoned on completion. That records the no-durable-output case as
   intent rather than leaving it for later backlog archaeology to discover.
4. **A located obstruction is a complete outcome.** A research round that genuinely cannot name a
   landing target records that fact, with enough content to rest honestly, rather than leaving
   the task to rest silently with no declared destination at all.

## Definition: Landing Target

A **landing target** is a durable artifact OUTSIDE `specs/` that a task's findings will end up
in. Four admissible kinds:

1. **A library module** — source code that ships.
2. **A theorem-index or ledger row** — a tracked record in a maintained index. Live examples in
   this system: `SORRY_REGISTRY.md` and `TACTIC_REGISTRY.md` (both named in
   `context/standards/task-management.md`'s Command Integration section), and this extension's
   own `index-entries.json`.
3. **A document or manual section.**
4. **A tracked probe under `specs/evidence/`** — narrow, not a default. It qualifies only
   because that one location is tracked and guarded by the consumer repository's own
   construction. The archival-loss risk it hedges against is a property of a repository whose
   `.gitignore` excludes `specs/archive/`; it is never asserted as this framework's universal
   behaviour, because not every repository's `specs/archive/` is gitignored.

**Non-example, stated explicitly**: a report under `specs/{NNN}_{SLUG}/reports/` is NOT a
landing target. The report is the vehicle that carries a finding; the landing target is where
that finding durably lives afterward. A research-only task with no declared landing target has
no *declared* destination — not an unconditional inability to ever reach `[COMPLETED]` — and
that absent declaration is exactly what the gate below and the research-phase contract in
`context/formats/report-format.md` and `context/formats/return-metadata-file.md` close.

## Creation-Time Gate

At task creation, refuse or re-prompt on a description whose only declared deliverable is a
report, a verdict, an investigation, or a recommendation with no landing target named.

**Exactly three admissible resolutions, no fourth silent path**:

1. **A named target** — the description states which of the four admissible kinds the findings
   will land in, and where.
2. **An inferred-and-confirmed target** — the creation surface proposes a plausible target
   derived from the description's own file scope or subject matter, and the operator accepts or
   corrects it.
3. **The declared-abandonment mark** — see Escape Hatch below.

**Guardrail, load-bearing**: the refusal MUST carry a concrete suggested landing target, never
open a free-text box. A gate that accepts any non-empty string teaches the operator to type "a
report" and moves the failure one layer later — that reading is named here and forbidden. Where
the creation surface can infer a plausible target from the description's own file scope or
subject matter, it proposes that target for the operator to accept or correct, rather than
asking an open question.

## Description Budget

A task description holds four things: what is to change and why, the edit targets, the
done-when, and measured facts that cannot be re-derived from the repository. Everything else is
left out. In particular, a rule that auto-loads from `rules/` is never pasted into a
description, because it already reaches every dispatch.

**Ceiling: 3,000 characters.** The value is the length a description holding only those four
parts fits under and one carrying a pasted rule usually does not. To check it against the
corpus, read each task's creation-time length: for every commit from
`git log --grep='^meta: create'`, take the `active_projects` entries of `specs/state.json` at
that commit that are absent at its parent.

An amendment to an open task that would take its description past the ceiling is filed as a
report artifact on that task and the description is left as it is.

No check enforces the budget. A creation surface cites this section by path and does not repeat
the figure.

## Escape Hatch: Declared Abandonment

A task may be marked, on the task itself, as one that will be abandoned on completion, recording
the no-durable-output case as declared intent. The mark lives in the task's own `state.json`
entry: `declared_abandon_on_completion` (boolean) and `declared_abandon_reason` (string,
required when the boolean is true) — see `context/schemas/state-schema.json`'s `projectEntry`
definition for the field shape.

**Archival behaviour** (see `commands/todo.md`): when the mark is present, archival proceeds
silently — the no-durable-output case was declared, not discovered. When a task reaches archival
with neither the mark nor any recorded landing target, archival emits a named, non-blocking
warning naming what is being discarded, and proceeds anyway. The warning is never a refusal: a
gate whose first act is to block an operator's archival run is a gate that gets switched off.

## Research-Phase Completion Contract

A research dispatch names, in BOTH its report and its return metadata, where its findings will
land:

- The report names it so a human reader can audit the claim — see
  `context/formats/report-format.md`'s `## Metadata (required)` list, `- **Landing Target**:`.
- The return metadata names it so the planner has a machine-readable target to plan toward and
  the task has a reachable terminus — see `context/formats/return-metadata-file.md`'s
  `### landing_target (optional)` section.

### Located Obstruction

A research round that genuinely cannot name a landing target records that as a **located
obstruction** — a complete outcome, not a failure and not a stranding, exactly as
`needs_research` is already a complete, non-failure planner outcome in the same status
vocabulary. A located obstruction must contain, so the record rests honestly rather than merely
rests:

1. **What was sought** — the kind of landing target the research round looked for.
2. **Which candidate destinations were examined, and why each was rejected.**
3. **What would resolve the obstruction** — the condition under which a target becomes nameable.
4. **Who or what would resolve it** — the action, decision, or external event that would supply
   the missing destination.

A located obstruction keeps the research dispatch's `status` at `researched`, never `partial`,
`blocked`, or `failed`.

## Worked Example: Ruling on an Existing Record

`cross_task_traceability_and_changelog_verdict`'s own description classifies its work as
"RESEARCH-AND-DESIGN, VERDICT-FIRST... The deliverable is a recorded design with a verdict, not
a landed mechanism" — read in isolation at creation time, that description is exactly the shape
this gate catches. Checked against the definition above rather than silently invalidated by it:
the record's realized outcome **is admissible**, under kind 3 (a document or manual section). Its
work landed a named decision-citation convention as prose in
`context/formats/report-format.md`'s `## Cross-Record Decision Citation` and
`## Amending a Prior Verdict: Ground Overturned vs. Outcome Overturned` sections, with pointer
bullets in `context/formats/summary-format.md` and `context/formats/plan-format.md` — see
`cross_task_traceability_and_changelog_verdict`'s report 01, Decision 5. That record is terminal,
was never stranded at a research-only resting state, and used an admissible kind in practice
before this standard gave the kind a name. No corrective action is owed on it: it needs neither
a retrofitted landing target nor the declared-abandonment mark. Forward-looking, it serves this
standard as a worked example of a description that would trip the gate at creation time yet
whose eventual work still landed in an admissible kind — demonstrating that the
inference-and-propose guardrail would have produced the right proposal rather than blocking a
run that turned out fine.

## Backlog-Wide Detection: Stranded Research

The creation-time gate and the Research-Phase Completion Contract above both act at a single
task's own lifecycle moment. Neither one re-checks the backlog later, so a task could still end
up resting at `researched` with no recorded landing target — through an agent definition that
has not yet been updated to actually emit the field, through a located obstruction recorded
incompletely, or through drift of any other kind. `scripts/check-stranded-research.sh` is the
backlog-wide, periodic counterpart: it scans every task resting at `researched` whose only
artifacts are vehicle-only (`report`/`probe`) and flags the ones with no usable `landing_target`,
naming the concrete artifact paths that task's eventual archival would discard.

**Wiring ruling.** The check is wired to exactly one surface, `scripts/assess-repo-health.sh`,
never to `scripts/validate-state.sh`. The reasoning is an exit-code property, not a style
preference: `assess-repo-health.sh`'s exit code is never a function of its own content findings
— it is 0 on success regardless of what it measures, and non-zero only for a usage or
missing-tool error. `validate-state.sh` has no equivalent guarantee: its `--strict` mode folds
its entire warnings counter into the exit-blocking total with no per-check carve-out, which would
make "this check never changes an exit code" true only by the convention that nobody passes that
flag — a trap for whichever caller adds the next `--strict` invocation. A check whose own
never-blocking contract is structural, by construction, is therefore the right home; one whose
never-blocking contract depends on every future caller's own restraint is not. `validate-state.sh`
needs no edit to admit the new fields either way: it checks only that `repository_health` is a
known top-level key, never that object's own sub-shape.

**A complete located obstruction is not flagged.** `landing_target.resolved == false` reads, in
isolation, as "no landing target was named" — yet a located obstruction is already defined above
as "a complete outcome, not a failure and not a stranding," in exactly those words. The detector
follows that word choice rather than the literal reading: it flags a located obstruction only
when the `obstruction` record itself is missing, is not an object, or omits one of its four
required parts — malformed, not located. A fully populated obstruction record is treated as the
complete outcome this standard already says it is.

**Promotion to a blocking check is out of scope.** The detector ships advisory-only, by design,
and nothing in this check (or in any change that introduced it) promotes it to a gate. A
plausible future promotion criterion, recorded here only so a later reader has one rather than
inventing one: once every research-agent definition actually emits `landing_target` and a
default-mode sweep of the live backlog shows zero findings, promotion could be reconsidered —
until then, a high finding count reflects that producer gap, not a defect in the detector.
