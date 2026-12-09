# Research Report: Task #745

**Task**: 745 - Rule on the agent-system / core-agent-system topic boundary and document it or fold the split
**Started**: 2026-12-08
**Completed**: 2026-12-08
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: specs/state.json, specs/ROADMAP.md, agent-system/extensions/core/context/formats/task-order-format.md, agent-system/extensions/core/context/patterns/topic-assignment-pattern.md, agent-system/extensions/core/scripts/manage-topics.sh, git log
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Re-measured the dispatch's own premise: the `active_projects` count under the two topics has
  dropped from 40/28 (measured 2026-11-29) to 23/11 (measured now), due to intervening archive
  passes — the shape of the evidence changed but not its conclusion.
- **Ruling: disposition (b), STALE split.** `core-agent-system` and `agent-system` never carried
  a documented or mechanically-enforced distinction, and four independent lines of evidence
  converge: (1) zero prior documentation anywhere under `agent-system/**` or `.claude/context/**`
  (confirmed by re-run grep, still zero hits); (2) two tasks (641 `agent-system`, 454
  `core-agent-system`) carry byte-identical `file_scope` and address the same measured defect;
  (3) task creation dates for the two topics are chronologically interleaved across the full
  Oct-Dec 2026 window, ruling out a clean rename-that-never-completed; (4) the Mode C
  path-heuristic table in `topic-assignment-pattern.md` — the one place a topic is assigned
  *mechanically* rather than by a human's free-text choice — has exactly one row for this class
  of work and it always emits `agent-system`; it has never been able to produce
  `core-agent-system` at all, so every `core-agent-system` assignment originated from a human
  free-text entry (Mode A) with no heuristic or rule backing it.
- Recommended action: fold all 11 `core-agent-system` tasks to `agent-system`, remove
  `core-agent-system` from `active_topics`, and record the flat-roster decision (with the
  grounds above) in `task-order-format.md`'s Topic Taxonomy section. No change to
  `topic-assignment-pattern.md`'s Mode C *output* is needed — it was already consistent with the
  fold — but its path-prefix row (`.claude/` or `specs/`) is itself stale against the
  source-store layout and is flagged as a separate, smaller, explicitly out-of-scope finding.
- No change to `manage-topics.sh` is needed: its existing `set` and `remove` subcommands are
  sufficient to perform the fold.

## Context & Scope

Task 745 asks for a ruling on one of three dispositions for the `agent-system` /
`core-agent-system` topic split — (a) real-and-undocumented, (b) stale, (c) real-but-misdrawn —
with per-record classification if (a) or (c) is ruled, documentation landing in
`task-order-format.md`'s Topic Taxonomy section and consistency-checking of
`topic-assignment-pattern.md`'s Mode C heuristic. This is a research dispatch: it rules on the
disposition and lays the factual groundwork; it does not itself edit `specs/state.json` or the
two doc targets (`agent-system/extensions/core/context/formats/task-order-format.md`,
`agent-system/extensions/core/context/patterns/topic-assignment-pattern.md`) — that is plan/implement
work. Explicitly out of scope per the dispatch: the roadmap's milestone division of the
undivided bucket, and re-deciding `task-order-format.md`'s general no-global-taxonomy rule.

## Findings

### Codebase Patterns

**The dispatch's carried figures are stale but the conclusion survives re-derivation.** The
2026-11-29 measurement of 40 `agent-system` + 28 `core-agent-system` = 68 active tasks is now 23
+ 11 = 34 (`specs/state.json`, measured 2026-12-08), following the `todo: archive 12 completed
tasks` commit visible in recent git log. The re-run grep for the literal string
`core-agent-system` across `agent-system/**` and `.claude/context/**` still returns zero hits —
the one claim in the description that most needed re-verification (per its own instruction) is
still true.

**Zero file-path distinction between the topics.** Both topics' `file_scope` entries sit almost
entirely under `agent-system/extensions/core/**`. Several `agent-system`-topic tasks (640, 548,
552, 553, 559, 561, 593-598, 641, 642) are scoped *exclusively* to core/ paths — indistinguishable
by path from every `core-agent-system` task. Conversely, `core-agent-system` never reaches
outside `agent-system/extensions/core/**` into a domain extension, while `agent-system` freely
does (529 formal, 530/536/540 cslib+lean indices, 544/550/576 lean, 546 literature) — so "core
work" is a strict subset of what `agent-system` already covers, not a complementary half.

**A literal duplicate pair across the boundary.** Task 641 (`agent-system`) — "Re-ground the
documented foreground-wait cap and make the bounded-waiter idiom survive a long wait" — and task
454 (`core-agent-system`) carry the *same two-file* `file_scope`
(`bounded-build-waiter.md`, `external-process-wait.md`) and address the same measured harness
foreground-cap defect (task 286, issue `iss_1794369582063_zvzSyC`). Task 642 (`agent-system`,
propagate the bounded-wait contract bullet across 23 carrying agents) and task 439
(`core-agent-system`, audit cross-extension duplication of the same bullet) are the matching
companion pair one level up. Whoever filed these used the two topic strings interchangeably for
what is visibly one workstream — the clearest single piece of evidence that no live distinction
was being tracked.

