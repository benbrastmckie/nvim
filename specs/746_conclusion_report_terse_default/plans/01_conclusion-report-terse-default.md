# Implementation Plan: Task #746

- **Task**: 746 - conclusion_report_terse_default
- **Status**: [IMPLEMENTING]
- **Effort**: 4 hours
- **Dependencies**: 739 (authored_batch_preempts_next_batch_selection, `completed`), 741 (hung_dispatch_classification_and_failed_task_scope_release, `completed`)
- **Research Inputs**: specs/746_conclusion_report_terse_default/reports/01_conclusion-report-terse-default.md
- **Artifacts**: plans/01_conclusion-report-terse-default.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: bde97f23e

## Overview

`/orchestrate`'s conclusion report is rendered by the orchestrating session itself from
`context/patterns/orchestrate-batch-results-template.md` — there is no script that emits this
prose, so the whole change is a rewrite of that template plus the contract and descriptive
surfaces that describe it. The template collapses from 13 `###`-level sections to four, all but
one of which self-suppress on a clean run; the already-correct leading `**Verdict**:`/why-account
block is preserved and carries R1(i) unchanged. Each section's fate is decided by whether its
underlying signal can independently force `exit_status = "partial"`, or is one of R2's named
unconditional-observation channels, or a not-clean batch-gate verdict — never by the section
heading's own taxonomy. Nothing is deleted from the evidence store: channels (b) and (c) keep
writing `specs/events.jsonl`, and the aggregate script keeps computing every tally that leaves
the screen.

### Research Integration

The research report's six recommendations are adopted in full. Three of its findings are
load-bearing here and are not re-derived from R1-R3:

- The three `Deferred` sections do **not** behave uniformly, so a literal "drop all Deferred
  sections" reading of R3 would silently lose a deploy-verify-failure signal R2 protects by name.
  `deploy_checkpoint`-reason entries always force `exit_status = "partial"`
  (`scripts/orchestrate-cycle-plan.sh:1077-1078,1282-1283` pair every such write with the same
  `.deferred_deploy_checkpoint +=` update that the exit-status precedence list reads), and a
  still-non-terminal `self_modifying` entry at loop exit does too. The inert halves of both, and
  every `file_scope_collision` entry, drop.
- No test suite asserts this template's literal output, so the task description's "any
  template-conformance lint" hedge is accurate: none exists, and this plan does not add one.
- The only mechanical prose-length precedent in this system (roadmap `description` <= 100 chars)
  checks a field persisted to `specs/state.json`; the why-account paragraph is composed fresh each
  invocation and never persisted, so the bound stays guidance-only (D3).

This plan adds two findings the report did not name, both found by grepping inbound references
before deciding what to drop:

- A **second** dangling cross-reference. The report names the why-account's `### Succeeded`
  pointer; the leading block also contains the parenthetical "`issues.jsonl`'s `wins[]` (already
  summarised in `### Conclusion`'s `**Wins**:` line)", which dangles once the Wins line is
  dropped. Both are fixed in the same edit.
