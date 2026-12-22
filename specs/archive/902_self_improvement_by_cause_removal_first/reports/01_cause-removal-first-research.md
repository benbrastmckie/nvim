# Research Report: Task #902

**Task**: 902 - Make the self-improvement loop act on recurring causes and prefer removal to a new guard
**Started**: 2026-12-18T10:31:19Z
**Completed**: 2026-12-18T10:42:44Z
**Effort**: one research dispatch; implementation estimated at 3 to 4 phases
**Dependencies**: 868 (completed) - the delivery-cause reader and `specs/telemetry/cause-dispositions.json`
**Sources/Inputs**:
- Source store: `agent-system/extensions/core/` (the five declared surfaces, `context/patterns/telemetry-meta-submode.md`, `scripts/conclusion-promotion-candidates.sh`, `scripts/orchestrate-conclusion-aggregate.sh`, `scripts/lib/class-fold.jq`, `scripts/lib/delivery-cause.jq`, `scripts/delivery-cause-report.sh`, `context/formats/issue-log.md`)
- `specs/events.jsonl` through `events-query.sh` (1,202 `conclusion_proposal_recorded` events)
- The issue ledger: `specs/*/issues.jsonl` and `specs/archive/*/issues.jsonl` (4,548 rows), and the deployed delivery-cause reader's JSON over 11,616 entries
- `specs/868_delivery_friction_causal_ledger/summaries/01_delivery-cause-ledger-summary.md`, the descriptions of tasks 901 and 903, git history
**Artifacts**:
- `specs/902_self_improvement_by_cause_removal_first/reports/01_cause-removal-first-research.md` (this report)
- `specs/902_self_improvement_by_cause_removal_first/probes/replay-prototype.py` (read-only replay probe) and its two saved outputs, `probes/replay-n3-costly.json` and `probes/replay-n3-blocking.json`
**Standards**: report-format.md, status-markers.md, artifact-management.md, tasks.md
**Landing Target**: document or manual section - a new standard under `agent-system/extensions/core/context/standards/`, plus revisions to the five declared surfaces and `context/patterns/telemetry-meta-submode.md`

## Executive Summary

- The description's proposal counts reproduce exactly: 913 channel (b) and 289 channel (c) proposals over 102 runs, 11.8 per run. Its growth figures are real but use a July/August baseline, and the lint figure of 106 did not reproduce (see Premise Check).
- The recording has almost no reader. `specs/telemetry/meta-log.json` has never existed, so `/telemetry --meta`, the named consumer of channels (b) and (c), has no logged run. `/fix` has written four disposal rows. The 1,202 events cost 157 commits and a 47 KB contract read on every run.
- The delivery-cause reader from task 868 covers 14.6% of the recorded proposals (175 of 1,202). Two thirds cite only entries it counts as not delivery-shaped. The doctrine needs a cause key for the rest, and the choice of key decides what the threshold means: by class, 79% of channel (b) causes appear in one run; by rough family, the top three appear in 75 to 86 of 102 runs.
- Three is supported as the threshold, at class granularity. A cause seen in one run recurs 24% of the time, in two runs 49%, in three runs 56%, in four 75%. Three is the lowest count at which another recurrence is more likely than not.
- A prototype replay of the last ten conclusion stages takes 149 recorded proposals to 20 new cause candidates, 60 attached to a standing cause and 57 recorded only (major read as `costly` or `blocking`). With major read as `blocking` alone it is 11, 49 and 77.
- Recommended approach: one short standard; the gate lives in the one existing reader (`conclusion-promotion-candidates.sh`), not in the conclusion stage; Steps 4b and 4c merge into one; `/fix` and `--meta` answer the removal ladder and state cost. The five declared files can drop from 1,485 lines to roughly 1,000 without touching Steps 5 to 7 of the conclusion stage.
- The declared `file_scope` is too narrow: the whole `--meta` specification is in `context/patterns/telemetry-meta-submode.md`, and one suite pins the Step 4b/4c text.

## Context & Scope

