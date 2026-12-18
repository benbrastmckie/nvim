# Implementation Plan: Task #902

- **Task**: 902 - Make the self-improvement loop act on recurring causes and prefer removal to a new guard
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: 868 (completed) - the delivery-cause reader and `specs/telemetry/cause-dispositions.json`
- **Research Inputs**: specs/902_self_improvement_by_cause_removal_first/reports/01_cause-removal-first-research.md
- **Artifacts**: plans/01_cause-removal-first-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Every run's friction is already recorded twice (the issue ledger, and one event per channel (b)/(c) proposal), but nothing weighs the standing cost of the answer or asks whether the cause can be removed. This plan states the doctrine once in a new standard, puts the recurrence-and-severity gate in the one existing cross-run reader (`conclusion-promotion-candidates.sh`), and revises the conclusion stage, `/fix` and `/telemetry --meta` to cite that standard and read that gate, cutting each surface as it goes. Done means: the standard exists and is cited by path and never copied; a replay of the last ten recorded conclusion stages under the implemented gate is reported with proposals before and after; and the revised surfaces total fewer lines than at the starting commit, with both figures reported.

Starting commit for every baseline in this plan: `72ae3632e` (2026-12-18).

### Research Integration

Integrated from `reports/01_cause-removal-first-research.md`:

- The gate goes in the readers, not in the conclusion stage: the stage creates no work, and gating at write time would drop the run-keyed record recurrence is counted from.
- Threshold three, counted in distinct runs; major means `costly` or `blocking`; cause key is the delivery cause where task 868's reader assigns one, otherwise the canonical class.
- Steps 4b and 4c of the conclusion stage merge into one recording step; the per-proposal events stay, in the same shape.
- `/fix` gains a below-threshold outcome and turns `already_covered` into an attach; `--meta` renders only gated groups and stops offering a sibling task for a `duplicate-of-open` or `subset-of-open` verdict.

