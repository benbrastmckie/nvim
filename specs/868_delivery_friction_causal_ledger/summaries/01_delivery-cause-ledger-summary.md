# Implementation Summary: Task #868

- **Task**: 868 - Give every delivery clash a cause: aggregate the ledger per cause and show each cause disposed or as the gap
- **Status**: [COMPLETED]
- **Started**: 2026-12-18T08:17:00Z
- **Completed**: 2026-12-18T10:27:57Z
- **Effort**: about 25 minutes of dispatch time for Phases 1-3 and about 30 for Phase 4, in two dispatches
- **Dependencies**: 852 (completed) - the normalised class, read through `scripts/lib/class-fold.jq`
- **Artifacts**: plans/01_delivery-cause-ledger.md
- **Standards**: summary-format.md, status-markers.md, artifact-management.md, tasks.md

## Overview

The issue ledger now has a read-only reader that assigns every entry to one of six falsifiably
defined delivery causes, a named residue, or a counted not-delivery-shaped total, aggregates per
cause, and shows each cause as answered by a named task, grounded, or the gap. It is reached as
`/telemetry --causes`. Phases 1-3 (rule module, reader, fixture suite, dispositions, sub-mode and
companion surfaces) are committed in the source store, and the deployed tree carries them:
the deployed suite passes and the deployed reader renders over the live ledger. Phase 4 closed
with three reasoned exclusions. Gate 13 and two suites in the touched-path run are red on causes
outside this task (a runtime audit log the orphan detector does not exclude, and sixteen
unclassified suites from other work); see Verification.

## What Changed

- `agent-system/extensions/core/scripts/lib/delivery-cause.jq` - Created. The six causes with one falsifiable statement each, four named residues, the emitter-signature table, the delivery-surface token pattern, thirteen named rules in order, the thin-evidence floor, and the `provenance` and `classify` functions.
- `agent-system/extensions/core/scripts/delivery-cause-report.sh` - Created. Reads the central log, its rotated generation and this repository's task logs in one tolerant pass; emits JSON (default) or text; joins the dispositions record; writes nothing; exits 0 for every count.
- `agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh` - Created. 24 fixture cases.
- `agent-system/extensions/core/context/patterns/telemetry-causes-submode.md` - Created. The complete `--causes` specification.
- `specs/telemetry/cause-dispositions.json` - Created. The hand-maintained dispositions record, seeded with `operator_reviewed: false`.
- `agent-system/extensions/core/skills/skill-telemetry/SKILL.md` - Fourth sub-mode: description, counts, exemptions, stub, dispatch row, no-log section.
- `agent-system/extensions/core/commands/telemetry.md` - Fourth sub-mode: purpose, parsing, section table, results, log step, errors, reads.
- `agent-system/extensions/core/context/standards/telemetry-guardrails.md` - Sub-mode enumerations; the issue ledger stated as a source outside the four tiers.
- `agent-system/extensions/core/context/formats/issue-log.md` - "Where Normalisation Lives" names the reader as a consumer of `class-fold.jq`.
- `agent-system/extensions/core/index-entries.json` - New pattern entry; `line_count` for the three context files; guardrails `summary` revised.
- `agent-system/extensions/core/manifest.json` - Three `provides.scripts` rows.
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - One row for the new suite.
- `agent-system/extensions/core/README.md`, `agent-system/extensions/core/merge-sources/claudemd.md` - `/telemetry` command row gains `--causes`.

## The Live Per-Cause Table

Rendered from the deployed path (`bash .claude/scripts/delivery-cause-report.sh --format text`)
at 2026-12-18T10:15Z over 11,612 classified entries: 8,373 central-log lines (17 `origin_repo`
values, no rotated generation present), 352 issue rows from 503 lines in 56 task logs and 2,887
from 4,040 lines in 447 archived task logs; 0 lines unparseable. `git status --short` was
identical before and after the run. Rows split by what their `resolution` rests on: recorded by
an agent / constant written by the emitter / silent.

| Cause | Incidents | Events | Rows | Recorded / constant / silent | Ledger's own record | Window | Disposition |
|---|---|---|---|---|---|---|---|
| declaration-vs-difference drift | 382 | 3,230 | 3,023 | 20 / 2,826 / 177 | some recorded (20 of 197 agent-written rows) | 2026-10-07 .. 2026-12-18 | answered: 847 (completed; 36 rows since), 862 (hold), 880 (hold), 896 (not started) |
| authority mismatch | 9 | 11 | 11 | 0 / 0 / 11 | all silent: undisposed | 2026-11-23 .. 2026-12-15 | answered: 855 (completed; 1 row since), 856 (completed; 0 since) |
| immutability deadlock | 2 | 2 | 2 | 0 / 0 / 2 | all silent: undisposed; thin | 2026-12-04 .. 2026-12-09 | answered: 880 (hold) |
| gate ordering | 0 | 0 | 0 | 0 / 0 / 0 | no rows; thin | none | answered: 861, 869 (completed; 0 since), 896 (not started) |
| territory contention | 314 | 455 | 455 | 40 / 0 / 415 | some recorded (40 of 455) | 2026-10-04 .. 2026-12-18 | answered: 670 (hold), 686 (hold) |
| transport | 1 | 1 | 1 | 0 / 0 / 1 | all silent: undisposed; thin | 2026-12-01 | **gap** |