**Chronological interleaving rules out a rename-in-progress.** Topic-by-creation-date ordering
(`created_at` field) shows `core-agent-system` entries (439 on 2026-10-17, 454 on 2026-10-19,
480, 521, 566, 586, 605, 745, 757, 768, 769) interleaved throughout the same Oct-Dec window as
`agent-system` entries (529 on 2026-10-04 through 642 on 2026-11-11), with both topics still in
active use as late as December (769 `core-agent-system` on 2026-12-06; no late-window
`agent-system` creation to compare against since 642 was the last, but the overlap through
November alone is sufficient). This rules out the "stale rename that never completed" sub-theory
under (b) in its strong form (a clean cutover date) — but the weaker form (no coherent
distinction was ever enforced, so uses of either string are arbitrary) is exactly what disposition
(b) asserts, and that is what the evidence supports.

**Dependency graphs cross the topic boundary freely.** 641 (`agent-system`) depends on 454
(`core-agent-system`) and 561 (`agent-system`) in the same `dependencies` array; 454
(`core-agent-system`) depends on 439 (`core-agent-system`) and 561 (`agent-system`) in the same
array. If the two topics tracked a real distinction, a dependency chain for one coherent
workstream crossing it four times in two short chains would be surprising; as corroborating
evidence for a stale split it is unremarkable.

**`task_type` carries no distinguishing signal.** All 34 records are `task_type: meta` except
640 (`markdown`); `task_type` does not separate the two topics in any way.

**The Mode C heuristic can never produce `core-agent-system`.** `topic-assignment-pattern.md`'s
path-heuristic table (used by `/review` and `/fix-it` for mechanical topic inference, not human
choice) has exactly one row that could apply here: `.claude/` or `specs/` → `agent-system`.
There is no row, and never has been, that emits `core-agent-system`. Every task entry carrying
`core-agent-system` was therefore assigned either through Mode A's free-text "New topic..." path
or Mode B inheritance from an ancestor that itself originated there — never through a rule- or
heuristic-backed assignment. This is the strongest single piece of evidence for disposition (b)
over (a)/(c): a real, deliberately-drawn boundary would be expected to leave at least one
mechanical trace favoring it; none exists.

**`manage-topics.sh` needs no behavioral change.** Its `set TASK_NUM TOPIC` subcommand
(idempotently reassigns a task's `topic` and ensures the new value is in `active_topics`) and
`remove TOPIC` subcommand (idempotently drops an orphaned value from `active_topics`, without
checking that no task still references it — caller's responsibility, already true here once the
fold completes) are exactly the two primitives a fold needs. No new subcommand or behavior is
required; implementation is a sequence of 11 `set` calls (one per `core-agent-system` task) plus
one `remove core-agent-system` call once none remain.

### External Resources

Not applicable — this is a self-contained internal audit of repository task-management state;
no external documentation or best-practice source bears on which of three internally-defined
dispositions applies.

### Generated/Derived Companion Surfaces

- `specs/TODO.md` is fully regenerated from `specs/state.json` by `generate-todo.sh`; it has no
  hand-authored region and needs no separate edit — reassigning `topic` fields and
  `active_topics` in `state.json` and re-running `generate-todo.sh` is sufficient to keep it in
  sync.
- `specs/ROADMAP.md` line 234's gate text ("The agent-system / core-agent-system boundary
  carries a documented rule or is folded, with every record classified") is itself a rendered
  surface owned by the roadmap generator/`roadmap-agent`, not hand-edited here; once this task's
  ruling lands, a future `/roadmap` pass (not this task, per its SCOPE BOUNDARY) will update that
  gate's wording to reflect the fold.
- No other generated/derived surface was identified as forced stale by this task's anticipated
  edits.

## Recommendations

1. **Rule disposition (b): fold `core-agent-system` into `agent-system`.** Reassign all 11
   `core-agent-system` task entries (757, 745, 439, 454, 480, 521, 566, 586, 605, 768, 769) to
   `topic: "agent-system"` via `manage-topics.sh set <N> agent-system` for each, then
   `manage-topics.sh remove core-agent-system` once the last reference is gone. (Task 745 itself —
   this task — should be reassigned last, after this report is filed, since it is presently
   mid-flight under the topic being removed.)
2. **Document the flat roster, not a boundary rule**, in `task-order-format.md`'s Topic Taxonomy
   section: add a short subsection (e.g. "Avoiding redundant topic splits") stating, generically
   — this file is a cross-project template shared via the source store, not scoped to one
   repository — that a project should treat two topic strings proposed for what looks like the
   same underlying work as one topic unless a mechanical rule (a Mode C heuristic row, a stated
   per-task-type routing split, or equivalent) can actually tell them apart; cite this
   repository's resolved `agent-system`/`core-agent-system` case as the worked example (two
   topics, zero documentation, Mode C heuristic only ever producing one of them, task filers
   crossing the boundary in dependency chains) without hardcoding this repository's full live
   roster into the generic template.