Researched: what the conclusion stage, `/fix` and `/telemetry --meta` do today with a run's friction; what the recorded history says about recurrence, severity and cause identity; how much of that history task 868's reader explains; whether the completion bar's replay is computable; and where the five files can lose lines.

Not researched: the content of `agents/meta-builder-agent.md` and `commands/task.md` (task 903 owns the builder; this task only hands it a proposal). No web sources were needed.

Constraint carried from the description: the doctrine is stated once in one standard and cited by path everywhere else.

## Findings

### Premise Check

Each figure in the description was re-derived on 2026-12-18.

| Description claim | Result |
|---|---|
| 102 runs, 913 (b), 289 (c), about twelve per run | Confirmed: 102 distinct `session_id` values, 913 and 289, 11.8 per run, 2026-11-12T00:39Z to 2026-12-18T05:34Z |
| Source store grew from 1,075 to 1,902 files "over the same months" | Direction confirmed, window differs: 1,075 is the count on 2026-08-01, 1,507 on 2026-11-01, 1,906 now (`git ls-tree -r` over `agent-system/`) |
| Lint scripts 16 to 106 | Start confirmed (16 `scripts/lint/*.sh` on 2026-11-01); end not reproduced. Now: 27 `scripts/lint/*.sh`, 61 files matching `lint.*\.sh` including suites, 145 paths containing `lint` |
| Implement median 13.5 to 50 minutes | Confirmed with a July baseline: monthly medians from paired `lifecycle_stage` preflight/postflight events are 13.5 (Jul), 25.6, 39.8, 71.9 (Oct), 47.7 (Nov), 49.2 (Dec). Across the 102-run window the median is flat |
| `conclusion-stage.md` is 711 lines | Confirmed; 47,286 bytes |
| Task 868 builds the per-cause aggregation this doctrine reads from | Partly. It aggregates six delivery causes; see "What the Delivery-Cause Reader Covers" |

The growth figures support the description's argument but not its attribution to the 102-run window: implement wall-clock rose between July and October and has been flat since.

### How Friction Becomes Work Today

1. Agents append rows to `specs/{NNN}_{SLUG}/issues.jsonl` through `issue-record.sh` as friction arises. This is the durable record of every finding.
2. At the end of each `/orchestrate` run the lead loads `conclusion-stage.md`, runs `orchestrate-conclusion-aggregate.sh --aggregate`, and judges each grouped proposal into channel (a), (b) or (c).
3. Channel (a) asks one question and may dispatch a fix. Channels (b) and (c) append one `conclusion_proposal_recorded` event per proposal and commit `specs/events.jsonl`, in two 43-line steps whose text is the same apart from the letter (7 lines of each differ after substituting it).
4. Two user-invoked surfaces are meant to read those events later: `/telemetry --meta` (channel (b) only, through `conclusion-promotion-candidates.sh`) and `/fix` (both channels).

### The Recorded History

| Measure | Value |
|---|---|
| Proposals by severity, channel (b) | 681 minor, 204 costly, 10 blocking, 13 none, 5 blank |
| Proposals by severity, channel (c) | 195 minor, 64 costly, 17 blocking, 9 none, 4 blank |
| Proposals citing exactly one ledger entry | 918 of 1,202 |
| Proposals with no `suggested_channel` hint | 1,047 of 1,202 |
| Distinct raw `class` spellings | 674 |
| Channel (b) canonical classes (`class-fold.jq`) | 483, of which 380 appear in one run |
| Channel (b) single-run classes by severity | 301 minor, 65 costly, 11 none, 3 blocking |

Consumption of that record:

- `specs/telemetry/meta-log.json` is absent and has no git history. `--meta` writes that log on every run, so it has never completed one here.
- `git log` since 2026-11-01 holds 157 commits that only record (b)/(c) proposals, 46 channel (a) fix commits and 12 `fix:` commits. Four `disposed_entry_ids` rows exist, in two task logs.
- About 240 meta tasks were created in the same window (187 archived, roughly 55 active), 2.4 per run. They were filed through `/task`, `/meta`, `/review` and `/fix`, not through the recorded proposals.
- Task 901's description records the result: 88 open tasks, 77 of them meta, in clusters of five to ten that serialize on one file pair. That is the sibling-task pattern rule 2 targets.