Premise re-validation (the dispatch's three flagged description lines), re-derived at plan time against `72ae3632e` and the live event store:

| Claim | Result at plan time |
|---|---|
| 102 runs, 913 channel (b), 289 channel (c) | Confirmed: `events-query.sh --event-type conclusion_proposal_recorded` returns 1,202 events, 913 and 289, 102 distinct `session_id` values, 2026-11-12 to 2026-12-18 |
| `conclusion-stage.md` is 711 lines | Confirmed by `wc -l`; 47,286 bytes |
| Store growth 1,075 to 1,902 files; lint scripts 16 to 106; implement median 13.5 to 50 minutes | Not re-derived here. CARRIED-UNVERIFIED from the research report's Premise Check, which confirmed the direction, found the baseline is July/August and not the 102-run window, and did not reproduce the lint figure of 106. No phase depends on these figures |
| "A new instance never becomes a sibling task" (rule 2) | A requirement, not a state claim; Phase 2 implements it for `/fix` and `--meta`. The builder-side amend belongs to task 903 |
| DONE WHEN bar | Carried into Testing & Validation unchanged |

Two findings the research did not have, both found by grep at plan time and both folded into Phase 2:

- Merging the two recording commits also changes `context/standards/postflight-tool-restrictions.md`'s Commit Surface table and `docs/architecture/orchestrate-state-machine.md`'s "Commit contract, four scopes" paragraph.
- The research says an attach row "must" carry `resolution: fixed_inline` for GATHER's filter to drop it. GATHER's filter keys on `tags.disposed_entry_ids` alone; `fixed_inline` is needed for a different reason, so that the attach row does not itself enter the aggregator as an open item (the Filter Predicate in `conclusion-stage.md`). Decision D5 settles the carrier.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided to this dispatch. `specs/ROADMAP.md` lists this task and task 903 as one batch (`/orchestrate 902, 903`), 903 blocked on this task; Phase 1 fixes the standard's path that 903 cites.

## Goals & Non-Goals

**Goals**:
- One standard, `agent-system/extensions/core/context/standards/cause-first-response.md`, holding the five rules, cited by path from every revised surface.
- One gate, as named values in `conclusion-promotion-candidates.sh`, read by `/fix` and `--meta`.
- One recording step and one recording commit per run in the conclusion stage, with the event shape unchanged.
- `/fix` and `--meta` attach a new instance to a cause's open task, answer the removal ladder, and state standing cost.
- Each of the six revised prose files ends shorter than it started; the five-file and six-file totals are reported before and after.
- A replay of the last ten recorded conclusion stages through the implemented reader, reported with proposals before and after.

**Non-Goals**:
- No change to `agents/meta-builder-agent.md` or `commands/task.md` (task 903).
- No change to `orchestrate-conclusion-aggregate.sh`, `issue-record.sh`, `events-append.sh`, `delivery-cause-report.sh`, `class-fold.jq` or `context/formats/issue-log.md`.
- No new script, lint, hook or suite file. The gate is a field in an existing reader; its tests are cases in that reader's existing suite.
- No rewrite of the conclusion stage's Steps 5, 6 and 7 beyond deleting text.
- No named-surface cause key (the research's third candidate); recorded as a later option.
- No attempt to make the operator run `/telemetry --meta`; the summary reports whether it has ever run.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A cut in `conclusion-stage.md` removes a rule the lead needs at run time | H | M | Cuts are limited to restated, unrendered or duplicated text (Phase 2 lists them); Steps 5 to 7 take deletions only; the four suites that read the file run after; the implementing run's own conclusion stage is the first live exercise and its result is reported |
| A heading cited from another file is renamed or removed | M | M | Headings with a citer stay verbatim (list in Phase 2); any heading removed is swept with `git grep -F` first |
| The merged recording step changes the event shape and breaks the reader, the replay or task 903 | H | L | The eight `detail` keys are fixed in Phase 2's verification against `events-format.md`'s row; the reader's suite and the replay both read real events |
| Class fragmentation makes a standing cause look new | M | H | Coverage at `/fix` and `--meta` is decided by the existing backlog matcher, not class equality; the replay states this as an upper-bound assumption |
| The gate hides a finding the operator wanted | M | L | Nothing is dropped from the store or the reader's output; `--meta` prints one count line for the groups it does not itemise |
| Suite selection for Phase 2 is wide (45 suites) and one of them is already red | L | H | Baseline measured at plan time (below); the red suite is held baseline-relative with its cause named |
| A source-store edit is "verified" against the stale deployed mirror | M | M | Phases 1 and 2 run suites from the source store by path; deployed-versus-source checks are deferred by name to Phase 3 |
| The revised text narrates its own revision | L | M | `check-record-versioning.sh` and `check-task-references.sh` run per edited file; all twelve existing files are clean at the starting commit |
| `.claude-extensions.json` is already modified in the working tree | L | H | Phase 3 declares it; the implementer reads `git diff` on it before the deploy and stages only the deploy's own change |

## Decisions

- **D1. Three phases, on two real edges.** The surfaces describe fields the reader must already emit (Phase 1 before Phase 2), and the replay and the deployed-versus-source checks need the redeploy (Phase 3 last). The conclusion-stage, `/fix` and `/telemetry` edits share no edge and share `index-entries.json`, so they are one phase with three committed sub-steps, not three phases.
- **D2. The merged step keeps the heading token `Step 4b`.** `### Step 4c` is deleted and nothing is renumbered, so every citation of Steps 5, 6 and 7 elsewhere stays valid.
- **D3. One recording commit, message `orchestrate conclusion: channel (b)/(c) proposals recorded`.** Keeping two commits was considered; it would leave the two companion documents untouched but keeps a per-run cost with no reader.
- **D4. Reader interface.** `--channel b|c|all` (default `b`, so a no-argument call returns what it returns today plus added fields) and an optional `--causes-json FILE` taking `delivery-cause-report.sh --format json`. Making both channels the default was rejected: it changes the meaning of the suite's channel-(b)-only case and of `--meta`'s existing call. Having the reader invoke the delivery-cause reader itself was rejected: that reader takes several seconds over the full ledger and must not become a hidden cost of every call.
- **D5. An attach is written with the existing disposal row.** `/fix` appends one `issue-record.sh` row to the originating task's log: `--severity none --resolution fixed_inline`, `what_happened` beginning "Attached via /fix to task N", `tags.disposed_entry_ids` plus `tags.attached_to_task`. `fixed_inline` is used because the Filter Predicate reads it as "generates no channel item", which is the behaviour wanted; the text and the tag say what happened. A new `resolution` value was rejected: it needs edits to `issue-record.sh`'s closed set, `issue-log.md`, the aggregator's filter and three suites, where an existing mechanism serves. The delivery-cause reader never derives a disposition from `resolution`, so no cause report is distorted.
- **D6. No recurrence gate on channel (a).** A channel (a) fix is a local, operator-approved change inside the run's own territory, not new standing work. It answers the ladder and states its cost; it is not held back for recurrence.
- **D7. The replay runs the implemented reader against truncated copies of the event store.** The research prototype restates the fold and the gate in Python; a replay through it would test the prototype. The prototype is kept as an independent cross-check and for the sensitivity table.
- **D8. Only the six delivery causes re-key a group.** A residue in task 868's taxonomy is by definition not a cause, so residue-landing proposals stay class-keyed. The prototype keyed some residues, which is one named reason its figures and the implemented replay's may differ.

Standing cost of this plan's own response, stated as rule 4 asks (estimates until Phase 3 measures them):

| | Adds | Removes |
|---|---|---|
| Lines | one standard, about 50, on demand; about 50 in the reader; about 120 of suite cases | about 480 across the five declared surfaces and about 80 from the `--meta` specification (research estimates) |
| Suites | none; cases in one existing suite | none |
| Per-run seconds | none in the per-run stage | one `git-commit-scoped.sh` call per run with both channels populated |
| Context loaded | nothing eager | the per-run read of `conclusion-stage.md`, 47,286 bytes at the starting commit |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |

Phases within the same wave can execute in parallel.

### Phase 1: The standard and the gate in the promotion reader [COMPLETED]

**Goal**: The doctrine exists at its final path, and the reader emits a per-group gate that Phase 2's prose can name.

**Tasks**:
- [x] Capture the reader's pre-edit output for the unchanged-output check: copy `specs/events.jsonl` to a scratch root and run the deployed reader against it (`REPO_ROOT=<scratch> bash .claude/scripts/conclusion-promotion-candidates.sh`); keep the scratch root for the comparison below. *(completed: 483 groups, 913 proposals; deployed and source reader were byte-identical at capture)*
- [x] Write `context/standards/cause-first-response.md`: the five rules from the task description; three definitions (cause key, recurrence and threshold, major), each pointing at the file that implements it (`scripts/lib/delivery-cause.jq`, `scripts/lib/class-fold.jq`, the named values in `scripts/conclusion-promotion-candidates.sh`, the severity scale in `context/formats/issue-log.md`); the ladder's four questions in order; the cost statement's four fields and "names what it removes"; the attach rule. No measured constant in the prose: the threshold is named, its value lives in the reader. No task number and no draft-history phrasing. *(completed: 67 lines)*
- [x] In `conclusion-promotion-candidates.sh`, add two named values at the top, `RECURRENCE_THRESHOLD` and `MAJOR_SEVERITIES`, with a comment stating the rule the threshold was chosen by (the lowest run count at which a further recurrence was more likely than not in the recorded history) and the command that re-derives it. The comment carries no measured figure. *(deviation: altered — the rule is worded as a share of at least 0.55, because "more likely than not" selects two by one cause under the implemented key; value kept at three)*
- [x] Add `--channel b|c|all` (default `b`) and optional `--causes-json FILE`. An unreadable or unparseable `--causes-json` file is an error exit, never a silent fall back to class keys. *(completed)*
- [x] Add four per-group fields: `cause_key`; `cause_source` (`delivery_cause` or `class`); `run_count` (distinct `session_id` values in which the cause key was recorded in any channel, whatever `--channel` selects); `actionable` (true when `severity_max` is in `MAJOR_SEVERITIES` or `run_count` reaches `RECURRENCE_THRESHOLD`). With `--causes-json`, a group whose cited entry ids land by majority in one of the six delivery causes takes that cause's id as its key and groups under it. No group is dropped under any flag; ranking is unchanged. Update the header's usage and field list. *(completed: majority read as more than half of an event's cited entries; grouping keyed on source and key together so a class can never collide with a cause id)*
- [x] Add suite cases to `test-conclusion-promotion-candidates.sh`: the threshold boundary (one run below is false, at the value is true, with the value read from the script and not written as a literal); a major single-run group is actionable; a minor single-run group is present and not actionable; `run_count` counts across channels; `--channel c` and `--channel all` select what they say while the existing channel-(b)-only case stays green unmodified; `--causes-json` re-keys a group whose citations land in a cause and leaves the others class-keyed; a malformed causes file exits non-zero. *(completed: seven cases, f to l; twelve pass)*
- [x] Add a hand-written `index-entries.json` entry for the standard (`summary`, `keywords`, `topics`, `load_when` naming `/fix`, `/telemetry` and `orchestrate`, `on_demand: true`), then run `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/standards/cause-first-response.md`. This plan does not edit that generator, so its deployed copy is current. *(completed)*
- [x] Commit each green sub-step (standard plus index entry; reader plus suite). *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: (1) The reader and `events-query.sh` both honour a `REPO_ROOT` pointing at a scratch directory holding `specs/events.jsonl`; confirm by reading the existing suite's fixture setup before relying on it here and in Phase 3. (2) Citation `entry_id` values in the events equal `causes[].evidence[].id` in the delivery-cause JSON; the research joined them this way (175 proposals landed in a cause) and the join is confirmed when the `--causes-json` case passes against a real excerpt. (3) No script consumes the reader's JSON today (plan-time grep found only its own suite, a structural mention in `test-delivery-cause-report.sh`, and prose); confirm with `git grep -l conclusion-promotion-candidates -- agent-system/extensions` before adding fields. (4) The field and flag names above are fixed so the suite and Phase 2's prose agree; a rename is a recorded deviation applied to both.

**Tier Justification**: Script-and-suite edit with no consuming script, covered by `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-conclusion-promotion-candidates.sh,test-context-reachability.sh,test-delivery-cause-report.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-manifest-scripts-sync.sh,test-roadmap-command-registration.sh`, the ten suites the selector returned for this phase's four paths in one call at plan time (the new standard maps to none), run from the source store because the deployed mirror predates the edit.

**Files to modify**:
- `agent-system/extensions/core/context/standards/cause-first-response.md` - new: the doctrine
- `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh` - named gate values, two flags, four fields
- `agent-system/extensions/core/scripts/tests/test-conclusion-promotion-candidates.sh` - new cases; existing cases unmodified
- `agent-system/extensions/core/index-entries.json` - new entry for the standard, with its generated `line_count`

**Verification**:
- The ten suites in the Tier Justification pass when run from the source store. Baseline at `72ae3632e`: all ten pass. A suite that fails only on a deployed-versus-source comparison is recorded by name with its failing assertion and deferred to Phase 3, where it must pass; any other failure blocks the phase.
- Unchanged-output check: against the scratch store captured in the first task, the edited source-store reader with no arguments, with the four added fields deleted from each group, is byte-identical to the deployed reader's output.
- `bash .claude/scripts/check-task-references.sh <path>` and `bash .claude/scripts/check-record-versioning.sh <path>` each exit 0 for the standard, the reader and the suite. Baseline at `72ae3632e`: exit 0 for the reader and the suite.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 (baseline: exits 0).
- Read-through: the standard states no measured figure and no threshold value, and each definition names its implementing file.
- Doc-lint (verify-deploy gate 3, a deployed-versus-source gate) is not asserted here; it is deferred to Phase 3.

---

### Phase 2: Revise the conclusion stage, /fix and /telemetry --meta [COMPLETED]

**Goal**: Every surface cites the standard by path, reads the gate from the reader, and comes out shorter.

**Tasks**:
- [x] Record `wc -l` and `wc -c` for the six prose files from `git show 72ae3632e:<path>` before editing. *(completed: 711/76/302/220/176/320 lines)*
- [x] Sub-step 2.1, conclusion stage. In `conclusion-stage.md`: merge Steps 4b and 4c into one `### Step 4b` recording step that loops over the classified channel (b) and (c) proposals with the channel as a variable, appends one event per proposal in the unchanged eight-key `detail` shape, and makes one commit of `specs/events.jsonl` (D2, D3); replace the two copies of the commit-durability paragraph with one pointer to `context/standards/orchestrator-runtime-files.md`. Have Step 2 and Step 4a cite the standard so each channel (a) item names the rung it stops at and its standing cost. Cut text that restates other files or describes unrendered data: the Overview's repeated invariants, the body of the Unknown-Class Tally and Coexistence Boundary sections (headings kept), the Implicit-Open Tally section, transcribed constants where a pointer serves, and draft-history phrasing. Steps 5, 6 and 7: deletions only. *(completed: 711 to 573 lines; the Implicit-Open Tally heading had no citer and its one sentence moved under the Unknown-Class Tally; Steps 5 to 7 took two deletions plus the one cross-reference the merge required)*
- [x] Same sub-step: rewrite case (k) of `test-orchestrate-conclusion-aggregate.sh` for the merged step, keeping every existing assertion (Step 4a names `--check-approval` with channel a only; the recording block names `events-append.sh` and no `--check-approval`) and adding that no `### Step 4c` heading remains. Update the `conclusion_proposal_recorded` row in `events-format.md`, the Commit Surface table in `postflight-tool-restrictions.md` (three invocations, one recording row), and the commit-contract paragraph in `orchestrate-state-machine.md`. Commit the sub-step. *(completed: 24 cases pass)*
- [x] Sub-step 2.2, `/fix`. In `skills/skill-fix/SKILL.md`: GATHER's raw events query is replaced by one reader call (`--channel all --causes-json`), giving one candidate per cause; SORT sends a candidate that is not `actionable` and has no local fix to `no_action` with the reason "recorded, below threshold", and REPORT prints those as one count line; `already_covered` writes the attach row of D5, with coverage decided by `audit-task-proposals.sh`; each `fix_now` and `task` item states its rung and standing cost by citing the standard; a deletion is argued from the check's own ledger record, confirmed under the existing confirm-first rule, and is never the remedy for the item being fixed, which reconciles it with the never-weaken rule. Replace the three rules that restate `source-store-deploy-boundary.md` and `pr-prohibition.md` with pointers, remove the reference to a research report, and leave no dangling rule number. In `commands/fix.md`, fold the five-step restatement into a pointer to the skill. Commit the sub-step. *(completed: SKILL.md 302 to 287, fix.md 76 to 50; an item the reader has no group for is treated as actionable)*
- [x] Sub-step 2.3, `/telemetry --meta`. In `telemetry-meta-submode.md`: Source 2 itemises `actionable` groups and prints one count line for the rest; Source 1 drops the reflection signal that has no producer and cites the standard's threshold in place of `convergence.md`'s counter; a `duplicate-of-open` or `subset-of-open` row defaults to attach, names the covering task, and is offered "Create as task" only when the operator asks; each synthesised description states what the change removes and its standing cost; the meta log counts attached rows. In `skills/skill-telemetry/SKILL.md`, delete the log schemas that the sub-mode files already hold; in `commands/telemetry.md`, delete the per-sub-mode restatements. Commit the sub-step. *(completed: 320 to 293, skill 176 to 112, command 220 to 158; the attach carrier is the existing Fold Into Existing procedure)*
- [x] Review each rewritten registered note's `index-entries.json` `summary` against its new content and rewrite it where the content has overturned it: `contracts/conclusion-stage.md` (its summary calls all three channels gated) and `patterns/telemetry-meta-submode.md` (its summary names reflection phrases and ranking by recurrence) are expected to change; `formats/events-format.md` and `standards/postflight-tool-restrictions.md` are read and a conclusion recorded for each. No extension `README.md` row exists for any of the four (plan-time grep of `core/README.md` and `core/context/README.md`). *(completed: two summaries rewritten; events-format.md and postflight-tool-restrictions.md summaries read and left, both still accurate)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write --only <the four indexed context files>` in the sub-step that edits each. *(completed: --only takes a comma-separated list)*

**Timing**: 4.5 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: (1) Headings cited from other files, to be kept verbatim: in `conclusion-stage.md`, "The Evidence Base", "The Citation Requirement", "The Unknown-Class Tally", "The Coexistence Boundary With the Skeleton-Plan Follow-Up Mechanism", "Relationship to the Approval Ledger", "The Executable Stage Body", and Steps 5, 6 and 7. This list came from one plan-time `grep -rlI` per heading over `agent-system/extensions`; before removing or renaming any heading in any of the six files, re-run `git grep -F "<heading text>" -- agent-system/extensions` and keep the heading if anything but the file itself matches. (2) Line targets are CARRIED estimates from the research report's recommendation 7, not measurements: about 500, 35, 230, 130 and 110 for the five declared files and about 240 for the `--meta` specification, against 711, 76, 302, 220, 176 and 320 measured at `72ae3632e`. The acceptance bar is "shorter than the starting count", not these targets. (3) The only suite that reads prose from the six files is `test-orchestrate-conclusion-aggregate.sh` (cases (j) and (k)); plan-time grep of `scripts/` and `hooks/` found no suite pinning text in the `/fix` or `/telemetry` files. Case (j) requires `conclusion-stage.md` to contain neither `creates TASKS` nor `collected_answers.confirmed`. (4) Excluded from this phase: any edit to `issue-log.md`, `batch-gate-stage.md`, `skill-orchestrate/SKILL.md`, the aggregator, or the builder; no task above requires one, because cited headings are kept.

**Tier Justification**: Prose edits plus one suite case, covered by `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-approve-structural.sh,test-askuserquestion-rehome.sh,test-conclusion-promotion-candidates.sh,test-conflict-predicate.sh,test-context-reachability.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-deploy-propagation.sh,test-double-loading-check.sh,test-engine-written-state-paths-lib.sh,test-force-phases.sh,test-four-tier-conflict.sh,test-gate-cache-lib.sh,test-generate-context-line-counts.sh,test-guard-git-push.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lint-branch-gated-sections.sh,test-lint-postflight-boundary.sh,test-lint-task-lookup-adoption.sh,test-lit-pipeline.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-conclusion-aggregate.sh,test-orchestrate-conclusion-backstop.sh,test-orchestrate-conclusion-finalize.sh,test-orchestrate-conclusion-roadmap.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-orchestrate-recap.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-suggest-next-batch.sh,test-phase-heading-patterns.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-routing-resolution.sh,test-session-runtime-files.sh,test-skill-base-lifecycle.sh,test-stall-reprompt-wiring.sh,test-verify-deploy-context-budget.sh`, the 45 suites the selector returned for this phase's eleven paths in one call at plan time (three of the paths map to none), run once from the source store after sub-step 2.3.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - merge Steps 4b and 4c, cite the standard, cut
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-aggregate.sh` - case (k) for the merged step
- `agent-system/extensions/core/context/formats/events-format.md` - the event row names the merged step
- `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` - Commit Surface table: one recording row
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - commit-contract paragraph
- `agent-system/extensions/core/commands/fix.md` - pointer in place of the five-step restatement
- `agent-system/extensions/core/skills/skill-fix/SKILL.md` - gate, attach, ladder and cost, rule pointers
- `agent-system/extensions/core/commands/telemetry.md` - remove per-sub-mode restatements
- `agent-system/extensions/core/skills/skill-telemetry/SKILL.md` - remove duplicated log schemas
- `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md` - gated Source 2, attach default, cost statement
- `agent-system/extensions/core/index-entries.json` - `line_count` for four context files; `summary` review for the same four

**Verification**:
- Suites, run from the source store with the command in the Tier Justification. Baseline at `72ae3632e` (measured at plan time, 388 seconds wall-clock): 44 of these 45 pass; `test-verify-deploy-context-budget.sh` fails one of its fifteen cases because verify-deploy gate 13 reports the deployed-tree orphan `tmp/mail-guard-audit.log`. Criterion: the other 44 PASS; `test-verify-deploy-context-budget.sh` is baseline-unchanged at that one failing case, or passes. A different failing case in it, or any other failing suite, blocks the phase, with the same deployed-versus-source deferral rule as Phase 1.
- Each of the six prose files has fewer lines than at `72ae3632e`; the before and after `wc -l` and `wc -c` figures are recorded for Phase 3's report.
- `git grep -l 'context/standards/cause-first-response.md' -- agent-system/extensions/core` lists all six prose files.
- Cited, not copied: take each rule's title line from the standard and run `git grep -F` for it over `agent-system/extensions`; only the standard matches.
- The merged step's `jq` object has exactly the keys `channel`, `class`, `citations`, `citations_remainder`, `severity_max`, `suggested_channel_hints`, `orchestrator_channel`, `override_rationale`, matching `events-format.md`'s row.
- `git grep -n 'Step 4c' -- agent-system/extensions/core` returns only `scripts/state-write.sh`'s unrelated comment.
- No `Rule N` reference in `skill-fix/SKILL.md` names a rule that no longer exists; every flag and field the three surfaces name exists in the Phase 1 reader (`--channel`, `--causes-json`, `actionable`, `run_count`, `cause_key`).
- `check-task-references.sh <path>` and `check-record-versioning.sh <path>` each exit 0 for all eleven edited files other than `index-entries.json`. Baseline at `72ae3632e`: exit 0 for every one.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 (baseline: exits 0).
- Doc-lint (verify-deploy gate 3) is deferred to Phase 3.

---

### Phase 3: Redeploy, replay the last ten conclusion stages, and report [COMPLETED WITH EXCLUSIONS]

**Goal**: The deployed tree carries the revision, and the completion bar's three reports exist with measured figures.

**Tasks**:
- [x] Read `git diff -- .claude-extensions.json` before deploying, so the deploy's own change can be told apart from the modification already present. Run `bash .claude/scripts/deploy-headless.sh`, then confirm with `cmp` that the deployed copy of each file edited in Phases 1 and 2 equals its source. *(completed: the earlier modification was a redeploy's reformat and ten loaded_at timestamps; thirteen edited files equal their deployed copies; the deploy's fast gates fail only on gate 13's orphan tmp/mail-guard-audit.log, the starting-commit red)*
- [x] Write `probes/replay-implemented.sh` (read-only apart from its scratch directory and its output file): order the recorded runs by first event; produce the delivery-cause JSON once; for the run before the last ten and for each of the last ten, build a scratch root whose `specs/events.jsonl` holds every event up to and including that run and call the deployed reader with `--channel all --causes-json`. For each of the last ten runs report: proposals recorded (channel (b), channel (c), total) and, per cause recorded in that run, whether it is a new actionable cause (actionable now, not in the previous snapshot, and no non-terminal answering task in the delivery-cause JSON), attached (actionable now and already actionable or already answered), or recorded only. *(deviation: altered — each scratch root carries a copy of the deployed reader and its dependencies, because events-query.sh ignores REPO_ROOT)*
- [x] Run it and save the output as `probes/replay-implemented.json`. Run the research prototype over the same window with the reader's threshold and both readings of major as an independent cross-check, and explain any difference between the two tables. *(completed: 149 proposals, 23 new actionable causes, 59 attached, 57 recorded only; the prototype gives 20, 60, 57 and the three-cause difference is the reader's more-than-half citation rule)*
- [x] Run the deployed reader once over the live store with both flags and record how many groups are actionable and how many are below the gate. `/telemetry --meta` is user-invoked and interactive, so it is not run here; report plainly whether `specs/telemetry/meta-log.json` exists. *(completed: 549 groups, 174 actionable, 375 below the gate; specs/telemetry/meta-log.json does not exist)*
- [x] Write the implementation summary with: the replay table and its assumptions (a standing record never closes; class-level keys under-merge, so "new" is an upper bound; the last-ten window is the one at replay time, named by its first-event timestamps); the line and byte table for the five declared files, the six with the `--meta` specification, and the net including the new standard; this task's own standing cost measured against the Decisions table; the standard's path for task 903; and what the run's own conclusion stage did under the merged step, if it has run by then. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Scope Hypothesis**: (1) The research's replay figures (149 proposals in the last ten runs; 20 new, 60 attached, 57 recorded only) are CARRIED from `reports/01_cause-removal-first-research.md` and are not targets: the window moves with every run recorded since, and D7 and D8 change the method. The implementer reports what the implemented reader returns. (2) The deploy's side-effect repair of `index-entries.json` is expected to be a no-op because Phases 1 and 2 regenerate line counts themselves; confirm with `git diff --stat` after the deploy. (3) The prototype is edited only if its restated alias table has fallen behind `class-fold.jq`'s; confirm by comparing the two tables before the cross-check.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the deployed tree
- `.claude-extensions.json` - rewritten by the deploy
- `agent-system/extensions/core/index-entries.json` - only if the deploy's line-count repair changes it
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-implemented.sh` - new: replay driver
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-implemented.json` - new: replay output
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-prototype.py` - only if its alias table needs syncing

**Verification**:
- `cmp` reports no difference between each edited source file and its deployed copy.
- `bash .claude/scripts/verify-touched.sh <every path Phases 1 to 3 touched>` reports green, with any suite deferred from Phase 1 or 2 by name now passing.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim` passes. Baseline at `72ae3632e`: PASS, 3 checks, 0 failures.
- The replay output names its ten runs and, for each, the before and after counts; the before totals equal a direct count of that run's events from `events-query.sh`.
- The summary reports both line totals with both figures, and each is lower than its starting figure (1,485 for the five declared files, 1,805 with the `--meta` specification).
- The complete gate set is owed once for this invocation and is deferred to the orchestration close; this phase does not run the full battery itself. In a standalone, non-orchestrated run, `bash .claude/scripts/verify-deploy.sh` is run here instead.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| `verify-touched.sh` "reports green", for `test-batch-admission-lib.sh` case (21e) | The case is red independently of this task: its subject, `scripts/lib/batch-admission-lib.sh`, and the suite itself are outside this task's edits, and the suite was not in either phase's selected set. Nothing this task could change would turn it green. | `Results: 140 passed, 1 failed` with `count_1=1628 count_10=1814` in the Phase 3 run and in two reruns of the suite alone (1648/1779, 1614/1680); `git log` shows the suite and its library last changed on 2026-12-06; three other tasks' `issues.jsonl` rows record the same case red on 2026-12-18 at 01:41, 04:41 and 10:41 |
| `verify-touched.sh` "reports green", for `test-verify-deploy-context-budget.sh`'s baseline-fixture case | The case fails on verify-deploy gate 13's deployed-tree orphan `tmp/mail-guard-audit.log`, the red this plan measured at `72ae3632e` and held baseline-relative in Phase 2. This task neither wrote nor may remove that file. | `14 passed, 1 failed`, sole finding `FINDING gate13 orphan file: tmp/mail-guard-audit.log`; the gate 3 and gate 5 drift findings present before the redeploy are gone after it |

Every other selected suite passes after the redeploy (78 of 80, then 102 of 102 in the owed fallback set), including the two deferred by name from Phase 2 (`test-conclusion-promotion-candidates.sh` under default subject resolution, `test-deploy-propagation.sh`). Gates 3 and 4 pass. The complete gate set is deferred to the batch stage and was not run here.


## Testing & Validation

- [x] DONE WHEN 1: a replay of the last ten recorded conclusion stages under the implemented gate is reported, with proposals before and after (Phase 3).
- [x] DONE WHEN 2: `context/standards/cause-first-response.md` exists, is cited by path from all six revised files, and none of its rule titles appears anywhere else (Phase 2).
- [x] DONE WHEN 3: the five-file total is below 1,485 lines and the six-file total below 1,805, both figures reported before and after, with each file individually shorter (Phases 2 and 3).
- [x] The reader's no-argument output is unchanged apart from added fields (Phase 1).
- [x] The `conclusion_proposal_recorded` event shape is unchanged (Phase 2).
- [x] Suites: Phase 1's ten pass; Phase 2's 45 pass with `test-verify-deploy-context-budget.sh` held at its measured baseline; `verify-touched.sh` green after the redeploy (Phase 3). *(deviation: altered — `verify-touched.sh` exits 1 on two suites that were red before this task and are outside its edits; see Phase 3's Reasoned Exclusions)*
- [x] `check-task-references.sh` and `check-record-versioning.sh` exit 0 on every edited file.
- [x] Gates 3 and 4 pass after the redeploy; the complete gate set runs at the orchestration close. *(completed: gates 3 and 4 pass; the complete set is deferred to the batch stage)*

## Artifacts & Outputs

- `agent-system/extensions/core/context/standards/cause-first-response.md` (new)
- Revised: `context/contracts/conclusion-stage.md`, `commands/fix.md`, `skills/skill-fix/SKILL.md`, `commands/telemetry.md`, `skills/skill-telemetry/SKILL.md`, `context/patterns/telemetry-meta-submode.md`
- Revised reader and suite: `scripts/conclusion-promotion-candidates.sh`, `scripts/tests/test-conclusion-promotion-candidates.sh`
- Companions: `scripts/tests/test-orchestrate-conclusion-aggregate.sh`, `context/formats/events-format.md`, `context/standards/postflight-tool-restrictions.md`, `docs/architecture/orchestrate-state-machine.md`, `index-entries.json`
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-implemented.sh` and `replay-implemented.json`
- `specs/902_self_improvement_by_cause_removal_first/summaries/01_cause-removal-first-summary.md`

## Rollback/Contingency

Every edit is to a tracked source-store file and lands in a per-sub-step commit, so a phase is undone with `git revert` of its commits followed by `bash .claude/scripts/deploy-headless.sh`. Reverting Phase 2 alone is safe: the Phase 1 reader's added fields are ignored by the starting-commit prose. Reverting Phase 1 requires reverting Phase 2 first. Recorded events need no migration in either direction, because the event shape does not change. If uncommitted work must be discarded, follow the rollback rung in `.claude/context/contracts/recovery.md` for the snapshot-then-rollback invocation; do not take a reverting snapshot as a routine checkpoint.

If a file cannot be made shorter without dropping behaviour the lead or the operator relies on, stop that file's cuts, keep the behaviour, and record the file by name with the reason as a Reasoned Exclusion against Phase 2's per-file criterion. The total-lines bar is not excludable: if it cannot hold, the phase is reported partial rather than closed.
