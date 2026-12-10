# Implementation Plan: Turn recorded conclusion channel (b) evidence into open tasks, ranked by recurrence

- **Task**: 799 - Promote conclusion channel (b) evidence to tasks
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: None (a serialization dependency on any other in-flight task editing
  `orchestrate-conclusion-aggregate.sh` or `index-entries.json` is an admission-gate concern,
  not a plan input)
- **Research Inputs**: specs/799_promote_conclusion_channel_b_evidence_to_tasks/reports/01_promote-channel-b-evidence.md
- **Artifacts**: plans/01_promote-channel-b-evidence.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting Commit**: `8554e3fbd`

## Overview

The promotion path is built almost entirely from machinery that already exists. `/telemetry --meta`
is extended with a second candidate-discovery source that reads `conclusion_proposal_recorded`
channel (b) events across the full event history, groups them by the same canonical class the
per-invocation aggregator already computes, and ranks the groups by recurrence; the existing
backlog matcher de-duplicates each candidate before the operator ever sees it; and the existing
`AskUserQuestion` multi-select plus confirmation gate plus `meta-builder-agent` delegation does
the rest. Two pieces are genuinely new: a shared jq module holding the class fold and the curated
alias table (so the fold has one jq-side home rather than a third copy), and a small reader script
that performs the cross-invocation grouping nothing does today. The conclusion stage itself is not
touched at all — recording stays byte-identical, and the promotion step is a later, separate,
foreground invocation, never a fourth channel.

### Carried-Figure Re-Validation

The dispatch's `## Premise Re-Validation` section flagged the description's measured claims. Each
was re-derived live this session against `specs/events.jsonl` at commit `8554e3fbd`, and each is
**confirmed unchanged** from the research report:

| Carried claim | Re-measured value | Verdict |
|---|---|---|
| Channel (b) `conclusion_proposal_recorded` events, all time | 711 | confirmed |
| Distinct raw `class` spellings | 427 | confirmed |
| Distinct spellings after the case/separator fold | 390 | confirmed |
| Classes recurring (>= 2) by raw string | 78 | confirmed |
| Top classes: `scope excursion` / `stale deploy or source-store boundary` / `infrastructure/transport unavailable` / `gate collision` | 35 / 34 / 33 / 30 | confirmed |

Re-derivation command (single, live, this session):
`jq -r 'select(.event_type=="conclusion_proposal_recorded" and .detail.channel=="b") | .detail.class' specs/events.jsonl`,
with the fold applied as `ascii_downcase | gsub("[-_\\s]+"; " ") | gsub("^ +| +$"; "")`.

Two description claims are **narrative, not re-measurable here, and deliberately out of scope**:
the "logged twice and fixed zero times" account of the `orchestrate-cycle-plan.sh` defect pair,
and the false-blocking batch-gate verdict in the dotfiles consumer repository. Both are motivating
instances only; the description itself excludes fixing either. The structural claim behind them —
that the aggregator groups proposals by the free-text `class` string — is **confirmed by code
inspection** at `agent-system/extensions/core/scripts/orchestrate-conclusion-aggregate.sh:324-325`
(`fold_class` / `canon_class` defs) with the alias table shipped empty at lines 253-260.

### Research Integration

Every one of the research report's seven recommendations is carried into a phase, with one
deliberate departure stated in Decisions below:

- Recommendation 1 (extend `--meta`'s Discovery, no new sub-mode) -> Phase 5.
- Recommendation 2 (factor the fold and alias table into one shared location) -> Phase 1.
- Recommendation 3 (reuse `audit-task-proposals.sh --proposals-file` before the selection
  prompt) -> Phase 5.
- Recommendation 4 (carry `{task, entry_id}` citations into the created task, as a field distinct
  from `evidence_event_ids[]`) -> Phase 4.
- Recommendation 5 (thread `backlog_audit_result` through `--meta`'s delegation contract) ->
  Phase 5. **Escalated from "worth closing" to load-bearing**: `state-write.sh`'s audit-evidence
  gate refuses a write introducing a new `active_projects` entry with no covering
  `--audit-verdict` entry and no `--audit-override` (exit 5, confirmed at
  `scripts/state-write.sh:1137-1142`), and `meta-builder-agent` passes `--audit-verdict
  "$BACKLOG_AUDIT_VERDICT_FILE"` unconditionally with no override. A promotion path that does not
  populate `backlog_audit_result` therefore cannot create a task at all.
- Recommendation 6 (leave the alias table human-curated, no automatic semantic merging) ->
  honoured; Phase 3 is a deliberate, evidenced, hand-written data edit, not a merge algorithm.
- Recommendation 7 (do not touch the conclusion stage) -> honoured; no phase edits
  `context/contracts/conclusion-stage.md`, the aggregator's Steps 4b/4c, or the approval ledger.

The report's Context Extension Recommendation (a pattern file documenting cross-invocation
grouping as a primitive) is **not** included: it is a documentation follow-up conditioned on the
shared module existing, and bundling it would widen this task past its own DONE WHEN bar.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied and no `roadmap_flag` is set on this dispatch, so no roadmap
phases are added and no roadmap file is read or written.

## Goals & Non-Goals

**Goals**:

- A recorded channel (b) proposal can be turned into an open task through an operator-gated
  `/telemetry --meta` step, carrying its `{task, entry_id}` citations into the created task.
- A class recurring across two or more invocations ranks ahead of a single occurrence.
- One real defect recorded under several class spellings groups as one candidate, through the
  already-built curated alias table rather than any automatic semantic merge.
- A promotion attempt against an already-open or already-closed defect is surfaced to the
  operator with the existing record named, via the existing backlog matcher.
- The conclusion stage still fires nothing of its own accord: recording shape, channel semantics,
  and the only-channel-(a)-executes invariant are all unchanged.
- The class fold has exactly one jq-side home, so a future alias edit is one change, not three.

**Non-Goals**:

- Channel (c) promotion (same shape, different decision, deliberately unbundled).
- Any change to what the three channels mean, to their recording shape, or to the approval ledger.
- Fixing any individual defect the evidence names, including the batch-gate verdict and the
  `orchestrate-cycle-plan.sh` pair.
- Write-time normalization of the `class` field against a closed enum — rejected in Decisions.
- Automatic semantic class merging (embedding similarity, fuzzy matching).
- Cross-repo event aggregation (a standing, separately-scoped limitation of `--meta`).
- A `context/patterns/` note on cross-invocation grouping (follow-up, see above).

## Decisions

- **Consumer: extend `/telemetry --meta`.** It already is the user-invoked, foreground,
  `AskUserQuestion`-gated, `meta-builder-agent`-delegating surface this work needs. A new command
  or skill would duplicate the selection prompt, the confirmation gate, the delegation contract,
  and the log schema for no behavioural gain.
- **Recurrence signal: count of channel (b) events sharing a canonical class.** The
  per-invocation aggregator already collapses same-class entries within one invocation into one
  recorded event, so one event is one invocation's worth of recurrence for that class. No new
  ledger, no new field, no session-identity bookkeeping.
- **Class normalization: read-time fold plus curated alias table, never write-time enum
  enforcement.** The field must stay open and extensible, and the measured fragmentation shows
  the strongly-recurring classes are already near-exact seed spellings — the long tail is
  singletons that recurrence ranking never surfaces anyway.
- **Departure from the research report, stated plainly.** Recommendation 6 reads as "ship the
  alias table empty and let a future pass curate it." Taken literally, that leaves the DONE WHEN
  clause "one real defect recorded under several class names is shown grouping as one proposal
  rather than several" undemonstrable, because an empty table folds nothing beyond case and
  separators. Phase 3 therefore seeds the table with the one family the research itself already
  measured and named as the plausible human fold (the `verification[- /]gate[- ]collision`
  variants of `gate collision`). This is the deliberate, evidenced, one-line-at-a-time data edit
  `context/formats/issue-log.md`'s "Promoting a Class" subsection already prescribes — not the
  automatic semantic merging Recommendation 6 rejects. The seed enum itself is **not** touched.
- **De-duplication: reuse `audit-task-proposals.sh` and `backlog-prompt-filter.sh` verbatim.**
  The general matcher already covers the open/closed/archived corpus, the two-pass design, and
  the render convention every other creation surface follows.

## Measured Plan-Time Baselines

Measured at the starting commit `8554e3fbd`, recorded here so the implementer compares against a
number this plan committed to rather than one discovered mid-phase:

- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  -> **PASS, 3 checks, 0 failures, exit 0**. Gate 3 (doc-lint, including its source
  `index-entries.json` `line_count` accuracy rule) and gate 4 (task-reference lint) are both
  **green at the starting commit**. Absolute pass/fail criteria are therefore correct and
  preferred for these two gates throughout this plan; no baseline-relative phrasing is used or
  needed for them.

**Deployed-vs-source drift gates**: `scripts/gate-registry.data` identifies gates 3, 5 and 13 as
carrying an `input_corpus` naming both `@extensions` and `.claude`. Phases 1-5 commit correct but
undeployed source-store edits, which turns the content-drift half of those gates red by design
until Phase 6 redeploys. Every pre-redeploy phase's verification criteria are phrased accordingly
(see each phase), and the drift gates are deferred **by name to Phase 6**, never asserted as an
absolute clean pass before it.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `verify-touched.sh` resolves suites against the DEPLOYED `.claude/` mirror first, so naming it as evidence for an un-redeployed source-store edit proves nothing | H | H | Every pre-redeploy phase names a **direct source-store** suite run (`bash agent-system/extensions/core/scripts/tests/run-all.sh --only ...`) as its real evidence, never `verify-touched.sh` |
| Phase 1's jq module is absent from the deployed tree until Phase 6, so a deployed aggregator run between the two would fail to load it | H | L | The deployed copy of the aggregator still carries its own inline defs until Phase 6 replaces both files together; the deployed tree stays self-consistent throughout. Phase 1 verifies only against the source store and must not deploy a partial pair |
| A promotion candidate's synthesized title/description is too generic for the matcher's semantic pass, letting a real duplicate through as `genuinely-new` | M | M | Compose the description from the cited entries' own `what_happened` text, not the bare class label — Phase 5 states this as a hard requirement, and it is also what makes the created task useful on its own |
| The audit proposal's `id` does not match the slug `meta-builder-agent` later derives, so `state-write.sh --audit-verdict` finds no covering entry and refuses the write (exit 5) | H | M | Phase 5 computes the proposal `id` with the identical slug derivation `meta-builder-agent.md:328-331` uses, following `context/workflows/meta-interview.md`'s Stage 4.6 `project_name_candidate` convention verbatim |
| Threading `backlog_audit_result` through `--meta` for the first time regresses the pre-existing three-strikes deviation candidate path | M | M | Phase 5 covers BOTH candidate sources with the same reconciliation step and verifies the deviation path explicitly, not only the new channel (b) path |
| Factoring the fold changes aggregator output subtly, altering what the conclusion stage records | H | L | Phase 1 is a byte-identical-output refactor verified by a before/after diff on a captured fixture run, and its `Verification` criterion names that diff |
| `manifest.json`'s `provides.scripts` omits a new file, so `test-manifest-scripts-sync.sh` fails at gate 8 | M | M | `manifest.json` is declared in Phases 1 and 2 and registered in the same phase that creates each new file |
| The curated alias entry folds a family too aggressively, merging genuinely distinct situations | M | L | Phase 3 seeds only the one family the research measured, re-confirms the spellings live before writing, and adds a test pinning that unrelated `scope` variants stay separate |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 4 | -- |
| 2 | 2, 3 | 1 |
| 3 | 5 | 2, 4 |
| 4 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel.

---

### Phase 1: One Shared jq Home for the Class Fold and Alias Table [COMPLETED]

**Goal**: Move `fold_class`, `canon_class`, `most_frequent_raw` and the curated alias table out of
`orchestrate-conclusion-aggregate.sh`'s inline jq filter into a single sourced jq module, so the
cross-invocation reader added in Phase 2 calls a library instead of becoming a third independent
copy. Output is byte-identical.

**Tasks**:

- [x] Create `agent-system/extensions/core/scripts/lib/class-fold.jq`, modelled structurally on
      the existing `scripts/lib/option-render.jq` module (same load-contract header comment shape,
      same "single definition of" framing). Define: `fold_class`, `class_aliases` (the curated
      table, carrying forward the existing explanatory comment about why no automatic semantic
      merge is applied), `canon_class` (zero-argument, consulting the module's own
      `class_aliases`), the parameterized `canon_class($aliases)` form the aggregator currently
      uses, and `most_frequent_raw($raws)`. *(completed)*
- [x] Rewrite the aggregator's jq invocation to load the module with
      `jq -L "$SCRIPT_DIR/lib" 'import "class-fold" as cf; ...'`, following
      `scripts/tier-selection.sh:44-56` as the precedent — including its module-load probe that
      refuses loudly rather than emitting an unrendered result if the module cannot be loaded.
      *(completed)*
- [x] Delete the now-duplicated inline `fold_class`/`canon_class`/`most_frequent_raw` defs and the
      `CLASS_ALIASES_JSON` bash variable plus its `--argjson class_aliases` pass-through from
      `orchestrate-conclusion-aggregate.sh`. Leave `SEED_CLASSES_JSON` where it is — the seed enum
      is aggregator-specific and out of this module's scope. *(completed)*
- [x] Update the SHARED FRAGILITY header comment at `orchestrate-conclusion-aggregate.sh:318-323`
      so it names the module as the jq-side home rather than the removed inline def. *(completed)*
- [x] Update the reciprocal note at `scripts/issue-record.sh:428-429`, which currently names
      `orchestrate-conclusion-aggregate.sh`'s jq `fold_class()` and goes stale the moment the def
      moves. Point it at `scripts/lib/class-fold.jq` instead. Comment text only — no change to
      `issue_fold_class()`'s own behaviour. *(completed)*
- [x] Register `lib/class-fold.jq` in `agent-system/extensions/core/manifest.json`'s
      `provides.scripts` array. *(completed)*
- [x] Add a case to `scripts/tests/test-orchestrate-conclusion-aggregate.sh` asserting the module
      loads and that `canon_class` folds case and separators identically to the behaviour the
      removed inline def had. *(completed: case (u); build_scratch now also copies class-fold.jq
      so every pre-existing case keeps passing against the imported module)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Tier Justification**: Non-final `full` because this phase edits `manifest.json`, the extension
deploy manifest that determines the whole deployed tree's file set, together with
`issue-record.sh`, the universal issue-capture writer every dispatch calls — a cross-cutting
configuration surface that no single-module or one-hop-dependent check reaches, and the reason the
selector widens to 61 suites over this phase's declared set rather than a nameable subset.

**Scope Hypothesis**: `suite_selection_select` was run once over this phase's whole declared path
set at plan time and returned a MIXED output (the `__FULL_SWEEP__` sentinel plus 60 real suite
basenames), the sentinel arising from `lib/class-fold.jq` not existing on disk yet. Re-run the
selector over the same set at implement time, once the new file exists, and treat its actual
output — not this count — as authoritative.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/class-fold.jq` - new jq module: the single jq-side home for the fold, the curated alias table, and the representative-spelling picker
- `agent-system/extensions/core/scripts/orchestrate-conclusion-aggregate.sh` - import the module, delete the inline defs and the `CLASS_ALIASES_JSON` variable, refresh the SHARED FRAGILITY header
- `agent-system/extensions/core/scripts/issue-record.sh` - header comment at the bash twin now names the module (comment only)
- `agent-system/extensions/core/manifest.json` - register `lib/class-fold.jq` in `provides.scripts`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-aggregate.sh` - case pinning module load and fold equivalence

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-conclusion-aggregate.sh,test-issue-record.sh,test-manifest-scripts-sync.sh`
  passes. This direct source-store run, not `verify-touched.sh`, is the real evidence: the
  deployed `.claude/scripts/` mirror does not yet carry the module, so a deployed-tree-first run
  would attest to the pre-edit copy.
- **Byte-identical output**: capture `orchestrate-conclusion-aggregate.sh --aggregate --tasks ...`
  output over a fixture task set before the edit, re-run after, and `diff` the two. The diff MUST
  be empty. Exit status of both runs checked, not only the diff — a tool broken identically on
  both sides makes an empty diff vacuous.
- No `issues.jsonl` line anywhere is rewritten (the fold stays read-time only): confirm by
  `git status --short` showing no `specs/**/issues.jsonl` modification after the fixture runs.
- Deployed-vs-source content drift on gates 3, 5 and 13 is **deferred by name to Phase 6**; this
  phase asserts no absolute clean pass on them.

---

### Phase 2: Cross-Invocation Promotion-Candidate Reader [COMPLETED]

**Goal**: Add the one genuinely missing capability — a reader that groups channel (b)
`conclusion_proposal_recorded` events across the full event history by canonical class and ranks
the groups by recurrence. Nothing today reads back across invocations.

**Tasks**:

- [x] Create `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh`. It reads
      events via the mandated access path
      `bash .claude/scripts/events-query.sh --event-type conclusion_proposal_recorded --format json-array`
      — never a hand-rolled `jq` against the raw store — then filters to `detail.channel == "b"`.
      *(completed)*
- [x] Group the filtered events by `canon_class`, imported from Phase 1's module via
      `jq -L .../lib 'import "class-fold" as cf; ...'` with the same load probe
      `tier-selection.sh` uses. *(completed)*
- [x] Rank groups by recurrence count descending, ties broken by `severity_max` descending, then
      by canonical class ascending for determinism. **No suppression**: a count-1 group is ranked
      lower, never dropped — matching `audit-task-proposals.sh`'s own stated posture. *(completed)*
- [x] Emit a JSON array, one object per group, carrying: canonical class; representative raw
      spelling (via `most_frequent_raw`); recurrence count; distinct `session_id` count; the
      maximum `severity_max` across the group; the merged `citations[]` of `{task, entry_id}`
      objects; the summed `citations_remainder`; and the source `event_id`s. These fields are what
      Phase 5 synthesizes a proposal title and description from. *(completed: field names
      canonical_class, class, class_variants, count, distinct_session_count, severity_max,
      citations, citations_remainder, event_ids)*
- [x] Tolerate an absent or empty `specs/events.jsonl` by emitting `[]` and exiting 0, matching
      `events-query.sh`'s own never-error-on-absence contract. *(completed)*
- [x] Register `conclusion-promotion-candidates.sh` and
      `tests/test-conclusion-promotion-candidates.sh` in `manifest.json`'s `provides.scripts`.
      *(completed)*
- [x] Write `scripts/tests/test-conclusion-promotion-candidates.sh` covering: a fixture where one
      class recurs across two invocations ranks above a singleton; absent store yields `[]` and
      exit 0; citations merge across the grouped events without loss; a count-1 group is present
      in the output rather than suppressed. *(completed; also added a channel-(b)-only negative
      case not in the original enumeration)*

**Timing**: 2 hours

**Depends on**: 1

**Verification Tier**: full

**Commit Mode**: atomic-batch

**Tier Justification**: Non-final `full` because this phase edits `manifest.json`, the extension
deploy manifest governing the whole deployed tree's file set — the cross-cutting configuration
surface no cheaper tier covers, and the single driver behind the selector widening to 47 suites
over this phase's declared set.

**Scope Hypothesis**: `suite_selection_select` was run once over this phase's whole declared path
set at plan time and returned a MIXED output (the `__FULL_SWEEP__` sentinel plus 46 real suite
basenames), the sentinel arising from both new files not existing on disk yet. Re-run the selector
over the same set at implement time and treat its actual output as authoritative.

**Files to modify**:
- `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh` - new cross-invocation reader: filter, group by canonical class, rank by recurrence, emit candidate groups with merged citations
- `agent-system/extensions/core/scripts/tests/test-conclusion-promotion-candidates.sh` - new suite pinning ranking order, empty-store tolerance, citation merge, and no-suppression
- `agent-system/extensions/core/manifest.json` - register both new files in `provides.scripts`

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-conclusion-promotion-candidates.sh,test-manifest-scripts-sync.sh`
  passes. This direct source-store run is the real evidence — neither new file exists in the
  deployed mirror until Phase 6.
- Run the reader against the live `specs/events.jsonl` and confirm the top-ranked groups are the
  strongly-recurring classes the plan-time baseline measured, with every group's recurrence count
  at least 1 and the ordering non-increasing.
- Confirm a count-1 group appears in the output (no suppression).
- Deployed-vs-source content drift on gates 3, 5 and 13 is **deferred by name to Phase 6**.

---

### Phase 3: Seed the Curated Alias Table From Measured Evidence [COMPLETED]

**Goal**: Make the grouping DONE WHEN clause demonstrable. Add the one alias family the research
measured and named, so one real defect recorded under several post-fold-distinct spellings groups
as a single candidate. A hand-written data edit, not a merge algorithm.

**Tasks**:

- [x] Re-measure the `gate collision` family live before writing anything:
      `jq -r 'select(.event_type=="conclusion_proposal_recorded" and .detail.channel=="b") | .detail.class' specs/events.jsonl | grep -iE "gate|verification" | sort | uniq -c | sort -rn`,
      then apply the fold to see which variants remain distinct after it. *(completed: re-measured
      live, confirmed 37 / 6 / 3 post-fold, unchanged from the plan's figures)*
- [x] Add alias entries to `class_aliases` in `scripts/lib/class-fold.jq` mapping the post-fold
      spellings `verification/gate collision` and `verification gate collision` to the seed class
      `gate collision`. Both keys and values are the FOLDED forms, since `canon_class` consults
      the table after the mechanical fold. Note that the mechanical fold already collapses
      `gate-collision` and `gate_collision` into `gate collision` with no alias entry needed — the
      `/` separator is what it does not touch. *(completed)*
- [x] Add a one-line evidence comment beside each entry naming the measured occurrence count that
      justifies it, per `context/formats/issue-log.md`'s "Promoting a Class" convention.
      *(completed)*
- [x] Leave the seed enum in `orchestrate-conclusion-aggregate.sh` untouched. Promoting a class
      into the seed enum is a separate action from aliasing a spelling into an existing one.
      *(completed: SEED_CLASSES_JSON untouched)*
- [x] Add a test case to `scripts/tests/test-orchestrate-conclusion-aggregate.sh` asserting that
      the three post-fold spellings of the gate-collision family group as ONE class, and a
      negative case asserting that two genuinely distinct `scope` variants (e.g. `scope widened`
      and `scope hypothesis miss`) stay SEPARATE — the family is aliased, the tail is not.
      *(completed: cases (v) and (w))*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-conclusion-aggregate.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-suggest-next-batch.sh`
covers this phase's declared set, matching the three real suite basenames
`suite_selection_select` returned for it at plan time.

**Scope Hypothesis**: the alias family is hypothesized as 3 post-fold-distinct spellings of one
class — `gate collision` (37 occurrences after the mechanical fold alone),
`verification/gate collision` (6), `verification gate collision` (3), measured live this session
at commit `8554e3fbd` and carried from the research report's own family measurement. The event
store grows continuously, so re-run the measurement command in this phase's first task and write
the entries the live data supports, not these counts. The selector's plan-time output over this
phase's set was MIXED (the `__FULL_SWEEP__` sentinel, from `lib/class-fold.jq` not yet existing,
plus the three suites named above); re-run it once the file exists.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/class-fold.jq` - add the measured gate-collision alias entries to `class_aliases`, each with its evidence comment
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-aggregate.sh` - positive case (family groups as one) and negative case (distinct `scope` variants stay separate)

**Verification**:
- The suite subset named in the Tier Justification above passes, run directly against the source
  store (the deployed mirror does not yet carry the module).
- Running Phase 2's reader against the live store shows the gate-collision family as ONE group
  whose recurrence count equals the sum of its aliased spellings' counts, and shows the `scope`
  variants still as separate groups.
- Deployed-vs-source content drift on gates 3, 5 and 13 is **deferred by name to Phase 6**.

---

### Phase 4: Accept Issue-Log Citations as a Distinct Delegation Field [COMPLETED]

**Goal**: Teach `meta-builder-agent` to accept and render `{task, entry_id}` issue-log citations
as a field structurally separate from its existing `evidence_event_ids[]`, so a promoted task
carries the issue-log entries it came from as durable anchors.

**Tasks**:

- [x] Extend `agents/meta-builder-agent.md`'s documented delegation-context fields with
      `evidence_issue_citations`: an array of `{task, entry_id}` objects pointing at
      `issues.jsonl` entries. Keep it explicitly separate from `evidence_event_ids[]`, which
      points at `events.jsonl` event ids — the two evidence shapes are structurally different and
      must not be coerced into one field or one code path. *(completed: new subsection added
      after Stage 1's `target_root` precedence paragraph)*
- [x] Add a rendering instruction stating how the citations appear in the created task's own
      description: as `{task N, entry_id}` pairs. Record, in that instruction, why this is
      permitted: the created task lives under `specs/{NNN}_{SLUG}/`, the stated exemption in both
      `.claude/rules/no-task-references-in-deliverables.md` and
      `.claude/rules/no-record-versioning-in-deliverables.md`. The instruction itself, living in
      `agent-system/**`, must carry no task-number reference of its own — describe the shape,
      never cite a real number. *(completed; check-task-references.sh confirms 0 occurrences)*
- [x] State that the field is optional and absent-tolerant, so the pre-existing three-strikes
      deviation candidate path, which supplies only `evidence_event_ids[]`, is unaffected.
      *(completed)*
- [x] Confirm no change is needed to `skills/skill-meta/SKILL.md`: its field table documents
      `backlog_audit_result` for `skill-meta`'s own interview, a separate caller from
      `--meta`. Record that conclusion rather than editing it speculatively. *(completed: confirmed
      live — skill-meta/SKILL.md:143 documents backlog_audit_result only, no mention of
      evidence_issue_citations/evidence_event_ids; no edit made)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts.sh,test-orchestrate-conclusion-aggregate.sh`
covers this phase's declared set, matching verbatim the three real suite basenames
`suite_selection_select` returned for it at plan time (no sentinel: the single declared path
already exists on disk).

**Files to modify**:
- `agent-system/extensions/core/agents/meta-builder-agent.md` - document `evidence_issue_citations` as a field distinct from `evidence_event_ids[]`, with its own rendering instruction and absent-tolerance note

**Verification**:
- The suite subset named in the Tier Justification above passes, run directly against the source
  store.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/agents/meta-builder-agent.md`
  reports no findings and exits 0 — the rendering instruction describes the citation shape without
  citing a real task number.
- Read-through confirming the existing `evidence_event_ids[]` path and the `--audit-verdict`
  forwarding block are textually unchanged.
- Deployed-vs-source content drift on gates 3, 5 and 13 is **deferred by name to Phase 6**.

---

### Phase 5: Wire Discovery, De-Duplication and the Delegation Payload Into `--meta` [COMPLETED]

**Goal**: Make the promotion path reachable, operator-gated, de-duplicated, and capable of
actually creating a task. This is the phase that satisfies every remaining DONE WHEN clause.

**Tasks**:

- [x] In `context/patterns/telemetry-meta-submode.md`'s `## Candidate Identification: Discovery`,
      add a **second** discovery source alongside the existing three-strikes deviation/blocker
      source: run `conclusion-promotion-candidates.sh` through the sub-mode's own mandatory
      chained-relative form (`cd "$target_root" && bash .claude/scripts/... ` in a single Bash
      call, per the existing Cross-repo invocation discipline section) and present its ranked
      groups as candidates. State that recurrence count orders them and that a count-1 group is
      ranked lower, never dropped. *(completed)*
- [x] Update the `## Edge Case Checks` early-return text so "zero signal" accounts for both
      sources, rather than claiming nothing was found when only the deviation source was empty.
      *(completed)*
- [x] Insert a **BacklogReconciliation** step BEFORE `## Interactive Selection`, mirroring
      `context/workflows/meta-interview.md`'s Interview Stage 4.6 shape rather than inventing a
      parallel one. It must: synthesize one proposal object per candidate group, with `title`
      naming the recurring class and `description` composed from the cited entries' own
      `what_happened` text read from each cited task's `issues.jsonl` (never the bare class label
      alone) plus the citation list; set `file_scope` omitted, since channel (b) evidence does not
      reliably name a file footprint; set each proposal's `id` to the slug derived by the
      IDENTICAL derivation `meta-builder-agent.md` uses at its own Create-slug-from-title step, so
      `state-write.sh`'s audit-evidence gate finds a covering entry; pipe the array to
      `audit-task-proposals.sh --proposals-file -`; capture the NDJSON unchanged as
      `backlog_audit_result`; and route a copy through `backlog-prompt-filter.sh` for rendering.
      *(completed)*
- [x] Extend the `## Interactive Selection` presentation with a **Backlog Check** cell per the
      Multi-Task Creation Standard's Component 4b / Component 7 convention: `covered-by-closed`
      names the discharging artifact's path; `duplicate-of-open` / `subset-of-open` /
      `superset-of-open` / `narrow-open` name the open record and are **never auto-applied** — the
      row is shown and the operator decides. Weakly-corroborated verdicts collapse to a compact
      count, with the full verdict data retained in `backlog_audit_result`. *(completed)*
- [x] Extend the `## Execution: Delegation Contract to meta-builder-agent` payload with two
      fields: `backlog_audit_result` (the unchanged NDJSON, closing the gap that would otherwise
      make every `--meta` task creation fail `state-write.sh`'s audit-evidence gate with exit 5)
      and `evidence_issue_citations` (the `{task, entry_id}` array, alongside the existing
      `evidence_event_ids[]`, never merged into it). *(completed)*
- [x] State explicitly that the reconciliation step and the extended payload apply to BOTH
      candidate sources, so the pre-existing deviation candidates also start carrying real audit
      evidence rather than inheriting an unpopulated field. *(completed)*
- [x] State explicitly that nothing in this step changes the conclusion stage: promotion runs only
      inside this user-invoked foreground command, after its own `AskUserQuestion` selection and
      confirmation gate, and is never a fourth channel firing inside the stage. *(completed: new
      "## Relationship to the Conclusion Stage" section)*
- [x] Review the `summary` field for `patterns/telemetry-meta-submode.md` in
      `index-entries.json`. It currently reads "candidate discovery from recurring
      deviations/blockers and reflection phrases", which no longer describes the note's content
      once a third source exists — update it to name the channel (b) promotion source too.
      *(completed)*
- [x] Regenerate the coupled `line_count` for that entry in the same phase:
      `bash .claude/scripts/generate-context-line-counts.sh --write`. The current recorded value
      is 196 and this phase's edit moves it. Gate 3's `line_count` accuracy rule is
      commit-blocking, and this generator writes to the source store needing only an
      already-deployed `scripts/` tree, so it is fixable here rather than deferred to Phase 6.
      *(completed: 196 -> 320)*
- [x] Review `agent-system/extensions/core/README.md` for a registration row describing this
      context note, and record the conclusion. Measured at plan time: zero occurrences of
      `telemetry-meta-submode` and no per-pattern table rows exist, so the
      "extension README row where one exists" half of the registration-description obligation has
      no target — confirm this still holds and record it, rather than assuming it. *(completed:
      re-confirmed live, grep -c still returns 0; no edit made)*
- [x] Review `commands/telemetry.md` and `skills/skill-telemetry/SKILL.md` and record a stated
      conclusion for each. Measured at plan time: the command doc describes `--meta` generically
      ("cross-repo agent-system improvement proposals, delegated to `meta-builder-agent`") and the
      SKILL.md section is a bare pointer, so both read as accurate unedited. Edit either only if
      the review finds otherwise. *(completed, review found otherwise for one spot: SKILL.md's
      bare pointer needed no change, but commands/telemetry.md's `<execution_errors>` zero-signal
      message text had gone stale against this phase's own Edge Case Checks rewrite -- updated to
      match the two-source early-return condition)*

**Timing**: 2 hours

**Depends on**: 2, 4

**Verification Tier**: full

**Tier Justification**: Non-final `full` because this phase edits `index-entries.json`, the input
to the deployed system-wide context index every agent's adaptive discovery query reads — a stale
`line_count` or a summary that no longer describes the note's content misroutes context loading
for every domain, a global-configuration blast radius that no single-module or one-hop-dependent
check reaches.

**Scope Hypothesis**: this phase asserts that `commands/telemetry.md`,
`skills/skill-telemetry/SKILL.md` and `README.md` need **no** content edit, and that
`index-entries.json`'s recorded `line_count` of 196 for this note will move. All four are measured
plan-time readings at commit `8554e3fbd`, carried into this plan from live inspection this
session; confirm each by reading the file at implement time before concluding, and let the
generator compute the new `line_count` rather than writing a predicted number.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md` - second discovery source, BacklogReconciliation step, Backlog Check rendering, extended delegation payload, edge-case text
- `agent-system/extensions/core/index-entries.json` - updated `summary` for this note plus its regenerated `line_count` (coupled generated surface)
- `agent-system/extensions/core/README.md` - registration-description review target; expected no-change, conclusion to be recorded
- `agent-system/extensions/core/commands/telemetry.md` - review target; expected no-change, conclusion to be recorded
- `agent-system/extensions/core/skills/skill-telemetry/SKILL.md` - review target; expected no-change, conclusion to be recorded

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  exits 0 with no failures. This is an absolute criterion, correct here because gates 3 and 4 were
  measured **green at the starting commit** `8554e3fbd` (see Measured Plan-Time Baselines). The
  invocation's `TARGET` is the repository root holding both a deployed `.claude/` tree and the
  `agent-system/extensions` source store, as gate 0 requires. Exit status is checked, not only a
  stdout diff.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core/context/patterns/telemetry-meta-submode.md`
  reports no findings and exits 0.
- Diff read-through confirming the three review-target files are either unchanged or changed with
  a recorded reason, and that the `index-entries.json` `summary` now names all discovery sources.
- Trace read-through confirming the reconciliation step precedes the `AskUserQuestion` selection,
  that no verdict is auto-applied, and that the delegation payload carries both new fields.
- Deployed-vs-source CONTENT drift for gates 5 and 13, and gate 3's deployed-orphan half, cover
  edits committed by Phases 1-4 that are not yet deployed; those are **deferred by name to
  Phase 6**. This phase asserts only the two gates measured green above, plus its own in-phase
  `line_count` regeneration.

---

### Phase 6: Redeploy and Close the Complete Gate Set [COMPLETED]

**Goal**: Deploy the source-store changes into `.claude/`, resolve the deployed-vs-source drift
every earlier phase deferred here by name, and demonstrate the DONE WHEN bar end to end against
the deployed tree.

**Tasks**:

- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/` tree
      from the source store. This is the first point at which any `.claude/**` path reflects this
      task's work, and the first point at which a deployed-tree read of the edited files is a true
      read. *(completed: RESULT=landed_verify_clean, 43 checks, 0 failures)*
- [x] Confirm the deployed tree carries all four new or changed executable artifacts:
      `.claude/scripts/lib/class-fold.jq`, `.claude/scripts/conclusion-promotion-candidates.sh`,
      `.claude/scripts/tests/test-conclusion-promotion-candidates.sh`, and the rewritten
      `.claude/scripts/orchestrate-conclusion-aggregate.sh`. *(completed: all four present,
      diff-confirmed byte-identical to their source-store copies)*
- [x] Demonstrate the DONE WHEN bar against the deployed tree: run the reader and show (a) a class
      recurring across two or more invocations ranked ahead of a single occurrence, and (b) the
      gate-collision family grouping as one candidate rather than three. *(completed: deployed
      `.claude/scripts/conclusion-promotion-candidates.sh` run live -- gate collision group
      count=46 with all 6 raw spellings in class_variants, ranked first, non-increasing order
      confirmed, 310 count-1 groups present/not suppressed)*
- [x] Demonstrate the de-duplication refusal: take one ranked candidate's synthesized
      title/description through `audit-task-proposals.sh --proposals-file -` and show a verdict
      naming an existing open or closed record, with the record (or the discharging artifact's
      path) named in the rendered output. *(completed: a synthesized gate-collision proposal with
      this task's own file_scope path produced a subset-of-open verdict naming project 799 -- this
      task itself, still open -- plus 12 covered-by-closed verdicts each naming a real
      discharging-artifact path, e.g. project 477's class-vocabulary-normalization summary)*
- [x] Confirm the conclusion stage still fires nothing of its own accord: diff
      `context/contracts/conclusion-stage.md` and the aggregator's Steps 4b/4c against the
      starting commit and show the recording shape and channel semantics unchanged, and show that
      no promotion step is reachable from inside the stage. *(completed: conclusion-stage.md diffs
      to EMPTY against the starting commit; the aggregator's only diff near the --record-approval/
      --check-approval channel-gating code is the one SHARED FRAGILITY header-comment line already
      reviewed in Phase 1; grep confirms the aggregator and conclusion-stage.md never reference
      conclusion-promotion-candidates.sh or audit-task-proposals.sh)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree
- `agent-system/extensions/core/index-entries.json` - any residual `line_count` reconciliation surfaced by the post-redeploy drift gates

**Verification**:
- In-dispatch obligation under `/orchestrate`:
  `bash .claude/scripts/verify-touched.sh <this phase's own touched paths>`, invoked with the
  paths as explicit arguments rather than relying on its default derivation, plus
  `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` exiting 0
  — the deployed-vs-source drift gates every earlier phase deferred here, now legitimately
  assertable as an absolute pass because the redeploy has landed and gates 3 and 4 were green at
  the starting commit.
- The **complete gate set is explicitly deferred to the orchestration close**
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run
  independently here. Under a standalone, non-orchestrated run with no such close to defer to,
  `bash .claude/scripts/verify-deploy.sh` runs in full instead.
- The four demonstration runs above each produce the stated result, with exit status checked.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-conclusion-aggregate.sh,test-conclusion-promotion-candidates.sh,test-issue-record.sh,test-manifest-scripts-sync.sh,test-lint-agent-contracts.sh` passes against the source store.
- [ ] Aggregator output is byte-identical before and after the Phase 1 refactor, with both runs' exit status checked.
- [ ] No `issues.jsonl` line is ever rewritten; the fold stays read-time only.
- [ ] A class recurring across two or more invocations ranks ahead of a single occurrence, and a count-1 group is present rather than suppressed.
- [ ] The measured gate-collision family groups as one candidate; genuinely distinct `scope` variants stay separate.
- [ ] A promotion attempt against an already-open or already-closed defect is surfaced with the existing record (or the discharging artifact's path) named, and no verdict is auto-applied.
- [ ] `backlog_audit_result` reaches `meta-builder-agent` for BOTH candidate sources, so `state-write.sh`'s audit-evidence gate finds a covering entry rather than refusing with exit 5.
- [ ] `{task, entry_id}` citations reach the created task's description as durable anchors, as a field distinct from `evidence_event_ids[]`.
- [ ] No file under `agent-system/**` carries a task-number reference or record-versioning language: gate 4 and `check-record-versioning` clean.
- [ ] `context/contracts/conclusion-stage.md`, the aggregator's Steps 4b/4c, and the approval ledger are unchanged; promotion is unreachable from inside the stage.
- [ ] `verify-deploy.sh` gates 3, 5 and 13 pass after the Phase 6 redeploy.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/lib/class-fold.jq` - the single jq-side home for the class fold, the curated alias table, and the representative-spelling picker
- `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh` - cross-invocation channel (b) reader, ranked by recurrence
- `agent-system/extensions/core/scripts/tests/test-conclusion-promotion-candidates.sh` - its test suite
- Edited: `orchestrate-conclusion-aggregate.sh`, `issue-record.sh` (comment), `manifest.json`, `telemetry-meta-submode.md`, `meta-builder-agent.md`, `index-entries.json`, `test-orchestrate-conclusion-aggregate.sh`
- A regenerated deployed `.claude/` tree

## Rollback/Contingency

Phases 1-5 are source-store-only commits; the deployed tree is untouched until Phase 6, so the
running system keeps working throughout and a revert of any single phase's commit is sufficient
and self-contained. Before Phase 6's redeploy, take a durable checkpoint with
`bash .claude/scripts/git-snapshot.sh 799 --no-revert` — `--no-revert`, because this is an
ordinary defensive checkpoint before the one irreversible-looking step, not a rollback. If the
redeploy produces a broken tree, re-run `deploy-headless.sh` from the reverted source store to
regenerate a consistent `.claude/`; the deployed tree is a disposable artifact and is never the
thing to repair by hand.

If Phase 1's byte-identical-output check fails, stop rather than adjusting the expectation: a
behavioural change in the aggregator means the factoring is wrong, and every later phase rests on
the fold being unchanged. If `state-write.sh`'s audit-evidence gate still refuses a promotion
write after Phase 5, the proposal `id` and the slug `meta-builder-agent` derives have diverged —
compare the two derivations directly rather than reaching for `--audit-override`, which would
record a permanent override on the created entry in place of real evidence.