The class field does not identify a cause. One session (2026-12-18T05:34Z) recorded `stale premise`, `premise-drift`, `stale or refuted dispatch premise`, `stale premise in carried input`, `stale premise in task description`, `stale research finding` and `carried figure stale` as seven separate proposals.

### What the Delivery-Cause Reader Covers

Each proposal's cited entry ids were joined to the `evidence[].id` lists in `delivery-cause-report.sh --format json`.

| Where the proposal's citations land | All 1,202 | Last ten runs (149) |
|---|---|---|
| One of the six delivery causes | 175 (14.6%): territory contention 108, declaration drift 66, immutability deadlock 1 | 24 (16.1%) |
| Residue: backing-service transport | 44 (3.7%) | 3 |
| Residue: delivery surface named, cause unassigned | 180 (15.0%) | 28 |
| Not delivery-shaped (counted, never itemised) | 803 (66.8%) | 94 |

The reader is the right source for the six causes it defines, and its JSON already carries what rule 2 needs for them: every evidencing entry id, and each answering task with its live status. It takes 7.5 seconds over the full ledger, against 0.25 seconds for the aggregator, so it suits the user-invoked readers and not the per-run stage.

For the other 85% no cause key exists. Three candidates were measured:

| Candidate key | Mechanism | What the history shows |
|---|---|---|
| Canonical class | `class-fold.jq`, already used by both grouping scripts | 612 keys over (b) and (c); 470 seen in one run. Under-merges, as the premise example shows |
| Named surface | Script, document or gate names in the cited entries' `what_happened` | 1,022 of 1,202 proposals name at least one. 645 surfaces; 229 in three or more runs. `verify-touched.sh` 71 runs, `run-all.sh` 66, `deploy-headless.sh` 63, `verify-deploy.sh` 62. A mention is not blame: the top names are where failures surface |
| Keyword family | Eight rough patterns over the class text, first match wins | Gate/verification 285 proposals in 86 runs, premise staleness 236 in 86, plan or design defect 153 in 75. At this grain nearly everything recurs, so a threshold gates nothing |

Recurrence by run can only be computed from the events: `session_id` is null in 4,056 of the 4,548 local ledger rows. The reader's own unit is the incident, a distinct task directory.

### The Threshold, From the Ledger

Keyed by delivery cause where the reader assigns one and by canonical class otherwise, over both channels (543 keys):

| Runs a cause has appeared in (k) | Causes with at least k | Chance of at least one more run |
|---|---|---|
| 1 | 543 | 24% |
| 2 | 130 | 49% |
| 3 | 64 | 56% |
| 4 | 36 | 75% |
| 5 | 27 | 85% |

At a threshold of three, 64 causes (12%) pass and they carry 655 of the 1,202 proposals (54%). At two, 130 causes and 65%. At four, 36 causes and 48%. 328 causes (60%) are minor or none and were seen once.

Severity matters more than the threshold. The scale in `context/formats/issue-log.md` has four rungs, `blocking`, `costly`, `minor`, `none`, and no rung called major.

### Prototype Replay of the Last Ten Conclusion Stages

`probes/replay-prototype.py` walks all 102 runs oldest first. A proposal is gated in when its severity is major or its cause has now appeared in N runs. The first gated-in proposal for a cause opens its one standing record; later ones attach. A delivery cause whose dispositions entry names a non-terminal task starts with its record open. Counts after the gate are per cause within a run.

N = 3. Columns 5 to 7 read major as `costly` or `blocking`; columns 8 to 10 read it as `blocking` alone.

