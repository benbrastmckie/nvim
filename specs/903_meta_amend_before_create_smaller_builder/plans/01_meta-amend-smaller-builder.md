# Implementation Plan: Task #903

- **Task**: 903 - Revise /meta, its skill and the meta-builder agent toward a smaller system and a smaller builder
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: Task 902 (completed) - `agent-system/extensions/core/context/standards/cause-first-response.md`
- **Research Inputs**: specs/903_meta_amend_before_create_smaller_builder/reports/01_meta-amend-smaller-builder.md
- **Artifacts**: plans/01_meta-amend-smaller-builder.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

`/meta` already runs a backlog matcher, offers a fold, and can record a creation-time route verdict, but none of the three is the default, nothing asks what a proposed change removes, and descriptions carry restated rules. This plan changes those defaults in the interview that `skill-meta` runs (`context/workflows/meta-interview.md`), states a description budget once, and then cuts the three builder files and the interview by deletion. It adds no script, flag, field or check. Done when a dry run over three recent channel (b) proposals is reported with each proposal's disposition and description length, and the three builder files total materially fewer lines with before and after figures reported.

All source paths below are under the source store `agent-system/extensions/core/`. Starting commit for every baseline in this plan: `e5cda95a6`.

### Research Integration

From `reports/01_meta-amend-smaller-builder.md`, each checked against the tree at `e5cda95a6` during planning:

- Items 1 to 4 land in `context/workflows/meta-interview.md` (885 lines), which the skill runs inline; the agent only writes confirmed answers. The four files are 1,227 (agent), 355 (skill), 284 (command) and 885 (interview) lines: re-measured with `wc -l`, all four hold.
- The matcher (Stage 4.6), the Fold procedure, `state-write.sh --route-verdict-creation` and the description object-merge in `skills/skill-reviser/SKILL.md` ("For Description Update") all exist; confirmed by reading each.
- Proposed ceiling: 3,000 characters, from the creation-time lengths of /meta-filed tasks. The corpus figures (578 entries, medians, pass counts per candidate ceiling) are CARRIED-UNVERIFIED from the report's "Item 3" tables; they justify the value and are not acceptance targets.
- The pins table ("What a shrink must keep") was spot-checked: the seven suites that read these files by name pass at `e5cda95a6` (52 seconds, source store).
- One finding is not adopted as written. The report groups `narrow-open` with `superset-of-open` as an amend. `context/patterns/backlog-reconciliation.md` defines `narrow-open` as a partial overlap whose action is narrowing the proposal, so it stays a create. See Decision D2.
- One recommendation is not adopted: removing one of the two commits. See Decision D6.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

Task 903 sits in milestone M8, "Delete what the agent system no longer needs" (`specs/ROADMAP.md`). Phase 2 is that milestone's work directly; Phase 1 makes `/meta` stop filing sibling tasks and start stating removals, which is what keeps the milestone's result from eroding.

## Goals & Non-Goals

**Goals**:
- A covered proposal amends the open task by default; creating it anyway takes a stated reason.
- Every proposed task states what it removes or simplifies and its expected net lines.
- A description budget with one ceiling, stated once and cited by path.
- A creation-set route verdict on every /meta-filed task whose `file_scope` names its edit sites.
- The three builder files at no more than half their starting 1,866 lines, with nothing moved into a new file.
- A reported dry run and a reported before/after table.

