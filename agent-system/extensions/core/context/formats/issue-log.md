# Issue Log Format

## Overview

`specs/{NNN}_{SLUG}/issues.jsonl` is the per-task, append-only capture log for every issue and
win encountered while a task moves through research, plan, implement, and conclusion. It exists
because, measured across completed tasks, the cost of a convention gap, a gate collision, or a
tooling defect is otherwise unrecoverable after the fact: it survives today only as free prose
scattered across six places (implementation-summary "Plan Deviations" sections, decision-file
Q/A entries, progress-file fields present on some tasks and absent on others, handoff "What NOT
to Try" prose, rarely-populated handoff `blockers[]`/`dead_ends`, and `.return-meta.json`
`errors[]` populated only for partial/failed/blocked returns) — two of which
(`.return-meta.json`, `.orchestrator-handoff.json`) are overwritten on every dispatch, destroying
the detail they once held.

This document specifies the per-line schema. There is deliberately **no** companion
`context/schemas/issue-log-schema.json` — see "Deliberate Absence of a Machine Schema" below.

**Single writer**: `scripts/issue-record.sh` is the only script that appends to this file. See
its header comment for the full CLI contract; this document is the schema and policy contract it
implements against.

## File Location

```
specs/{NNN}_{SLUG}/issues.jsonl
```

One file per task directory, sibling to that task's `.return-meta.json`, `plans/`, `reports/`,
and `summaries/`.

## Lazy Creation and Gitignore Posture

- The file is **not** pre-created. It comes into existence the first time `issue-record.sh` is
  invoked for that task — mirroring `specs/events.jsonl`'s lazy-creation convention.
- Once created, it is a normal tracked file under the default and ephemeral-class-only postures,
  and is **never gitignored** in either of those. `issues.jsonl` is durable, freshness-gated
  provenance — the same class as `.orchestrator-handoff.json` and `.return-meta.json`, both of
  which the generated `specs/.gitignore` managed block's own header already calls out as
  deliberately excluded from the ephemeral runtime-file class. Its lock file, `.issues.lock`, is
  the ephemeral half and IS gitignored in every posture (see
  `context/standards/orchestrator-runtime-files.md`). Under the whole-tree `specs/` gitignore
  opt-in, however, `issues.jsonl` itself is gitignored too — a parent-directory exclusion at the
  repo root cannot be re-included by this file's own, narrower nested status, so the "never
  gitignored" claim does not hold there. See `orchestrator-runtime-files.md`'s "Ignore Posture
  for `specs/`" and "Durability of an ignored `specs/` tree" sections for the full posture split
  and its durability consequence.
- One JSON object per line, built with `jq -c -n` and appended under `flock`, never by string
  concatenation and never by a read-merge-rewrite — this file is append-only-by-line, not an
  array document to be read back and rewritten.

## CAPTURE ONLY — A Hard Boundary

This log is write-only from every dispatch's perspective:

- **Nothing is surfaced to the user mid-run.** No proposal is generated, no gate is added, no
  task status is changed, and no mid-run summary of its contents is ever produced.
- **Review of the log belongs exclusively to the orchestration conclusion stage** — see
  `context/contracts/conclusion-stage.md`, whose three output channels (fix-now, follow-up task,
  agent-system change) are derived from these per-task logs. A mid-run surface is exactly the
  defect that design exists to avoid; do not add one here by analogy to any other log in this
  codebase.
- **Recording is always non-fatal.** A failure to record an issue or win must never fail the
  dispatch that attempted it. Every call site uses the documented non-fatal invocation form (see
  `scripts/issue-record.sh`'s header). An **argument-shaped refusal** (the invocation named a
  flag `issue-record.sh` does not recognize) is self-recorded as an ordinary entry in this same
  file rather than vanishing silently under that redirection — see "Argument-Shaped Refusal
  Entries" below. The caller's own exit status is still unaffected either way.

### Argument-Shaped Refusal Entries

When `issue-record.sh`'s argument parser hits a flag it does not recognize, it does not simply
exit with nothing written (the behaviour of every other refusal class). Instead it self-records
one schema-valid entry into the resolved task's own `issues.jsonl` — the same file the
conclusion stage already reads — and exits `2` (distinct from exit `1`, used for every
content-shaped refusal: a missing/empty required field, an unresolvable `--task`, an
unrecognized value for a true closed-set field, and so on). This exists because the prescribed
non-fatal invocation form (`>/dev/null 2>&1 || echo "Note: ..." >&2`) discards the script's own
stderr diagnostic, so a mistyped flag was otherwise indistinguishable from any other refusal and
the caller's intended entry was otherwise lost with no signal.