| Run (first event, UTC) | Before (b) | Before (c) | Before | New | Attached | Recorded only | New | Attached | Recorded only |
|---|---|---|---|---|---|---|---|---|---|
| 2026-12-14T22:37 | 5 | 3 | 8 | 0 | 7 | 1 | 0 | 3 | 5 |
| 2026-12-15T01:18 | 7 | 1 | 8 | 3 | 3 | 2 | 2 | 2 | 4 |
| 2026-12-15T01:39 | 9 | 1 | 10 | 2 | 8 | 0 | 5 | 4 | 1 |
| 2026-12-15T03:53 | 7 | 1 | 8 | 0 | 4 | 4 | 0 | 2 | 6 |
| 2026-12-15T04:41 | 3 | 0 | 3 | 0 | 2 | 1 | 0 | 2 | 1 |
| 2026-12-15T14:48 | 5 | 4 | 9 | 1 | 2 | 6 | 0 | 2 | 7 |
| 2026-12-16T09:23 | 30 | 7 | 37 | 5 | 11 | 16 | 1 | 11 | 20 |
| 2026-12-17T07:03 | 18 | 7 | 25 | 5 | 10 | 10 | 1 | 10 | 14 |
| 2026-12-17T20:22 | 3 | 2 | 5 | 0 | 2 | 3 | 0 | 2 | 3 |
| 2026-12-18T05:34 | 28 | 8 | 36 | 4 | 11 | 14 | 2 | 11 | 16 |
| **Total** | **115** | **34** | **149** | **20** | **60** | **57** | **11** | **49** | **77** |

Sensitivity over all 102 runs (new standing records opened; the last-ten figure in brackets):

| N | Major = costly or blocking | Major = blocking |
|---|---|---|
| 2 | 212 (27) | 132 (22) |
| 3 | 167 (20) | 68 (11) |
| 4 | 152 (16) | 41 (2) |
| 5 | 147 (17) | 32 (4) |

Two readings:

- Under the wider reading of major, moving N from 3 to 5 changes little, because single-run `costly` classes open most of the records. Their names in the last ten runs are mostly fresh spellings of standing causes (`stale reference`, `stale plan`, `stale task description premise already closed by earlier work`). A reader matching against standing causes would attach most of them, so the simulated "new" counts are an upper bound.
- 167 records over 102 runs is 1.6 per run, against 11.8 proposals recorded and about 2.4 meta tasks actually created.

The simulation assumes a standing record never closes. The implementation's replay should say so or count recurrence from the last completed answering task, which the reader already reports as rows since completion.

### What the Ledger Can Say About a Check's Cost and Benefit

The ledger holds 3,243 issue rows and 1,305 win rows. Counting the task directories whose rows name a check or suite (pattern `(test|lint|check|validate|verify|guard)-*.sh` in `what_happened`):

| Surface | Issue incidents | Win incidents |
|---|---|---|
| `test-gate-cache-equivalence.sh` | 81 | 15 |
| `test-verify-deploy-context-budget.sh` | 80 | 18 |
| `test-lint-state-writer-boundary.sh` | 43 | 2 |
| `test-stall-reprompt-wiring.sh` | 33 | 7 |
| `lint-dead-command-recommendations.sh` | 29 | 5 |
| `validate-artifact.sh` | 87 | 76 |

332 checks and suites are named; 49 appear in three or more issue incidents and in no win row. This is the evidence rule 4 asks for, read from what exists. It is a mention count: an issue row can name a check that correctly caught a defect, so it ranks candidates for a removal argument and does not make one.

### Where the Doctrine Meets the Three Surfaces

| Rule | Conclusion stage | `/fix` | `/telemetry --meta` |
|---|---|---|---|
| 1. Act on causes | Nothing to gate: it records, and only channel (a) acts | SORT sends every non-local item to `task`, whatever its severity or recurrence | "No suppression: a count-1 group is still a candidate". Source 1 cites a three-strikes rule from `convergence.md` whose counter, `target_churn_count`, is computed by no script and means implementation churn within one task |
| 2. One record per cause | Never creates a task | `already_covered` exists but writes nothing, so the same item is re-sorted on every run | `duplicate-of-open` is "never auto-applied"; each such row is still offered "Create as task" |
| 3. Removal first | Step 4a hands the fix list to an agent with no ladder | Rule 2 forbids loosening a check; nothing asks whether the check should exist | The proposal object has `title`, `description`, `file_scope`; nothing about what is removed |
| 4. Standing cost | Absent | Absent | Absent |
| 5. Probe, do not transcribe | "18-class" seed enum, "first 10" citation cap, "60 words", "at most 5" clauses | "18-class", "~100-500 lines" twice | "4 sub-modes" three times, "30-day" |