**Non-Goals**:
- `commands/task.md` and `skills/skill-spawn/SKILL.md`: their creation-time rule and their copies of the rubric paragraph are unchanged.
- The backlog itself (task 901), and the matcher's speed.
- Any new script, flag, state field, lint or suite. No existing suite or lint is edited.
- The commit made by the agent and the commit made by the skill's postflight (Decision D6).
- The context the index loads for `meta-builder-agent` (23,160 tokens against a 15,000 cap, measured by `validate-context-budgets.sh`). It is a different surface from the agent file's length.
- Deleting `context/meta/meta-guide.md`. It loads nowhere (`load_when` is empty) and restates the interview, so it is a deletion candidate, but six other files name it. Only the sentences this task makes false are corrected.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A cut removes text a suite or lint reads | H | M | Phase 2 checks each pin directly with `grep`, then runs the selector's suites from the source store; Phase 3 repeats after the redeploy |
| A cut removes text a glob-scanning lint needs (not in the by-name pins) | M | M | `lint-agent-contracts.sh`, `lint-option-rendering.sh` and `lint-task-lookup-adoption.sh` scan the source store and run in Phase 2 before the phase closes |
| An amend rewrites a task that is mid-dispatch | H | L | A description rewrite is limited to a matched task that is not mid-dispatch; otherwise the amendment goes in as a report artifact |
| Skipping research lets a stale premise through | M | M | The planner still runs for `light_plan` and `phased_plan`, every dispatch file carries the re-derivation notice, and the operator can change the Entry Route cell at Stage 5. The rule is one sentence to narrow |
| The matcher runs past the Bash tool's default timeout | L | M | The dry run passes `timeout 500` and a raised tool timeout; three proposals took 48 seconds in the research preview |
| Giving the agent one input shape breaks `/telemetry --meta` | M | L | Phase 2 changes that caller's payload in the same commit (Decision D5); the caller has never completed a run here, so there is no behaviour to regress |
| The half-size bar cannot hold without dropping behaviour | M | L | Stop that file's cuts, keep the behaviour, and report the phase partial with the obstruction named; the bar is not relaxed silently |

## Decisions

- **D1. Scope includes the interview and five companion files.** Items 1 to 4 are interview changes. Companions: `backlog-reconciliation.md` (its "never a default" clause), `research-route-rubric.md` (one sentence and one site list), `task-creation-standard.md` (the budget), `multi-task-creation-standard.md` (its Component 7 text and one compliance row), `meta-guide.md` (three sentences), `telemetry-meta-submode.md` (the payload), and `index-entries.json` (line counts and two summaries).
- **D2. Which verdicts amend.** A corroborated (full-row) `duplicate-of-open` or `subset-of-open` attaches to the open task. A corroborated `superset-of-open` widens the open task. `narrow-open`, `overlaps-open`, `covered-by-closed` and `genuinely-new` keep today's handling. Ground: the Verdict Vocabulary's own operator-action column and Pass 1's classification in `backlog-reconciliation.md`.
- **D3. The carrier for each amend.** Attach: the Fold procedure's report artifact on the matched task. Widen: the `state-write.sh` description object-merge that `skill-reviser/SKILL.md` names for a caller outside `/revise`. A widening that would take the description past the ceiling, or whose target is mid-dispatch, goes in as a report artifact instead. Rejected: printing a `/revise` invocation for the operator to run, which leaves the proposal unrecorded if they do not.
- **D4. One confirmation, three options.** The Stage 5 table renders each row's disposition. The first option applies the table as rendered, the second revises, the third cancels. The separate "Fold into existing" option goes: folding is what the first option does for a covered row. To create a covered proposal anyway, or to fold a `covered-by-closed` finding, the operator chooses Revise; a create-anyway reason becomes the first sentence of the new description. Rejected: keeping four options, which needs two confirmations to both amend and create in one batch.
- **D5. The agent takes one input shape, and both callers send it.** `telemetry-meta-submode.md` sends `proposal_set` with no `collected_answers`; the agent refuses anything without `collected_answers.confirmed: true`. The caller's payload changes to the agent's shape. Rejected: recording the mismatch and leaving it, which would state one input shape in the agent while knowingly keeping a caller it refuses.
- **D6. Both commits stay.** They are not duplicates: the agent's carries the batch message and the roadmap output path and serves both callers; the skill's picks up the first task's `.return-meta.json` and is pinned by `test-lint-postflight-boundary.sh` case 5. Removing either needs a pathspec change plus a caller or suite edit. Only the prose around them is cut. Recorded as a follow-up observation in the summary, not as a task.
- **D7. The ceiling lives in `task-creation-standard.md`.** One owner for the value; the interview cites it by path and does not repeat the figure, per rule 5 of `cause-first-response.md`. Placing it there also reaches the creation paths this task does not edit, as a stated standard with no enforcement.
- **D8. /meta's route rule is /meta's alone.** The rubric gains one sentence; `/task` and `/spawn` keep the existing rule and their verbatim paragraph.
- **D9. Three phases.** Rule changes come before the cuts because the cuts replace the interview's and the agent's copies of the rubric paragraph with a citation to the sentence Phase 1 writes, and reshape the Stage 5 legends around Phase 1's columns. The redeploy, the dry run and the report need every source edit landed.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: Amend by default, removal line, description budget, route verdict [COMPLETED]

**Goal**: The interview's rules match items 1 to 4, each citing its owning file, with the contract lines that would otherwise contradict them amended in the same phase.

