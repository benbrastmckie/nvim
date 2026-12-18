# Research Report: Task #903

- **Task**: 903 - Revise /meta, its skill and the meta-builder agent toward a smaller system and a smaller builder
- **Started**: 2026-12-18T11:42:36Z
- **Completed**: 2026-12-18T11:56:00Z
- **Effort**: one research dispatch; implementation estimated at four phases
- **Dependencies**: 902 (completed) - `context/standards/cause-first-response.md`
- **Sources/Inputs**:
  - The three builder files, `context/workflows/meta-interview.md`, and the contracts they cite, read in the source store (`agent-system/extensions/core/`)
  - `git log --grep='^meta: create'` joined to `specs/state.json` at each commit (the /meta creation corpus)
  - `specs/state.json`, `specs/archive/state.json`, `specs/events.jsonl` (through `conclusion-promotion-candidates.sh`)
  - A live run of `audit-task-proposals.sh` and `backlog-prompt-filter.sh` over three composed proposals
  - Task 902's summary and task 901's summary
- **Artifacts**: specs/903_meta_amend_before_create_smaller_builder/reports/01_meta-amend-smaller-builder.md
- **Standards**: report-format.md, status-markers.md, artifact-management.md, tasks.md
- **Landing Target**: document-or-manual-section - `agent-system/extensions/core/context/workflows/meta-interview.md` (Stages 3, 4.6, 4.8 and 5) plus the three builder files the task names

## Executive Summary

- **Four of the five builds do not land in the three files the task names.** The interview, the backlog check, the route estimate and the confirmation table all live in `context/workflows/meta-interview.md` (885 lines), which `skill-meta` reads and runs. The agent only writes state. The plan needs that file in scope, and the before/after figure should cover four files (2,751 lines), or the shrink can be met by displacement.
- **Amend-before-create and the creation-time route verdict are already plumbed.** The matcher runs at Stage 4.6, "Fold into existing" is an option at Stage 5, and `state-write.sh --route-verdict-creation` is wired end to end. What is missing is the default in each case, so items 1 and 4 are rule changes of a few lines each and need no new script.
- **The route estimate has never fired from /meta.** Of 13 tasks /meta filed since the estimate landed on 2026-12-07, 12 named their edit sites and none carried a creation-time verdict. The rule omits the field whenever a description asserts a fact about current code, and every agent-system description does.
- **Most description length is one restated rule.** 176 of the 217 descriptions /meta filed since 2026-10-01 open with the same "SOURCE STORE IS THE EDIT TARGET" paragraph (median 445 characters), restating a rule that auto-loads. Proposed ceiling: 3,000 characters.
- **The three files can drop from 1,866 lines to about 640 by deletion alone** (estimate). The largest single cut is 361 lines of graph-drawing pseudo-code and worked examples in the agent.
- **A dry run over three recent channel (b) proposals is reachable with the existing matcher.** A preview took 48 seconds and split as one amend, two create.

## Context & Scope

The task asks for five changes to `/meta` (amend before create, a removal statement, a description budget, a creation-set route verdict, a smaller builder) and a reported dry run. This round checked each claim in the description against the live tree, located where each change lands, measured the description corpus, and listed what a shrink may not delete.

Every figure below was measured in this session unless it carries a `CARRIED-UNVERIFIED` mark. Source-store and deployed copies of the four builder files are byte-identical (`cmp`), so line figures hold for both.

Out of scope, per the task: `commands/task.md` beyond what `/meta` delegates to (it delegates nothing), and the backlog itself.

## Findings

### Premise check

