# Implementation Summary: Task #902

- **Task**: 902 - Make the self-improvement loop act on recurring causes and prefer removal to a new guard
- **Status**: [COMPLETED]
- **Started**: 2026-12-18T11:00:30Z
- **Completed**: 2026-12-18T11:41:00Z
- **Effort**: about 40 minutes of dispatch wall-clock, three phases
- **Dependencies**: 868 (completed) - the delivery-cause reader and `specs/telemetry/cause-dispositions.json`
- **Artifacts**: plans/01_cause-removal-first-plan.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The doctrine now exists once, at `agent-system/extensions/core/context/standards/cause-first-response.md`, and the conclusion stage, `/fix` and `/telemetry --meta` cite it by path. The recurrence-and-severity gate is one boolean, `actionable`, emitted per cause by the existing promotion reader, and both user-invoked readers act on it. All three completion bars are met: the replay is reported below, the standard is cited and not copied, and the revised surfaces are shorter (1,485 to 1,180 lines for the five declared files; 1,805 to 1,473 with the `--meta` specification).

Phase 3 closed as `[COMPLETED WITH EXCLUSIONS]`: `verify-touched.sh` exits 1 on two suites that were red before this task and whose subjects it did not touch. The record is in the plan's Phase 3.

## Replay of the Last Ten Conclusion Stages

Run through the deployed reader (`probes/replay-implemented.sh`, output in `probes/replay-implemented.json`) against truncated copies of the event store, at threshold 3 with major read as `costly` or `blocking`. "Before" is what each run recorded. "After" is how those proposals sort under the gate. Bracketed figures are proposals.

| Run (first event, UTC) | Before (b) | Before (c) | Before | Causes | New actionable | Attached | Recorded only |
|---|---|---|---|---|---|---|---|
| 2026-12-14T22:37 | 5 | 3 | 8 | 8 | 0 | 7 (7) | 1 (1) |
| 2026-12-15T01:18 | 7 | 1 | 8 | 8 | 3 | 3 (3) | 2 (2) |
| 2026-12-15T01:39 | 9 | 1 | 10 | 10 | 2 | 8 (8) | 0 (0) |
| 2026-12-15T03:53 | 7 | 1 | 8 | 8 | 0 | 4 (4) | 4 (4) |
| 2026-12-15T04:41 | 3 | 0 | 3 | 3 | 0 | 2 (2) | 1 (1) |
| 2026-12-15T14:48 | 5 | 4 | 9 | 9 | 2 | 0 (0) | 7 (7) |
| 2026-12-16T09:23 | 30 | 7 | 37 | 33 | 6 | 12 (16) | 15 (15) |
| 2026-12-17T07:03 | 18 | 7 | 25 | 25 | 6 | 9 (9) | 10 (10) |
| 2026-12-17T20:22 | 3 | 2 | 5 | 5 | 0 | 2 (2) | 3 (3) |
| 2026-12-18T05:34 | 28 | 8 | 36 | 30 | 4 | 12 (18) | 14 (14) |
| **Total** | **115** | **34** | **149** | **139** | **23** | **59 (69)** | **57 (57)** |

149 recorded proposals become 23 candidates for new standing work, 2.3 per run against 14.9 recorded. 69 proposals attach to a cause that already has a record, and 57 stay recorded only. Each run's before total equals a direct count of its events from `events-query.sh`.

Assumptions:

- A standing record never closes. A cause that was actionable in an earlier snapshot is treated as a record to attach to.
- Class-level keys under-merge, so 23 is an upper bound. Of the 23, 16 pass on severity alone (14 seen in one run, 2 in two) and 7 on reaching the threshold; several of the 16 are fresh spellings of standing causes (`stale plan`, `stale reference`, `stale task description premise already closed by earlier work`). `/fix` and `--meta` decide coverage with the backlog matcher, not class equality, and should attach most of these.
- Answering-task status is read as it stands now, not as it stood when each run ended.
- The window is the last ten of 102 recorded runs at replay time. No conclusion stage has been recorded since the research report, so the window is the same one it used.

