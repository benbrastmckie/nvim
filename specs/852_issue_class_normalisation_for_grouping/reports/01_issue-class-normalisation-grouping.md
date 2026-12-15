# Research Report: Issue Class Normalisation for Grouping

- **Task**: 852 - Issue class normalisation for grouping
- **Started**: 2026-12-15T08:00:00Z
- **Completed**: 2026-12-15T08:10:00Z
- **Effort**: ~1 hour
- **Dependencies**: None
- **Sources/Inputs**:
  - Codebase: `agent-system/extensions/core/scripts/issue-record.sh`,
    `agent-system/extensions/core/scripts/orchestrate-conclusion-aggregate.sh`,
    `agent-system/extensions/core/scripts/lib/class-fold.jq`,
    `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh`,
    `agent-system/extensions/core/context/formats/issue-log.md`,
    `agent-system/extensions/core/context/contracts/conclusion-stage.md`
  - Prior-art artifacts: `specs/archive/477_normalize_issue_log_class_vocabulary/summaries/01_class-vocabulary-normalization-summary.md`,
    `specs/archive/799_promote_conclusion_channel_b_evidence_to_tasks/summaries/01_promote-channel-b-evidence-summary.md`
  - Live measurement: `bash .claude/scripts/conclusion-promotion-candidates.sh` run against this
    repository's own `specs/events.jsonl`
- **Artifacts**: specs/852_issue_class_normalisation_for_grouping/reports/01_issue-class-normalisation-grouping.md
- **Standards**: report-format.md, subagent-return.md
- **Landing Target**: a plan phase scoped to the single narrow follow-up this report identifies
  (curated semantic alias additions to `scripts/lib/class-fold.jq`), or task closure as a
  duplicate of already-landed work — see Recommendations.

## Executive Summary

- The defect this task describes — separator/case variants of one `class` value (e.g. `plan
  deviation` vs `plan-deviation`) splitting a recurring class into two conclusion-stage
  proposals — is **already fixed** in this repository's source store, by two already-completed
  tasks: `normalize_issue_log_class_vocabulary` (landed the mechanical case/separator fold plus
  an empty curated alias table) and `promote_conclusion_channel_b_evidence_to_tasks` (extracted
  that fold into a single shared `scripts/lib/class-fold.jq` module and seeded one curated
  semantic alias family).
- This task's own DELIVERABLE — "decide and record whether normalisation belongs at write time
  in `issue-record.sh`, at group time in the aggregator, or both" — is **already decided and
  recorded**: normalisation happens at **group time only**. `issue-record.sh` performs a
  non-mutating, warn-only fold at write time purely for operator guidance; it never rewrites the
  stored `class` value and never refuses an unrecognized value, preserving the open-enum
  Extensibility Rule the task's own CONSTRAINT restates.
- A live run of `conclusion-promotion-candidates.sh` against this repository's own
  `specs/events.jsonl` confirms the fix is effective today: `plan deviation` and `plan-deviation`
  already group into one canonical class (13 combined occurrences), as do every other
  separator/case variant pair observed (`gate collision`/`gate-collision`/`gate_collision`, `flaky
  test`/`flaky-test`, `verification gap`/`verification-gap`, and a dozen more).
- The specific numbers in the task's MEASURED claim (34 non-seed classes; 12 occurrences of the
  `plan deviation` family; 3 of `scope drift`) were gathered in a different repository and are
  not reproducible evidence of a live defect in this repository's current code — they most
  plausibly reflect a deployed `.claude/` tree there that predates the fix, or a raw (pre-fold)
  count. This report's own "Recorded Starting Position" note already warns that the task
  description's claims were never independently re-verified before this dispatch; this round
  did that verification and the claim does not hold against current source.
- One genuine, narrower gap remains and was **not** part of this task's stated deliverable: a
  long tail of semantic (not merely separator/case) duplicate classes in live data — e.g. `stale
  premise` / `stale task premise` / `stale premise in task record` / `premise drift` / `premise
  correction` — that the mechanical fold cannot merge and that
  `promote_conclusion_channel_b_evidence_to_tasks`'s own summary explicitly deferred as a
  separate, future, evidence-gated curation pass. This is a candidate for a follow-up task, not
  a re-scoping of this one without the user's say-so.

## Context & Scope

This task asked for a decision (and a record of that decision) about where `issues.jsonl`
`class`-value normalisation should live: at write time (`issue-record.sh`), at group time
(`orchestrate-conclusion-aggregate.sh`), or both — motivated by a measured defect where
separator/case variants of the same class fragment the Cross-Task Grouping Rule that
`context/contracts/conclusion-stage.md` names as the central reason the conclusion-stage
derivation step is worth doing. The CONSTRAINT given was that any normalisation must not turn
the deliberately open `class` field into a closed enum by the back door.