`/fix` Rule 2 and the first rung need reconciling. Rule 2 is right that a check is never weakened to turn a red run green. The doctrine adds a different act: deleting a check on its record. That act is already covered by `/fix` Rule 7 (a deletion is confirmed first), so the two fit if the skill says a deletion is argued from the check's ledger record and is never the remedy for the item being fixed.

Dead or duplicated text found while reading:

- `--meta` Source 1's reflection signal: the specification itself says the event type has one historical record and no producer.
- The meta log schema appears verbatim in `skills/skill-telemetry/SKILL.md` and in `telemetry-meta-submode.md`; the dream schema is likewise in both the skill and its sub-mode file.
- `conclusion-stage.md`'s Unknown-Class Tally and Implicit-Open Tally (26 lines) describe two aggregator fields that the same sections say are never rendered.
- `skill-fix` Rules 3, 4 and 6 restate `source-store-deploy-boundary.md` and `pr-prohibition.md`, both of which load natively.
- `skill-fix` says each recorded event carries `detail_json`; the stored field is `detail`.

### Codebase Patterns

- Extracted sub-mode files: a skill holds a one-line `READ ... now` pointer and the sub-mode file is the complete specification (`context/patterns/mode-gated-section-loading.md`). The new standard should be reached the same way, by path.
- Read-time classification as data: `delivery-cause.jq` keeps causes, rules and residues as rows, and `class-fold.jq` keeps aliases as a table. A threshold belongs beside them as one named value in the reader, not as a number in prose.
- The backlog matcher `audit-task-proposals.sh` already answers "does an open task cover this" for `/fix` and `--meta`. Rule 2 needs no new matcher.

### External Resources

None used. Every question was answerable from the repository and its ledgers.

### Generated/Derived Companion Surfaces

Search patterns: `grep -rn "conclusion-stage\.md"` over `agent-system/extensions/`, then a second pass on section names (`Step 4b`, `Step 4c`, `Steps 4b`, `implicit_open_count`, `unknown_classes`, `disposed_entry_ids`, `Shared Sub-Mode Skeleton`, `Meta Log Schema`, `conclusion_proposal_recorded`, `conclusion-promotion-candidates`).

| Surface | Owner | Hand-authored part |
|---|---|---|
| `agent-system/extensions/core/index-entries.json` `line_count` for every edited or new context file | `scripts/generate-context-line-counts.sh` (`--check` verifies) | `summary`, `keywords`, `topics`, `load_when` are hand-authored and survive regeneration. A new standard needs a new hand-written entry with `on_demand: true` |
| The deployed `.claude/` mirror | `scripts/deploy-headless.sh` | None; never hand-edit |
| `manifest.json` `provides.scripts` | `scripts/sync-manifest-scripts.sh` (`--check`) | Only if a script is added or removed. The recommendation adds none |

Hand-maintained files that restate what the edits change and must be updated with them [COVERAGE-UNVERIFIED: the two grep passes above / anchors cited by paraphrase, without a file or section name, were not searched for]:

- `scripts/tests/test-orchestrate-conclusion-aggregate.sh` case (k) extracts the text between `### Step 4b`, `### Step 4c` and `### Step 5` and requires `events-append.sh` in each block. Merging the two steps turns it red until the case is rewritten.
- `context/formats/events-format.md` line 128: the event's row cites Steps 4b/4c by number and needs the merged step's name.
- Accurate as they stand while the channel letters are kept, so no edit is needed: `hooks/orchestrate-conclusion-backstop.sh` line 137 (its block reason names "channel (a)/(b)/(c) classification and recording") and `context/patterns/orchestrate-batch-results-template.md` line 385. The `Step 4b` and `Step 4c` hits in `extensions/git/commands/slice.md` and `scripts/state-write.sh` name other procedures' steps.
- `context/formats/issue-log.md`'s Unknown-Class Tally section points at the conclusion stage's section of the same name; it needs an edit only if that heading is removed and not just shortened.
- `context/patterns/telemetry-meta-submode.md`, the complete `--meta` specification.