**Tasks**:
- [x] In `context/standards/task-creation-standard.md`, add a short "Description Budget" section: a description holds what and why, the edit targets, the done-when, and measured facts that cannot be re-derived; a rule that auto-loads from `rules/` is never pasted in; the ceiling is 3,000 characters, with one sentence naming how it was chosen and how to re-derive the corpus (`git log --grep='^meta: create'` joined to `specs/state.json` at each commit); an amendment that would pass the ceiling is filed as a report artifact. *(completed)*
- [x] In the interview, at the point each task's description is finalized (Stage 3 and prompt-mode Step 3), require the budget by citing the standard's section, and require one closing line: what the change removes or simplifies and its expected net lines. A task that only adds says why no removal or simplification answers the same need. Cite `context/standards/cause-first-response.md` ("The Ladder", "The Cost Statement") for the form and restate none of it. *(completed)*
- [x] Delete Interview Stage 4's effort question and the "Total Estimated Effort" line. Do not renumber any other stage. *(completed: the whole Stage 4 section went with its one question, along with the effort-scaling text in Stage 3.5 that fed it; the Stage 3.5.4 skip target now reads Stage 4.5)*
- [x] Rewrite Stage 4.8 and prompt-mode Step 4.6: record a creation-set verdict for every task whose `file_scope` names its edit sites, chosen by the rubric's rule 2 cues; leave the field off only for a task that names none. Replace the embedded rubric paragraph in both places with this rule and a path citation. `needs_more_research` and `divide` stay refused at the write layer. *(completed)*
- [x] In `context/contracts/research-route-rubric.md`, add one sentence to the Creation-Time Estimate decision rule stating /meta's rule and that `/task` and `/spawn` keep rule 1, and remove `meta-interview.md` and `meta-builder-agent.md` from the Canonical Creation-Facing Paragraph's site list. The agent's own copy is deleted in Phase 2; nothing reads it meanwhile. *(completed)*
- [x] Rewrite Stage 5 and prompt-mode Step 5 per D2 to D4: the table shows a Length column in place of Language and a removal/net-lines column in place of Effort; a covered row renders "amend #N" or "amend #N (widen)" and is left out of the create set; the confirmation has the three options of D4; each amend names its carrier per D3 by citing `backlog-reconciliation.md` ("Fold Into Existing") and `skill-reviser/SKILL.md` ("For Description Update"), and cites `cause-first-response.md` ("Attaching") for the rule. State what commits an amend by citing the existing commit shape of whichever carrier ran; add no new one. A batch whose every row amends dispatches no agent. *(completed: disposition renders in the Backlog Check cell; the Fold section and the old handler name no commit, so both carriers cite skill-reviser Stage 9)*
- [x] In `context/patterns/backlog-reconciliation.md`, "Fold Into Existing": reword the "Never automatic" constraint so a creation surface may render the fold as the default disposition at its confirmation gate, still applied only on the operator's confirmation; let the `superset-of-open` branch be applied by a surface that names its own carrier. Leave "Foreground-only" and the Non-Goals as they are. *(completed: the section opening and the branching lead-in were reworded with the constraint, since both said the fold is only ever a separate option)*
- [x] In `docs/reference/standards/multi-task-creation-standard.md`, Component 7: add one statement that a surface may render an amend as the default disposition, and correct the statements that describe /meta's own gate. Leave the generic Confirmation Pattern for the other commands. In `context/meta/meta-guide.md`, correct the Stage 4 and Stage 5 descriptions and the confirmation row of its validation table. *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`. Read the `index-entries.json` `summary` of each of the five registered notes edited here (`task-creation-standard.md`, `research-route-rubric.md`, `backlog-reconciliation.md`, `meta-guide.md`, `meta-interview.md`) against its new content and rewrite any that the edit made incomplete; `task-creation-standard.md`'s names only the landing target and the gate, so it gains the budget. `agent-system/extensions/core/README.md` has no row for any of the five (checked with `grep` at plan time), so there is no README row to review. *(completed: 5 line counts regenerated; summaries of task-creation-standard.md and research-route-rubric.md extended; meta-interview.md summary left for Phase 2, which rewrites it)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: (1) Descriptions are finalized at Stage 3's `task_list[]` capture and prompt-mode Step 3; confirm by reading both before placing the budget and removal-line requirement, and place it wherever the text is actually fixed. (2) The existing "Fold into existing" branch already says what it commits; confirm by reading Stage 5's handler and the Fold section, and if it says nothing, cite the two carriers' own commit shapes. (3) "Mid-dispatch" has an existing reading in the repository (a status of `researching`, `planning` or `implementing`); confirm in `skill-reviser/SKILL.md` or `rules/state-management.md` and cite it, without writing a new predicate. (4) Statements about /meta's gate outside the files listed below: one plan-time `grep -rln` for "Fold into existing" and "Yes, create tasks" over `agent-system/` found `commands/review.md`, `commands/task.md`, `skills/skill-fix-it/SKILL.md`, `context/patterns/telemetry-meta-submode.md` and one cslib skill, each describing its own command's gate; re-run the grep and leave those five alone unless a hit describes /meta.

