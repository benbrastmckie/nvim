# Research Report: Task #746

**Task**: 746 - conclusion_report_terse_default
**Started**: 2026-11-30T07:35:00Z
**Completed**: 2026-11-30T08:15:00Z
**Effort**: ~1 hour
**Dependencies**: 739 (authored_batch_preempts_next_batch_selection), 741 (hung_dispatch_classification_and_failed_task_scope_release) — both `completed`
**Sources/Inputs**: Codebase (agent-system/extensions/core/**), specs/state.json, specs/archive/738's summary, scripts referenced below
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The leading `**Verdict**:`/why-account block (task-number lists + up-to-5-clause why-account
  paragraph) built by the preserved predecessor record already satisfies R1(i) — no new prose
  field is needed; this task reuses it unchanged.
- The twelve `###` sections and the `### Conclusion`/`### Next Steps` blocks collapse into
  exactly one surviving bucket, R1(ii) "needs the operator," rendered as bullets, with
  everything R3 names (wins, channel outcomes, the two tallies, the defer+idle-overlap ledgers,
  the zero-contribution list) dropped from the screen outright.
- One correction to a literal reading of R3: the three "Deferred" sections do **not** behave
  uniformly. `deploy_checkpoint`-reason entries always flip `exit_status` to `"partial"` and are
  deploy-verify-failure material R2 protects; `file_scope_collision` entries never flip it and a
  terminal `self_modifying` entry is pure observation — both of the latter are safe to drop
  per R3, but a still-pending `self_modifying` entry at loop exit also flips `exit_status` and
  must stay. The plan must branch on this, not on the section heading alone.
- No new prose-length check is needed or addable within this task's scope: the only mechanical
  length-bound precedent in this system (roadmap `description` ≤ 100 chars, `validate-state.sh`)
  checks a field persisted to `specs/state.json`; the why-account paragraph is composed fresh
  each invocation and never persisted, and the Context Flatness Constraint forbids adding new
  persistence to check it. The existing ≤5-clause/degrade-to-aggregate cap stays guidance-only,
  out of this task's scope to touch.
- `### Next Steps` is dropped entirely: its failed-task remedy folds into each failed task's own
  (ii) bullet, and the unconditional `/recap` line is narration under R1's own test.

## Context & Scope

Task 746 asks the research/plan/implement chain to shrink `/orchestrate`'s conclusion report —
currently `context/patterns/orchestrate-batch-results-template.md` (451 lines, twelve `###`
sections) emitted once by Move 5 Step 6 (`context/contracts/conclusion-stage.md`) — down to
three visible elements: (i) a 1-2 sentence "what landed" account, (ii) bullets for anything
failed or needing the operator, (iii) the next-batch recommendation. The dispatch's own R1-R3
settle the shape; D1-D5 ask this record to decide the mechanics. Dependencies 739 and 741 are
both `completed`; 739 is specifically the sibling that already changed what the next-batch
recommendation (iii) *contains* (target width 3-7, `flags`, dispatch order) — this task only
renders that output, never redecides its content.

The rendering mechanism itself matters for every decision below: there is no script that emits
this template's prose. `context/patterns/orchestrate-batch-results-template.md`'s own header and
`docs/architecture/orchestrate-state-machine.md`'s item 5 both state Move 4 "renders and stages"
by reading the template and composing the text as instructed — i.e. the orchestrating session
itself composes the markdown by following the template's prose gating rules, with only the
leading Verdict/why-account block and a few counts actually pre-computed in `mt_state_file`. No
`test-*.sh` suite asserts this template's literal output (confirmed: no file under `scripts/tests/`
references `orchestrate-batch-results-template`), so the "VERIFY BY" section's hedge ("any
template-conformance lint") is accurate — none exists today, and this task is not required to add
one.

## Findings

### Codebase Patterns

**The preserved leading block (R1(i) already built).** `orchestrate-batch-results-template.md`
lines 14-45: an unheaded `**Verdict**:` line (succeeded/failed/skipped counts, 10-capped
task-number lists) followed immediately by `{why_account_paragraph}`, both composed and staged at
Move 4 from `mt_state_file` (`completed_tasks`/`failed_tasks`/`current_statuses`/`task_summaries`)
and emitted unchanged at Step 6. The why-account paragraph renders up to 5 per-task clauses (each
naming a task and one "why" clause from that task's handoff `summary`), degrading beyond 5 to one
aggregate line pointing at `### Succeeded`. This exact mechanism was built by the archived
predecessor record (`specs/archive/738_conclusion_report_verdict_and_why_account/`) and the
dispatch's own "MEASURED STARTING STATE" section calls it "ALREADY the right shape." This task's
description explicitly scopes it out: "This record SHORTENS WHAT FOLLOWS IT; it does not rebuild
what precedes it."

**One dangling reference to flag for the plan.** The why-account's >5-clause degrade line reads
"points at `### Succeeded` rather than enumerating every task" (template line 39-40,
`### Succeeded` subsection). If the `### Succeeded` table is dropped from the default screen (as
R1 implies — its content is already covered by the Verdict line's capped task-number list), this
pointer has nothing to point at for a wide batch. The plan should either retarget that sentence at
the Verdict line's own task-number list (already present, already capped at 10) or state
explicitly that full enumeration now lives only in `specs/state.json`/`TODO.md`, not in this report.

**`exit_status` already carries the landed/needs-attention binary.** `orchestrate-state-machine.md`
§"Consolidated Output and Exit-Status Resolution" item 3: `exit_status` is `"partial"` whenever
`forward_progress_violated`, or `failed_count > 0`, or a `self_modifying` deferral is **still
non-terminal at loop exit**, or `deferred_deploy_checkpoint` is **non-empty** — otherwise
`"implemented"`. `verify_deploy_baseline_notices` and `detected_defects` are explicitly *never*
consulted for this branch (a clean "implemented" batch can still carry either). This gives a
mechanical anchor for what belongs in (ii): everything that is itself one of the above conditions,
plus the two unconditional observation channels R2 names by name (System Defects Detected,
Pre-Existing Deploy-Verify Failures), plus a not-clean batch-gate verdict.

**The three "Deferred" sections are not uniform** (the key correction to a literal R3 reading):
- `### Deferred (other admission exclusions)` — populated from `defer_ledger` entries with
  `defer_reason: file_scope_collision`. Per the precedence list above, this reason never appears
  in the `exit_status` branch at all. Dropping it from the screen (per R3's "defer... ledgers
  leave the visible report") costs nothing the Verdict line/exit_status doesn't already cover —
  safe.
- `### Deferred (self-modifying)` — split by the template's own two example rows: a task that
  "went on to complete before loop exit" is pure observation (not in the `exit_status` branch
  either, since only a **still-non-terminal** entry counts); a task "still pending" at loop exit
  **is** one of the `exit_status -> "partial"` conditions. R3's removal is correct for the first
  case; the second case needs a terse (ii) bullet (e.g. "#22 — deferred by self-modification gate,
  not yet redispatched this run") or the partial verdict has no stated cause.
- `### Deferred (redeploy checkpoint)` — populated from `defer_ledger` entries with
  `defer_reason: deploy_checkpoint` (confirmed at `scripts/orchestrate-cycle-plan.sh:1077-1078,
  1282-1283`: every write to this reason is paired with the same `.deferred_deploy_checkpoint +=`
  update that item 3's precedence list reads). A non-empty `deferred_deploy_checkpoint` **always**
  forces `exit_status = "partial"`. This is structurally a deploy-verify-failure signal, the same
  class R2 protects by name ("deploy-verify failures... stay"), even though it is also, mechanically,
  a `defer_ledger` entry. Dropping it under a literal "all Deferred sections leave the screen"
  reading would leave a `"partial"` verdict with no stated reason — exactly the "silent failure
  reading as success" R2 forbids (a partial reading as an unexplained partial is the same defect
  in miniature). **Recommendation: this one folds into (ii), the other two do not** (modulo the
  still-pending `self_modifying` case above).

**`### Admitted (idle overlap advisory)`** — populated from `idle_overlap_ledger`; per the same
precedence list, admits never affect `exit_status` (the template itself says "ADMITTED, not
deferred... the task dispatched normally"). Safe to drop per R3, no caveat.

**`### Batch Gate Stage Result`** already has fine-grained internal non-empty gating for every
sub-result (owed-sweep, red-close, open-close-obligations) — this is the clearest existing
instance of D1's "cheapest hypothesis" (conditional rendering) already in force. What is missing
is an *outer* gate: branch (a)'s table currently always renders once `batch_gate` is present, even
when `confirmed_count == 0` and every sub-result is empty (a fully clean gate). R2's "batch-gate
verdict when it is not clean" licenses adding that outer gate: omit the whole section on a clean
branch-(a) result; keep branch (b) ("running detached") as a terse (ii) bullet, since a
provisional `[COMPLETED]` verdict is exactly the kind of fact a 1-second reader needs before
trusting the landed-prose block.

**`### Conclusion`'s own sub-items**, checked individually against R3's named list: Wins (named),
Channel (a)/(b)/(c) outcomes (named — "CHANNEL OUTCOMES"), the unknown-class and implicit-open
tallies (named), the zero-contribution list (named) — all five drop cleanly, each with an
existing durable home: channels (b)/(c) already write `specs/events.jsonl`
(`conclusion_proposal_recorded`, confirmed in `conclusion-stage.md` Steps 4b/4c); wins/tallies/
zero-contribution have no durable home beyond this report today, but all three are themselves
non-actionable summaries of material already captured durably elsewhere (`issues.jsonl` itself,
which is never deleted). The **Roadmap: regenerated** line and the **Proposed edges / edge-write
outcome** line are not named by R1-R3 either way:
- Roadmap line: purely informational on the ordinary `generated`-verdict arm — drop by default.
  On the degrade arm (`absent`/`classic`/`stage`/`unknown`), `conclusion-stage.md` Step 5 already
  treats it as a loud-degrade condition (named structured warning + `roadmap_regenerate_blocked`
  event); that arm should fold into (ii) as a bullet, since it genuinely needs the operator (one
  of the degrade remedies, e.g. `/roadmap`, is actionable).
- Proposed edges / edge-write outcome: this is load-bearing input to (iii) (re-probe evidence that
  a pair now admits), not narration about this run's history — keep it as part of (iii), not drop.

**`### Next Steps`** bundles three different things: a failed-task re-run command (redundant once
each failed task's own (ii) bullet exists — fold the remedy into that bullet instead of a separate
block), the ZERO DISPATCH exception line (that banner's own re-run sequence already exists inside
the ZERO DISPATCH section, which stays as (ii) material per its tie to `forward_progress_violated`
always forcing `"partial"`), and an unconditional `/recap` reminder, which is pure narration under
R1's own test and is not one of R1's three kept elements. **Recommendation: delete `### Next
Steps` as a block entirely**; its only non-redundant content (the failed-task remedy) already
belongs inline on each failed bullet.

### External Resources

Not applicable — this is a pure in-repo contract/template change with no external library or API
surface; no web research was needed or performed.

## Recommendations

1. **D1 — collapse to two groups, gated by the *mechanism*, not the heading.** Keep rendering:
   ZERO DISPATCH (unconditional tie to `forward_progress_violated`), Failed (as bullets, not a
   table), the `deploy_checkpoint` slice of Deferred + the still-pending slice of
   Deferred-self-modifying, Pre-Existing Deploy-Verify Failures, System Defects Detected, Batch
   Gate Stage Result only when not clean, and the roadmap degrade arm — all folded into one R1(ii)
   bullet list. Drop entirely: Succeeded/Skipped as separate tables (Succeeded's task numbers are
   already in the Verdict line; Skipped folds in as a one-line-per-task bullet since the operator
   explicitly asked to see when a requested task number didn't run — recommend keeping Skipped as
   terse (ii) bullets rather than dropping, since R1-R3 do not name it either way and it is cheap
   information directly answering "what happened to the task numbers I asked for"), Admitted
   (idle overlap), the `file_scope_collision` slice of Deferred-other and the terminal slice of
   Deferred-self-modifying, Wins, Channel outcomes, the two tallies, the zero-contribution list,
   and `### Next Steps`.
2. **D2 — no new prose field.** Reuse the preserved why-account paragraph verbatim as R1(i); fix
   the dangling `### Succeeded` cross-reference inside its own degrade sentence (Finding above)
   rather than introducing a second composition.
3. **D3 — guidance only, not mechanically checked.** State this explicitly in whatever doc records
   the decision (`conclusion-stage.md` and/or the template file): the why-account's existing
   ≤5-clause cap is the only bound in play, it is prose-instruction-enforced (the orchestrating
   session follows it, the same way it already follows every other "rendered only when" rule in
   this template), and adding a `validate-state.sh`-style mechanical check would require
   persisting the rendered text somewhere new — forbidden by the Context Flatness Constraint and
   out of this task's declared scope (it does not touch the preserved block).
4. **D4 — already handled upstream; state it rather than re-solve it.** The why-account's
   ≤5-clause/degrade-to-one-aggregate-line behavior is the system's existing answer to "what does
   a multi-task batch's landed-prose do." This task's only obligation is the cross-reference fix
   in Recommendation 2/Finding above (point the degrade line at the Verdict line's task-number
   list, not a dropped `### Succeeded` table).
5. **D5 — delete `### Next Steps`.** Fold the failed-task remedy into each failed bullet; drop the
   unconditional `/recap` line as narration (R1's own test); the ZERO DISPATCH re-run sequence
   already lives inside that section and needs no separate block.
6. Update `context/patterns/orchestrate-batch-results-template.md`'s own header sentence (it
   currently advertises "twelve `###`-level subsections... every interleaved... gating rule...
   is part of the contract") to describe the new two-group shape, and update
   `context/contracts/conclusion-stage.md` Step 6's render instruction (currently names the old
   wins/channel/tally/zero-contribution enumeration verbatim) to match. Both files are already in
   this task's own `file_scope`.
7. Re-word `conclusion-stage.md` Step 6's sentence that recommends `/recap` "unconditionally" to
   match Recommendation 5 (drop the on-screen reminder; the mechanism that writes the spoken recap
   via `orchestrate-recap.sh --write` is unaffected and stays, per the task's own PRESERVE clause).

## Decisions

- The leading Verdict/why-account block is reused unchanged as R1(i); no second prose composition
  is added (D2).
- The fate of each of the twelve sections and of `### Conclusion`/`### Next Steps` is decided by
  whether the underlying signal can independently force `exit_status = "partial"` or is one of
  R2's two named unconditional-observation channels / a not-clean batch-gate verdict — not by
  the literal section-heading taxonomy R3's prose names (D1). This produces one exception to a
  literal R3 reading: `deploy_checkpoint`-reason defer entries, and a still-non-terminal
  `self_modifying` entry at loop exit, stay visible; the inert halves of both (and the
  `file_scope_collision` reason) drop.
- No mechanical length check is added for the 1-2 sentence landed prose; the existing ≤5-clause
  cap on the preserved why-account paragraph remains guidance-only and out of scope (D3).
- `### Next Steps` is deleted as a block; its one non-redundant line (failed-task remedy) is
  restated inline on each failed-task bullet instead (D5).

## Risks & Mitigations

- **Risk**: collapsing Deferred-section fate by mechanism rather than by heading is more nuanced
  than the dispatch's own R3 prose literally states, and a plan author skimming only R1-R3 could
  implement a uniform "drop all three Deferred sections" reading that silently loses the one
  deploy-verify-failure signal R2 protects. **Mitigation**: this report states the distinction
  explicitly with its code citations (`orchestrate-cycle-plan.sh:1077-1078,1282-1283`); the plan
  should cite this report rather than re-deriving it from R1-R3 alone.
- **Risk**: the why-account's >5-clause degrade sentence pointing at a dropped `### Succeeded`
  table becomes a dangling, confusing reference once that table disappears from the default
  screen. **Mitigation**: Recommendation 2/6 — retarget the sentence at the Verdict line's own
  task-number list in the same edit that touches the template file.
- **Risk**: dropping the unconditional `/recap` line from `### Next Steps` could read as removing
  a feature the operator still wants discoverable. **Mitigation**: the spoken-recap *writing*
  mechanism (`orchestrate-recap.sh --write`) and the `/recap` command itself are both explicitly
  preserved by this task's own PRESERVE clause and the project's command table
  (`.claude/CLAUDE.md`'s `/recap` row) — only the on-screen reminder line is dropped, not the
  feature.

## Context Extension Recommendations

None — the relevant contracts (`conclusion-stage.md`, `orchestrate-batch-results-template.md`,
`orchestrate-state-machine.md`) already document every mechanism this task touches; the gap this
task closes is a rendering-shape decision, not a missing documentation topic.

## Appendix

- Files read in full: `context/patterns/orchestrate-batch-results-template.md`,
  `context/contracts/conclusion-stage.md`, `skills/skill-orchestrate/SKILL.md` (Move 4/5 section),
  `docs/architecture/orchestrate-state-machine.md` (`## Consolidated Output and Exit-Status
  Resolution` and Move-5 sections), `specs/archive/738_conclusion_report_verdict_and_why_account/summaries/01_*.md`,
  `specs/739_authored_batch_preempts_next_batch_selection/summaries/01_*.md`,
  `context/formats/roadmap-entry-template.md` (Anti-Fluff Rule section).
- Searches run: `grep -rln "orchestrate-batch-results-template" scripts/ context/ docs/ commands/
  skills/`; `grep -n "deploy_checkpoint" scripts/orchestrate-cycle-plan.sh`; `grep -n "100" **/*.sh`
  (roadmap description-length-bound precedent); `grep -rl` for a template-conformance test suite
  (none found).
- Task/state lookups: `specs/state.json` entry for project 746 (dependencies, `file_scope`,
  `audit_override`); completion status of tasks 739 and 741.
