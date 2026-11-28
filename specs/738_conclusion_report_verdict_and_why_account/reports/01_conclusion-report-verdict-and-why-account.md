# Research Report: Conclusion Report Verdict and Why Account

**Task**: 738 - conclusion report verdict and why account
**Started**: 2026-11-27
**Completed**: 2026-11-27
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase exploration only (no web search required)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The handoff `summary` field is already read by `orchestrate-cycle-postflight.sh` every cycle
  (`dispatch_summary`, line ~762) but is only persisted into the durable evidence store
  (`issue-record.sh`) on `failed`/`blocked` outcomes. For `implemented`/`researched`/`planned`
  outcomes it is echoed to stderr and then discarded — it never reaches `mt_state_file`, so Move
  4's render step has nothing per-task to draw a "why" account from today.
- The fix is a **write-side** change, not a new read: persist `dispatch_summary` into a new
  `mt_state_file` map (`task_summaries`, overwrite-per-cycle, mirroring `current_statuses`'
  map semantics) from inside `orchestrate-cycle-postflight.sh`, for every status, not only
  failures. Because this write happens inside the postflight script's own process and is never
  echoed back into the lead's per-cycle `postflight_json`, it does not add to the measured
  871 B/cycle/task Context Flatness figure — it is a file-persistence change confined to disk,
  read exactly once, at Move 4's terminal render step (same vantage point that already reads
  `completed_tasks`/`failed_tasks`/`batch_gate` from the same file).
- The verdict (2-3 lines, succeeded/failed/skipped) and the why-account paragraph both belong in
  `orchestrate-batch-results-template.md` as a new **leading** section, composed and staged at
  Move 4 (same site as the rest of the template) and merely emitted at Move 5 Step 6 — consistent
  with the existing Move 4-renders/Move 5-emits split, and consistent with Move 5's own Allowed
  Tool Surface (`issues.jsonl` is that stage's sole *additional* Read-tool evidence; it does not
  preclude Move 4 having already staged other mt_state_file-derived content).
- **The plan's-Decisions-section tension is resolved by dropping that source**, explicitly, per
  the dispatch's own sanctioned escape clause. Three independent reasons converge: (1)
  `mt_state_file` is per-invocation/batch-scoped, so a plan phase dispatched in an *earlier*
  `/orchestrate` invocation leaves nothing in *this* invocation's file for a plan-time extractor
  to have written — covering that case would require persisting into `specs/state.json` instead,
  a materially larger change (new durable per-task field, a new writer at the plan→planned
  transition, a new truncation/sizing policy); (2) when plan and implement run within the same
  invocation, the implement dispatch's own handoff `summary` already typically recaps the
  decision that mattered, making a second source largely redundant; (3) the dispatch's own
  MEASURED PRECEDENT quote is itself a handoff-summary example, not a Decisions-section example —
  direct evidence the primary source already carries a usable account in practice.

## Context & Scope

Task 738 asks for an `/orchestrate` conclusion report that opens with a brief verdict (which
tasks finished, which did not) followed by a short plain-prose "what was built and why" account,
placed before every table/channel/ledger/defects-block, without becoming a fourth channel and
without adding any new read of `reports/*.md`/`plans/*.md`/`summaries/*.md`/`handoffs/*.md`
during the loop. This is a pure research dispatch: the deliverable is this report's design and
surface-change recommendations, not an implementation.

The named surfaces are `context/patterns/orchestrate-batch-results-template.md` (the render),
`context/contracts/conclusion-stage.md` Step 6 (Report), and `skills/skill-orchestrate/SKILL.md`
Move 4/Move 5. Research additionally had to trace the data-availability question backward from
those surfaces to find where the needed "why" material actually originates and where it would
need to be captured, which surfaced `scripts/orchestrate-cycle-postflight.sh` and
`scripts/orchestrate-cycle-plan.sh` as necessary (if unlisted) implementation surfaces.

## Findings

### Codebase Patterns