**Tier Justification**: Prose edits to context and reference files with no consuming script, covered by `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-askuserquestion-rehome.sh,test-audit-task-proposals.sh,test-backlog-prompt-filter.sh,test-check-stranded-research.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`, the suite selector's result for this phase's paths from one call over the whole set at plan time.

**Files to modify**:
- `agent-system/extensions/core/context/workflows/meta-interview.md` - Stages 3, 4, 4.8, 5 and prompt-mode Steps 3, 4.6, 5
- `agent-system/extensions/core/context/standards/task-creation-standard.md` - new Description Budget section
- `agent-system/extensions/core/context/contracts/research-route-rubric.md` - one sentence, one site list
- `agent-system/extensions/core/context/patterns/backlog-reconciliation.md` - Fold Into Existing: one constraint, one branch
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` - Component 7 statements about /meta's gate
- `agent-system/extensions/core/context/meta/meta-guide.md` - Stage 4, Stage 5 and validation-row sentences
- `agent-system/extensions/core/index-entries.json` - regenerated line counts; summaries reviewed and updated where overturned

**Verification**:
- Read-through of the diff: every hunk is prose; the ceiling figure appears in `task-creation-standard.md` and in no other file under `agent-system/extensions/core/` (`git grep -nE '3,?000 char' -- agent-system/extensions/core/` lists that one file; it lists none at `e5cda95a6`); no rule title from `cause-first-response.md` is restated.
- The suites in the Tier Justification, run from the source store. Baseline at `e5cda95a6` (measured at plan time): 12 pass and `test-check-stranded-research.sh` is skipped as not executable (tracked mode 100644; recorded in the issue log, outside this task's edits). Criterion: the same 12 PASS; the skip is baseline-unchanged. A suite that fails only on a deployed-versus-source comparison is recorded by name with its failing assertion and deferred to Phase 3, where it must pass; any other failure blocks the phase.
- `bash agent-system/extensions/core/scripts/lint/lint-option-rendering.sh` exits 0 with 0 violations (baseline: exit 0, 0 violations; it scans the source store).
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 after the `--write` (baseline: exit 0). The generator is not edited by this task and reads the source files, so the deployed copy gives a true read.
- `bash .claude/scripts/check-task-references.sh FILE` and `bash .claude/scripts/check-record-versioning.sh FILE` exit 0 for each edited file (baseline: exit 0 for each).
- Gate 3's deployed-versus-source comparison is deferred to Phase 3.

---

### Phase 2: Cut the builder files and the interview [COMPLETED]

**Goal**: The agent, the skill and the command hold what a dispatch needs at its point of use, the interview loses its repeated passages, and nothing is moved into a new file.

**Tasks**:
- [x] Record `wc -l` for the four files at phase start. *(completed: agent 1227, skill 355, command 284, interview 858)*
- [x] `agents/meta-builder-agent.md`: apply the dispositions in the report's "Item 5" table for this file. Delete the graph-drawing code and the three worked summary examples (print the task table and the order instead); delete Context References, the Mode-Context Matrix and Stage 2 down to the files the agent reads; keep one return JSON block; cut Evidence Issue Citations to the sentence the agent acts on, keeping the heading; turn the ordering and dependency-merge pseudo-code into prose; delete the embedded rubric paragraph (the agent forwards the cell); cut Status Updates to its script calls, keeping both topic calls, the TODO regeneration and the commit; delete Allowed Tools, Output Generation, Cleanup and the error handling for an interview it does not run. State the one input shape (`collected_answers`, already confirmed) once. *(completed: 1227 to 361 lines; the init-specs.sh call became one chained cd call because that script works on its CWD)*
- [x] `skills/skill-meta/SKILL.md`: delete Trigger Conditions, the Expected Return blocks other than the cancel shape the skill itself returns, Return Validation and Return Propagation, and the prose around the Agent call. Cut the commentary inside Postflight Git Commit, keeping the call. *(completed: 355 to 186 lines; Section 2 gained the stop for a batch whose every row amends)*
- [x] `commands/meta.md`: delete Reference Templates, the Output templates, Modes Summary, Mode Detection and the Standards Reference table. Shorten Target Resolution, the source-store note and the anti-bypass text to one statement each; the source-store statement cites `rules/source-store-deploy-boundary.md` and says a task description does not paste it. *(completed: 284 to 68 lines; the shell-versus-Lua default and the settings dependency stay, since only the command states them)*
- [x] `context/workflows/meta-interview.md`: reduce prompt-mode Steps 4.5 and 4.7 to what differs from Stages 4.6 and 4.9, keeping each step heading; cut each Stage 5 column legend to one line citing its owning file; turn the dependency-validation pseudo-code into prose; rewrite the opening to say what the file is and who runs it. *(completed: 858 to 748 lines)*
- [x] In all four files, delete wording that narrates the file's own history ("relocated", "former", "now run in", "(Removed ...)"). *(completed)*
- [x] `context/patterns/telemetry-meta-submode.md`, "Execution: Delegation Contract": change "What is passed" to the agent's input shape per D5: `collected_answers` with `confirmed: true` set after this sub-mode's own confirmation gate and `task_list` built from the confirmed proposals, with `evidence_issue_citations`, `backlog_audit_result` and `target_root` carried as today. *(completed: the payload also names a batch_topic, which the agent binds into every write, and the What comes back sentence lost its claim that the agent seeds file_scope)*
- [x] `docs/reference/standards/multi-task-creation-standard.md`, Current Compliance Status: make the Ordering and Visualization cells of the `/meta` row match the agent after the cut. *(completed: Visualization cell and the matching Reference Implementation row; the Ordering cell already matched)*
- [x] Keep, verbatim, every pin and every heading cited from another file (lists under Verification). If a cut would remove one, keep the pinned text and cut around it. *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write`, then `--check`. Rewrite `meta-interview.md`'s `index-entries.json` `summary`, which describes the file as relocated from the agent; read `telemetry-meta-submode.md`'s summary against the new payload and update it if the edit overturned it. No README row exists for either. *(completed: 2 line counts regenerated; both summaries rewritten)*
- [x] Record `wc -l` for the four files at phase end and `git diff --numstat` for the phase. *(completed: agent 362, skill 186, command 68 (three-file total 616 against 1866), interview 748; numstat since the Phase 1 close: +324 -1675 under agent-system)*

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: (1) The report estimates about 400 lines for the agent, 170 for the skill, 70 for the command and 650 for the interview after the cuts. These are CARRIED from `reports/01_meta-amend-smaller-builder.md` ("Item 5"), come from reading and are not targets; the acceptance figures are under Verification. (2) The line ranges in the report's table were located at `e5cda95a6`; Phase 1 moves the interview's, so find each passage by its heading, never by line number. (3) `skill-meta/SKILL.md` Section 1 carries the target-root resolution the command's Target Resolution section repeats; confirm by reading both before shortening the command's copy, and keep whatever only the command states. (4) `lint-task-lookup-adoption.sh` allow-lists the agent for an inline `project_name` lookup; if removing that lookup makes the lint report a stale entry, keep the lookup. No lint or suite file is edited. (5) The seven by-name pins are complete for suites and lints that name these files; checks that scan every agent or skill by glob are covered only by running them, which the Verification list does.