Scope of this round: read every file the description names or implies, read the two prior tasks
whose summaries turned out to already answer the deliverable, and independently re-run the live
mechanism against this repository's own data to confirm the current behaviour rather than trust
either the task description's or the prior summaries' claims uncritically.

## Findings

### Codebase Patterns

- `scripts/lib/class-fold.jq` (new in `promote_conclusion_channel_b_evidence_to_tasks`) is the
  single jq-side home for: `fold_class` (lowercase; collapse hyphen/underscore/whitespace runs to
  one space; trim) and `class_aliases` (a curated, hand-maintained table mapping one *folded*
  spelling to another, for a semantic merge a human has separately evidenced — currently two
  entries, both folding `"verification[/ ]gate collision"` variants into `gate collision`).
  `canon_class` composes the two. Every function is explicitly read-time-only: "the stored value
  in any fixture or real issues.jsonl is byte-identical before and after a caller uses this
  module."
- `scripts/orchestrate-conclusion-aggregate.sh --aggregate` imports this module and groups
  non-win, open/worked_around entries via `group_by(.class | cf::canon_class)`. Each resulting
  proposal carries `class` (the group's most-frequent raw spelling, lexicographically-smallest
  tie-break), `class_variants` (every distinct raw spelling seen, for audit), and citations. The
  `unknown_classes` tally (non-seed classes) is computed **post-fold**, so spelling noise does not
  inflate the count of genuinely novel classes.
- `scripts/conclusion-promotion-candidates.sh` (also new in `promote_conclusion_channel_b_evidence_to_tasks`)
  applies the identical `canon_class`/`most_frequent_raw` mechanism across every
  `conclusion_proposal_recorded` channel-(b) event in `specs/events.jsonl` history, so the same
  cross-task grouping rule this task is concerned with also already operates cross-*invocation*.
- `scripts/issue-record.sh` has its own bash twin, `issue_fold_class()` (reciprocally
  SHARED-FRAGILITY-commented against `class-fold.jq`'s `fold_class`), used **only** to decide
  which stderr warning to print at write time (unrecognized-class warning, canonical-spelling
  suggestion, or a >6-token style warning). It never rewrites or rejects the caller's `--class`
  value — the open-enum Extensibility Rule in `issue-log.md` is honoured exactly.
- `context/formats/issue-log.md`'s "Class Value Shape" section states this design explicitly: "A
  spelling that merely varies case or separators from a seed class ... is not a shape violation —
  `issue-record.sh` folds case and separators before comparing `--class` against the seed list
  and warns naming the canonical spelling, then appends the value exactly as given regardless."
  The "Promoting a Class" subsection gives the exact three-file edit procedure for adding a new
  seed class, and `class-fold.jq`'s own header gives the one-line procedure for adding a curated
  semantic alias — both already the live mechanism for exactly the kind of change this task's
  deliverable asked to "decide."

### Live Verification (not carried from any other record)

Ran `bash .claude/scripts/conclusion-promotion-candidates.sh` against this repository's own
`specs/events.jsonl` directly in this session. Representative results (canonical class, raw
`class_variants`, combined count):

```
plan deviation        -> ["plan deviation","plan-deviation"]                              count 13
gate collision         -> 6 raw spellings incl. gate-collision/gate_collision/verification/gate* -> count 49
flaky test             -> ["flaky test","flaky-test"]                                     count 12
verification gap       -> ["verification gap","verification-gap"]                         count 11
carried figure drift    -> ["carried figure drift","carried-figure drift","carried-figure-drift"] count 8
stale premise           -> ["stale premise","stale-premise","stale_premise"]              count 18
```

Every separator/case variant pair observed in this repository's live data is already merged into
one canonical group by the existing mechanism — there is no live reproduction of the fragmentation
this task's description describes. (`scope drift`/`scope-drift` does not appear in this
repository's data at all — that specific pair's 3-occurrence figure comes only from the other
repository named in the task description's MEASURED note.)

### Generated/Derived Companion Surfaces

None identified. No edit recommended by this report touches a generated/derived companion
surface — the sole concrete candidate follow-up (an addition to `class-fold.jq`'s hand-maintained
`class_aliases` table) is itself the single source of truth for the fold, not a surface generated
from something else.

## Decisions

- **D1 (this round)**: The task's literal DELIVERABLE — decide and record whether class
  normalisation belongs at write time, group time, or both — is treated as **already decided and
  already recorded**, not as an open question for this round to re-decide. The decision (group
  time only; write time stays a non-mutating warning) was made and justified in
  `normalize_issue_log_class_vocabulary`'s summary 01, Decision D1 and Decision D5, and
  reaffirmed unchanged by `promote_conclusion_channel_b_evidence_to_tasks`'s summary 01 (which
  extracted the same group-time-only mechanism into a shared module without altering the
  decision). This report does not re-litigate that decision; it confirms the decision still holds
  against live code and is still correctly recorded in `issue-log.md`'s "Class Value Shape" and
  "Extensibility Rule" sections.