**Where the verdict's raw material already lives.** `mt_state_file` (resolved by
`runtime_mt_state_path`, read/written throughout `orchestrate-cycle-postflight.sh` and
`orchestrate-cycle-plan.sh`) already carries `completed_tasks: []`, `failed_tasks: []`,
`deferred_self_modifying`, `deferred_deploy_checkpoint`, `cycles_used`, and `current_statuses: {}`
(`docs/architecture/orchestrate-state-machine.md:1492-1502`). `exit_status` resolution at Move 4
(`skill-orchestrate/SKILL.md:328-339`) already computes `forward_progress_violated`,
`failed_count`, etc. from these fields. The "skipped" category (predecessor failed, terminal
status) is likewise already resolvable from `current_statuses` plus the dependency graph — no new
tracking is needed for the verdict line's *task-identity* half.

**Where the "why" material almost-but-doesn't-yet live.** `orchestrate-cycle-postflight.sh:762`
reads `dispatch_summary=$(echo "$handoff" | jq -r '.summary // ""')` from the handoff on *every*
dispatch (unconditional on status) and logs it to stderr at line 769
(`echo "${notice_prefix} Dispatch result: $dispatch_status — $dispatch_summary" >&2`). This is
the literal "material the loop already holds" the dispatch's MEASURED PRECEDENT refers to.
However, the only place this variable is subsequently *persisted* anywhere durable is line 1901,
inside the `failed|blocked` status arm, where it becomes `failed_blocked_detail` fed to
`issue-record.sh` as an `"orchestration defect"` issue (which *does* reach the conclusion
aggregator via `issues.jsonl`, but only for failures — never for a clean `implemented` result).
For every other status (`implemented`, `researched`, `planned`, the clean `partial`-without-
blockers arm), `dispatch_summary` is computed, logged to stderr, and then falls out of scope when
the script's process exits. Nothing today carries a successful task's own "why" text as far as
Move 4's render step.

**The handoff `summary` field's own contract already fits the need, modulo phrasing.** The field
is required on every handoff (`context/schemas/orchestrator-handoff-schema.json`'s top-level
`required` array includes `"summary"`), described as "2-4 sentences (~100-token budget)
describing what this dispatch accomplished" (`agents/general-implementation-agent.md:1003`,
duplicated verbatim in `agents/planner-agent.md:624` and `agents/reviser-agent.md:217`; the JSON
Schema's own description at `context/schemas/orchestrator-handoff-schema.json:31` says "One to
two sentence human-readable summary. Read unconditionally by both orchestrate engines as
`dispatch_summary`."). Coverage is therefore effectively universal (every validated handoff has
one), but the field's own authoring instructions ask only for "what," never "why" — the
MEASURED PRECEDENT example in the dispatch ("Gave `scripts/gate.sh --baseline-compare` a
parseable five-class verdict ... closing the tier-3 `--ledger` branch's independent route") reads
as good-quality "why" prose only because that particular agent happened to write it that way, not
because the field asks for it.

**`issues.jsonl` `kind: "win"` entries are already fully wired into Step 6, unconditionally.**
`orchestrate-conclusion-aggregate.sh`'s `--aggregate` action already separates `wins` (entries
with `kind == "win"`) from `proposals` (lines 334-335, 369) and returns them as their own
`wins[]` array in `$aggregate_json`. `conclusion-stage.md` Step 2 already instructs "Summarise
`wins[]` for the report (never actioned)," and the template's `### Conclusion` section already
renders `**Wins**: {wins_summary}` unconditionally — not gated behind any channel approval. This
source needs **no new plumbing** at all; it is already exactly the kind of evidence-based,
non-channel, always-surfaced material the task asks for, and should simply be folded into (or
cross-referenced from) the new leading why-account rather than duplicated.

**The Move 4-stages / Move 5-emits split is the right seam for the new section.** Per
`conclusion-stage.md`'s "Two rulings govern this stage's relationship to Move 4's finalize
sequence": "(a) The consolidated output is rendered and staged by Move 4 but its *emission* is
deferred to this body's own Step 6." `postflight-tool-restrictions.md`'s Conclusion Stage table
lists `issues.jsonl` as Move 5's *sole* Read-tool evidence base — read narrowly, this governs only
what Move 5 itself may additionally fetch via the `Read` tool; it was already true before this
task that Move 4 stages other mt_state_file-derived content (counts, `batch_gate`, the deferred
ledgers) that Move 5 then merely prints. The new Verdict+why block belongs at Move 4, composed
from mt_state_file (`completed_tasks`/`failed_tasks`/the new `task_summaries` map), *staged*
alongside the rest of the template; Move 5 Step 6 continues to be the sole site that prints the
whole combined report, including this new leading block. This requires no change to Move 5's
own Allowed Tool Surface.