| Claim in the description | Measured | Holds |
|---|---|---|
| `agents/meta-builder-agent.md` is 1,227 lines | 1,227 lines, 53,737 bytes | yes |
| `skills/skill-meta/SKILL.md` is 355 | 355 lines, 16,694 bytes | yes |
| `commands/meta.md` is 284 | 284 lines, 9,750 bytes | yes |
| The creation standard is 813 | 813 lines | yes |
| Descriptions have a 4.4k median and reach 20k | See "Description corpus". 4,394 is the open backlog's median before task 901's pass [CARRIED-UNVERIFIED: specs/901_consolidate_open_backlog_one_pass/summaries/01_consolidate-open-backlog-summary.md, line 14]; that pass rewrote the store, so it cannot be re-measured. The live open backlog's median is 2,489. | in part |
| Nothing tests a proposal against what the open backlog already intends | False as stated. Stage 4.6 of the interview runs the backlog matcher over every proposal. What is missing is a default: a covered proposal is still created unless the operator picks "Fold into existing". | no |
| Nothing asks what a proposed change removes | True. No stage of the interview asks it, and no column shows it. | yes |
| Task 902 creates a simplicity standard | `context/standards/cause-first-response.md`, 67 lines, loaded on demand | yes |

### Where the builder's behaviour actually lives

| File | Lines | What it does at run time |
|---|---|---|
| `commands/meta.md` | 284 | Delegates to the skill. Allowed tool: `Skill` only. |
| `skills/skill-meta/SKILL.md` | 355 | Parses arguments, runs the interview inline, dispatches the agent, commits. |
| `context/workflows/meta-interview.md` | 885 | The interview itself: breakdown, consolidation, backlog check (4.6), landing target (4.7), route estimate (4.8), milestone (4.9), confirmation table and gate (5), and the prompt-mode mirror. |
| `agents/meta-builder-agent.md` | 1,227 | Receives confirmed answers, sorts, writes each task through `state-write.sh`, prints a summary. It asks nothing and derives nothing. |

The declared `file_scope` holds the first, second and fourth rows. Items 1 to 4 are interview changes and land in the third. Task 881 recorded the same gap against `/meta` (issue `iss_1797557127958_z5xNuS`).

`meta-builder-agent` has a second caller. `context/patterns/telemetry-meta-submode.md` dispatches it for `/telemetry --meta` with a `proposal_set` object that carries no `mode` and no `collected_answers`. The agent file refuses to create anything unless `collected_answers.confirmed` is true and has no branch for that shape. This is a reading of the two files and has not been executed; `--meta` has never completed a run in this repository [CARRIED-UNVERIFIED: specs/902_self_improvement_by_cause_removal_first/summaries/01_cause-removal-first-summary.md, "Follow-ups"].

### Item 1: amend before create

What exists:

- Stage 4.6 pipes every proposal through `scripts/audit-task-proposals.sh` and `scripts/backlog-prompt-filter.sh`. The verdicts `duplicate-of-open`, `subset-of-open`, `superset-of-open` and `narrow-open` each name the open task.
- Stage 5's confirmation question offers "Yes, create tasks" first and "Fold into existing" second. Folding is defined in `context/patterns/backlog-reconciliation.md`, "Fold Into Existing": a report artifact appended to the matched task for the first three verdicts, a printed `/revise` invocation for `superset-of-open`.
- That section's binding constraint reads "never a default or a silent action".
- `cause-first-response.md`, "Attaching", already states the rule the task wants: when an open task covers a cause, the surface records the instance against it and offers no new task. Task 902 applied it to `/telemetry --meta` by listing attach first and withholding "create" for a covered row.
- A sanctioned way to rewrite another task's description exists: the `state-write.sh` object-merge in `skills/skill-reviser/SKILL.md`, "For Description Update", which that file names as the route for a caller that cannot go through `/revise`.

What is missing: the default, and any place for a reason when the operator creates anyway.

### Item 2: what a task removes, and its net size