**This recording is non-destructive.** The entry written is the caller's own intended entry, not
a fixed-shape placeholder: every field already parsed before the unrecognized flag was hit
(`kind`, `class`, `severity`, `phase`, `what_happened`, `evidence_path`,
`estimated_cost`/`--cost-value`+`--cost-unit`, `resolution`, `suggested_channel`, `tags`,
`task_dir`/`task`, `session_id`, `dispatch_seq`) is carried through into the appended entry
exactly as the caller supplied it — three observed incidents of a caller guessing an unsupported
flag name (`--recommendation`, `--estimated-cost-value`) each lost their intended
classification this way before this behavior was introduced; this is the mechanism that keeps a
caller's real `kind`/`class`/`severity`/`what_happened` from being swallowed into a generic
refusal shape when the slip is otherwise cosmetic. Only the hard-required fields still empty at
the point the unrecognized flag was hit (because parsing never reached them) fall back to the
stated-residual defaults:
- `kind`: `"issue"`
- `class`: `"knowledge-capture gap"` (one of the 18 seed classes — see "Seed Class Enum" below)
- `severity`: `"minor"`
- `what_happened`: generated prose naming the offending flag, stating explicitly that no
  `--what-happened` was parsed before it

The offending flag is never silently dropped without a trace: it is recorded into
`tags.issue_record_dropped_flag` (`{flag: "..."}`), **merged with**, not replacing, any
`--tags-json` object the caller already supplied — see "The `tags` Seam" below for the general
convention this uses; no schema change was needed.

An optional field that is well-formed but left **orphaned** by the early stop (e.g. `--cost-value`
was parsed but the unrecognized flag arrived before its paired `--cost-unit`) is cleared with a
stderr warning rather than carried through malformed, and rather than allowed to abort the
entire write the way it would for an ordinary invocation (exit `1`, nothing written) — that
would be *more* destructive than the fixed-shape refusal entry this behavior replaces, not less.
A field that is independently malformed (an unrecognized `--phase`/`--resolution`/
`--suggested-channel` value, a non-integer `--dispatch-seq`, a non-object `--tags-json`) is
handled the same way: cleared (or, for `--kind`/`--severity`, defaulted) with a stderr warning,
never allowed to abort the write.

**Stated residual**: when the unrecognized flag precedes (or otherwise prevents resolving)
`--task-dir`/`--task`, no task directory resolves and no entry can be appended. This case still
exits `2` with stderr only — unavoidable by construction, since there is nowhere to write the
entry.

A refusal entry is an **ordinary line to every reader**: the conclusion stage's
`group_by(.class)` grouping and every other consumer handle it with no consumer-side change, and
nothing anywhere special-cases it.

## When an Agent Should Record

Record **as the event arises, during the phase**, not reconstructed at the end. The moments that
should trigger a call:

- A deviation from the plan (a step skipped, altered, or deferred).
- A blocker that stalls progress, whether or how it was eventually cleared.
- A workaround applied in place of the originally planned approach.
- A gate collision (a verification tier, lint, or test that blocked progress unexpectedly).
- An unusually smooth or time-saving result — a `kind: "win"` entry — on equal footing with an
  issue. Positive signal currently has no home at all in this codebase; this log gives it one.