**Tier Justification**: Deletions in agent, skill, command and context prose plus one payload block, covered by `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-approve-structural.sh,test-askuserquestion-rehome.sh,test-conflict-predicate.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-four-tier-conflict.sh,test-gate-cache-lib.sh,test-generate-context-line-counts.sh,test-guard-git-push.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lint-agent-contracts-handoff-section.sh,test-lint-agent-contracts.sh,test-lint-branch-gated-sections.sh,test-lint-postflight-boundary.sh,test-lint-task-lookup-adoption.sh,test-lit-pipeline.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-aggregate.sh,test-orchestrate-conclusion-finalize.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-retract-blocked-phase.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-session-runtime-files.sh,test-skill-base-lifecycle.sh,test-stall-reprompt-wiring.sh,test-verify-deploy-context-budget.sh`, the suite selector's result for this phase's paths from one call over the whole set at plan time.

**Files to modify**:
- `agent-system/extensions/core/agents/meta-builder-agent.md` - cuts; one input shape
- `agent-system/extensions/core/skills/skill-meta/SKILL.md` - cuts
- `agent-system/extensions/core/commands/meta.md` - cuts
- `agent-system/extensions/core/context/workflows/meta-interview.md` - cuts; opening rewritten
- `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md` - delegation payload in the agent's input shape
- `agent-system/extensions/core/docs/reference/standards/multi-task-creation-standard.md` - `/meta` compliance row
- `agent-system/extensions/core/index-entries.json` - regenerated line counts; two summaries reviewed