Repositories per cause: declaration drift 11 (one holds 2,203 of the rows in 73 incidents; this
repository 570 rows in 196 incidents), authority mismatch 3, immutability deadlock 2, gate
ordering none, territory contention 13 (this repository 240 rows in 162 incidents), transport 1.
The text form lists each repository with its rows and incidents, and ten evidencing entry ids per
cause; the JSON form carries every id.

Residues: repository-configuration skip 432 rows (365 incidents, all emitter constants);
backing-service transport 571 (367 incidents); delivery surface named, cause unassigned 887
(483 incidents); no class 55. Not delivery-shaped: 6,175. Causes, residues and the total sum to
11,612. 17 of the 277 normalised classes straddle more than one bucket.

Three readings the table forces:

- Declaration drift's row count is row-writing: 2,826 of its 3,023 rows are scoped-commit
  emitter rows, and one repository holds 2,203 of the rows across 73 incidents. By incidents it
  is comparable to territory contention (382 against 314).
- Three causes are thin (2, 0 and 1 rows). The delivery tools that hit them do not write to the
  ledger, so those counts are an absence of recording.
- Every `answered` above is provisional: the dispositions record is unreviewed, four of the
  answering tasks are on hold, and transport has neither a task nor a ground.

## Rule-Set Differences From the Prototype

The jq rule table started from `probes/cause-prototype.py`. Each difference is a named rule, and
none was made to reach a carried figure:

- `repository-configuration-skip-emitter` and `backing-service-transport-emitter` run first. A
  vault-transport row quotes a note's subject line, and one such row was being admitted to
  immutability deadlock by a phrase inside the quotation.
- `declaration-scope-excursion-class` covers `scope excursion` alone. `source store excursion`
  was dropped from it: its emitter text says the drop is "not a declared-scope issue". Its 12
  rows land in the unassigned residue.
- `territory-class` gained a `class_pattern` over the normalised class, because territory is
  recorded under a long tail of spellings (`territory collision`, `concurrency/territory`,
  `concurrent sibling interference` and about 90 more) that a fixed list left in the
  not-delivery-shaped total. This is why territory reads 452 rows against the prototype's 117
  plus 137.
- `gate-ordering-refusal-before-detection` lost its batch-admission alternative. The one row it
  admitted was a whole-tree-sentinel deferral, read as territory; it now reaches territory.
- `transport-class-delivery-remote` requires a delivery-remote token (`git push`, `gh pr`,
  `github.com`, `forge`, `ssh`), not a bare `CI`. The prototype admitted 12 rows of which one was
  a delivery read; the rule now admits that one.

The task's premise that `scope-deviation`, `scope-gap`, `scope-widening` and `scope_divergence`
are spellings of the `scope excursion` story did not hold on reading samples: those rows are
mostly plan scope-hypothesis misses that name no delivery surface. They are assigned per entry
and mostly land in the not-delivery-shaped total.

## Spot-Read Tallies

Rows read against each cause's statement: authority mismatch 9 of 11 plausible (all read; one is
stacked refusals, one a carried figure about a merged slice); immutability deadlock 2 of 2;
transport 1 of 1; territory by text rule 11 of 11 sampled; territory by class rule 9 of 11 on the
original class list and 11 of 12 on the `class_pattern` additions; declaration drift by text rule
9 of 11 sampled. Declaration drift by class rule is 2,826 emitter rows of 2,915 and was not
sampled further. Gate ordering has no rows to read.

## Decisions

- Classification is per entry; the class cross-tab keeps the per-class view and marks straddlers.
- A disposition is read only from `specs/telemetry/cause-dispositions.json`, never from `resolution`.
- Provenance has three states. A row matching an emitter signature is `emitter-constant` whatever its `resolution` holds.
- The dispositions record also carries an optional per-cause `note`, rendered verbatim. It is used once, to say which form of declaration drift the linked tasks do not answer.
- `canon` is restated in one line inside `delivery-cause.jq` from `class-fold.jq`'s own fold and alias table, because jq 1.8.2 aborts at compile time when a module calls an arity-overloaded function of a module it imports.
- Seeded links: 11 of the 16 plan-time candidates kept after reading each description. Dropped: 857 and 866 (abandoned; 866 is folded into 880), 671, 672 and 674 (enabling work for worktree isolation that does not itself address the statement), and 897 under territory. The backlog consolidation then merged 897 into 896 mid-dispatch; the record was relinked to 896, which also answers one half of the task-`file_scope` form of declaration drift.

## Plan Deviations

