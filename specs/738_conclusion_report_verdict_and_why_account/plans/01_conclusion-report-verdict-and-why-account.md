# Implementation Plan: Task #738

- **Task**: 738 - conclusion report verdict and why account
- **Status**: [IMPLEMENTING]
- **Effort**: 6.25 hours
- **Dependencies**: None
- **Research Inputs**: specs/738_conclusion_report_verdict_and_why_account/reports/01_conclusion-report-verdict-and-why-account.md
- **Artifacts**: plans/01_conclusion-report-verdict-and-why-account.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `16a287c75`

## Overview

An `/orchestrate` conclusion report will open with a two-or-three-line verdict naming which tasks
finished and which did not, immediately followed by a short plain-prose account of what was built
and why — both placed before `Session:`, the counts block, every table, every channel outcome, the
ledgers and the `### System Defects Detected` block. The verdict's raw material
(`completed_tasks`/`failed_tasks`/`current_statuses`) is already on `mt_state_file`; the why-account's
material is the handoff `summary` field, which `orchestrate-cycle-postflight.sh` already reads on
every dispatch but discards for every non-failing status. The change is therefore **write-side**:
persist that already-read string into a new `mt_state_file.task_summaries` map, then compose and
stage the new leading block at Move 4 from the same file Move 4 already reads, and emit it unchanged
at Move 5 Step 6. No new agent-authored artifact, no new channel, no new `reports`/`plans`/
`summaries`/`handoffs` read anywhere in the loop.

### Research Integration

The research report established the five facts this plan is built on, each re-confirmed live at the
starting commit:

- `orchestrate-cycle-postflight.sh:762` reads `dispatch_summary` from the handoff unconditionally
  and echoes it to stderr at line 769; the only durable persistence is line 1901's
  `failed_blocked_detail`, inside the `failed|blocked` arm. Confirmed by direct read.
- `mt_state_file` already carries `completed_tasks`, `failed_tasks`, `current_statuses`,
  `descriptions`, `invocation_modified_files` and ~45 other named fields, initialized by
  `orchestrate-cycle-plan.sh`'s `//=` block (lines 594-642) and documented in
  `docs/architecture/orchestrate-state-machine.md`'s `## Loop-Owned Runtime State: mt_state_file
  Field Reference` section. Confirmed by direct read.
- `issues.jsonl` `kind: "win"` entries already reach Step 6 unconditionally via
  `orchestrate-conclusion-aggregate.sh --aggregate`'s `wins[]` array, already summarised by Step 2
  and already rendered by the template's `**Wins**:` line. No new plumbing needed.
- The Move 4-renders-and-stages / Move 5-Step-6-emits split is stated in both
  `skill-orchestrate/SKILL.md` Move 4 ("hold it — never print it here; Move 5 Step 6 is the sole
  emission site") and the template's own `### Conclusion` gating comment. Confirmed by direct read.
- Context Flatness is a per-cycle **lead-context** budget: it measures what the lead reads back
  from `orchestrate-cycle-postflight.sh` (`postflight_json`), not what that script writes to
  `mt_state_file`. `completed_tasks`/`descriptions`/`current_statuses` are already per-task strings
  accumulated on that file without affecting the figure. Confirmed by direct read of both the
  `## Context Flatness Guarantee` section and the measuring suite's own source.

Two deliberate departures from the research report's recommendations are recorded as Decisions 2
and 5 below (write site relocated; the stale 871 B figure corrected in place).

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and `roadmap_flag` is not set,
so no roadmap consultation was performed and no roadmap phases are added.

## Premise Re-Validation (Carried-Figure Discipline)

The dispatch's Premise Re-Validation section extracted two trigger-class lines. Both were checked
against the prior artifact and against live state; the results are stated here even where they only
confirm the description unchanged.