**Verification**:
- Size: each of the three builder files is shorter than its starting figure (1,227, 355, 284); their total is at most 933, half of the starting 1,866; the interview is shorter than its starting 885 even with Phase 1's additions. All eight figures are recorded.
- Nothing moved: `git diff --diff-filter=A --name-only` over this phase's commits lists no path under `agent-system/`; `git diff --numstat` shows insertions outside the four files only in `telemetry-meta-submode.md`, `multi-task-creation-standard.md` and `index-entries.json`.
- Pins, each checked with `grep` on the source file. Agent: the strings `Write any files outside` and `AskUserQuestion` in its FORBIDDEN clauses as `test-orchestrate-conclusion-aggregate.sh` case (j) reads them; the no-task-references bullet; one JSON block whose `artifacts` entries carry `type`, `path`, `summary`; a valid `model:`; no line instructing the agent to call `AskUserQuestion`. Skill: `allowed-tools:` containing `AskUserQuestion` within the first 10 lines; the string `meta-interview.md`; exactly one `subagent_type:` line; a `Postflight Git Commit` line followed within 20 lines by `return-meta.json`; the `## MUST NOT (Postflight Boundary)` heading. Interview: every `AskUserQuestion` option block in the house shape.
- Cited headings still present, each by `grep -c`: the skill's "Run the Interview (Pre-Delegation" heading as its Section 2; the agent's "Stage 5: Return Structured JSON" and "Evidence Issue Citations"; the interview's Stages 3.5, 4.5, 4.6, 4.7, 4.8, 4.9 and prompt-mode Step 4.5.
- History narration, by a pattern the record-versioning lint does not use (it reports nothing on these files at `e5cda95a6`): `grep -nE 'relocat|former|now run in|\(Removed' ` over the four files prints nothing.
- The suites in the Tier Justification, run from the source store. Baseline at `e5cda95a6` (measured at plan time; the 43-suite union of both phases took 327 seconds): 39 of these 40 pass; `test-verify-deploy-context-budget.sh` fails its baseline-fixture case because verify-deploy gate 13 reports the deployed-tree orphan `tmp/mail-guard-audit.log`. Criterion: the other 39 PASS; that suite is baseline-unchanged with the same sole finding. A suite that fails only on a deployed-versus-source comparison is recorded by name with its failing assertion and deferred to Phase 3, where it must pass; any other failure blocks the phase.
- Source-store lints: `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` reports `Failed: 0` and no more than 12 warnings (baseline: 541 passed, 12 warnings, 0 failed); `lint-option-rendering.sh` and `lint-task-lookup-adoption.sh` exit 0 with 0 violations (baseline: both exit 0, 0 violations).
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0; `check-task-references.sh FILE` and `check-record-versioning.sh FILE` exit 0 for each edited file (baseline: exit 0 for each).
- `lint-postflight-boundary.sh` reads the deployed skills, and gate 3 compares deployed against source; both are deferred to Phase 3.

---

### Phase 3: Dry run, redeploy and report [COMPLETED]

**Goal**: The revised text is shown to decide three real proposals, the deployed tree carries the revision, and the summary reports the dry run and the before/after figures.