- Every other inbound reference to this template resolves to a **kept** section
  (`context/contracts/batch-gate-stage.md` x6 -> Batch Gate Stage Result and its sub-results;
  `context/formats/return-metadata-file.md:318` -> the startup-scan sub-result;
  `context/patterns/batch-orchestration-guardrails.md:1085` -> the pre-existing deploy-verify
  rendering; `context/patterns/task-lock.md:1602` -> the suggester's contract), so no file outside
  this task's scope is left pointing at a deleted section.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's context and `roadmap_flag` is not set, so no
roadmap phases are added and no roadmap consultation was performed. `specs/ROADMAP.md` is a
generated file and is never edited by this plan.

### Premise Re-Validation (Carried-Figure Discipline)

Every trigger-class line the dispatch extracted was re-measured at the starting commit
`bde97f23e`. Results, stated even where they only confirm the description:

| Description claim | Re-measured result |
|---|---|
| Source store is the edit target; resolve `source_dir` from `.claude-extensions.json` | **Confirmed.** `.extensions.core.source_dir` = `/home/benjamin/.config/nvim/agent-system/extensions/core`. All six scoped paths exist under it. |
| Template is 451 lines | **Confirmed.** `wc -l` = 451. |
| Template carries "twelve `###`-level sections" | **Corrected.** `grep -c '^###'` = **13** headings. The description's own enumeration also lists 13 items (ZERO DISPATCH, Succeeded, Failed, Skipped, Admitted, three Deferred variants, Pre-Existing, System Defects, Batch Gate, Conclusion, Next Steps), so the figure is off by one against its own list, not against a different definition. The template's own header sentence repeats the same wrong count and is corrected in Phase 1. |
| The 995 B/cycle/task Context Flatness figure must not move | **Confirmed as a constraint, and nothing in this plan touches it.** No phase adds a `reports/`/`plans/`/`summaries/`/`handoffs/` read anywhere in the loop; every datum the terse report renders is already on `mt_state_file` write-side or in `$suggest_output`. The figure is not re-measured because no phase changes a read. |
| The leading Verdict/why-account block is already the right shape and is preserved | **Confirmed by reading it** (template lines 14-45) and by the archived predecessor's summary. Only the two dangling cross-references inside its explanatory parenthetical change. |
| `exit_status` branch never consults `verify_deploy_baseline_notices` / `detected_defects` | **Confirmed** at `docs/architecture/orchestrate-state-machine.md:1611-1615`, item 3. |
| Dependencies 739 and 741 are complete | **Confirmed.** Both `completed` in `specs/state.json`. |

### Measured gate baselines at `bde97f23e`

Every criterion below that names a gate wider than its phase's edit scope is phrased absolutely,
because each one is green at the starting commit:

| Gate | Measured result |
|---|---|
| `bash .claude/scripts/tests/test-orchestrate-cycle-postflight.sh` | 398 passed, 0 failed (exit 0) |
| `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` | CHECK PASSED, 613 entries, 613 exact, 0 mismatch, 0 null, 0 missing (exit 0) |
| `bash .claude/scripts/check-task-references.sh --quiet agent-system/` | PASS, 0 unexempted occurrences (exit 0) |
| `bash agent-system/extensions/core/scripts/verify-touched.sh <template path>` | 101 passed, 0 failed, 0 skipped; "0 suite(s) selected, 1 owed, 0 no-suite-by-class" (exit 0) |

The last row is the `__FULL_SWEEP__` honesty case: a `context/**` markdown path maps to no suite
by class, so the sanctioned touched-path entry point falls back to the full 101-suite sweep. The
tier justifications below say so rather than implying a narrow, mapped suite exists.

The two indexed files this plan edits are currently **in sync** with `index-entries.json`
(`patterns/orchestrate-batch-results-template.md` declared 451 / actual 451;
`contracts/conclusion-stage.md` declared 585 / actual 585), so the only `line_count` drift the
run can produce is the drift this work itself introduces.

## Goals & Non-Goals

**Goals**:

- The default conclusion report carries exactly R1's three elements: (i) the preserved
  why-account prose, bounded to one or two sentences; (ii) a bullet list of anything that failed
  or needs the operator; (iii) the next-batch recommendation. On a clean single-task run it is
  three short blocks, readable in a second.
- Every R2 signal survives in full: failed tasks, System Defects Detected rows, deploy-verify
  failures (pre-existing and redeploy-checkpoint alike), and a not-clean batch-gate verdict.
- Every R3 item leaves the screen: wins, channel outcomes, the unknown-class and implicit-open
  tallies, the defer and idle-overlap ledgers, and the zero-contribution list.
- The derivation contract (`conclusion-stage.md`) and the two descriptive surfaces
  (`commands/orchestrate.md`, `orchestrate-state-machine.md`) describe the shape the template now
  renders, with no surface left claiming an on-screen element that no longer exists.
- D1-D5 are each settled in writing, in the file that owns the decision.

**Non-Goals**:

- Rebuilding or re-sourcing the leading `**Verdict**:`/why-account block. The task description
  scopes it out explicitly: this record shortens what follows it.
- Adding a mechanical length check for the landed prose (D3 rules it guidance-only; the reason is
  recorded, not merely asserted).
- Any change to the evidence store or its writers: `specs/events.jsonl` recording by channels (b)
  and (c), `scripts/orchestrate-conclusion-aggregate.sh`'s computation of wins/tallies/
  no-contribution lists, and `issues.jsonl` itself are all untouched.
- Any change to `scripts/orchestrate-recap.sh`, the recap text's composition, or the `/recap`
  command. Only the on-screen reminder line is dropped; the spoken-recap mechanism is a PRESERVE
  item.
- Adding a template-conformance lint or a test asserting the rendered output. None exists today
  and the task does not require one.
- `context/patterns/multi-task-operations.md`'s `## 9. Consolidated Output Format` section is
  **deliberately not touched**, and this is a decision rather than an oversight. That section
  illustrates a generic `## Batch {Command} Results` shape for batch operations across commands;
  it is not a second copy of the `/orchestrate` template, and it already diverges from it
  substantially today (no Verdict line, no why-account, no Admitted/Deferred/Batch-Gate sections).
  Editing it would widen this task's declared `file_scope` for a doc whose subject is a different,
  generic mechanism.
- Step 5's advisory batch-proposal-lint findings keep surfacing with Step 5's own output, exactly
  as today. Step 6's existing text already states they are not a section of this report, so there
  is nothing here to change.

## Decisions

**D1 — the twelve (actually thirteen) sections are decided per-section by mechanism, not by
heading, and the surviving material is regrouped under four headings.** Conditional rendering
alone is insufficient: nine sections are deleted outright, two are split so that only the half
that can force a partial verdict survives, and the survivors are regrouped. The full disposition:

| Section (current) | Disposition | Mechanism |
|---|---|---|
| Leading Verdict + task-number lists + why-account | **Keep**, unchanged but for two cross-reference fixes | R1(i); already the right shape |
| Counts block (`Tasks requested`/`Succeeded`/`Failed`/`Skipped`/`Cycles used`) | **Collapse** to the `Session:` line alone | the five count lines restate the `**Verdict**:` line verbatim; `Session:` is retained because the batch-gate pending branch names log paths keyed by it |
| `### ZERO DISPATCH` | **Keep** as (ii), own banner heading | `forward_progress_violated` always forces `"partial"` |
| `### Succeeded` | **Delete** | its task numbers are already on the `**Verdict**:` line, capped at 10 with an explicit remainder |
| `### Failed` | **Keep** as (ii) bullets, not a table; re-run remedy folded into each bullet | `failed_count > 0` forces `"partial"`; R2 |
| `### Skipped` | **Keep** as (ii) bullets | directly answers "what happened to the task numbers I asked for"; one line per task; R1-R3 are silent on it either way |
| `### Admitted (idle overlap advisory)` | **Delete** | an admit never affects `exit_status`; named by R3 |
| `### Deferred (self-modifying)` | **Split**: terminal rows delete, still-non-terminal rows keep as (ii) | only a still-non-terminal entry at loop exit forces `"partial"` |
| `### Deferred (other admission exclusions)` | **Delete** | `file_scope_collision` never appears in the `exit_status` branch; named by R3 |
| `### Deferred (redeploy checkpoint)` | **Keep** as (ii) | a non-empty `deferred_deploy_checkpoint` always forces `"partial"`; structurally a deploy-verify failure, which R2 protects by name |
| `### Pre-Existing Deploy-Verify Failures (Not Deferred)` | **Keep** as (ii) | R2 names it |
| `### System Defects Detected` | **Keep** as (ii) | R2 names it |
| `### Batch Gate Stage Result` | **Keep** its own heading, with a **new outer gate**: branch (a) renders only when not clean; branch (b) always renders; branch (c) omits as today | R2's "the batch-gate verdict when it is not clean"; branch (b) stays because every `[COMPLETED]` is provisional under it |
| `### Conclusion` -> `**Wins**` | **Delete** | R3 |
| `### Conclusion` -> channel (a)/(b)/(c) outcome lines | **Delete** as standing lines, with two mechanism carve-outs (see D6 below) | R3; the `specs/events.jsonl` writes are untouched |
| `### Conclusion` -> unknown-class tally, implicit-open count, zero-contribution list | **Delete** | R3 |
| `### Conclusion` -> `**Roadmap**: regenerated` | **Split**: the ordinary `generated` arm deletes; the `absent`/`classic`/`stage`/`unknown` degrade arm keeps as (ii) | the degrade arm is already a loud-degrade condition with an actionable remedy (`/roadmap`, `migrate-roadmap-to-milestones.sh`) |
| `### Conclusion` -> `**Suggested next batch**` and `**Proposed edges and the edge-write approval outcome**` | **Keep** as (iii), under a renamed `### Next Batch` heading | R1(iii); the edges line is re-probe evidence feeding (iii), not narration about this run |
| `### Next Steps` | **Delete** (D5) | see D5 |

Resulting shape: the leading block (always) -> `Session:` (always) -> `### ZERO DISPATCH` (gated)
-> `### Needs Attention` (gated, new) -> `### Batch Gate Stage Result` (gated, newly also gated on
not-clean) -> `### Next Batch` (gated as today). Four headings, three of which self-suppress on a
clean run.

**D2 — no second prose field.** The preserved why-account paragraph carries R1(i) as-is. It
already composes per-task "why" clauses from `mt_state_file.task_summaries`, which is exactly the
"intuitive interpretation of the work accomplished" R1(i) asks for, and adding a second
composition would need a second source this system does not have. The only change inside the
leading block is the two dangling cross-references.

**D3 — the prose bound is guidance only, not mechanically checked, and the reason is recorded.**
The roadmap `description` <= 100-character bound is checkable because the string is persisted to
`specs/state.json`, where `validate-state.sh` can read it. The why-account paragraph is composed
fresh at Move 4 and never persisted anywhere; making it checkable would require a new durable
field, a new writer, and a new truncation policy — and reading it back at render time to check it
would be the kind of artifact read the Context Flatness Constraint forbids. The bound is therefore
prose-instruction-enforced, exactly like every other "rendered only when X" rule in this template,
and this sentence is written into both the template and `conclusion-stage.md` so a future reader
does not take the absence of a check for an oversight.

**D4 — a multi-task batch reuses the existing clause cap, with the degrade target corrected.**
The why-account already renders at most 5 per-task clauses and degrades beyond 5 to one aggregate
line. That is this system's existing answer and it is not re-solved. Two adjustments: the <= 5
clauses are rendered as **at most two sentences** (the operator's stated tolerance, "a single
sentence or maybe two if it's a lot of work"), and the > 5 degrade line points at the
`**Verdict**:` line's own capped task-number list — which is in the report, three lines above —
instead of the deleted `### Succeeded` table.

**D5 — `### Next Steps` is deleted as a block.** It bundles three things, none of which survives
R1's test as a separate block: the failed-task re-run command is restated inline on each failed
task's own (ii) bullet, where an operator reading that bullet actually needs it; the ZERO DISPATCH
exception line points at a re-run sequence that already lives inside the ZERO DISPATCH section;
and the unconditional `/recap` reminder is narration. The recap itself is untouched —
`orchestrate-recap.sh --write` still runs at Step 6 on every invocation and `/recap` still plays
it.

**D6 — channel outcomes leave the screen, with two failure carve-outs, because R2 outranks R3 on
a failure signal.** R3 removes the channel-outcome lines, and they go. But two mechanism-level
cases are failures rather than narration and therefore render as (ii) bullets: a channel (a) fix
that the operator **approved** and that then failed to apply, and a channel (b)/(c)
`specs/events.jsonl` write that failed. The `declined` and `not asked — no proposals` cases render
nothing at all. An approved-and-applied channel (a) fix is part of what landed and folds into the
(i) prose as one clause rather than returning as its own channel line — the operator approved it
at a gate seconds earlier and does not need it re-narrated.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A literal "drop all three Deferred sections" reading loses the one deploy-verify-failure signal R2 protects, leaving a `"partial"` verdict with no stated cause | H | M | D1's table is decided per-mechanism and cites the code (`orchestrate-cycle-plan.sh:1077-1078,1282-1283`); Phase 1's verification reads a simulated failing render and confirms every R2 signal is present |
| A dangling cross-reference survives into the shortened template (`### Succeeded`, `### Conclusion`'s `**Wins**:`) | M | M | Phase 1 fixes both in the same edit and verifies by grepping the finished template for every deleted heading's own name |
| A file outside this task's `file_scope` is left pointing at a deleted section | M | L | Already measured: every inbound reference from `batch-gate-stage.md`, `return-metadata-file.md`, `batch-orchestration-guardrails.md` and `task-lock.md` resolves to a kept section. Phase 3 re-runs the grep after the edits to confirm |
| Over-trimming turns a genuine failure into a silent success | H | L | R2 is treated as outranking R3 wherever they meet (D6); Phase 4 renders a synthetic failing-run report from the finished template and checks each R2 class by name |
| A concurrent sibling dispatch edits a shared file this cycle | M | M | One sibling (task 665) is scheduled this cycle; its declared `file_scope` is disjoint from all six of this task's paths (roadmap scripts, roadmap formats, two roadmap test suites). Per `context/contracts/territory.md`: re-read each file immediately before editing, stage only this task's own hunks with an explicit file list, never run `git-snapshot.sh` in its reverting default mode, and stop and report any foreign commit or uncommitted modification rather than dismissing it as noise |
| The `line_count` coupled surface drifts and trips `check-extension-docs.sh` Rule R | L | H | Declared in both phases that edit an indexed `context/**` file and reconciled in Phase 4's deploy; Rule R is verified **not** commit-blocking in this repository (`.git/hooks/` contains no installed hook), and `deploy-headless.sh` runs `generate-context-line-counts.sh --write` automatically before every deploy |
| A redeploy races an uncommitted sibling edit | M | L | Phase 4's first task re-reads the working tree and confirms every prior phase is committed before deploying |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |

Phases within the same wave can execute in parallel. Phases 2 and 3 touch disjoint files and both
depend only on the finished template shape from Phase 1.

---

### Phase 1: Rewrite the template into the three-element shape [COMPLETED]

**Goal**: `context/patterns/orchestrate-batch-results-template.md` renders R1's three elements and
nothing else by default, with every R2 signal intact and every R3 item gone.

**Tasks**:
- [x] Re-read the file immediately before editing (a sibling dispatch is live on this tree). *(completed)*
- [x] Correct the header sentence: it currently claims "twelve `###`-level subsections" against an
      actual 13, and describes a per-section gating contract that the new shape replaces. State the
      new shape (four headings, three self-suppressing) and keep the "MUST be followed exactly"
      force and the two read sites (Move 4's render-and-stage, Move 5 Step 6's emission). *(completed)*
- [x] Preserve the leading `**Verdict**:`/task-number-lists/why-account block and its explanatory
      parenthetical, changing exactly two things inside it: retarget the > 5-clause degrade
      sentence at the `**Verdict**:` line's own capped task-number list instead of `### Succeeded`,
      and drop the "(already summarised in `### Conclusion`'s `**Wins**:` line)" parenthetical from
      the `wins[]` deduplication sentence, which keeps the dedup behaviour but no longer points at
      a deleted line. *(completed: also found and fixed a second, plan-unlisted dangling "### Conclusion" reference in the same parenthetical's channel-contrast sentence, discovered via the phase's own deleted-heading grep)*
- [x] Add the D4 rendering bound to that same parenthetical: the <= 5 clauses render as at most two
      sentences, and the > 5 degrade is one sentence. *(completed)*
- [x] Add the D3 sentence to that parenthetical: the bound is prose-instruction-enforced, not
      mechanically checked, and why. *(completed)*
- [x] Collapse the six-line counts block to the single `Session: {batch_session_id}` line, with a
      one-sentence note that the `**Verdict**:` line above already carries every count and that
      `Session:` is retained because the batch-gate pending branch names log paths keyed by it. *(completed)*
- [x] Keep `### ZERO DISPATCH` with its existing gate, banner, marker comment, table and re-run
      sequence unchanged — it must still lead, immediately after the counts/`Session:` line. *(completed)*
- [x] Delete `### Succeeded`, `### Admitted (idle overlap advisory)` and
      `### Deferred (other admission exclusions)` outright. *(completed)*
- [x] Introduce `### Needs Attention`, rendered only when at least one contributing condition
      holds and omitted entirely otherwise. Specify its bullet order and one bullet shape per
      contributing condition: failed tasks (each carrying its own `/orchestrate {N}` re-run remedy
      inline, per D5); skipped tasks; still-non-terminal `self_modifying` deferrals only; the whole
      `deploy_checkpoint` defer set with its distinct operator remedy; pre-existing deploy-verify
      failures (retaining the existing banner line and `<!-- verify-deploy-baseline ... -->`
      machine marker, and the `post_exit == 2` variant wording); System Defects Detected rows with
      their attributed source path and detecting site; the roadmap degrade arm with its verdict and
      remedy; and the two D6 failure carve-outs. State explicitly in the section's own gating
      parenthetical that the terminal `self_modifying` rows and all `file_scope_collision` entries
      are deliberately absent, with the mechanism (neither can force `exit_status = "partial"`),
      so a future reader does not restore them believing the omission was a slip. *(completed)*
- [x] Add the new outer gate to `### Batch Gate Stage Result`: omit the whole section when branch
      (a) is clean (`confirmed_count == 0` and every sub-result count zero), keeping branch (b)'s
      pending render and branch (c)'s omission exactly as they are, and keeping all five
      sub-results and their own existing non-empty gates byte-identical. *(completed)*
- [x] Rename `### Conclusion` to `### Next Batch`, keeping only `**Suggested next batch**` and
      `**Proposed edges and the edge-write approval outcome**` with their full existing prose (the
      authored-batch walk, the mechanical-option fallback, the colliding-pair sequence line, the
      probe-cap and no-suggestible-batch cases). Delete `**Wins**`, the three channel-outcome
      lines, `**Unknown-class tally**`, `**Implicit-open count**`, `**Zero-contribution
      dispatches**` and the ordinary `**Roadmap**: regenerated` line. Carry forward, in the
      renamed section's own parenthetical, the still-true facts from the old `### Conclusion`
      parenthetical: that Move 5 Step 6 is the sole emission site for the whole template, and that
      channels (b)/(c) still record to `specs/events.jsonl` for `/telemetry --meta` even though no
      line reports it on screen. *(completed)*
- [x] Delete `### Next Steps`. *(completed)*
- [x] Record issue-log entries as they arise via `issue-record.sh --phase implement`; if nothing
      arises, attest that explicitly rather than recording silently. *(completed: 2 entries recorded — the extra dangling-reference finding and a transient full-sweep test flake)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — measured at
the starting commit to select 0 mapped suites by class for a `context/**` markdown path and
therefore fall back to the full 101-suite sweep (101 passed, 0 failed), which is the covering
check for this edit; no narrower mapped suite exists for this file class.

**Scope Hypothesis**: the template drops from 451 lines and 13 `###` headings to at most 220 lines
and exactly 4 `###` headings (`ZERO DISPATCH`, `Needs Attention`, `Batch Gate Stage Result`,
`Next Batch`). Confirm by `wc -l` and `grep -c '^###'` on the finished file; if the line count
lands materially above 220, re-check whether a deleted section's prose was carried forward rather
than dropped.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - header
  sentence, the two leading-block cross-references plus the D3/D4 sentences, the collapsed counts
  block, three deleted sections, the new `### Needs Attention` section, the batch-gate outer gate,
  `### Conclusion` renamed and trimmed to `### Next Batch`, `### Next Steps` deleted
- `agent-system/extensions/core/index-entries.json` - the `line_count` entry for the template
  path edited above (coupled generated surface; reconciled in Phase 4)

**Coupled generated surface**: this phase edits an indexed `context/**` file, which moves that
file's `line_count` entry in `index-entries.json`. `check-extension-docs.sh` Rule R checks that
field (`INDEX_TRUTH_GATE_MODE` defaults to `hard`) and `deploy-headless.sh` runs
`generate-context-line-counts.sh --write` automatically before every deploy. Rule R is **not
commit-blocking in this repository** — verified at the starting commit that `.git/hooks/` holds no
installed hook — so the declaration is owed here and the reconciliation legitimately lands in
Phase 4's deploy.

**Verification**:
- `grep -c '^###'` on the finished file returns exactly 4, and `grep -n '^###'` names only
  `ZERO DISPATCH`, `Needs Attention`, `Batch Gate Stage Result` and `Next Batch`.
- No deleted heading's own name survives anywhere in the file:
  `grep -nE '### (Succeeded|Admitted|Deferred|Conclusion|Next Steps)' ` returns nothing.
- No dangling cross-reference: grepping the finished file for `Succeeded` and for `Wins` finds no
  pointer into a deleted section. The `Succeeded:` task-number list on the `**Verdict**:` line is
  the one legitimate remaining use of that word, and `wins[]` survives only as the leading block's
  named deduplicating secondary source — never as a pointer at a rendered line.
- Compose, by hand from the finished template, the report a clean single-task run would render,
  and confirm it is the leading block plus the `Session:` line plus `### Next Batch` — no other
  heading, and no R3 item.
- Compose, by hand from the finished template, the report a run with one failed task, one
  redeploy-checkpoint deferral, one still-pending `self_modifying` deferral, one pre-existing
  deploy-verify finding, one System Defects row, a not-clean batch gate and a roadmap degrade
  would render, and confirm each of those seven signals appears by name with its operator remedy.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` with this phase's own touched paths
  appended explicitly as `PATH...` arguments — never the no-argument form, whose default
  derivation under a multi-task batch on one shared tree is every sibling's edits too — exits 0
  (absolute: green at the starting commit per the baseline table).
- `bash .claude/scripts/check-task-references.sh --quiet agent-system/` reports no findings
  (absolute: 0 occurrences at the starting commit per the baseline table).

---

### Phase 2: Amend the derivation contract and Step 6 [COMPLETED]

**Goal**: `context/contracts/conclusion-stage.md` describes the shape Phase 1's template renders,
and owns D2-D5 in writing.

**Tasks**:
- [x] Re-read the file immediately before editing. *(completed)*
- [x] Rewrite **Step 6 — Report**'s emission instruction. It currently enumerates the wins
      summary, the three channel outcomes with citations, the unknown-class tally and the
      zero-contribution dispatch list as the report's content, and names the `### Next Steps`
      block's unconditional `/recap` recommendation. Replace with R1's three elements, naming
      `### Needs Attention` and `### Next Batch` as the template's surviving gated sections, and
      state the D6 carve-outs (an approved-but-failed channel (a) fix, and a failed channel
      (b)/(c) `events.jsonl` write, are operator-attention bullets). *(completed)*
- [x] Keep Step 6's existing standing disposition on the plan `## Decisions` section verbatim —
      it is a preserved design record about the why-account's sources and is unaffected. *(completed: verified byte-identical)*
- [x] Keep Step 6's `orchestrate-recap.sh --write` block and the pending-marker deletion block
      byte-identical. Remove only the sentence that describes the `### Next Steps` block as
      recommending `/recap` by name unconditionally, replacing it with one sentence stating that
      the recap is written on every invocation reaching this point and is played only when the
      user runs `/recap` separately — so the mechanism stays discoverable in the contract even
      though the on-screen reminder is gone. *(completed: verified byte-identical via git diff)*
- [x] Amend `## The Unknown-Class Tally`: it currently says the stage "reports the tally (class
      name and per-class count) alongside the three channels". It still computes and carries the
      tally in `--aggregate`'s output, but no longer renders it on screen. State where the signal
      remains readable so the promotion-candidate purpose that section describes is still served. *(completed; reworded to avoid the "no longer" record-versioning phrasing per rules/no-record-versioning-in-deliverables.md)*
- [x] Amend `## The Implicit-Open Tally` the same way: computed and carried, not rendered. *(completed, same rewording)*
- [x] Amend `## The Filter Predicate`'s wins paragraph: `kind: "win"` entries are still
      summarised and never actioned, but "belongs in the stage's report so the user can see it" is
      no longer true of the screen. State that wins remain in the aggregate output and in
      `issues.jsonl`, and that they feed the leading why-account paragraph as a deduplicating
      secondary source — which is where a win now surfaces to the operator. *(completed)*
- [x] Amend **Step 2**'s two report-facing sentences ("Summarise `wins[]` for the report" and
      "Carry `unknown_classes[]`, `implicit_open_count`, and `no_contribution_tasks[]` into the
      report as-is (Step 6)") to match: still computed and carried into the stage's own data, no
      longer carried onto the screen. *(completed)*
- [x] Amend **Step 7**'s render pointer: it names "the `**Suggested next batch**:` line in the
      `### Conclusion` block"; retarget it at `### Next Batch`. *(completed)*
- [x] Record D2, D3, D4 and D5 as named standing dispositions in this file, each with its reason,
      alongside the existing plan-`## Decisions` disposition — so a future change does not
      reintroduce a second prose field, a mechanical length check, a per-task sentence that does
      not scale, or a Next Steps block, believing the omission was an oversight. *(completed)*
- [x] Record issue-log entries as they arise, or attest explicitly that none did. *(completed: 1 entry — the Tier Justification's suite-selection premise was stale, verify-touched.sh actually selects 4 mapped suites, not a 101-suite fallback; all 4 green)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/contracts/conclusion-stage.md` — same file class as Phase 1,
so it likewise selects no mapped suite and falls back to the full 101-suite sweep measured green
at the starting commit; that sweep is the covering check for this edit.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - Step 6's emission
  instruction and its recap sentence, the Unknown-Class Tally section, the Implicit-Open Tally
  section, the Filter Predicate's wins paragraph, Step 2's two report-facing sentences, Step 7's
  render pointer, and four new standing dispositions
- `agent-system/extensions/core/index-entries.json` - the `line_count` entry for the contract
  path edited above (coupled generated surface; reconciled in Phase 4)

**Coupled generated surface**: identical to Phase 1's — an indexed `context/**` file, Rule R
checks it, not commit-blocking here, reconciled by Phase 4's deploy.

**Verification**:
- No sentence in the file claims an on-screen element the template no longer renders:
  `grep -niE 'wins summary|unknown-class tally|zero-contribution|implicit.open|### Next Steps|### Conclusion'`
  returns only occurrences that describe computation, the aggregate output, or the why-account's
  secondary source — never the rendered report.
- D2, D3, D4 and D5 each appear as a named disposition with a stated reason.
- Step 6's `orchestrate-recap.sh --write` block and the pending-marker deletion block are
  byte-identical to the starting commit (`git diff` on the file shows no hunk inside either).
- `bash agent-system/extensions/core/scripts/verify-touched.sh` with this phase's own touched paths
  appended explicitly as `PATH...` arguments exits 0 (absolute: green at the starting commit).
- `bash .claude/scripts/tests/test-orchestrate-cycle-postflight.sh` reports 398 passed, 0 failed
  (absolute: that exact result is the measured baseline).

---

### Phase 3: Reconcile the two descriptive surfaces, and confirm the two no-change files [COMPLETED]

**Goal**: no surface outside the template and its contract still describes the deleted on-screen
material, and the two scoped files that need no edit are confirmed to need none rather than
assumed to.

**Tasks**:
- [x] Re-read each file immediately before editing. *(completed)*
- [x] Amend `commands/orchestrate.md`'s `## Output` section, `**Conclusion**:` paragraph. It
      currently reads "Per-channel proposals/citations/answers, wins summary, unknown-class tally,
      zero-contribution dispatches, roadmap flags — never merged with 'System Defects Detected'
      above." Replace the enumeration with R1's three elements and retarget the template pointer at
      the new section names. Keep the "never merged with System Defects Detected" clause: that
      boundary is unchanged and the section it protects survives. *(completed)*
- [x] Amend `docs/architecture/orchestrate-state-machine.md`'s item 4 of `## Consolidated Output
      and Exit-Status Resolution`. Its reporting sentence currently promises an
      **admitted (idle overlap advisory)** category for a non-empty `idle_overlap_ledger` and
      reports `deferred_self_modifying` uniformly. Amend both: the idle-overlap category no longer
      renders (the ledger is still written and still carried into
      `.return-meta-multi-*.json`'s `metadata`, which item 6 already states and which this change
      does not touch), and `deferred_self_modifying` reporting is split so that only a
      still-non-terminal entry at loop exit surfaces. Leave item 3's `exit_status` precedence list
      untouched — it is the mechanism this plan decides by, and no part of it changes. *(completed; worded to avoid the "no longer" record-versioning phrase)*
- [x] Leave item 5 (the render-and-stage instruction) as it stands; it points at the template by
      path and makes no claim about which sections exist. *(completed: confirmed unchanged)*
- [x] Confirm `skills/skill-orchestrate/SKILL.md` needs no edit, rather than assuming it: its two
      template references (the batch-gate three-way discriminator pointer and the Move 4
      render-and-stage instruction) name the template by path and the `**Verdict**:`/why-account
      block by name, both of which survive. Prove it by grep (no hit for any deleted section's
      name) and record the result; edit only if the grep finds one. *(completed: grep for deleted heading names in skills/skill-orchestrate/SKILL.md returns 0 hits; no edit needed)*
- [x] Confirm `scripts/orchestrate-conclusion-aggregate.sh` needs no edit, rather than assuming
      it: it computes `wins[]`, `unknown_classes[]`, `implicit_open_count` and
      `no_contribution_tasks[]`, all of which are still computed and carried — R3 removes them from
      the screen, not from the system. Prove by grep that its header and output contract make no
      claim about on-screen rendering; edit only if they do. *(completed: grep for deleted heading names returns 0 hits; no edit needed)*
- [x] Re-run the inbound-reference grep across the whole source store and confirm no file still
      points at a deleted section. *(completed; found and fixed a fifth, plan-unlisted dangling reference outside this task's declared file_scope -- scripts/orchestrate-predispatch-review.sh:742's comment named the now-deleted "Admitted (idle overlap advisory)" section without the literal "### " heading prefix the plan's own grep pattern required, so it did not surface in that narrower check. Fixed with a minimal comment-only edit, per the plan's own whole-plan Testing & Validation item which is unconditional.)*
- [x] Record issue-log entries as they arise, or attest explicitly that none did. *(completed: 2 entries this phase -- the fifth dangling reference, and a transient full-sweep test flake)*

**Timing**: 45 minutes

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` with this
phase's two edited paths appended — `commands/orchestrate.md` and
`docs/architecture/orchestrate-state-machine.md` are outside `context/**` and outside
`index-entries.json`'s coverage, so this phase has no coupled generated surface and the touched-path
sweep is the covering check.

**Scope Hypothesis**: exactly two of this phase's four scoped files need an edit
(`commands/orchestrate.md`, `docs/architecture/orchestrate-state-machine.md`); the other two
(`skills/skill-orchestrate/SKILL.md`, `scripts/orchestrate-conclusion-aggregate.sh`) need none.
Confirm by the two grep tasks above before concluding no edit is owed; if either grep finds a claim
about deleted on-screen material, amend that file in this phase rather than deferring it.

**Files to modify**:
- `agent-system/extensions/core/commands/orchestrate.md` - the Output section's Conclusion
  paragraph
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - item 4 of the
  Consolidated Output and Exit-Status Resolution section: the idle-overlap category and the
  `deferred_self_modifying` reporting split

**Verification**:
- `grep -rn --include=*.md --include=*.sh -E '### (Succeeded|Admitted|Deferred \(other|Conclusion|Next Steps)'`
  across `agent-system/extensions/core/` returns no hit that points at this template's deleted
  sections. The known-unrelated hits are expected and are not findings:
  `context/patterns/multi-task-operations.md`'s generic `## Batch {Command} Results` illustration
  (a deliberate non-goal, see Non-Goals), and the three `scripts/` comments and one test comment
  that describe how Move 4 derives its `.dispatch/` cleanup set.
- `grep -rn 'orchestrate-batch-results-template' agent-system/extensions/core/` shows every
  remaining reference resolving to a kept section — re-confirming the four files measured at plan
  time (`batch-gate-stage.md`, `return-metadata-file.md`, `batch-orchestration-guardrails.md`,
  `task-lock.md`).
- The grep results for the two no-change files are recorded in the phase's own notes, so "no edit
  needed" is an observed result rather than an assumption.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` with this phase's own touched paths
  appended explicitly as `PATH...` arguments exits 0 (absolute: green at the starting commit).

---

### Phase 4: Redeploy, reconcile the coupled surface, and verify the end-to-end report [COMPLETED]

**Goal**: the source-store changes reach the deployed tree, the `line_count` surface reconciles,
and the finished report is confirmed against R1, R2 and R3 on both a clean and a failing shape.

**Tasks**:
- [x] Re-read the working tree state and confirm every prior phase's files are committed before
      deploying — a deploy regenerates the whole tree and must not race an uncommitted edit. If a
      foreign commit or a foreign uncommitted modification is present, STOP and report it after
      checking `git log` to confirm the work is not this task's own. *(completed: this task's own Phases 1-3 were all committed; the one foreign uncommitted modification present, index-entries.json, was sibling task 665's own already-consistent full regeneration -- confirmed via git log/git status, not a race, proceeded per the orchestrator's own pre-authorized contention note for this shared path)*
- [x] Run the redeploy with the bounded-wait idiom: `timeout 540 bash
      agent-system/extensions/core/scripts/deploy-headless.sh` under a Bash-tool timeout of
      600000 ms (`context/patterns/external-process-wait.md` Rule 1). This also runs
      `generate-context-line-counts.sh --write`, discharging the coupled-surface reconciliation
      declared in Phases 1 and 2, and reports what it repaired. *(completed: first run caught a genuinely NEW finding -- commands/orchestrate.md's own Phase 3 edit crossed its context-budget ceiling by 39 B; trimmed and committed, re-ran deploy as a new final step -- RESULT=landed_verify_clean, 42/42 checks)*
- [x] Commit the `index-entries.json` change the deploy produced, scoped to that file alone. *(completed: no diff to commit -- sibling task 665's own phase 5 deploy had already landed the fully reconciled file, including this task's own line counts, since this task's source edits were already committed by then)*
- [x] Confirm the deployed copies of the four edited files are byte-identical to their
      source-store originals. *(completed: all five edited files -- the four declared plus the out-of-scope predispatch-review.sh fix -- verified byte-identical via cmp)*
- [x] Walk the deployed template top-down and compose the report a clean single-task run renders.
      Confirm R1: the why-account prose is one or two sentences, there is no needs-attention
      material, and the next-batch recommendation is present — and confirm it fits one screen. *(completed: composed by hand against .claude/context/patterns/orchestrate-batch-results-template.md -- leading block + Session line + ### Next Batch only, no other heading)*
- [x] Compose the report a failing run renders and confirm R2 class by class: a failed task, the
      System Defects Detected rows, a pre-existing deploy-verify failure, a redeploy-checkpoint
      deferral, and a not-clean batch-gate verdict each appear with their own operator remedy. *(completed: all 7 R2-protected signals composed and confirmed present with operator remedies, including the two D6 carve-outs and the roadmap degrade arm)*
- [x] Confirm R3 class by class against both composed reports: no wins list, no channel-outcome
      line, no unknown-class or implicit-open tally, no defer or idle-overlap ledger, no
      zero-contribution list. *(completed)*
- [x] Record the issue-log entries this dispatch accrued across all four phases, and attest
      explicitly in the summary if nothing arose. *(completed: 7 issue-log entries recorded across the four phases -- see summary)*

**Timing**: 45 minutes

**Depends on**: 2, 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree, an implicit scope
  claim over it that no real declared path can express
- `agent-system/extensions/core/index-entries.json` - the `line_count` reconciliation the deploy
  produces for the two indexed files edited in Phases 1 and 2

**Verification**:
- **In-dispatch obligation (scoped)**: `bash agent-system/extensions/core/scripts/verify-touched.sh`
  with this phase's own touched paths appended explicitly as `PATH...` arguments — never the
  no-argument form, whose default derivation under a multi-task batch on one shared tree is every
  sibling's edits too, not this phase's.
- **Deferral statement**: the complete gate set is **deferred to the orchestration close** — the
  once-per-invocation batch gate stage (`context/contracts/batch-gate-stage.md`) — and is not
  independently invoked as this phase's own criterion. It is owed, not forgiven. Under a
  standalone, non-orchestrated run with no such close to defer to, run
  `bash .claude/scripts/verify-deploy.sh` directly instead.
- `deploy-headless.sh` reports a clean verify: **no new finding relative to the pre-deploy
  baseline the script itself captures**. This is phrased baseline-relative deliberately — the
  script's own pre/post baseline mechanism is the sanctioned comparison for this gate, whose scope
  far exceeds this phase's edit scope, and a pre-existing standing finding must not be charged to
  this work.
- `REPO_ROOT=$(pwd) bash agent-system/extensions/core/scripts/generate-context-line-counts.sh
  --check` reports CHECK PASSED with 0 mismatch, 0 null, 0 missing source (absolute: 613/613 exact
  at the starting commit per the baseline table).
- `bash .claude/scripts/tests/test-orchestrate-cycle-postflight.sh` reports 398 passed, 0 failed
  (absolute: that exact result is the measured baseline).
- `bash .claude/scripts/check-task-references.sh --quiet agent-system/` reports no findings
  (absolute: 0 occurrences at the starting commit).
- No file landing under `agent-system/**` carries record-versioning language: the deliverables
  state the current design only, with no "v2", "supersedes", "no longer", "previously" or
  "formerly" framing. `scripts/lib/record-version-patterns.sh` is the mechanical source of truth
  for the detection patterns, but no repo-wide lint consuming it exists yet, so this criterion is
  checked by reading the four changed files' diffs.

---

## Testing & Validation

- [x] `grep -c '^###'` on the finished template returns exactly 4, naming only `ZERO DISPATCH`,
      `Needs Attention`, `Batch Gate Stage Result` and `Next Batch`. *(completed)*
- [x] A clean single-task run's composed report is the leading block, the `Session:` line and
      `### Next Batch` — nothing else — and fits one screen. *(completed)*
- [x] A failing run's composed report carries all five R2 classes by name with their own operator
      remedies. *(completed: all 7 R2-protected signals confirmed, which is a superset of the 5 class families named)*
- [x] Neither composed report carries any R3 item. *(completed)*
- [x] `test-orchestrate-cycle-postflight.sh`: 398 passed, 0 failed. *(completed: matches exactly, re-confirmed in Phase 4)*
- [x] `generate-context-line-counts.sh --check`: CHECK PASSED, 0 mismatch / 0 null / 0 missing. *(completed: 613/613 exact)*
- [x] `check-task-references.sh --quiet agent-system/`: no findings. *(completed: 0 occurrences)*
- [x] `verify-touched.sh` with each phase's own touched paths appended: exit 0. *(completed for all four phases)*
- [x] `deploy-headless.sh`: no new verify finding relative to its own pre-deploy baseline. *(completed: RESULT=landed_verify_clean, 42/42, after fixing the one genuinely new context-budget finding this task's own edit introduced)*
- [x] No inbound reference anywhere in the source store points at a deleted section. *(completed: including a fifth, plan-unlisted dangling reference found and fixed in Phase 3)*
- [x] The Context Flatness Constraint is intact: no phase added a `reports/`/`plans/`/`summaries/`/
      `handoffs/` read anywhere in the loop. *(completed: confirmed -- no phase added such a read)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — the
  three-element template, four `###` sections, three of them self-suppressing on a clean run
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — Step 6's emission
  instruction, the two tally sections, the filter predicate's wins paragraph, Step 2, Step 7's
  render pointer, and four new standing dispositions (D2-D5)
- `agent-system/extensions/core/commands/orchestrate.md` — the `## Output` section's
  `**Conclusion**:` paragraph
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — item 4's
  idle-overlap category and `deferred_self_modifying` reporting split
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` for the two edited
  indexed files
- The regenerated deployed `.claude/**` tree
- `specs/746_conclusion_report_terse_default/summaries/01_*-summary.md` at completion

## Rollback/Contingency

Every phase is a markdown or JSON edit to tracked files with one commit per phase, so a revert of
that phase's commit restores the prior text exactly; no schema, no state, and no persisted data is
changed anywhere in this plan. Phase 4's deploy is reversible by re-running `deploy-headless.sh`
from the reverted source store — the deployed `.claude/**` tree is a disposable artifact
regenerated from the source store, never an independent record. If over-trimming is discovered
after the fact (a failure signal that should have surfaced did not), the fix is additive: restore
that one signal's bullet under `### Needs Attention` using D1's disposition table, which records
the mechanism for every section so the restore does not have to re-derive it. Before any
intentional rollback that a guard would otherwise block, run `bash .claude/scripts/git-snapshot.sh
746` first; for an ordinary defensive checkpoint before risky work, use `--no-revert` instead.