**Context Flatness is a per-cycle lead-context budget, not a disk-size budget.** The measured
871 B/cycle/task figure (`orchestrate-state-machine.md:494-499`) is specifically what the *lead's
own context* grows by per cycle, via the compact `postflight_json` the lead reads back from
`orchestrate-cycle-postflight.sh` (`status`, `persisted_status`, `verdict`, `halt`,
`infra_exempt_cycle`) — not whatever `orchestrate-cycle-postflight.sh` itself writes to
`mt_state_file` on disk. `completed_tasks`/`failed_tasks`/`descriptions`/`current_statuses` are
*already* examples of per-task strings the loop accumulates on `mt_state_file` across cycles
without affecting that figure, because the lead never re-reads the whole file mid-loop — only
Move 4's one terminal render step does. A new `task_summaries` map follows the identical pattern
and is budget-neutral by the same reasoning; re-running
`scripts/tests/test-orchestrate-context-growth.sh` after implementation would confirm this
empirically rather than only by this report's argument.

**mt_state_file is batch/invocation-scoped, which is the load-bearing fact for the
plan-Decisions-section decision.** `docs/architecture/orchestrate-state-machine.md`'s field list
is initialized fresh by `orchestrate-cycle-plan.sh` at the start of each invocation (session-
scoped: `session_id`, `task_numbers`, counters all start at their zero values). A task's research
and plan phases frequently run in an *earlier* `/orchestrate` invocation than its implement
phase (e.g. `/orchestrate N --research` followed later by a separate `/orchestrate N
--implement` run, or simply a multi-cycle batch where a predecessor task's plan phase landed in a
prior session entirely). Any plan-phase extractor that wrote only into *this* invocation's
`mt_state_file` would silently lose the Decisions text the moment plan and implement are not
co-resident in the same invocation — a correctness gap the handoff-summary approach does not
have, since the implement dispatch's *own* handoff is always read within the invocation that
actually ran it.

### External Resources

Not applicable — this is a closed, in-repo architectural research question; no external
documentation or best-practice search was needed or performed.

## Recommendations

**1. Persist the handoff summary into `mt_state_file`, write-side only (no new read).** In
`scripts/orchestrate-cycle-postflight.sh`, immediately after `dispatch_summary` is read (near
line 762, inside the `[ -f "$handoff_file" ] && [ "$handoff_stale" != "true" ]` branch), add an
unconditional (status-independent) write: when `dispatch_summary` is non-empty, upsert
`.task_summaries[$task_number] = $dispatch_summary` into `mt_state_file` via the same
`jq ... > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp" "$mt_state_file"` idiom already used
nearby (lines 2541-2611). Overwrite semantics (latest dispatch per task wins), mirroring
`current_statuses`' map convention — no accumulation/append needed, since the task's own most
recent dispatch is the one whose "why" is most relevant to the final report. Initialize
`task_summaries: {}` alongside the other zero-valued map fields in `orchestrate-cycle-plan.sh`'s
`mt_state_file` creation (`orchestrate-state-machine.md:1492`). Document the new field in that
same schema narrative, with an explicit note that it is read exactly once, at Move 4's terminal
render step, never per-cycle — preserving the Context Flatness Guarantee's own stated invariant
rather than merely being silently compatible with it.

**2. Compose and stage a new leading section at Move 4, emit it unchanged at Move 5 Step 6.** Add
a new section to `orchestrate-batch-results-template.md`, placed immediately after the `##
Batch Orchestrate Results` heading and strictly before `Session:`/the counts block/`### ZERO
DISPATCH`/every other section — i.e., the very first content in the whole report:

```
**Verdict**: {succeeded_count} succeeded, {failed_count} failed, {skipped_count} skipped
({cycles_used}/{max_cycles} cycles). Succeeded: {succeeded_list}. Failed: {failed_list}.
Skipped: {skipped_list}.

{why_account_paragraph}
```