**Tasks**:
- [x] Compose three proposals from channel (b) events `evt_1797572064187_MkqiE7`, `evt_1797572064240_vQ2tOe` and `evt_1797572064437_qjUKnS` in `specs/events.jsonl` (session `sess_1797553079_1796cc`; all three confirmed present at plan time). A channel (b) event carries a class and citations and no description, so write each proposal's title, description and `file_scope` from its cited issue entry, following the revised Stage 3 text in the source-store interview, removal line included. Save them as `probes/dry-run-proposals.json`. *(completed: descriptions run 888 to 997 characters)*
- [x] Write `probes/dry-run.sh`, read-only apart from a scratch directory and its output file: run `timeout 500 bash .claude/scripts/audit-task-proposals.sh --proposals-file` over the proposals, then the `jq` join and `backlog-prompt-filter.sh` exactly as Stage 4.6 gives them, and write `probes/dry-run.json` with, per proposal, its description length in characters (`jq` `length`) and its corroborated verdict and matched task. Run it with the Bash tool's timeout raised to 600000. Both scripts are unedited by this task and equal their source copies (`cmp` at plan time), so the deployed copies give a true read. *(completed: audit exit 0 in 51 seconds; specs/state.json byte-identical before and after)*
- [x] Apply the revised Stages 4.8 and 5, read from the source-store interview, to each row by hand and record: amend (and which task, attach or widen) or create; the Entry Route cell; the sentence in the interview that decides each. Stop before the confirmation; write nothing to `specs/state.json`. *(completed: one amend (attach to task 877), two creates; entry route light_plan on all three)*
- [x] If a row cannot be decided from the text as written, fix the sentence in the interview, rerun `generate-context-line-counts.sh --write`, and repeat the row. Record the fix as a deviation. *(deviation: altered — every row was decidable, but row 1 was decided by verdict order; the Stage 5 sentence now names the first open-side duplicate, subset or superset verdict wherever it sits)*
- [x] Read `git diff -- .claude-extensions.json`, then run `timeout 540 bash .claude/scripts/deploy-headless.sh` with the Bash tool's timeout raised to 600000. Confirm with `cmp` that the deployed copy of every file edited in Phases 1 to 3 equals its source. *(completed: run twice, the second after a late agent edit; both exit 3 landed_verify_red on the baseline gate 13 orphan alone; cmp clean on all ten edited files)*
- [x] Run the post-redeploy checks listed under Verification. *(completed: verify-touched 75 pass, 1 skip, 2 baseline reds; gates 3 and 4 exit 0; lints green; context budgets at baseline)*
- [x] Write the implementation summary: the dry-run table (event, class, description length, verdict, disposition, entry route); the before/after line table for the three builder files, their total, and the interview, plus the net across every file the task touched from `git diff --numstat e5cda95a6..HEAD -- agent-system/`; the ceiling with the corpus evidence it rests on, marked as carried from the research; the decisions above; and four observations for the operator, none filed as a task: the two commits (D6), `meta-guide.md` loading nowhere, the non-executable `test-check-stranded-research.sh`, and the index context loaded for `meta-builder-agent`. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: (1) The research preview split the same three proposals as one amend (`subset-of-open` against task 877) and two creates (one `overlaps-open` against task 818, one with no corroborated match). That split is CARRIED from `reports/01_meta-amend-smaller-builder.md` ("Dry-run preview") and is not a target: the descriptions are rewritten here under the new budget and the open backlog moves (tasks 877 and 818 were both `not_started` at plan time). Report what the run shows. (2) The deploy's side-effect repair of `index-entries.json` is expected to change nothing, because Phases 1 and 2 regenerate line counts themselves; confirm with `git diff --stat` after the deploy. (3) The interview needs no change in this phase; `agent-system/extensions/core/context/workflows/meta-interview.md` is declared below only for the case where the dry run exposes a sentence that does not decide a row.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the deployed tree
- `.claude-extensions.json` - rewritten by the deploy
- `agent-system/extensions/core/index-entries.json` - only if the deploy's line-count repair or a dry-run fix changes it
- `agent-system/extensions/core/context/workflows/meta-interview.md` - only if the dry run exposes a sentence that does not decide a row
- `specs/903_meta_amend_before_create_smaller_builder/probes/dry-run-proposals.json` - new: the three composed proposals
- `specs/903_meta_amend_before_create_smaller_builder/probes/dry-run.sh` - new: matcher driver
- `specs/903_meta_amend_before_create_smaller_builder/probes/dry-run.json` - new: matcher output with lengths