- **D2 (this round)**: Measured figures in the task description are **not** re-derived as holding
  against this repository's current source — see the Carried-Figure Discipline obligation this
  format imposes. The live run above refutes the specific fragmentation claim; see
  `claim_invalidations` on this round's `.return-meta.json`.
- **D3 (this round)**: The long-tail semantic-duplicate gap found during live verification
  (`stale premise` family, `carried figure` family, `territory` family, etc.) is **not** folded
  into this task's scope. `promote_conclusion_channel_b_evidence_to_tasks`'s own summary already
  named this exact gap as a deliberate, deferred follow-up ("a future, better-evidenced
  semantic-merge pass over the long tail ... remains deliberately out of scope"); treating it as
  this task's work now would silently widen a task whose own description never asked for it.

## Recommendations

1. **Primary**: Close this task as satisfied by already-landed work, citing
   `normalize_issue_log_class_vocabulary`'s summary 01 and
   `promote_conclusion_channel_b_evidence_to_tasks`'s summary 01 as the artifacts that already
   discharge the stated deliverable. No source-store edit is required to answer "where does
   normalisation belong" — the answer is already live, tested, and documented in three places
   (`issue-log.md`, `class-fold.jq`'s header, and the two prior summaries' Decisions sections).
2. **Alternative, narrower scope** (only if the orchestrator/user prefers continuing this task
   number rather than closing it outright): re-scope task 852 to the one concretely-evidenced
   remaining gap — curating a small number of semantic alias-table entries in
   `scripts/lib/class-fold.jq`'s `class_aliases` for the clearest live-data families (e.g. the
   `carried figure drift` / `stale carried figure` / `carried figure` family, and the `stale
   premise` / `stale task premise` / `stale premise in task record` family), each following the
   evidenced one-line-edit convention `issue-log.md`'s "Promoting a Class" and `class-fold.jq`'s
   own header already establish. This is a single-file, bounded change with an existing test
   suite (`test-orchestrate-conclusion-aggregate.sh`, `test-conclusion-promotion-candidates.sh`)
   to extend, not a multi-phase effort.
3. Either way, do **not** convert `class` into a closed enum, and do not add validation to
   `issue-record.sh` beyond its existing warn-only posture — both would violate the task's own
   CONSTRAINT and reverse a deliberate prior decision (D1/D5 above).

## Risks & Mitigations

- **Risk**: Treating the task's MEASURED numbers as current fact and re-implementing a fix that
  already exists, producing a confusing double mechanism or a regression in the now-tested
  aggregator. **Mitigation**: this report's live verification and `claim_invalidations` entry
  make the refutation explicit and grep-able for the next phase.
- **Risk**: Silently widening task 852's scope to the semantic-alias long tail without the
  task description or the user asking for it. **Mitigation**: Recommendation 2 above is offered
  as an explicit alternative, not folded into a default next step.

## Context Extension Recommendations

None. `issue-log.md`, `class-fold.jq`'s header, and the two prior tasks' summaries already
document this decision in detail; no documentation gap was found.

## Appendix

- Search/read: `scripts/issue-record.sh` (full), `scripts/orchestrate-conclusion-aggregate.sh`
  (full), `scripts/lib/class-fold.jq` (full), `scripts/conclusion-promotion-candidates.sh` (full),
  `context/formats/issue-log.md` (Entry Field Table through Promoting a Class), `context/contracts/conclusion-stage.md`
  (Cross-Task Grouping Rule).
- Git history consulted: `git log --oneline -- agent-system/extensions/core/scripts/lib/class-fold.jq`
  and `-- agent-system/extensions/core/scripts/orchestrate-conclusion-aggregate.sh`, confirming
  the normalisation landed via task-numbered commits for `normalize_issue_log_class_vocabulary`
  (2026-11-23) and `promote_conclusion_channel_b_evidence_to_tasks` (2026-12-10), both before this
  task's own recorded_at (2026-12-15).
- Live command run: `bash .claude/scripts/conclusion-promotion-candidates.sh` (deployed copy),
  piped through `jq` to inspect `canonical_class`/`class_variants`/`count` for every group.