`cause-first-response.md` already carries both halves: the ladder (delete, simplify, replace with the harness's mechanism, then add) with "a response names the rung it stops at and says why each rung above it does not work", and the cost statement, which ends by naming what the response removes. `skills/skill-fix/SKILL.md` Step 4 applies it to task descriptions in one sentence. `/meta` cites neither.

Corpus check of the proposed rule: of the 217 descriptions /meta filed since 2026-10-01, 104 contain a removal or simplification verb at all (pattern `\b(remov|delet|retir|simplif|shrink|cut)`, case-insensitive). Word presence overstates a stated removal, so at least 113 state none.

Stage 4 of the interview asks the operator for an effort estimate per task. The agent's write call has no effort field, so the answer is shown once in the Stage 5 table and discarded.

### Item 3: description corpus and the proposed ceiling

Corpus: every `active_projects` entry added by a commit whose subject starts `meta: create`, read at that commit, so each length is the creation-time length. 221 commits, 578 entries (the subjects' own counts sum to 577 over the 208 subjects that parse).

| Window | n | p25 | Median | p75 | p90 | Max |
|---|---|---|---|---|---|---|
| All /meta-filed tasks | 578 | 1,410 | 3,897 | 6,536 | 8,923 | 26,618 |
| Since 2026-10-01 | 217 | 3,945 | 6,511 | 8,442 | 10,483 | 26,618 |
| December 2026 | 42 | 2,408 | 2,941 | 4,899 | 6,013 | 8,342 |
| Open backlog now (non-terminal, any creator) | 35 | 2,448 | 2,489 | 2,974 | 3,193 | 3,561 |

What the length is made of, since 2026-10-01 (n = 217):

- 176 open with a paragraph beginning "SOURCE STORE IS THE EDIT TARGET" (median 445 characters, longest 1,426). It restates `rules/source-store-deploy-boundary.md`, which is in every session's project instructions. No builder file contains the phrase; the paragraph is composed fresh each time from the command's and agent's source-store notes.
- 189 name at least one of the three auto-loading rule files (`source-store-deploy-boundary`, `no-task-references`, `no-record-versioning`).
- The matcher pays for this: `audit-task-proposals.sh` weights tokens by document frequency so that two tasks sharing only this paragraph do not score as duplicates, and its suite's Fixture G is that paragraph verbatim.

How three candidate ceilings sort the live corpus:

| Ceiling | Open backlog (35) at or under | December /meta (42) at or under | Since October /meta (217) at or under |
|---|---|---|---|
| 2,500 | 20 | 13 | 24 |
| 3,000 | 27 | 21 | 37 |
| 3,600 | 35 | 26 | 51 |

Two reference points: tasks 900 to 903, written to the what/why/out-of-scope/done-when shape the task describes, run 2,187 to 3,635 characters; the three proposals composed for the preview below, each one cause with a done-when, run 321 to 408.

No script holds a description-length value for tasks today (searched `scripts/`, `scripts/lib/`, `scripts/lint/` for a description length test or a `2500` literal; the only hit is an unrelated 100-character bound in `validate-state.sh`).

### Item 4: creation-set route verdict

What exists: Stage 4.8 derives a verdict, Stage 5 shows it in an Entry Route column, the agent forwards it, and `state-write.sh --route-verdict-creation` validates and records it. The decision rule is owned by `context/contracts/research-route-rubric.md`, "Creation-Time Estimate": if the description asserts a checkable fact about current code, record no field.

What happens:

- 13 tasks were filed through /meta between 2026-12-07 (the commit that added the estimate) and 2026-12-14 (the last `meta: create` commit). 12 had a non-empty `file_scope`. None had a `route_verdict` at its creation commit.
- 12 open tasks carry a creation-phase verdict today. All 12 were stamped between 08:17:59Z and 08:18:12Z on 2026-12-18, during task 901's pass, on tasks created earlier. Their rationales read "three measured defects with their fixes stated and the scripts named": edit sites named and facts stated, which is the rule item 4 asks for and the opposite of rule 1 in the rubric.
- Across both state files there are 94 research-round verdicts: 48 `phased_plan`, 44 `light_plan`, 2 `implement_direct`, no `needs_more_research`, no `divide`. Every one was accepted. Research has never yet routed a task anywhere a creation-set verdict could not.

The rubric's creation paragraph is embedded verbatim in `commands/task.md`, `skills/skill-spawn/SKILL.md`, the interview (twice) and the agent. No lint checks those copies (searched every file under `agent-system/extensions/core` for `Creation-Time Route Estimate`, then `scripts/` and `hooks/` for `entry-route estimate|three-member creation set|Canonical Creation-Facing`; the only script hit is a comment). The agent's copy sits inside its write loop and tells it to derive a verdict, three lines after telling it to derive nothing.

### Item 5: what can be deleted

All figures in the "after" column are estimates from reading, not measurements.

`agents/meta-builder-agent.md` (1,227 lines):

| Lines | Content | Disposition |
|---|---|---|
| 508-735 (228) | Python for drawing a linear or layered dependency graph and an execution order | Delete. Replace with a few lines: print the task table and the order. Visualization is an optional component of the creation standard. |
| 794-926 (133) | Three worked summary examples | Delete. |
| 68-119, 200-209 (62) | Context References, Mode-Context Matrix, Stage 2. They key context loading to interview stages the agent no longer runs. | Delete down to the files the agent reads. |
| 1004-1089 (86) | Three return JSON blocks. `SKILL.md` repeats all three. "User Cancelled" cannot occur here: cancelling happens in the skill before dispatch. | Keep one block here; delete the others. |
| 160-186 (27) | Evidence Issue Citations. Instructs "whichever stage populates the description", which is the caller. | Cut to the one sentence the agent acts on. |
| 248-338 (91) | Kahn's algorithm and dependency merging as pseudo-code | Cut to prose: foundational first, resolve indices to numbers as each task lands. |
| 371-396 (26) | The verbatim creation paragraph and its comments | Delete; the agent forwards the cell. |
| 1090-1180 (91) | Status updates, with "(Removed ...)" numbered stubs | Cut to the three script calls. |
| 54-67, 988-1003, 1181-1208 | Allowed Tools, Output Generation, Cleanup, Error Handling for an interview it does not run | Delete. |

Estimate: about 400 lines.

`skills/skill-meta/SKILL.md` (355): delete Trigger Conditions, the three Expected Return blocks (79 lines; keep only the cancel shape the skill itself returns), Return Validation and Propagation, and most of the prose around the Agent call. Estimate: about 170.

`commands/meta.md` (284): delete Reference Templates (46 lines of command, skill and agent scaffolds that a delegating command never uses), the Output templates (46), Modes Summary (35), Mode Detection (the skill does it), and the Standards Reference table. Shorten Target Resolution and the anti-bypass text to one statement each. Estimate: about 70.

Three-file total: 1,866 to about 640.

`context/workflows/meta-interview.md` (885): candidates are the prompt-mode steps 4.5 to 4.7 that repeat Stages 4.6 to 4.9 (52 lines), the Stage 5 column legends that restate four pattern files (49), the dependency-validation pseudo-code (39), the Stage 4 effort question (16), and the opening that describes the file as "relocated verbatim" from the agent's "former" stages. With the adds for items 1 to 4 (about 30 lines), a rough estimate is 885 to about 650.

Several passages in the agent and the interview narrate their own history ("now run in", "former", "relocated", "(Removed ...)"). `rules/no-record-versioning-in-deliverables.md` already forbids that wording; deleting it is a cut the repository's own rule asks for.

The agent commits (`meta: create {N} tasks`), and then the skill's postflight commits the same two paths again plus the first task's `.return-meta.json`. The agent's file says the second call "harmlessly finds nothing staged" and that removing either is out of its scope. One of the two can go; see Decisions.

### What a shrink must keep

Text that a suite or lint reads in these files, found with two patterns over `agent-system/`: file names (`meta-builder-agent|skill-meta|commands/meta\.md|meta-interview`, 65 files, every script hit read) and content tokens (`collected_answers|entry_route_cells|milestone_cells|backlog_audit_result|CreateTasks|DeliverSummary|ReviewAndConfirm|Fold into existing|meta: create|Anti-Bypass|validate-meta-write|Stage 4\.[5-9]` over `*.sh`, `*.jq`, `*.data`, `*.json`). The second pattern found no script hit beyond the first. Checks that scan every agent or skill by glob without naming these files are not listed and are covered only by running the lints after the edit.

| File | Must still hold | Read by |
|---|---|---|
| agent | The strings `Write any files outside` and `Call ... AskUserQuestion` | `test-orchestrate-conclusion-aggregate.sh` case (j) |
| agent | The no-task-references bullet; one JSON block whose `artifacts` entries have `type`, `path`, `summary`; a valid `model:`; no line instructing the agent to call `AskUserQuestion` | `lint-agent-contracts.sh` (Check C and the artifacts-template check), `test-askuserquestion-rehome.sh` |
| agent | Its entries in that lint's path lists (in scope for Check C; excluded from Checks E, J and P) and in one allow-list | `lint-agent-contracts.sh`; `lint-task-lookup-adoption.sh` (allow-listed for its inline `project_name` lookup; rerun if that lookup goes) |
| skill | `allowed-tools:` containing `AskUserQuestion` in the first 10 lines; the string `meta-interview.md` | `test-askuserquestion-rehome.sh` |
| skill | Exactly one `subagent_type:` line | `validate-context-budgets.sh` double-loading check |
| skill | A `Postflight Git Commit` line followed within 20 lines by `return-meta.json` | `test-lint-postflight-boundary.sh` case 5 |
| interview | Every `AskUserQuestion` option block in the house shape | `lint-option-rendering.sh` (fixed file list) |

Headings cited from other files, to keep or to co-edit: the skill's "Run the Interview (Pre-Delegation ...)" (`multi-task-creation-standard.md`, Component 7) and "Section 2" (`skills/skill-roadmap/SKILL.md`); the agent's "Stage 5: Return Structured JSON" (`return-metadata-file.md`) and "Evidence Issue Citations" (`telemetry-meta-submode.md`); the interview's Stage numbers 3.5, 4.5, 4.6 and 4.9 (`multi-task-creation-standard.md`, `topic-assignment-pattern.md`, `milestone-assignment-pattern.md`, `telemetry-meta-submode.md`).

### Dry-run preview

`/meta` has no dry-run mode, and an implementation dispatch cannot call `AskUserQuestion`. The non-interactive part of prompt mode (compose, audit, filter, derive cells, render the table, stop before confirmation) is enough to report what the task's completion bar asks for.

Preview over three channel (b) proposals from the latest recorded conclusion stage (session `sess_1797553079_1796cc`, 2026-12-18T05:34Z). A channel (b) event carries a class and citations but no description, so each proposal was composed from its cited issue entry. One foreground call, 48 seconds, exit 0.

| Event | Class | Composed length | Corroborated verdict | Today | Under item 1 |
|---|---|---|---|---|---|
| `evt_1797572064187_MkqiE7` | verification tooling | 321 | `subset-of-open` task 877 (shares `verify-touched.sh` and `tests/run-all.sh`) | create, fold on request | amend 877 |
| `evt_1797572064240_vQ2tOe` | tooling friction | 328 | `overlaps-open` task 818 (shares `audit-task-proposals.sh`) | create with an edge | create with an edge |
| `evt_1797572064437_qjUKnS` | plan defect | 408 | none (6 weak, 48 uncorroborated) | create | create |

This is a feasibility check with descriptions written by this dispatch. The task's own dry run must run the revised interview text and report its own lengths.

### Codebase Patterns

- A shared rule is stated once and cited by path; task 902 converted three surfaces to this for the cause-first standard and reported per-file before/after figures.
- Probes and replay drivers are kept under the task directory (`specs/902_.../probes/`).

### External Resources

None used. Every question was answerable from the repository.

### Generated/Derived Companion Surfaces

| Surface | Owning generator | Hand-authored region |
|---|---|---|
| `.claude/**` copies of every edited file | `scripts/deploy-headless.sh` | None; the whole tree is regenerated. |
| `line_count` for `workflows/meta-interview.md` (now 885) and any other edited context file, in `agent-system/extensions/core/index-entries.json` | `scripts/generate-context-line-counts.sh`, run from the deployed copy; `--check` verifies | Every other key of each entry (`summary`, `load_when`, `topics`) is hand-authored and survives. The source-store copy refuses to run and `--only` takes repo-root-relative paths [CARRIED-UNVERIFIED: specs/559_backlog_audit_duplicate_predicate_component7/issues.jsonl, entry iss_1797554277431_dqcZ2T]. |
| `.claude/CLAUDE.md` | The loader, from `merge-sources/claudemd.md` | Not affected unless the command table row for `/meta` changes. |

The three builder files are not context-index entries, so their line counts appear in no generated surface. No file hard-codes their current sizes (searched for `1,227`, `355 lines`, `284 lines`).

## Decisions

1. **Scope grows to the interview and two one-line contract edits.** `context/workflows/meta-interview.md` is where items 1 to 4 land. `context/patterns/backlog-reconciliation.md` needs its "never a default" clause reworded, and `context/contracts/research-route-rubric.md` needs one sentence if item 4 takes the form recommended below. All three are proposed as `file_scope` additions.
2. **Report four files, not three.** The completion bar names three files. The report should also give the interview's before and after, so a cut in the agent cannot be a move into the interview.
3. **No new script, flag, field or check for any of the five items.** Each has an existing carrier: the matcher and the Fold procedure (item 1), the standard's ladder and cost statement (item 2), one sentence in an existing standards file (item 3), the existing write flag (item 4). The dry run is produced by hand-executing the revised stage text, as task 902's replay was.
4. **Route verdict: `phased_plan`.** Several files, a real order (rules, then cuts, then redeploy and lints, then the dry run), one shared territory, so no division.

## Recommendations

1. **Amend by default (item 1).** In Stage 5 and prompt-mode Step 5, render a proposal whose corroborated verdict is `duplicate-of-open` or `subset-of-open` as "amend task N" and leave it out of the create set; render `superset-of-open` and `narrow-open` as "amend task N (widen)". List the amend option first, as `/telemetry --meta` now does. Cite `cause-first-response.md`, "Attaching", and name the carrier: the Fold procedure for the first pair, the description object-merge in `skill-reviser/SKILL.md` for a widening. To create anyway, the operator chooses Revise and gives the reason, which becomes the first sentence of the new description. Restrict a description rewrite to a matched task that is not mid-dispatch; otherwise fold as a report. Run against the three previewed proposals, this rule amends one and creates two.
2. **Removal and net size (item 2).** At the point the interview composes each description, require one line: what the change removes or simplifies, and the expected net lines. Cite the standard's ladder and cost statement for the form and for the case of a task that only adds. Show it in the Stage 5 table in place of the Effort column, and delete the Stage 4 effort question.
3. **Description budget (item 3).** State it once, in `context/standards/task-creation-standard.md` or at Stage 3 of the interview: what and why, the edit targets, the done-when, and measured facts that cannot be re-derived; no restatement of a rule that auto-loads. Ceiling: **3,000 characters**. Against the live corpus that passes 27 of 35 open tasks, 21 of 42 December /meta tasks and 37 of 217 since October. An amendment that would take a description past the ceiling goes in as a report artifact. Show each description's length in the Stage 5 table in place of the Language column, which is always `meta`. The stricter alternative is 2,500, task 901's target (20 of 35 open tasks pass); 3,600 is the value every open task meets today. Placing the budget in the standards file reaches the other creation paths, which filed roughly seven of every eight tasks since 2026-12-07 (13 of about 102 came through a `meta: create` commit).
4. **Route verdict when edit sites are named (item 4).** In Stage 4.8, record a creation-set verdict for every task whose `file_scope` names its edit sites, and leave the field off only for a task that names none. Keep this as `/meta`'s rule and add one sentence to the rubric's decision rule saying so, which leaves `/task` and `/spawn` unchanged. Run against the 13 tasks filed since 2026-12-07, this records a verdict on 12 where today's rule recorded none. Replace the verbatim paragraph copies in the interview's prompt mode and in the agent with a path citation.
5. **Shrink by deletion (item 5).** Apply the dispositions in the item 5 tables, keeping every row of "What a shrink must keep". Give the agent one input shape and state it once. Remove one of the two commits.
6. **Order.** Phase 1: the four rule changes in the interview and the two contract lines. Phase 2: the cuts in all four files. Phase 3: redeploy, regenerate the interview's line count, run `lint-agent-contracts.sh`, `lint-option-rendering.sh`, `lint-task-lookup-adoption.sh` and the five suites named above. Phase 4: the dry run and the before/after table.

## Risks & Mitigations

- **Skipping research lets a stale premise through.** "Stale premise" is a recurring cause (recorded in 25 runs by the promotion reader). Every dispatch file already carries a notice to re-derive the description's claims, and the planner still runs for `light_plan` and `phased_plan`. The operator can change the Entry Route cell through Revise. If this proves too loose, the rule is one sentence to narrow.
- **An amend rewrites a task someone is working on.** Limit description rewrites to tasks that are not mid-dispatch; fold as a report otherwise.
- **The matcher is slow on larger sets.** Three proposals took 48 seconds; 11 once ran past the Bash tool's default timeout [CARRIED-UNVERIFIED: specs/747_port_pipeline_and_translation_extension_design/issues.jsonl, entry iss_1797556620099_m0Vicj]. The dry run should pass an explicit timeout. Fixing the matcher is not this task's work.
- **A cut removes text a glob-scanning lint needs.** The pins table covers by-name readers only. Run the full lint set before the phase closes.
- **The second caller breaks.** Giving the agent one input shape makes the `--meta` mismatch visible. Either add the four lines to `telemetry-meta-submode.md` that make it pass `collected_answers`, or record the mismatch and leave it; the planner should choose and say which.
- **Line estimates are from reading.** The plan should set its bar as "materially fewer, figures reported", as the task does, and not promise 640.

## Context Extension Recommendations

None. This is a meta task.

## Appendix

### Proposals used in the preview

```json
[
 {"id":"audit_task_proposals_exceeds_default_bash_timeout","title":"Keep audit-task-proposals.sh inside the Bash tool's default timeout on a multi-proposal set","file_scope":["agent-system/extensions/core/scripts/audit-task-proposals.sh","agent-system/extensions/core/context/workflows/meta-interview.md"],"cites":"task 747, iss_1797556620099_m0Vicj"},
 {"id":"verify_touched_child_outlives_verdict_line","title":"verify-touched.sh's run-all.sh SELECT child stays alive after the verdict line","file_scope":["agent-system/extensions/core/scripts/verify-touched.sh","agent-system/extensions/core/scripts/tests/run-all.sh"],"cites":"task 749, iss_1797567953373_eRK5Bf"},
 {"id":"line_count_generator_refuses_from_source_store","title":"generate-context-line-counts.sh is unrunnable from the source store and rejects context-relative --only tokens","file_scope":["agent-system/extensions/core/scripts/generate-context-line-counts.sh"],"cites":"task 559, iss_1797554277431_dqcZ2T"}
]
```

Command shape: `timeout 500 bash .claude/scripts/audit-task-proposals.sh --proposals-file FILE`, then the `jq` join and `backlog-prompt-filter.sh` exactly as Stage 4.6 gives them.

### How the corpus was built

For each commit from `git log --grep='^meta: create'`, read `specs/state.json` at the commit and at its parent, keep the `active_projects` entries whose `project_number` is absent from the parent, and record the description's length, `file_scope` size and whether `route_verdict` is present. Task numbers have been reused across vault resets, so entries are keyed by commit, not by number.

### Other measurements

- Promotion reader, channel (b), live store: 483 cause groups, 148 actionable.
- Research-phase verdicts were counted from `route_verdict_history` in `specs/state.json` and `specs/archive/state.json`.
- Tasks created since 2026-12-07 were counted from each entry's `created` field (54 active, 48 archived).