3. **Leave `topic-assignment-pattern.md`'s Mode C heuristic *output* unchanged** — it already
   only emits `agent-system`, so no topic-naming change is needed there to be consistent with the
   fold. Separately and explicitly out of scope for this task: the heuristic's path-prefix row
   (`.claude/` or `specs/` → `agent-system`) predates the source-store refactor and does not match
   against `agent-system/extensions/**`, the real edit target for source-store work. This is a
   path-staleness defect orthogonal to the topic-boundary question and should be filed as its own
   task rather than folded into this one's scope.
4. **No `manage-topics.sh` behavior change required** — flag this explicitly in the plan per the
   dispatch's instruction to scope any such change rather than widen silently; the ruling is that
   no change is needed.

## Decisions

- Disposition (b) — STALE split — is ruled, on the four converging lines of evidence in
  Findings: zero documentation, a literal file-scope-identical duplicate pair spanning the
  boundary, chronological interleaving across the full observed window, and the Mode C
  heuristic's structural inability to ever have produced `core-agent-system`.
- Because disposition (b) is ruled, the per-record "classify every one of the 68 [now 34]
  against the stated rule" obligation that applies under (a)/(c) does not apply: there is no rule
  to classify against. All 11 `core-agent-system` records fold uniformly to `agent-system`; none
  is named as a per-record exception, because disposition (b) does not produce the kind of
  rule a record could resist.
- The landing-target doc edit records the flat roster and the fold's grounds, not a boundary
  rule — per the dispatch's explicit "OR, if disposition (b) is ruled, the same section recording
  that the roster is flat with a stated reason the split was folded" instruction.
- `topic-assignment-pattern.md`'s Mode C heuristic needs no topic-output change (already
  consistent); its separately-identified path-prefix staleness is recorded as an explicit
  out-of-scope finding per the dispatch's own instruction not to widen silently.

## Risks & Mitigations

- **Risk**: Reassigning task 745's own topic while this dispatch is still `[RESEARCHING]` under
  `core-agent-system` could race a later stage of this same task's lifecycle. **Mitigation**:
  Recommendation 1 explicitly sequences 745's own reassignment last, in the implement phase,
  after this report is filed — not performed by this research dispatch.
- **Risk**: A future contributor reads `task-order-format.md`'s added subsection as
  repository-specific guidance baked into a cross-project template. **Mitigation**: the
  recommended subsection text is phrased as a generic principle with this repository's case cited
  only as an illustrative example, consistent with the file's existing use of `agent-system`
  itself as an illustrative example string in the unmodified Topic Taxonomy prose.
- **Risk**: The out-of-scope Mode C path-prefix staleness finding gets silently folded into this
  task's implementation by a future plan, widening scope. **Mitigation**: stated explicitly here
  and in Recommendations as requiring its own task.

## Context Extension Recommendations

- **Topic**: Topic-boundary coherence auditing.
- **Gap**: No existing context file documents the four-signal method used here (zero-grep
  documentation check, file-scope-identity cross-check, creation-date interleaving check,
  mechanical-heuristic-producibility check) for ruling on whether two candidate topic/category
  strings in this project's task-management system denote a real distinction.
- **Recommendation**: If a similar topic-boundary question recurs, consider promoting this
  four-signal method into a reusable pattern file (e.g.
  `context/patterns/topic-boundary-audit.md`) rather than re-deriving it ad hoc; not created here
  since this task's scope is the ruling on one specific boundary, not authoring a new reusable
  pattern.

## Appendix

- Search queries / commands used: `grep -r "core-agent-system" agent-system/ .claude/context/`;
  Python/jq inspection of `specs/state.json` `active_projects` grouped by `topic`
  (`project_number`, `status`, `title`, `file_scope`, `created_at`, `task_type`,
  `dependencies`/`parent_task`); `git log --oneline -- topic-assignment-pattern.md`; `git status
  --porcelain` on the two doc landing targets and `manage-topics.sh`.
- References: `agent-system/extensions/core/context/formats/task-order-format.md` (Topic
  Taxonomy section), `agent-system/extensions/core/context/patterns/topic-assignment-pattern.md`
  (Mode A/B/C, Mode C path-heuristic table), `agent-system/extensions/core/scripts/manage-topics.sh`
  (list/add/remove/set/validate subcommands), `specs/ROADMAP.md` line 234 (milestone gate text
  naming this boundary).