A verification replay that exercises `issue-record.sh` itself (for example, an acceptance test
for this log's own tooling) must write to a scratch task directory it creates for that purpose,
never to a real task's own `issues.jsonl` — a fixture row left in a live task's log is
indistinguishable from a genuine finding and gets re-proposed by the conclusion stage.

End-of-dispatch reconstruction is exactly what produces the free prose this log replaces. An
agent that waits until its final `.return-meta.json` or handoff write to think about what went
wrong has already lost the detail that recording-in-the-moment would have kept.

## Entry Field Table

Each line is exactly one JSON object with the fields below.

| Field | Required | Type | Notes |
|-------|----------|------|-------|
| `entry_id` | yes | string | Unique, creation-order-sortable ID: `iss_{timestamp_ms}_{random6}`, mirroring `events.jsonl`'s `event_id` convention. |
| `timestamp` | yes | string | ISO 8601 UTC, matching every other timestamp convention in this codebase. |
| `kind` | yes | string (closed: `issue` \| `win`) | Positive and negative signal share one schema and one file, on equal footing. |
| `class` | yes | string (open, extensible) | One of the 18 seed classes below, or a new value — see "Extensibility Rule" below. |
| `severity` | yes | string (closed: see "Severity Scale" below) | |
| `phase` | no (nullable) | string (closed: `research` \| `plan` \| `implement` \| `conclusion` \| `other`) | The lifecycle phase the entry belongs to. |
| `dispatch_seq` | no (nullable) | integer | The dispatch sequence number this entry belongs to, when known. |
| `what_happened` | yes | string | Free prose, one paragraph. The one truly required narrative field — everything else is structured metadata around it. |
| `evidence_path` | no (nullable) | string | Path to the artifact, log line, commit, or transcript substantiating the entry. |
| `estimated_cost` | no (nullable) | object `{value, unit}` | `value` is a number; `unit` is one of `minutes`, `dispatches`, `gate_runs` — recorded explicitly rather than forcing everything into minutes. For an issue, cost **lost**; for a win, cost **saved**. |
| `resolution` | no (nullable) | string (closed: `fixed_inline` \| `worked_around` \| `open`) | A null or omitted value is treated identically to `"open"` by the conclusion stage's filter — there is no way to write a schema-legal `kind: "issue"` entry whose resolution is permanently unreachable by that stage. |
| `suggested_channel` | no (nullable) | string (closed: `fix_now` \| `follow_up_task` \| `agent_system`) | A **hint** for the conclusion stage. Never a decision — nothing reads this field to act automatically. A null or omitted value is acceptable by design: the conclusion stage filters nulls out of a proposal's hint list, so an entry without a hint contributes nothing there and triggers no override obligation. Unlike `resolution`, a missing hint is absorbed rather than defaulted to a value. |
| `tags` | no | object (open) | See "The `tags` Seam" below. Defaults to `{}` when absent. |
| `task_dir` | yes | string | Repo-relative task directory this entry belongs to (e.g. `specs/042_example-task`), written by the script itself from its resolved target — not a caller-supplied field. |
| `session_id` | no (nullable) | string | The `sess_{timestamp}_{random}` value for the recording dispatch, when known. |

### Worked Example

```json
{"entry_id":"iss_1759539743123_a1b2c3","timestamp":"2026-10-03T23:42:23Z","kind":"issue","class":"gate collision","severity":"costly","phase":"implement","dispatch_seq":5,"what_happened":"shellcheck flagged SC2064 on a trap set during Phase 3; the trap had to be rewritten with single-quoted expansion before the phase's own verification tier could pass.","evidence_path":"scripts/issue-record.sh:112","estimated_cost":{"value":15,"unit":"minutes"},"resolution":"fixed_inline","suggested_channel":"fix_now","tags":{},"task_dir":"specs/042_example-task","session_id":"sess_1759539700_ab12cd"}
```

## Severity Scale

An ordered, closed, four-rung scale, chosen so two agents classify the same event the same way:

| Rung | Admission test |
|------|-----------------|
| `blocking` | Work could not proceed at all until this was resolved — the dispatch stalled or had to hand off because of it. |
| `costly` | Work proceeded, but only after a measurable detour — a re-plan, a rewrite, a re-measure, a retry loop. |
| `minor` | Work proceeded with a small, local correction (a one-line fix, a re-run) that cost noticeably less than a `costly` detour. |
| `none` | No cost was incurred at all — reserved for `kind: "win"` entries recording a smoothly-ahead-of-expectation result with nothing to fix. |

## `estimated_cost` Unit Convention

`estimated_cost` is a `{value, unit}` pair, never a bare number, because not every cost is
naturally minutes:

- `minutes` — wall-clock time lost (issue) or saved (win).
- `dispatches` — whole additional dispatch cycles consumed (issue) or avoided (win).
- `gate_runs` — additional verification/gate invocations required (issue) or skipped (win).

Record the unit that actually fits the event; do not force a `gate_runs` cost into a fabricated
minutes estimate.

## Seed Class Enum — The 18-Class Taxonomy

Empirically grounded in 16 completed tasks measured in a prior verification-focused repository,
plus one class added to distinguish infrastructure/transport unavailability from work failure,
plus one further class (`knowledge-capture gap`) seeded on introduction of a mechanical writer
that emits it, rather than promoted after recurrence, plus `scope excursion`, promoted via the
"Extensibility Rule" below after an aggregated cross-task read found it the highest-frequency
class outside the seed list (8 occurrences across five tasks in a single conclusion-stage
invocation) — the promotion path described in the "Extensibility Rule" below remains for classes
first recorded ad hoc. The canonical spelling is lowercase, a single space, no hyphen and no
underscore: `scope excursion`. Each class below is a one-line gloss, not a full taxonomy
document:

| Class | Gloss |
|-------|-------|
| `design-record defect or ambiguity` | The design record (plan, report, or spec) was wrong, self-contradictory, or silent on a case the implementer actually hit. |
| `gate collision` | Two verification gates (or a gate and a plan step) disagreed or blocked each other. |
| `missing cheap verification tier` | A fast, cheap check that would have caught the problem earlier did not exist at the point it was needed. |
| `vacuous or silent pass` | A test, gate, or check reported success without actually exercising the thing it claimed to verify. |
| `tooling bug or gap` | A script, CLI, or library had a genuine defect or a missing capability, independent of this task's own logic. |
| `resource/OOM including misdiagnosis` | A resource exhaustion (memory, disk, rate limit) occurred, or was initially misdiagnosed as something else. |
| `plan scope-hypothesis wrong` | A plan's stated scope hypothesis (file count, line range, enumerated set) did not match what was actually found. |
| `planned feature absent` | Something the plan assumed already existed in the codebase did not. |
| `language or module-system gotcha` | A language or build/module-system quirk (shell quoting, import resolution, etc.) cost time independent of this task's design. |
| `environment` | The local or CI environment (missing binary, version mismatch, permissions) caused the cost. |
| `cross-task ownership/territory` | Two tasks or dispatches touched the same file footprint unexpectedly. |
| `stale deploy or source-store boundary` | Work landed in `.claude/**` instead of the source store, or a stale deployed copy was consulted instead of the source. |
| `orchestration defect` | The orchestrator/loop machinery itself (cycle logic, dispatch building, postflight) misbehaved. |
| `stale workaround` | A previously-applied workaround was still in place after its root cause was fixed, or outlived its justification. |
| `cost-forced exclusion or substituted verification` | A verification step was narrowed, skipped, or substituted because the full form was judged too costly, and this was the record of that trade-off. |
| `infrastructure/transport unavailable` | An external system was genuinely unreachable or self-reported unavailable (an HTTP 503 from a backing service, a transport `ESERVFAIL`, a dead MCP connection). An entry of this class records infrastructure being unavailable, not the task's own work failing. Nothing in cycle accounting reads this field today — cycle-accounting treatment of transport deaths is a separate concern owned elsewhere and deliberately not changed here. |
| `knowledge-capture gap` | A durable knowledge-capture step a completion path was supposed to feed produced nothing (an empty agent-authored note set at a task boundary, for instance). Records an absent capture, not a backing-service failure. |
| `scope excursion` | A touched file or action fell outside the task's declared `file_scope`; written mechanically by the scoped-commit tooling (`git-commit-phase.sh`, `git-commit-scoped.sh`) when a file is dropped from a commit pathspec for this reason, and by an agent recording the same thing by hand. |

### Extensibility Rule

`class` is **deliberately open, not a closed enum**. `scripts/issue-record.sh` accepts any value:
when the value is outside the 18 seed classes above, the script **warns to stderr and proceeds**
— it never refuses the call. This is the one deliberate divergence from
`scripts/system-defect-record.sh`'s closed-enum-refuses-loudly posture; do not "fix" this script
into a closed enum by analogy to that one. The point of the open enum is that a genuinely new
failure mode must be recordable the first time it is hit, not only after a schema revision adds
it. The conclusion stage is expected to tally unknown-class entries across tasks as part of its
own synthesis, and a class that recurs often enough is a candidate to be promoted into this
document's seed list in a future revision — that promotion is a documentation change here, never
an enforcement change in the writer.

## The `tags` Seam

`tags` is an **open object**. Core neither validates its interior shape nor depends on any key
inside it. This is the seam an extension's own dimension-tagging scheme uses to attach
extension-specific structured metadata (e.g. a `lean4` extension tagging an entry with the
Mathlib declaration it concerns) without requiring any change to `issue-record.sh`, this
document, or the core schema. When absent, treat `tags` as `{}`.

### Occurrence Collapse

A general write-side convention for a caller that has already discovered N occurrences of one
underlying event **before its first `issue-record.sh` call** for that event: write exactly one
line carrying `tags.occurrence = {count, first_seen, last_seen}` (`count` an integer, the two
timestamps ISO 8601 UTC), passed via the existing `--tags-json` flag — for example
`--tags-json '{"occurrence":{"count":123,"first_seen":"2026-10-03T23:40:00Z","last_seen":"2026-10-03T23:42:23Z"}}'`.
This needs no schema change and no writer change: `tags` is already open, and `--tags-json` is
already a general-purpose pass-through. It is available to any caller and to any error class,
not a Sapience-specific mechanism — the same convention that collapses a run of byte-identical
Sapience 503 bodies into one entry also collapses a single dispatch's scores of same-class
"scope excursion" rows into one entry, as long as the caller itself already knows the count
before its first call.

`scripts/lib/scope-excursion-record-lib.sh` is this convention's concrete implementation for the
"scope excursion" class specifically: it extends the shape above with a full
`tags.dropped_paths` array (never a bounded sample, per this document's own no-suppression
posture) alongside `tags.occurrence`, and gives both Containment emitters
(`git-commit-phase.sh`, `git-commit-scoped.sh`) one shared call site for it. A future caller
with the same precondition (N occurrences already known before the first `issue-record.sh`
call for them) has a call site to copy, not only this section's prose.

This is a **write-side** collapse: it reduces how many lines a caller writes for one known-repeated
event. It is distinct from, and does not duplicate, the **read-side** cross-entry collapse that
`scripts/orchestrate-conclusion-aggregate.sh`'s `group_by(.class)` pipeline already performs when
synthesizing the conclusion stage's proposals across every entry already written — that grouping
happens automatically at read time regardless of whether any individual line used
`tags.occurrence`. A caller that does not know its own repeat count in advance should simply write
one line per occurrence and let the read-side grouping do its job.

## The Two-Store Topology

Two stores exist in this codebase for recording failures and lifecycle events, and each has a
distinct, narrow verdict rather than overlapping freely:

- **`issues.jsonl` via `issue-record.sh`** is the general-purpose capture surface for any failure
  or win inside a task context. This document is its schema and policy contract.
- **`events.jsonl` via `events-append.sh`** is the append-only lifecycle store, and is the only one
  of the two that accepts a null `task` — making it the capture surface for an error that arises
  when no task directory exists at all. See `context/formats/events-format.md`.

A reader asking "what has gone wrong" should start from `issues.jsonl` for task-scoped work and
`events.jsonl` for anything outside a task context.

## Central Cross-Repo Log

`issue-record.sh` and `events-append.sh` each promote a subset of what they write to a single
central, cross-repo log, so one place shows what has been breaking across every repository that
shares this agent system — without requiring a usable repo registry or any repository
enumeration.

- **Path**: `specs/central-errors.jsonl`, under the repository that owns the source store (the
  repository whose `.claude-extensions.json` resolves an extension's `source_dir` to a directory
  inside that same repository's own git toplevel).
- **Shape**: one JSON object per line, built with `jq -c -n`, never string concatenation.
- **Envelope fields**: `central_id` (`cen_{timestamp_ms}_{random6}`), `recorded_at` (ISO 8601
  UTC), `origin_repo` (the writing repository's absolute root), `origin_store` (`issues.jsonl` or
  `events.jsonl`), and `entry` (the original store line, verbatim and unmodified).
- **Promotion filter**: from `issues.jsonl`, only a line with `kind == "issue"` is promoted (a
  `kind: "win"` is not); from `events.jsonl`, only a line with `category == "blocker"` is
  promoted. Nothing else is promoted from either store.
- **Bound**: a single-generation rotation — the file is capped at a stated line count and rotated
  to one prior generation, never allowed to grow unbounded the way `events.jsonl` has.
- **Failure posture**: an absent or unwritable target is a silent no-op, by design — the same
  silent-degradation posture the rest of this logging path already takes. This is a decision, not
  an accident: a logging path must never become a reason a dispatch fails.
- **Reading rule**: this log is the cross-repo inbox. An entry written in the repository that owns
  the source store stays in its own task log and is **not** duplicated into this file (the
  owning-repo skip) — a reader asking "what has been breaking everywhere" reads this file together
  with that repository's own task logs, not this file alone.

## Relation to the Six Existing Issue-Bearing Surfaces

Each existing surface's relation to `issues.jsonl` is one of **SUBSUME** (the old surface stops
being written), **MIRROR** (both are written; the log is a parallel, durable record of the same
event), **LEAVE** (independent, with the boundary stated), or **RETIRE** (the old surface is
removed outright because its signal has a live replacement).

| Surface | Verdict | Boundary |
|---------|---------|----------|
| `.return-meta.json` `errors[]` | **MIRROR** | `errors[]` keeps its current shape, its four required fields, its per-dispatch-overwritten lifetime, and its structural consumers unchanged — see `context/formats/return-metadata-file.md`'s `errors[]` section for the MIRROR statement on that side. Every call site that builds an `errors[]` entry should also call `issue-record.sh` with the same `message`/`recommendation` content, so the detail survives the next dispatch's overwrite without the field's own semantics changing at all. |
| `progress/phase-N-progress.json` `approaches_tried[]` | **MIRROR** | (The surface's actual field name is `approaches_tried[]` — `progress-file.md` has no `deviations[]` field; "Plan Deviations" is a free-prose heading in the implementation summary, not a progress-file JSON field.) `approaches_tried[]` keeps recording in-phase attempts and their outcomes exactly as today; a failed approach worth recording there is also worth an `issue-record.sh` call so it survives past this phase's own progress file, which is itself overwritten across continuations. |
| Handoff `blockers[]` | **MIRROR** | The handoff keeps naming blockers for the immediate successor dispatch to read. Because `.orchestrator-handoff.json` is overwritten on every dispatch, a `blockers[]` entry about to be written should also be recorded via `issue-record.sh` at the same moment — see `context/contracts/wrap-up.md`'s reinforcement of this pairing at the `blockers[]` write site. |
| Handoff `dead_ends` | **MIRROR** | Same overwrite hazard as `blockers[]`, same remedy: a `dead_ends` entry about to be written to the handoff should also be recorded via `issue-record.sh`, typically with `resolution: "worked_around"` or `"open"` and `class` set to whatever concrete class the dead end actually was (e.g. `tooling bug or gap`), rather than left as the handoff's own free-text-only record. |
| `system_defect` events (`specs/events.jsonl`, `event_type: "system_defect"`) | **LEAVE** | Independent populations and independent enums: `system_defect` covers only mechanically detected, closed-16-class schema violations via `scripts/system-defect-record.sh`, while `issues.jsonl` covers everything an agent judges worth recording, under an open, extensible class enum. The two overlap deliberately at the two call sites in `orchestrate-cycle-postflight.sh` where both already fire adjacently for the same underlying event — this is intended overlap, not duplication to be collapsed. |
| state.json `reflection` field | **RETIRE** | Dead on arrival: its only writer, `scripts/orchestrator-postflight.sh`, has no live callers (`scripts/skill-base.sh` already documents this in-repo), and it appears in essentially none of the measured `.return-meta.json` files or `state.json` entries across multiple repos. Retired end-to-end in the same pass that introduced this log — see `context/formats/return-metadata-file.md` and `context/reference/state-management-schema.md` for the removal, and `context/formats/events-format.md`'s `reflection` event-type row for the separate, still-live event-store producer-status note. `kind: "win"` is the live home for the positive signal the field was meant to carry, and `kind: "issue"` for the negative half. **Executed**, not pending — this verdict was carried out in the same implementation pass that added this document. |

## Deliberate Absence of a Machine Schema

`events-format.md` and the decisions-file contract (`docs/architecture/handoff-schema.md`'s
"Decisions File Schema" section) both pair their prose contract with a machine-checkable JSON
Schema. This document deliberately breaks that pairing convention: there is no
`context/schemas/issue-log-schema.json`. This is a recorded, low-cost follow-up, not a silent
omission — a future pass can add one once the open `class`/`tags` fields have settled enough
usage to make a schema worth writing without immediately needing a revision.

## Unknown-Class Tally — A Note for the Conclusion Stage

Because `class` is open, the conclusion stage (`context/contracts/conclusion-stage.md`, deriving
its three output channels from these logs) is expected to tally entries whose `class` falls
outside the 18-class seed list above, across tasks, as part of its own synthesis. A class that
recurs often enough across tasks is a candidate for promotion into this document's seed enum in a
future revision. This tally is explicitly the conclusion stage's job, not this log's own —
recording here stays CAPTURE ONLY.

## Class Value Shape

`class` is a short noun phrase — roughly 2-5 words — naming a *category* of failure or success,
never a narrated finding, a conclusion, or a full sentence. A finding, a conclusion, or a
narrated sentence belongs in `what_happened`, never in `class`, because a sentence cannot group:
`scripts/orchestrate-conclusion-aggregate.sh`'s grouping pipeline keys on `class` exactly (after
the mechanical case/separator fold described above), so two entries describing the same category
in different full-sentence wording will never be recognized as the same category unless `class`
itself stays a short, reusable label.

Three examples observed in practice, each a free-text sentence rather than a category, with a
category each could instead have carried:

| Written (wrong, sentence-shaped) | A category it could have carried instead |
|---|---|
| `research-confirmed-hypothesis` | `design-record defect or ambiguity`, or whichever seed class names what the confirmed hypothesis actually resolved |
| `reuse-not-reimplement confirmed by direct source read` | `planned feature absent`, or `design-record defect or ambiguity`, depending on what the direct source read actually settled |
| `reuse_of_existing_machinery` | `planned feature absent`, or a `kind: "win"` entry under whichever seed class names the category of the reuse finding |

A spelling that merely varies case or separators from a seed class (for example `Scope_Excursion`
for `scope excursion`) is not a shape violation — `scripts/issue-record.sh` folds case and
separators before comparing `--class` against the seed list and warns naming the canonical
spelling, then appends the value exactly as given regardless. The shape convention above is
about what belongs in the field at all, never about exact-string matching against the seed list.

### Where Normalisation Lives

Normalisation is **group-time (read-time) only**. `scripts/lib/class-fold.jq` is the single
jq-side home (`fold_class`, `class_aliases`, `canon_class`, `most_frequent_raw`), consumed by
`scripts/orchestrate-conclusion-aggregate.sh` for cross-task grouping,
`scripts/conclusion-promotion-candidates.sh` for cross-invocation channel-(b) grouping, and
`scripts/delivery-cause-report.sh` (through `scripts/lib/delivery-cause.jq`) for assigning each
entry to a delivery cause. A stored `class` value is byte-identical before and after any reader
folds it.

Write time is **non-mutating and warn-only**: `scripts/issue-record.sh`'s `issue_fold_class()`
folds only to choose which stderr warning to print, then appends the caller's `--class` value
exactly as given and never refuses it.

Why not write time: rewriting on write would close the open enum by the back door and destroy
the raw spelling `class_variants` audit trails carry and any later alias-curation decision
needs as evidence.

Why not both: a second *mutating* site would have to stay in lockstep with the jq fold, whose
bash twin is already a declared SHARED FRAGILITY pair, and would make a stored log
unreproducible from its writer's input.

A semantic (not merely separator/case) merge is a one-line, evidenced edit to `class_aliases` in
`class-fold.jq`, per that module's header.

### Promoting a Class

Promoting a recurring non-seed `class` into this document's seed enum touches exactly three
list-holding files, plus any further prose elsewhere that restates the enum's current size:

- `context/formats/issue-log.md` (this file) — the gloss table above, and every count mention
  this document itself carries (the section heading, the Entry Field Table's `class` row, the
  Extensibility Rule, and the Unknown-Class Tally section).
- `scripts/issue-record.sh` — the `ISSUE_SEED_CLASSES` array (and its comment-only convenience
  copy above it), the header reference, and the stderr warning text.
- `scripts/orchestrate-conclusion-aggregate.sh` — the `SEED_CLASSES_JSON` literal, the header
  reference, and the comment above the literal.

After editing all three, run `grep -rn "N-class\|N classes\|N class"` (substituting the enum's
previous count) across `agent-system/extensions/core/` to find every further prose restatement
outside the three list-holding files above — this document's own count mentions, and several
further contract/pattern/standard files elsewhere, were only found this way, not by inspection.