- **Task 1.2** altered: the rule table differs from the prototype in the five named ways above.
- **Task 2.5** altered: 11 of 16 candidate links kept, then 897 relinked to 896.
- **Task 4.2** altered: this task did not run `deploy-headless.sh` itself. The first dispatch stopped before it because a sibling held an uncommitted source-store edit. By the resume, task 900's Phase 4 deploy (09:28Z) and the inter-cycle redeploy (10:11Z) had both run after this task's last source-store commit and carried its files; no source file was newer than the deployed tree, and nine mirrors checked byte-identical.
- **Task 4.4** not needed: both `--check` forms exit 0, so no derived count was reconciled.
- **Phase 4** closed `[COMPLETED WITH EXCLUSIONS]`: gate 13's exit status and the touched-path PASS verdict for two suites are excluded, with evidence, in the plan's Phase 4 `Reasoned Exclusions` record.

## Verification

- Build: N/A
- Tests: Passed from the source store - `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh`, 24 passed, 0 failed. Not yet run from the deployed tree.
- Gates run from the source store, all PASS: 4, 15, 19, 20 (eager load 80,523 B of 80,700 B), 24, 26, 27, 29, 30, 33.
- `sync-manifest-scripts.sh --check` and `generate-context-line-counts.sh --check`: exit 0.
- `lint-unit-integration-boundary.sh`: 6 violations across 220 suites, baseline-unchanged, none naming the new suite.
- Read-only: fixture tree checksums identical before and after a run in each format; the live `specs/telemetry/` checksum unchanged by a run; no call to a writer script.
- Deployed tree, Phase 4:
  - `run-all.sh --only test-delivery-cause-report.sh`: 1 passed, 0 failed.
  - `verify-deploy.sh --only-gate 3,5,13`: exit 1. Gates 3 and 5 PASS. Gate 13 FAIL on one finding, `tmp/mail-guard-audit.log`, a runtime audit log the email extension's `mail-guard.sh` hook writes. This task did not create it and no gate 13 finding names a path this task touched.
  - `verify-touched.sh --task-dir <task dir>` over the 14 touched paths: no PASS verdict. 88 of 90 selected suites passed; 2 NEW failures. `test-verify-deploy-context-budget.sh` fails its baseline case on the same gate 13 finding (14 passed, 1 failed). `test-lint-unit-integration-boundary.sh` fails its live-corpus case on 16 deployed suites with no classification row, none of them this task's (14 passed, 1 failed). The OWED fallback set (`--cost-class free`) ran 102 passed, 0 failed; two context paths with no map row are recorded in `records/full-sweep-owed.jsonl`.
  - Deployed reader, both formats: exit 0, tree unchanged.
- Not run in any dispatch of this task: the complete gate set. It was deferred to the batch stage by the Batch Gate Deferral directive. Gate 13 and the two suites above will be red there until their causes are repaired, so the bar "verify-deploy.sh passes after the redeploy" is not met by anything this task can change.
- Files verified: Yes

## Premise Re-Validation

| Description line | Result at implementation time |
|---|---|
| Source store is the edit target | Confirmed: `.extensions.core.source_dir` is this repository's `agent-system/extensions/core` |
| 6,633 of 7,964 null, 424 open, 470 `fixed_inline`, 437 `worked_around` | Grown, same shape: 6,939 null, 441 open, 528 `fixed_inline`, 465 `worked_around` over 8,373 lines (8,318 issue-origin), read 2026-12-18T10:27Z |
| Month splits and the 686-entry subset | CARRIED-UNVERIFIED, as at plan time; nothing depends on them |
| Six spellings of one scope story | Not confirmed for four of the six; see the end of "Rule-Set Differences" |
| Each cause disposed, or reported as the gap | Implemented; transport is the gap |
| A null resolution means unknown, never resolved | Implemented as three provenance states |

## Impacts

- `/telemetry` has a fourth sub-mode, `--causes`, in this repository's deployed tree. Another repository gets it on its next redeploy.
- A task that depends on "this cause has an open task" can read `disposition` and `disposition_detail` from the reader's JSON form.
- The dispositions record needs the operator's review before any `answered` is read as confirmed.

## Follow-ups

- Gate 13 is red in this repository on `.claude/tmp/mail-guard-audit.log`: the orphan detector's runtime-artifact exclusions do not cover it. No task owns this. It also turns `test-verify-deploy-context-budget.sh` red, whose isolation from the live deployed tree task 877 already names.
- Operator review of `specs/telemetry/cause-dispositions.json`, then set `operator_reviewed` to true.
- The delivery tools should record their named refusals, so immutability deadlock, gate ordering and transport become measurable.
- A `tags.emitter` marker on mechanical writers, so provenance stops depending on text prefixes.
- Rows in `suite-classification.data` for the suites `lint-unit-integration-boundary.sh` reports unclassified: 6 core suites from the source store, 16 from the deployed tree once the solver and git extensions' suites are counted. `test-lint-unit-integration-boundary.sh` is red until they exist. No task owns this.
- No task answers the common half of declaration drift: a task's `file_scope` not naming a path its commit touched.

## References

- specs/868_delivery_friction_causal_ledger/plans/01_delivery-cause-ledger.md
- specs/868_delivery_friction_causal_ledger/reports/01_delivery-cause-ledger-research.md
- specs/868_delivery_friction_causal_ledger/probes/cause-prototype.py
- specs/telemetry/cause-dispositions.json