## Decisions

- **Major means `costly` or `blocking`.** The description splits findings into minor and major, and the scale's two lower rungs are `minor` and `none`. The narrower reading is reported beside it in the replay so the operator can see what it would change.
- **Threshold three, counted in distinct runs**, from the continuation table. It is stated once, as a named value in the reader.
- **Cause key: the delivery cause where the reader assigns one, otherwise the canonical class.** Both already exist. The named-surface key is more informative but is a new extractor; it is recorded as a later option, not part of this task.
- **The gate goes in the readers, not the conclusion stage.** Every finding is already recorded by `issue-record.sh` before the stage runs, and the stage creates no work. Gating at write time would drop the run-keyed record that recurrence is computed from.
- **The per-proposal events stay.** Deleting Steps 4b/4c outright was considered: the ledger already holds every finding. It is rejected for now because 89% of ledger rows carry no `session_id`, so the events are the only record of which run saw a cause, and task 903's completion bar replays them.
- **No `user_decision` is raised.** The description's wording settles the one choice that could have gone to the operator.

## Recommendations

1. **Write the standard** at `agent-system/extensions/core/context/standards/cause-first-response.md`, about 50 lines, `on_demand: true`. Contents: the five rules; three definitions (cause key, recurrence and threshold, major), each pointing at the file that implements it; the ladder's four questions; the cost statement's four fields. No measured constant in the prose: the threshold is named and its value lives in the reader. It must not be eagerly loaded; the eager budget had 177 bytes of headroom [CARRIED-UNVERIFIED: specs/868_delivery_friction_causal_ledger/summaries/01_delivery-cause-ledger-summary.md].

2. **Put the gate in `scripts/conclusion-promotion-candidates.sh`.** It already emits `distinct_session_count` and `severity_max` per canonical class. Add one boolean per group, true when the severity is `costly` or `blocking` or the run count reaches the threshold, and let it read both channels. Run against the live store on 2026-12-18 (channel (b) only, canonical class): 483 groups; 53 reach three runs and carry 431 of 913 proposals; 312 are minor or none and single-run. `--meta` renders the gated groups and one line counting the rest. This replaces "no suppression" for the rendering only; nothing is dropped from the store or the script's output.

3. **Conclusion stage** (`context/contracts/conclusion-stage.md`):
   - Merge Steps 4b and 4c into one recording step with the channel as a parameter and one commit. Behaviour is unchanged; about 55 lines go, and one commit per run.
   - Step 4a's dispatch body cites the standard so a fix answers the ladder and states its cost.
   - Cut prose that restates other files or describes unrendered data: the two tally sections, the coexistence narrative, the overview's repeated invariants. Leave Steps 5, 6 and 7 alone except for deleting text; they concern the roadmap, the suggester and the report, which this task does not revise.
   - Remove the transcribed constants where a pointer serves ("18-class", "first 10").

4. **`/fix`** (`commands/fix.md`, `skills/skill-fix/SKILL.md`):
   - SORT gains one bucket outcome: a minor item whose cause is below the threshold and has no local fix is `no_action`, reason "recorded, below threshold". It reads the gate from the reader in recommendation 2.
   - `already_covered` becomes an attach: write the existing disposal row with the covering task's number in `tags`, so GATHER's own filter stops re-proposing it. No script changes. The row's `resolution` must be `fixed_inline` for the filter to drop it, which misdescribes an attach; the planner should either accept that with a note in the row's text or pick another carrier.
   - Each `fix_now` and `task` item states the rung it stops at and its standing cost, citing the standard. A deletion rung is argued from the check's ledger record and confirmed under the existing Rule 7.
   - Replace Rules 3, 4 and 6 with pointers; fold the command file's five-step restatement into two lines.

5. **`/telemetry --meta`** (`context/patterns/telemetry-meta-submode.md`, with `commands/telemetry.md` and `skills/skill-telemetry/SKILL.md`):
   - Source 2 uses the gated reader. Source 1 drops the dead reflection signal and cites the standard's threshold in place of `convergence.md`'s.
   - A `duplicate-of-open` or `subset-of-open` verdict defaults to attach and is not offered "Create as task" unless the operator asks. Task 903 implements the amend on the builder's side; this task only stops offering the sibling.
   - A synthesized proposal's description states what it removes and its standing cost.
   - Delete the duplicated log schemas from the skill and the per-sub-mode restatements from the command file.