Cross-check against the research prototype (`probes/replay-prototype.py`, unchanged; its alias table still equals `class-fold.jq`'s) over the same window: 20 new, 60 attached, 57 recorded only. The three-cause difference is fully explained. In three runs one proposal cited a delivery cause in a minority of its citations (1 of 4, 1 of 2, 1 of 2). The prototype keyed each to that cause and attached it; the reader requires more than half of a proposal's citations to land in a cause, so the three stay class-keyed and count as new. With major read as `blocking` alone the prototype gives 11 new, 49 attached, 77 recorded only.

Live store through the deployed reader with both flags: 549 cause groups, 174 actionable, 375 below the gate. Three groups are keyed by a delivery cause (territory contention 94 proposals in 47 runs, declaration drift 62 in 54, immutability deadlock 1).

`/telemetry --meta` is user-invoked and interactive and was not run. `specs/telemetry/meta-log.json` does not exist, so `--meta` has still never completed a run in this repository. The gate changes what it and `/fix` do when invoked; it changes nothing until one of them is.

## Line and Byte Figures

Baseline is `72ae3632e`.

| File | Lines before | Lines after | Bytes before | Bytes after |
|---|---|---|---|---|
| `context/contracts/conclusion-stage.md` | 711 | 573 | 47,286 | 36,242 |
| `commands/fix.md` | 76 | 50 | 3,689 | 2,038 |
| `skills/skill-fix/SKILL.md` | 302 | 287 | 17,733 | 15,650 |
| `commands/telemetry.md` | 220 | 158 | 10,245 | 6,920 |
| `skills/skill-telemetry/SKILL.md` | 176 | 112 | 7,985 | 6,893 |
| **Five declared files** | **1,485** | **1,180** | **86,938** | **67,743** |
| `context/patterns/telemetry-meta-submode.md` | 320 | 293 | 17,921 | 14,588 |
| **Six with the `--meta` specification** | **1,805** | **1,473** | **104,859** | **82,331** |
| `context/standards/cause-first-response.md` (new) | 0 | 67 | 0 | 3,695 |
| **Six plus the standard** | **1,805** | **1,540** | **104,859** | **86,026** |

Each of the six files is individually shorter. The cuts are shallower than the research estimated (about 1,005 lines for the five files): `skill-fix/SKILL.md` lost only 15 lines because the gate, the attach row and the cost statement were added to it.

The source store as a whole did not shrink. `git diff --shortstat 72ae3632e HEAD -- agent-system` reports 874 insertions and 814 deletions across 14 files, a net gain of 60 lines. The prose lost 332 lines; the reader gained 81, its suite 212, the standard 67 and the index 31.

## Standing Cost of This Change

Measured against the plan's Decisions table.

| | Estimated | Measured |
|---|---|---|
| Lines added | standard about 50; reader about 50; suite cases about 120 | standard 67; reader 81; suite 212; index entry 31 |
| Lines removed | about 480 from the five files, about 80 from the `--meta` specification | 305 and 27 |
| Suites | none added | none added; seven cases in one existing suite |
| Per-run seconds | none added; one `git-commit-scoped.sh` call fewer when both channels are populated | not yet exercised by a live run |
| Context loaded | nothing eager | the standard is `on_demand`; the per-run read of `conclusion-stage.md` drops by 11,044 bytes |

What it removes: one recording step and one commit per run, the Implicit-Open Tally section, two duplicated log schemas, three restated rules in `/fix`, the per-sub-mode restatements in `commands/telemetry.md`, `--meta`'s reflection signal that has no producer, and the default offer of a sibling task for a cause an open task covers.

## What Changed

- `agent-system/extensions/core/context/standards/cause-first-response.md` — new: the five rules, three definitions each pointing at its implementing file, the ladder, the cost statement, the attach rule. It states no threshold value and no measured figure.
- `agent-system/extensions/core/scripts/conclusion-promotion-candidates.sh` — named values `RECURRENCE_THRESHOLD` and `MAJOR_SEVERITIES`; flags `--channel b|c|all` and `--causes-json FILE`; per-group fields `cause_key`, `cause_source`, `run_count`, `actionable`. No-argument output is byte-identical to the previous reader once the four fields are deleted.
- `agent-system/extensions/core/scripts/tests/test-conclusion-promotion-candidates.sh` — seven new cases (f to l); the five existing cases are unmodified.
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` — Steps 4b and 4c merged into one `### Step 4b` with one commit; Step 2 and Step 4a cite the standard; overview, tallies and coexistence narrative cut. Steps 5 to 7 took two deletions and the one cross-reference the merge required.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-aggregate.sh` — case (k) rewritten for the merged step.
- `agent-system/extensions/core/context/formats/events-format.md`, `context/standards/postflight-tool-restrictions.md`, `docs/architecture/orchestrate-state-machine.md` — the event row, the Commit Surface table and the commit-contract paragraph name one recording step and three commit scopes.
- `agent-system/extensions/core/skills/skill-fix/SKILL.md`, `commands/fix.md` — GATHER reads the gated reader; a below-gate item with no local fix is `no_action`; `already_covered` writes an attach row; each fix and task states its rung and cost; seven rules became four plus two pointers.
- `agent-system/extensions/core/context/patterns/telemetry-meta-submode.md`, `skills/skill-telemetry/SKILL.md`, `commands/telemetry.md` — Source 2 itemises actionable causes and counts the rest; a `duplicate-of-open` or `subset-of-open` row defaults to attach; duplicated schemas and restatements removed.
- `agent-system/extensions/core/index-entries.json` — entry for the standard; two summaries rewritten; line counts regenerated.
- `.claude-extensions.json` and the deployed tree — rewritten by `deploy-headless.sh`.
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-implemented.sh`, `replay-implemented.json` — the replay driver and its output.

## Decisions

- **Threshold stays at three, and the rule is restated.** The plan's rule, "the lowest run count at which a further recurrence was more likely than not", selects two under the implemented cause key: 66 of 130 two-run causes reached a third run (50.8%). The continuation shares are 23.7%, 50.8%, 56.1%, 75.7% at one to four runs. The research had 49% at two because its prototype also keyed residues. The reader's comment now states the rule as a share of at least 0.55, which three satisfies and two does not. Moving to two would roughly double the causes that pass on recurrence (130 against 66). The value is one line in the reader and the comment carries the command that re-derives the table.
- **Majority means more than half of a proposal's citations.** A tie leaves the proposal class-keyed.
- **Groups are keyed on source and key together**, so a class whose folded name equals a cause id (`transport`) can never merge with that cause.
- **An item the reader has no group for is treated as actionable in `/fix`.** It was never recorded as a proposal, so the gate has no record to judge it by, and hiding it would be the worse error.
- **The `--meta` attach carrier is the existing "Fold Into Existing" procedure** of `backlog-reconciliation.md`. No new mechanism was added.
- **The Implicit-Open Tally heading was removed** (no file cited it); its one sentence moved under the Unknown-Class Tally, whose heading has a citer and was kept.

## Plan Deviations

- **Task 1.3** altered: the threshold comment states a share-of-0.55 rule, not "more likely than not", for the reason under Decisions.
- **Task 3.2** altered: each scratch root carries a copy of the deployed reader and its four dependencies. Phase 1's Scope Hypothesis 1 is false: `events-query.sh` resolves its store from its own location and ignores `REPO_ROOT`. A first replay run read the live store for every snapshot and reported zero new causes without an error.
- **Phase 2 suite run** altered: the plan's command needs `CORE_TEST_SUBJECT_MODE=source-store` to read the edited files before a redeploy, and that variable makes `test-deploy-propagation.sh` fail by leaking into its nested deploy. The 45 suites were run with the variable (43 pass, the context-budget suite at its baseline case) and `test-deploy-propagation.sh` again without it (pass).
- **Phase 2 check** altered: `git grep 'Step 4c'` also returns the rewritten suite case, which names the heading to assert its absence.
- **Phase 3 criterion** altered: `verify-touched.sh` is not green; see Verification.

## Verification

- Build: N/A
- Tests: Passed with two recorded exclusions. Phase 1: 10 of 10 selected suites. Phase 2: 43 of 45 with source-store subjects, plus `test-deploy-propagation.sh` passing in default mode and `test-verify-deploy-context-budget.sh` unchanged at its one starting-commit failing case. Phase 3, after the redeploy: `verify-touched.sh` over seventeen paths ran 80 selected suites (78 pass) and the 102-suite owed fallback set (102 pass). The two reds are `test-batch-admission-lib.sh` case 21e and `test-verify-deploy-context-budget.sh`'s baseline-fixture case; both predate this task and neither subject was touched.
- `verify-deploy.sh --skip-slow --only-gate 3,4`: pass.
- `deploy-headless.sh`: landed; its fast gates fail only on gate 13's orphan `tmp/mail-guard-audit.log`, the red measured at the starting commit.
- `check-task-references.sh` and `check-record-versioning.sh`: exit 0 on every edited file. `generate-context-line-counts.sh --check`: exit 0.
- A gate mutated from `>=` to `>` fails two of the new suite cases.
- The complete gate set was deferred to the batch stage and was not run in this dispatch. Four touched paths that no suite maps to are recorded in `records/full-sweep-owed.jsonl` for that close.
- Files verified: Yes. Thirteen edited source files equal their deployed copies.

## Impacts

- Task 903 cites the standard at `agent-system/extensions/core/context/standards/cause-first-response.md` (deployed: `.claude/context/standards/cause-first-response.md`). The builder-side amend for an attached cause is 903's; this task only stops offering the sibling.
- The conclusion stage of the run that carried this dispatch is the first live exercise of the merged recording step. It had not run when this summary was written, so nothing is reported about it here.
- Each run records one commit for channels (b) and (c) where it recorded two.
- A reader of `conclusion-promotion-candidates.sh`'s JSON sees four more fields per group. No script consumed that JSON before this task.

## Follow-ups

- The operator may prefer a threshold of two; the evidence is under Decisions.
- `--meta` has never completed a run here. Until it or `/fix` is invoked, the gate has no effect.
- `CORE_TEST_SUBJECT_MODE=source-store` leaks into `test-deploy-propagation.sh`'s nested deploy and turns it red. Recorded in the issue log.
- `test-batch-admission-lib.sh` case 21e has now been recorded red by four tasks in one day and has no owner.
- The named-surface cause key (the research's third candidate) remains a later option.

## References

- `specs/902_self_improvement_by_cause_removal_first/plans/01_cause-removal-first-plan.md`
- `specs/902_self_improvement_by_cause_removal_first/reports/01_cause-removal-first-research.md`
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-implemented.sh`, `replay-implemented.json`, `replay-prototype.py`
- `specs/902_self_improvement_by_cause_removal_first/records/full-sweep-owed.jsonl`