- Task-number lists cap at 10 per bucket with an explicit "...and N more" remainder, mirroring
  the existing citation-cap convention (`conclusion-stage.md` Step 1's "Citation render cap") —
  never a silent truncation, and never omitted outright for a large batch (counts still render
  even when the lists are capped).
- `{why_account_paragraph}` draws from the new `task_summaries` map, one clause per task that has
  an entry, for up to a small fixed number of tasks (recommend 3-5, matching the "SHORT"
  requirement regardless of batch size); beyond that, degrade explicitly to an aggregate line
  (e.g. "N tasks completed this run; see the Succeeded table below for each task's own summary")
  rather than concatenating many 2-4-sentence summaries into an unreadable wall of text. When
  `task_summaries` is empty for every touched task (e.g. a batch of handoffs that all predate
  this field, or a defect path), state that explicitly ("no per-task summaries captured this
  run") rather than silently omitting the paragraph.
- Fold in `wins[]` (already parsed at Step 1, already summarised at Step 2) as a secondary,
  deduplicating source when a task's `task_summaries` entry and its own win entry would otherwise
  say the same thing twice — judgment call for the lead, same character as the existing
  `wins_summary` composition instruction.
- Document inline, in the template, using this file's own existing convention of interleaved
  "rendered only when X" comments, exactly which fields degrade and how — consistent with every
  other section's documented gating rules.

Because the Verdict+why block is composed at Move 4 from `mt_state_file` (the same file and the
same vantage point already used for `completed_tasks`/`failed_tasks`/`batch_gate`), no change is
needed to Move 5's own Allowed Tool Surface or Prohibited list in
`postflight-tool-restrictions.md`. Update `skill-orchestrate/SKILL.md` Move 4's "render the
consolidated output" instruction with one sentence noting it now also reads `task_summaries` for
this new leading block, and update `conclusion-stage.md` Step 6 with one sentence noting the
leading block was already staged by Move 4 and is emitted, not re-derived, here — exactly the
same relationship Step 6's text already states for the rest of the template.

**3. Keep `### System Defects Detected` and every other existing section's relative order
unchanged.** This recommendation only *prepends* a new section; it does not touch the ordering,
gating, or channel semantics of anything below it, so `conclusion-stage.md`'s own stated
structural reason for keeping defects visually distinct from the conclusion channels is
unaffected by construction — there is nothing to reconcile there.

**4. Drop the plan's-Decisions-section source for this round; record why.** Per the dispatch's
own sanctioned escape clause ("or drop that source and say so"), do not build a plan-phase
Decisions extractor. State the disposition explicitly in `conclusion-stage.md` (a short note
near Step 6, or inline as a comment in the template section) so a future reader does not
reintroduce a plans/*.md read by assuming the task's own binding constraint was merely
overlooked. Reasons (detailed in Findings above): `mt_state_file`'s per-invocation scope would
silently lose the extracted text whenever plan and implement run in different invocations; the
implement dispatch's own handoff summary is already frequently redundant with it when both run
together; and the dispatch's own measured precedent is itself handoff-summary evidence, not
Decisions-section evidence.

**5. (Optional follow-up, not required by this task's named surfaces) Strengthen the handoff
`summary` field's authoring guidance to ask for "why," not only "what."** Amend
`context/schemas/orchestrator-handoff-schema.json`'s `summary` description,
`docs/architecture/handoff-schema.md`'s field documentation, and the duplicated paragraph in
`agents/general-implementation-agent.md:1003`, `agents/planner-agent.md:624`, and
`agents/reviser-agent.md:217` to something like "2-4 sentences (~100-token budget) describing
what this dispatch accomplished **and the design reason it was built that way** when one exists
(a one-clause 'because ...')." This strengthens recommendation 2's why-account quality for every
future dispatch without adding any new mechanical read — it is the cheapest way to make the
already-flowing field carry forward whatever grounds a plan's own Decisions section established,
through the implement phase's own handoff, without ever opening a `plans/*.md` file. This touches
agent files outside the dispatch's named SURFACES list, so it is recommended as a natural
companion task rather than folded into this one's implementation scope.

## Decisions

- The Verdict+why-account block is composed and staged at **Move 4**, not authored fresh at Move
  5 — consistent with the existing Move 4-stages/Move 5-emits architecture and with Move 5's own
  restricted Read-tool surface (`issues.jsonl` only).
- The handoff `summary` field, persisted via a new write-only `mt_state_file.task_summaries` map,
  is the **primary** why-account source; `issues.jsonl` `wins[]` (already wired, unconditional) is
  a **secondary**, deduplicating source.
- The plan's Decisions section is **dropped** as a literal file-read source for this round, for
  the cross-invocation-scoping, redundancy, and precedent reasons given above; strengthening the
  handoff summary's own authoring guidance is the recommended lighter-weight substitute, offered
  as a separate, optional follow-up.
- Task-number lists in the verdict cap at 10 per bucket with an explicit remainder count; the
  why-account paragraph caps at a small fixed number of per-task clauses (recommend 3-5) and
  degrades to an aggregate line beyond that — both mirroring the existing citation-cap convention
  rather than inventing a new one.

## Risks & Mitigations

- **Risk**: a future reader could "fix" the Decisions-section gap by adding a plans/*.md read at
  Move 5, re-violating the Context Flatness Constraint.
  **Mitigation**: record the drop decision and its reasoning explicitly in `conclusion-stage.md`
  itself (recommendation 4), not only in this report, so the reasoning is visible at the point of
  future temptation.
- **Risk**: the why-account paragraph grows unreadable on a large batch if every task's summary
  is concatenated.
  **Mitigation**: the fixed small-N cap with an explicit aggregate fallback (recommendation 2).
- **Risk**: the new `task_summaries` write could be mistaken for a schema-breaking change to
  `mt_state_file` consumers that iterate its keys generically.
  **Mitigation**: no consumer found in this research that iterates `mt_state_file`'s top-level
  keys generically (every read found was an explicit `.fieldname` jq path); a new named field is
  additive and safe by the same reasoning `idle_overlap_ledger` and `defer_ledger` already rely
  on.
- **Risk**: measuring Context Flatness neutrality by argument alone, without re-running the
  measurement suite.
  **Mitigation**: explicitly recommended in Finding/Recommendation 1 that the implementer re-run
  `scripts/tests/test-orchestrate-context-growth.sh` after the change to confirm the 871 B/cycle
  figure is unaffected, rather than resting on this report's reasoning alone.

## Context Extension Recommendations

- **Topic**: Context Flatness Guarantee — write-vs-read distinction.
  **Gap**: `docs/architecture/orchestrate-state-machine.md`'s Context Flatness Guarantee section
  documents the per-cycle *read* budget in detail but does not explicitly state that
  `mt_state_file` *writes* made inside `orchestrate-cycle-postflight.sh`'s own process (as opposed
  to what that script echoes back to the lead) are budget-neutral by construction. This gap is
  exactly what made Finding/Recommendation 1 non-obvious on first read of the constraint.
  **Recommendation**: add one clarifying paragraph to that section (or to
  `docs/architecture/orchestrate-cycle-postflight.md`'s own Context Flatness sub-section) stating
  the write/read distinction explicitly, so a future task touching this boundary does not have to
  re-derive it from first principles as this report did.

## Appendix

- Search queries/commands used: `jq -r '.extensions.core.source_dir' .claude-extensions.json`;
  `grep -n "^## \|^### "` sweeps over `conclusion-stage.md` and `SKILL.md`; targeted `sed -n`
  reads of `orchestrate-cycle-postflight.sh` around the `dispatch_summary` capture (line ~762)
  and the `failed|blocked` issue-recording arm (line ~1880-1920); `grep -n "completed_tasks\|
  failed_tasks\b"` and the `mt_state_file` schema narrative in
  `docs/architecture/orchestrate-state-machine.md` (~line 1492-1502); `grep -rn '"summary":'`
  across `agents/*.md` and `context/schemas/orchestrator-handoff-schema.json`;
  `postflight-tool-restrictions.md`'s Conclusion Stage (Move 5) table.
- Files read in full or substantial part: `context/patterns/orchestrate-batch-results-template.md`,
  `context/contracts/conclusion-stage.md`, `skills/skill-orchestrate/SKILL.md` (Move 4/5 sections),
  `scripts/orchestrate-cycle-postflight.sh` (handoff-read and status-arm sections),
  `docs/architecture/orchestrate-state-machine.md` (schema and Context Flatness sections),
  `docs/architecture/handoff-schema.md`, `context/schemas/orchestrator-handoff-schema.json`,
  `context/standards/postflight-tool-restrictions.md`, `context/formats/issue-log.md`,
  `scripts/orchestrate-conclusion-aggregate.sh` (wins/proposals split).