6. **Replay for the completion bar.** Reuse `probes/replay-prototype.py` with the implemented rules, report the last ten runs before and after, and state the two assumptions (records never close; class-level keys under-merge). Report both readings of major.

7. **Line budget.** Baseline today: `conclusion-stage.md` 711, `commands/fix.md` 76, `skills/skill-fix/SKILL.md` 302, `commands/telemetry.md` 220, `skills/skill-telemetry/SKILL.md` 176; total 1,485. With `telemetry-meta-submode.md` (320) the total is 1,805. Estimated after: about 500, 35, 230, 130 and 110, about 1,005; the sub-mode file about 240; the new standard about 50. These are estimates from the cuts listed, not measurements.

8. **Widen `file_scope`** to the paths in the metadata file's `proposed_file_scope` before planning.

## Risks & Mitigations

- **The threshold depends on the key.** At class grain it gates most causes; at family grain it gates none. Mitigation: define the key in the standard beside the threshold, and keep both as data in one reader so either can change in one place.
- **Class fragmentation makes standing causes look new.** Mitigation: the backlog matcher, not class equality, decides coverage at `/fix` and `--meta`; add rows to `class-fold.jq`'s alias table as evidence accumulates.
- **A surface mention is not a cause.** Mitigation: the issue-versus-win counts rank candidates for the ladder; a deletion still needs its own argument and the Rule 7 confirmation.
- **Suite case (k) pins the two-step text.** Mitigation: rewrite the case in the same phase as the merge, and run `test-orchestrate-conclusion-aggregate.sh` before the redeploy.
- **Task 903 depends on this task and cites its standard.** Mitigation: settle the standard's path in the plan's first phase and record it where 903 will read it.
- **Shortening Steps 5 to 7 could change roadmap or edge-gate behaviour by accident.** Mitigation: deletions only there, with `test-orchestrate-conclusion-roadmap.sh`, `test-orchestrate-recap.sh` and `test-orchestrate-conclusion-backstop.sh` run after.
- **The revised text must not narrate its own revision.** `conclusion-stage.md` already carries such phrasing ("added once the mechanical half ... exists", "this task's D6", "is deleted, not conditionally gated"). Mitigation: run `check-record-versioning.sh` and `check-task-references.sh` over the edited files.
- **The consumer still may not run.** A gate in a reader nobody invokes changes nothing. Mitigation: out of this task's scope to fix, but the implementation summary should report whether `--meta` was run once end to end.

## Context Extension Recommendations

None. This is a meta task; the standard it creates is the context addition.

## Appendix

### Commands used

- `bash .claude/scripts/events-query.sh --event-type conclusion_proposal_recorded --format jsonl`
- `bash .claude/scripts/conclusion-promotion-candidates.sh`
- `bash .claude/scripts/delivery-cause-report.sh --format json`
- `python3 specs/902_self_improvement_by_cause_removal_first/probes/replay-prototype.py <events.jsonl> <causes.json> --threshold N --major costly|blocking --key cause|class`
- `git ls-tree -r --name-only <commit> -- agent-system` at 2026-07-20, 08-01, 09-01, 10-01, 10-15, 11-01, 11-12, 12-01, 12-18
- Paired `lifecycle_stage` preflight/postflight events for implement, grouped by month

### Measurement notes

- The keyword-family table uses eight first-match patterns over the class text; order affects the split (for example `stale deploy or source store boundary` lands in the premise family). It shows concentration, not a taxonomy.
- The count of meta tasks created since 2026-11-12 is approximate: 12 active records carry no `created` field.
- Timings are single runs on this machine.

### Issue log

Four entries were recorded for this dispatch in `specs/902_self_improvement_by_cause_removal_first/issues.jsonl`: the carried-figure window, the reader's coverage, the scope gap, and one win (the replay is computable read-only).