**Verification**:
- The dry-run table has three rows, each with a length, a verdict, a disposition and the deciding sentence; `specs/state.json` is unchanged by the dry run (`git diff --stat -- specs/state.json` before and after the driver shows no change from it).
- `cmp` reports no difference between each edited source file and its deployed copy.
- `bash .claude/scripts/verify-touched.sh` with every path Phases 1 to 3 touched as explicit arguments. Baseline at `e5cda95a6` (measured at plan time): two suites it may select are red independently of this task, `test-verify-deploy-context-budget.sh` (gate 13 orphan `tmp/mail-guard-audit.log`) and `test-batch-admission-lib.sh` (case 21e; 140 passed, 1 failed). Criterion: every other selected suite PASSES, including any deferred by name from Phase 1 or 2; those two are baseline-unchanged with the same sole failing case each.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` exits 0 (baseline: exit 0).
- `bash .claude/scripts/lint/lint-postflight-boundary.sh` exits 0 with 0 violations (baseline: exit 0, 0 violations), and the three source-store lints of Phase 2 still report as they did there.
- `bash .claude/scripts/validate-context-budgets.sh`, read per check because it is not green at `e5cda95a6` (11 violations: nine agents over budget and one redundant double-loading entry, `standards/source-store-deploy-boundary-narrative.md`): no new violation, and the `meta-builder-agent` row is not above 23,160.
- The summary's line table gives before and after for each of the four files; the three-file total is at most 933.
- The complete gate set is owed once for this invocation and is deferred to the orchestration close; this phase does not run the full battery itself. In a standalone, non-orchestrated run, `bash .claude/scripts/verify-deploy.sh` is run here instead.

## Testing & Validation

- [x] DONE WHEN 1: a dry run over three recent channel (b) proposals is reported, showing which amend, which create, and each description's length (Phase 3). *(completed)*
- [x] DONE WHEN 2: the three builder files total at most 933 lines against a starting 1,866, each individually shorter, with before and after figures reported alongside the interview's (Phases 2 and 3). *(completed: 619 lines against 1,866)*
- [x] Items 1 to 4 each cite their owning file by path, and the ceiling figure appears in one file (Phase 1). *(completed)*
- [x] No file is added under `agent-system/` (Phase 2). *(completed)*
- [x] Every by-name pin and cited heading is present after the cuts (Phase 2). *(completed)*
- [x] Suites: Phase 1's 12 pass with the one skip unchanged; Phase 2's 39 pass with `test-verify-deploy-context-budget.sh` held at its measured baseline; `verify-touched.sh` after the redeploy with the two measured reds unchanged (Phase 3). *(completed)*
- [x] `check-task-references.sh` and `check-record-versioning.sh` exit 0 on every edited file; gates 3 and 4 pass after the redeploy; the complete gate set runs at the orchestration close. *(completed: the complete gate set is deferred to the orchestration close)*

## Artifacts & Outputs

- Revised rules: `context/workflows/meta-interview.md`, `context/standards/task-creation-standard.md`, `context/contracts/research-route-rubric.md`, `context/patterns/backlog-reconciliation.md`
- Cut: `agents/meta-builder-agent.md`, `skills/skill-meta/SKILL.md`, `commands/meta.md`, `context/workflows/meta-interview.md`
- Companions: `context/patterns/telemetry-meta-submode.md`, `docs/reference/standards/multi-task-creation-standard.md`, `context/meta/meta-guide.md`, `index-entries.json`
- `specs/903_meta_amend_before_create_smaller_builder/probes/dry-run-proposals.json`, `dry-run.sh`, `dry-run.json`
- `specs/903_meta_amend_before_create_smaller_builder/summaries/01_meta-amend-smaller-builder-summary.md`

## Rollback/Contingency

Every edit is to a tracked source-store file and lands in a per-sub-step commit, so a phase is undone with `git revert` of its commits, newest first, followed by `bash .claude/scripts/deploy-headless.sh`. Revert Phase 2 before Phase 1: the cut files cite sentences Phase 1 wrote. Reverting Phase 2 alone is safe and restores the longer builder files with the new rules intact. No task record or event changes shape, so nothing needs migrating in either direction. If uncommitted work must be discarded, follow the rollback rung in `.claude/context/contracts/recovery.md` for the snapshot-then-rollback invocation; do not take a reverting snapshot as a routine checkpoint.

If a file cannot reach its share of the half-size bar without dropping a pin or behaviour a caller relies on, stop that file's cuts, keep the behaviour, and report Phase 2 partial with the file and the obstruction named. If the amend default proves too eager in use, the rule narrows by removing `superset-of-open` from D2's list, which is one sentence in Stage 5.