**Line 1 — "SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/**` ... then REDEPLOY via
`deploy-headless.sh`". CONFIRMED, unchanged.** `jq -r '.extensions.core.source_dir'
.claude-extensions.json` returns `/home/benjamin/.config/nvim/agent-system/extensions/core`, which
exists on disk and holds every surface this plan edits at the path mirroring its deployed one.
`deploy-headless.sh` exists at both `agent-system/extensions/core/scripts/deploy-headless.sh` and
`.claude/scripts/deploy-headless.sh`. Every `Files to modify` entry below is spelled as the
source-store-relative on-disk path; no deployed `.claude/**` path is an edit target anywhere in
this plan.

**Line 17 — "The Context Flatness Constraint ... and `docs/architecture/orchestrate-cycle-postflight.md`'s
measured 871 B/cycle/task growth figure". CONSTRAINT CONFIRMED; FIGURE FALSIFIED.** The constraint
itself is unchanged and verbatim: `skills/skill-orchestrate/SKILL.md`'s `## MUST NOT (Context
Flatness Constraint)` section names `reports/*.md`, `plans/*.md`, `summaries/*.md` and
`handoffs/*.md` exactly as the description quotes, and `docs/architecture/orchestrate-state-machine.md`'s
`## Context Flatness Guarantee` section carries the same prohibition. The **figure** is stale:
re-running that figure's own named producer at the starting commit gives

```
plan_json amortized/task:     210 B
pointer+context avg/task:     463 B
postflight JSON avg/task:     322 B
PER_TASK_PER_CYCLE_BYTES:     995
```

against a documented 871 B (234 + 463 + 174). The suite still PASSES — its regression ceiling is
2048 B — so this is accuracy drift, not a regression. Because this plan's own budget-neutrality
argument is measured against that figure, and because both citing files are already in this plan's
edit scope, the figure and its breakdown are corrected in place (Decision 5; Phases 3 and 4).

**The plans/\*.md tension the description demands be resolved explicitly** is resolved by Decision 3
below: the plan's Decisions section is DROPPED as a source. No extractor is built, and no
`plans/*.md` read is added anywhere.

## Goals & Non-Goals

**Goals**:

- The conclusion report's very first content is a 2-3 line verdict naming which tasks finished and
  which did not, before `Session:`, the counts block, and every table/channel/ledger/defects block.
- That verdict is immediately followed by a short plain-prose account of what was built and why,
  sourced only from material the loop already holds.
- The handoff `summary` field reaches Move 4's render step for every dispatch status, not only
  `failed`/`blocked`.
- The decision to drop the plan's-Decisions-section source is recorded at the point of future
  temptation, so nobody reintroduces a `plans/*.md` read believing the constraint was overlooked.
- The 871 B Context Flatness figure is replaced by the freshly measured value and breakdown.

**Non-Goals**:

- No fourth conclusion channel. The per-channel `AskUserQuestion` gates, the fail-closed
  `--check-approval` ledger, and the rule that channels (b) and (c) only record evidence to
  `specs/events.jsonl` are untouched.
- No new agent-authored artifact, and no new field or obligation on any agent's handoff. (The
  research report's optional recommendation 5 — strengthening the handoff `summary` field's
  authoring guidance to ask for "why" — touches agent definition files outside this dispatch's
  named surfaces and is deliberately NOT in scope here.)
- No reordering, regating, or merging of any existing template section, and in particular no change
  to `### System Defects Detected`'s position or its visible distinctness from the conclusion
  channels. The new block is purely prepended.
- No plan-phase Decisions extractor, and no `reports`/`plans`/`summaries`/`handoffs` read added
  anywhere in the loop.
- No change to Move 5's Allowed Tool Surface or Prohibited list in
  `context/standards/postflight-tool-restrictions.md`.

## Decisions

1. **The why-account's primary source is the handoff `summary` field, persisted write-side into a
   new `mt_state_file.task_summaries` map; `issues.jsonl` `wins[]` is a secondary, deduplicating
   source.** This adds no read: the string is already read at `orchestrate-cycle-postflight.sh:762`
   on every dispatch, and `wins[]` is already parsed at Step 1 and summarised at Step 2.

2. **The `task_summaries` write is sited in the WORK (j) block (~lines 2528-2615), not at line 762
   as the research report proposed.** Every other `mt_state_file` write in the script lives there,
   behind the established `[ -z "$loop_guard_file" ]` + `is_live` guards, using the
   `jq ... > "${mt_state_file}.tmp" && mv ...` idiom, immediately beside the
   `current_statuses`/`completed_tasks`/`failed_tasks` writes the new field mirrors. Line 762 sits
   outside both guards and would introduce a second write posture for no benefit. The live engine
   always leaves `loop_guard_file` empty (SKILL.md's Move 3 postflight invocation passes no
   `--loop-guard-file`), so WORK (j) covers every real dispatch; a hypothetical future single-task
   caller passing that flag has no multi-task conclusion report to populate anyway.

3. **The plan's Decisions section is DROPPED as a why-account source, under the dispatch's own
   sanctioned escape clause.** No extractor is built. Three reasons, in the plan so a future reader
   finds them: (a) `mt_state_file` is per-invocation, so a plan phase dispatched in an earlier
   `/orchestrate` invocation leaves nothing in *this* invocation's file for a plan-time extractor to
   have written — covering that case would require a new durable field on `specs/state.json`, a new
   writer at the plan→planned transition, and a new truncation policy; (b) when plan and implement
   run in one invocation, the implement dispatch's own handoff `summary` already recaps the decision
   that mattered; (c) the dispatch's own MEASURED PRECEDENT quote is itself a handoff-summary
   example, not a Decisions-section example. This disposition is recorded in `conclusion-stage.md`
   itself (Phase 3), not only in this plan.

4. **The new block is unheaded leading content, not a new `###` section.** Rendering it as a
   `###`-level section would (i) place it after the counts block rather than first, (ii) read as a
   peer of the twelve gated `###` subsections and so invite "fourth channel" misreading, and
   (iii) move the template header's own "each of its twelve `###`-level subsections" count. An
   unheaded `**Verdict**:` line plus a prose paragraph, inserted directly under the `## Batch
   Orchestrate Results` heading, satisfies "MUST OPEN with" literally and moves no count.

5. **The stale 871 B Context Flatness figure is corrected in place to the freshly measured 995 B,
   with its breakdown reconciled (210 + 463 + 322).** Leaving a 124 B-stale figure while this
   plan's own budget-neutrality argument is measured against it would be dishonest, and both citing
   files are already in the edit scope. The figure is stated as the current measured value with no
   narration of the earlier number, per `rules/no-record-versioning-in-deliverables.md`.

6. **Bucket caps follow the existing citation-cap convention rather than inventing one.** Verdict
   task lists cap at 10 per bucket with an explicit `...and N more` remainder (never a silent
   truncation, and the counts still render when the lists are capped); the why-account paragraph
   caps at 5 per-task clauses and degrades to one explicit aggregate line beyond that. An empty
   `task_summaries` for every touched task renders an explicit "no per-task summaries captured this
   run" rather than a silently absent paragraph.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A future reader "fixes" the dropped-Decisions gap by adding a `plans/*.md` read at Move 5 | H | M | Decision 3's reasoning is recorded in `conclusion-stage.md` itself (Phase 3), at the point of temptation, not only in this plan |
| The why-account paragraph becomes an unreadable wall on a large batch | M | M | Decision 6's 5-clause cap with an explicit aggregate fallback, documented inline in the template as a gating rule |
| The new leading block is read as a fourth channel | M | L | Decision 4 (unheaded, not a `###` peer) plus an explicit inline template comment stating it is engine-composed evidence with no approval gate and no `specs/events.jsonl` write |
| The `task_summaries` write is mistaken for a schema-breaking `mt_state_file` change | M | L | Research found no consumer iterating `mt_state_file`'s top-level keys generically (every read is an explicit `.fieldname` jq path); the field is additive exactly as `idle_overlap_ledger`/`defer_ledger` already are. Phase 1 re-greps to confirm before the edit |
| Budget neutrality asserted by argument rather than measurement | M | M | Phase 1 re-runs `test-orchestrate-context-growth.sh` and requires `PER_TASK_PER_CYCLE_BYTES` to stay at the measured 995 B baseline (the write is on disk, not in `postflight_json`, so any movement at all indicates the write leaked into the lead's own return shape) |
| Gate 4 (task-reference lint) is already RED at the starting commit, so an absolute "gate 4 passes" criterion would be unmeetable | M | H (already true) | Every criterion naming gate 4 is phrased baseline-relative — see "Baseline" below |
| A sibling task redeploys the tree concurrently | M | L | Phase 5 declares `` `__WHOLE_TREE__` ``; the one declared concurrent sibling (plan phase, disjoint `file_scope`) makes no edits |

### Baseline (measured at starting commit `16a287c75`)

Two criteria below name gates whose scope exceeds their phase's own edit scope. Both were measured
at plan time and are phrased baseline-relative, per `plan-format.md`:

- `verify-deploy.sh --skip-slow --only-gate 3,4 <repo_root>`: **RED**. Gate 3 (doc-lint) PASS; gate
  4 (task-reference lint) FAIL with exactly **1** occurrence, in the untracked repo-root
  `.return-meta.json` orchestration leftover (`.return-meta.json:8`, a `summary` string naming two
  task numbers). Not this task's doing and not in its edit scope. Criterion shape: gate 3 stays
  PASS, and gate 4's occurrence count does not exceed 1 with no occurrence in any file this task
  touches.
- `tests/run-all.sh` suites covering this plan's touched paths: **GREEN** where measured.
  `test-orchestrate-cycle-postflight.sh` 392 passed / 0 failed; `test-orchestrate-cycle-plan.sh`
  487 passed / 0 failed; `test-orchestrate-context-growth.sh` 6 passed / 0 failed with
  `PER_TASK_PER_CYCLE_BYTES: 995`. Criterion shape: absolute (0 failures) for these three, since
  they are green at the baseline.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3, 4 | 1 |
| 3 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Persist the handoff summary into `mt_state_file.task_summaries` [COMPLETED]

**Goal**: The handoff `summary` string already read on every dispatch becomes durable on
`mt_state_file` for every status, so Move 4's render step has per-task "why" material to draw on —
with no new read anywhere and no movement in the lead's own per-cycle context budget.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` around the
      WORK (j) block (~lines 2528-2615) immediately before editing, per the concurrency note.
      *(completed: block re-read at its actual position, ~2523-2618 at implement time — line
      numbers had drifted as the dispatch warned)*
- [x] Confirm the additive-field assumption still holds: `grep -n 'mt_state_file' ` across
      `agent-system/extensions/core/scripts/` and `agent-system/extensions/core/scripts/lib/` and
      verify every read is an explicit `.fieldname` jq path, with no generic top-level `keys`/
      `to_entries` iteration. If any generic iterator is found, STOP and record it before editing —
      the additive-safety argument in Risks depends on this. *(completed: grep for keys/to_entries
      against mt_state_file found zero generic iterators)*
- [x] In the WORK (j) block, directly after the `current_statuses[$t]` write, add an unconditional
      (status-independent) upsert of the handoff summary, guarded only on the string being
      non-empty, using the same `jq ... > "${mt_state_file}.tmp" && mv "${mt_state_file}.tmp"
      "$mt_state_file"` idiom as its neighbours:
      `jq --arg t "$task_number" --arg s "$dispatch_summary" '.task_summaries[$t] = $s'`.
      Overwrite semantics (latest dispatch per task wins), mirroring `current_statuses`' map
      convention — no append, no accumulation. *(completed)*
- [x] Add a comment above the write stating (i) it is deliberately unconditional on
      `dispatch_status`/`verdict`, (ii) it is a disk write inside this script's own process and is
      never echoed into `postflight_json`, so it is Context-Flatness-neutral by construction, and
      (iii) it is read exactly once, at Move 4's terminal render step, never per-cycle. *(completed)*
- [x] Initialize `.task_summaries //= {}` in `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh`'s
      `mt_json` `//=` block (currently lines 594-642), placed beside `.current_statuses //= {}`.
      *(completed)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` with
      cases asserting: the field is written for a non-failing status (`implemented` and at least one
      of `researched`/`planned`); a second dispatch for the same task overwrites rather than appends;
      an empty/absent handoff `summary` writes nothing rather than an empty-string entry; and
      `--dry-run` writes nothing. *(completed: 6 new cases — 1a implemented, 1b planned, 2 overwrite,
      3a empty-string no-op, 3b absent-field no-op, 4 dry-run no-op; suite now 398 passed/0 failed)*

**Timing**: 1.75 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` given this
phase's three declared `Files to modify` paths as explicit arguments covers both engine scripts
that share the new field plus its own suite — run once over that whole touched set at plan time,
the selector mapped every one of those paths to at least one real suite (34 in total, none
unmapped), and `verify-touched.sh` resolves and runs exactly that narrowed pass itself.

**Scope Hypothesis**: this phase asserts the write site is the WORK (j) block at ~lines 2528-2615,
the `//=` init block is at ~lines 594-642 of `orchestrate-cycle-plan.sh`, and no `mt_state_file`
consumer iterates top-level keys generically. All three were checked at plan time against commit
`16a287c75`; the implementer confirms each by re-reading the files immediately before editing (line
numbers will have drifted if a sibling landed) and, for the third, by the explicit grep task above.
If a generic key iterator is found, stop and record rather than proceeding.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - add the new map's upsert in the WORK (j) block, with its Context-Flatness comment
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - initialize the new map alongside the other zero-valued map fields
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - new cases for
  the write, overwrite semantics, the empty-summary no-op, and `--dry-run`

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the three paths above>` passes.
- `bash .claude/scripts/tests/test-orchestrate-cycle-postflight.sh` — 0 failures, passing count at
  or above the baseline's 392 (new cases raise it).
- `bash .claude/scripts/tests/test-orchestrate-cycle-plan.sh` — 487 passed / 0 failed, unchanged.
- `bash .claude/scripts/tests/test-orchestrate-context-growth.sh` — 0 failures and
  `PER_TASK_PER_CYCLE_BYTES` still exactly **995**. Any movement in this number means the write
  leaked into `postflight_json` and the phase is not green.
- `grep -n 'task_summaries' ` on both scripts shows the write and the init, and `grep` for
  `reports/\|plans/\|summaries/\|handoffs/` in the added hunks returns nothing.

---

### Phase 2: Prepend the Verdict and why-account block to the results template [COMPLETED]

**Goal**: The template's rendered output opens with the verdict and the why-account paragraph, with
every degradation rule documented inline in the file's own existing "rendered only when X" style,
and no existing section's position, gating, or heading level changed.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md`
      immediately before editing. *(completed)*
- [x] Inside the fenced template block, directly under the `## Batch Orchestrate Results` heading
      and strictly before the `Session:` line, insert the unheaded leading block:
      a `**Verdict**:` line carrying `{succeeded_count} succeeded, {failed_count} failed,
      {skipped_count} skipped ({cycles_used}/{max_cycles} cycles)` followed by the three
      `Succeeded:`/`Failed:`/`Skipped:` task-number lists, then a blank line, then
      `{why_account_paragraph}`. *(completed; the gating commentary was deliberately sited AFTER
      this rendered content rather than before it, so the `**Verdict**:` line is literally the
      first non-blank line after the heading, in the raw template source)*
- [x] Add the interleaved gating commentary this file's convention requires, stating: the block is
      composed and staged at Move 4 from `mt_state_file` (`completed_tasks`, `failed_tasks`,
      `current_statuses`, `task_summaries`) and emitted at Move 5 Step 6 like every other section;
      it is ALWAYS rendered, never gated; task lists cap at 10 per bucket with an explicit
      `...and N more` remainder and the counts still render when capped; `{why_account_paragraph}`
      renders at most 5 per-task clauses from `task_summaries` and degrades beyond that to one
      explicit aggregate line pointing at the `### Succeeded` table; when `task_summaries` holds no
      entry for any touched task it renders the explicit sentence "no per-task summaries captured
      this run"; `wins[]` folds in only as a deduplicating secondary source where it would
      otherwise restate a `task_summaries` clause. *(completed)*
- [x] Add one sentence to that commentary stating what the block is NOT: not a channel (no approval
      gate, no `specs/events.jsonl` write), and not related to `### System Defects Detected`, which
      keeps its own position and its visible distinctness from the conclusion channels. *(completed)*
- [x] Confirm by `grep -c '^### '` on the file that the `###` count is unchanged, so the file
      header's "each of its twelve `###`-level subsections" claim still holds. *(completed: 13
      before and after)*
- [x] Confirm no task number appears anywhere in the added text
      (`rules/no-task-references-in-deliverables.md`); the template's existing `#42`/`#43` examples
      are pre-existing illustrative renderings and are not extended. *(completed: confirmed via
      grep on the diff hunk)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: prose

**Tier Justification**: `suite_selection_select` over this phase's single touched path returns
`__FULL_SWEEP__` as its entire output — no suite covers this file — so per `plan-format.md`'s
sub-case (b) the covering check is `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate
3,4 /home/benjamin/.config/nvim` (the repo root, which is simultaneously the deploy consumer and
the source store) alongside the `prose` row's diff read-through.

**Scope Hypothesis**: this phase asserts the file's `###` heading count is 13 of which 12 are gated
subsections (`### Next Steps` carries no gating rule), so the header's "twelve" claim is accurate
and an unheaded insertion moves nothing. The implementer confirms with `grep -c '^### '` before and
after the edit — if the two counts differ, the insertion was rendered as a heading by mistake and
must be corrected rather than the header's count adjusted.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - prepend
  the unheaded Verdict + why-account block and its inline gating commentary

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`:
  gate 3 PASS, gate 4's occurrence count at or below the measured baseline of 1 with no occurrence
  in this file (baseline-relative; gate 4 is RED at the starting commit — see "Baseline" above).
- Diff read-through confirming every changed hunk is prose/template text inside the file.
- `grep -c '^### '` unchanged from its pre-edit value.
- The `**Verdict**:` line is the first non-blank line after `## Batch Orchestrate Results`, ahead of
  `Session:`, confirmed by reading the first 25 lines of the fenced block.

---

### Phase 3: Wire the contract and skill surfaces, and record the dropped source [COMPLETED]

**Goal**: `conclusion-stage.md` Step 6 and `skill-orchestrate/SKILL.md` Move 4 describe the new
leading block in the same emit-what-Move-4-staged terms they already use for the rest of the
template, and Decision 3's reasoning is recorded at the point of future temptation.

**Tasks**:
- [x] Re-read both files immediately before editing. *(completed)*
- [x] `conclusion-stage.md` Step 6: add one sentence stating the leading Verdict + why-account block
      was already composed and staged by Move 4 and is emitted here, not re-derived — the same
      relationship the step's text already states for the rest of the template. *(completed)*
- [x] `conclusion-stage.md`, near Step 6: add a short, explicitly-labelled disposition note
      recording that the plan's Decisions section was considered and DROPPED as a why-account
      source, with Decision 3's three reasons, and stating plainly that adding a `plans/*.md` read
      at Move 5 would violate the Context Flatness Constraint. This is the anti-regression record;
      it must read as a standing design decision, not as a history of this change. *(completed)*
- [x] `skill-orchestrate/SKILL.md` Move 4: extend the "render the consolidated output" instruction
      with one sentence noting it now also reads `task_summaries` from `mt_state_file` to compose
      the leading block, and that the block is held with the rest of the output rather than printed
      there. *(completed; deviation: altered at Phase 5 — the original wording pushed the file
      93 B over its per-file eager-load ceiling, discovered by `deploy-headless.sh`'s gate 20;
      shortened to fit while keeping both required facts)*
- [x] `skill-orchestrate/SKILL.md`, `## MUST NOT (Context Flatness Constraint)`: correct the cited
      growth figure to the current measured value (995 B/cycle/task). State it as the current
      figure; do not narrate the earlier one
      (`rules/no-record-versioning-in-deliverables.md`). *(completed)*
- [x] Confirm no task number appears in either file's added text. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` given this
phase's two declared `Files to modify` paths as explicit arguments covers both files' doc-sync
pins — run once over that whole touched set at plan time, the selector mapped both paths to real
suites (31 in total, none unmapped), and `verify-touched.sh` resolves and runs exactly that
narrowed pass itself.

**Scope Hypothesis**: this phase asserts Step 6 is the right siting for both the emission sentence
and the disposition note, and that no other section of `conclusion-stage.md` duplicates the
template's section inventory in a way the new block would contradict. Confirmed at plan time by
reading the file's `^## `/`^### ` inventory and Step 6 in full; the implementer re-reads Step 6 and
greps for `plans/\*\.md` elsewhere in the file before writing, and sites the note wherever that
grep shows the constraint is already discussed if that is nearer the temptation than Step 6.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - Step 6 emission sentence,
  plus the dropped-source disposition note
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 4's render instruction,
  plus the corrected Context Flatness figure

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` passes.
- `grep -n 'task_summaries' agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` shows
  the Move 4 sentence; `grep -n '871' ` on the file returns nothing.
- `grep -n 'Decisions' agent-system/extensions/core/context/contracts/conclusion-stage.md` shows
  the disposition note, and the note names the Context Flatness Constraint by name.
- Diff read-through confirming no change to any channel's gating, to the `--check-approval` ledger,
  or to the `### System Defects Detected` relationship.

---

### Phase 4: Document the new field and the Context Flatness write/read distinction [COMPLETED]

**Goal**: `task_summaries` is documented in the authoritative `mt_state_file` field reference with
its read-exactly-once property, and the write-versus-read distinction that made this whole change
non-obvious is stated explicitly so a future task does not have to re-derive it.

**Tasks**:
- [x] Re-read both files immediately before editing. *(completed)*
- [x] `docs/architecture/orchestrate-state-machine.md`, `## Loop-Owned Runtime State: mt_state_file
      Field Reference`: document `task_summaries: {}` (map task_num -> the handoff `summary` string
      from that task's most recent dispatch, written unconditionally on every status, overwrite
      semantics, read exactly once at Move 4's terminal render step and never per-cycle), sited
      beside `current_statuses`/`descriptions` whose map convention it mirrors. *(completed)*
- [x] `docs/architecture/orchestrate-state-machine.md`, `## Context Flatness Guarantee`: add one
      paragraph stating explicitly that `mt_state_file` writes made inside
      `orchestrate-cycle-postflight.sh`'s own process are budget-neutral by construction — the
      budget measures what the lead reads back in `postflight_json`, not what that script writes to
      disk — and that `completed_tasks`/`descriptions`/`current_statuses`/`task_summaries` are all
      instances of that pattern. *(completed)*
- [x] `docs/architecture/orchestrate-state-machine.md`, same section: correct the measured figure
      and its breakdown to the current values (995 B/cycle/task = 210 B amortized `plan_json` +
      463 B pointer+Context + 322 B postflight JSON), keeping the existing instruction to re-run the
      producing suite rather than trusting the sentence. State the current figure only. *(completed)*
- [x] `docs/architecture/orchestrate-cycle-postflight.md`: add the same write/read distinction in
      one sentence to its own Context Flatness section, cross-referencing rather than restating, and
      correct any 871 B citation there to the current figure. *(completed; no 871 citation existed
      in this file, so a one-line cross-reference to the current 995 B figure was added instead, to
      satisfy the plan's own verification wording that 995 appear in both files)*
- [x] `grep -rn '871' agent-system/extensions/core/` and confirm no stale citation of the figure
      survives anywhere in the source store; correct any further occurrence found, or record it
      explicitly if it lies outside this task's edit scope. *(completed: found 3 occurrences in
      context/patterns/context-protective-lead.md, outside this phase's declared scope — recorded
      via issue-record.sh rather than silently widened into)*
- [x] Confirm no task number appears in either file's added text. *(completed)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md
agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` covers both files'
doc-sync pins — the selector, run once over this phase's whole touched set, returns 7 real suites
(`test-handoff-reader-parity.sh`, `test-lint-postflight-boundary.sh`,
`test-orchestrate-build-dispatch.sh`, `test-resume-scan-nonconformance.sh`,
`test-routing-resolution.sh`, `test-session-runtime-files.sh`, `test-stall-reprompt-wiring.sh`) with
no `__FULL_SWEEP__` component.

**Scope Hypothesis**: this phase asserts the 871 B figure is cited in exactly the two files it
edits plus `skill-orchestrate/SKILL.md` (Phase 3's). The repo-wide `grep -rn '871'` task above is
how the implementer confirms that enumeration; if the grep finds an occurrence in a file outside
this plan's declared `Files to modify`, record it rather than silently widening scope.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - the new field's reference entry, the write/read distinction paragraph, and the corrected figure and breakdown
- `agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` - the one-sentence write/read distinction and any figure correction

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh <the two paths above>` passes.
- `grep -n 'task_summaries' agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  shows the field entry including its read-exactly-once property.
- `grep -rn '871' agent-system/extensions/core/` returns nothing, or only occurrences the
  implementer has explicitly recorded as out of scope.
- `grep -n '995' ` on both files shows the corrected figure.

---

### Phase 5: Redeploy, scoped verification, and close [COMPLETED]

**Goal**: The source-store changes are live in the deployed tree, the touched-path checks are green,
and the complete gate set is explicitly deferred to the orchestration close.

**Tasks**:
- [x] Re-read `git status --short` and confirm every modified path is one this plan declares; if a
      foreign uncommitted modification or a foreign commit is present, STOP and report it after
      checking `git log` to confirm the work is not this task's own, per the concurrency note.
      *(completed: only the pre-existing, already-known stray root `.return-meta.json` and a
      pre-existing `.claude-extensions.json` modification were present, both predating this task;
      `git log` confirmed no foreign commits landed during this task's own phases)*
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` to regenerate the deployed
      `.claude/` tree from the source store. *(completed: first attempt exited 3/landed_verify_red
      on a self-caused SKILL.md per-file budget-ceiling overage from Phase 3's own addition,
      93 B over 27500 -- fixed by trimming that sentence; second attempt landed with only the two
      pre-existing, excluded findings — see Deviations)*
- [x] Confirm the deployed mirrors carry the changes: `grep -n 'task_summaries'
      .claude/scripts/orchestrate-cycle-postflight.sh .claude/scripts/orchestrate-cycle-plan.sh`
      and `grep -n 'Verdict' .claude/context/patterns/orchestrate-batch-results-template.md`.
      *(completed)*
- [x] Run the scoped touched-path check over every path this task touched across all four prior
      phases, naming them as explicit arguments. *(completed: 0 NEW failures; one OWED path
      recorded to records/full-sweep-owed.jsonl for the batch close)*
- [x] Re-run `bash .claude/scripts/tests/test-orchestrate-context-growth.sh` against the deployed
      tree and confirm `PER_TASK_PER_CYCLE_BYTES` is still 995. *(completed: confirmed 995)*
- [x] Record in this phase's verification notes that the complete gate set was deferred to the
      once-per-invocation orchestration close rather than independently run. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Scope Hypothesis**: this phase's verification criterion enumerates eight touched paths as the
union of Phases 1-4's declared `Files to modify` sets. The implementer confirms that union against
`git status --short` and this task's own commits before running the check, and extends the argument
list with any path a prior phase actually touched beyond what it declared, rather than running the
check over a stale enumeration.

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is
  an implicit scope claim over the entire deployed tree that no real declared path can express

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh
  agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh
  agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh
  agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md
  agent-system/extensions/core/context/contracts/conclusion-stage.md
  agent-system/extensions/core/skills/skill-orchestrate/SKILL.md
  agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md
  agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` passes.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`:
  gate 3 PASS, gate 4's occurrence count at or below the measured baseline of 1 with no occurrence
  in any file this task touched (baseline-relative — gate 4 is RED at the starting commit).
- `deploy-headless.sh` exited with a landed status (`0`, `3`, or `4`), and the deployed-mirror greps
  above all return the new content.
- `bash .claude/scripts/tests/test-orchestrate-context-growth.sh` — 0 failures,
  `PER_TASK_PER_CYCLE_BYTES: 995`.
- **Deferral statement**: under `/orchestrate` the complete gate set is owed once per invocation and
  is discharged at the orchestration close's own batch gate stage
  (`context/contracts/batch-gate-stage.md`), not independently re-run here. This phase's own
  in-dispatch obligation is the scoped touched-path check plus this explicit deferral.

---

## Testing & Validation

- [ ] `task_summaries` is written for `implemented`, `researched` and `planned` statuses, not only
      `failed`/`blocked`.
- [ ] A second dispatch for the same task overwrites that task's entry rather than appending.
- [ ] An absent or empty handoff `summary` writes no entry at all (not an empty-string entry).
- [ ] `--dry-run` writes nothing to `mt_state_file`.
- [ ] `PER_TASK_PER_CYCLE_BYTES` is unchanged at 995 B — the write never reaches `postflight_json`.
- [ ] `test-orchestrate-cycle-postflight.sh` and `test-orchestrate-cycle-plan.sh` are at 0 failures.
- [ ] The rendered report's first non-blank content is the `**Verdict**:` line, ahead of `Session:`.
- [ ] No `reports`/`plans`/`summaries`/`handoffs` read exists anywhere in the added hunks.
- [ ] The three channels' gates, the `--check-approval` ledger, and `### System Defects Detected`'s
      position and distinctness are all byte-unchanged except where this plan names them.
- [ ] No file landing under `agent-system/**` carries a task-number reference.

## Artifacts & Outputs

- A new `mt_state_file.task_summaries` map, written on every dispatch and read once per invocation.
- A new unheaded leading Verdict + why-account block in
  `context/patterns/orchestrate-batch-results-template.md`.
- A recorded, standing disposition in `context/contracts/conclusion-stage.md` for the dropped
  plan's-Decisions-section source.
- Corrected Context Flatness documentation: the current measured figure, its breakdown, and the
  write-versus-read distinction.
- A regenerated deployed `.claude/` tree.
- An execution summary at `specs/738_conclusion_report_verdict_and_why_account/summaries/01_conclusion-report-verdict-and-why-account-summary.md`.

## Rollback/Contingency

Every edit is to a tracked file in the source store, committed per green sub-step, so reverting is
`git revert` of this task's own commits followed by a redeploy. The deployed `.claude/` tree is a
disposable artifact regenerated from the source store, so it needs no separate rollback — a
redeploy after the revert restores it.

If Phase 1's generic-key-iterator grep finds a consumer that iterates `mt_state_file`'s top-level
keys, the additive-safety argument fails: stop, record the finding, and do not add the field until
that consumer's behavior under a new key is understood.

If `deploy-headless.sh` fails in Phase 5, the source-store changes are already committed and
correct; the task is `[PARTIAL]` pending a successful redeploy, not reverted.
