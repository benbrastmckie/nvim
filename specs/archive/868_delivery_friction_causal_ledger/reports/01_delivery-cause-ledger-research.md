# Research Report: Task #868

**Task**: 868 - Give every delivery clash a cause: aggregate the ledger per cause and show each cause disposed or as the gap
**Started**: 2026-12-18T07:33:18Z
**Completed**: 2026-12-18T07:45:59Z
**Effort**: 6-8 hours of implementation across four phases (reader and module, dispositions, sub-mode and companion surfaces, redeploy)
**Dependencies**: 852 (completed) - the normalised class, read through `scripts/lib/class-fold.jq`
**Sources/Inputs**:
- Live ledger: `specs/central-errors.jsonl` (8,346 lines at snapshot; it is appended to continuously and stood at 8,350 before this report was finished)
- This repository's own task logs: `specs/*/issues.jsonl` and `specs/archive/*/issues.jsonl` (500 files)
- Source store: `agent-system/extensions/core/scripts/{issue-record.sh,issue-grouping.sh,conclusion-promotion-candidates.sh,orchestrate-conclusion-aggregate.sh,audit-task-proposals.sh}`, `scripts/lib/{class-fold.jq,central-log-lib.sh,scope-excursion-record-lib.sh}`, `context/formats/issue-log.md`, `context/standards/telemetry-guardrails.md`, `context/patterns/telemetry-review-submode.md`, `skills/skill-telemetry/SKILL.md`, `commands/telemetry.md`, `agent-system/extensions/git/scripts/slice-series.sh`
- Task 852's report and summary; `specs/state.json` for the delivery task cluster
**Artifacts**:
- specs/868_delivery_friction_causal_ledger/reports/01_delivery-cause-ledger-research.md
- specs/868_delivery_friction_causal_ledger/probes/cause-prototype.py (the prototype behind the figures in Finding 8)
**Standards**: report-format.md, subagent-return.md
**Landing Target**: a library module - `agent-system/extensions/core/scripts/delivery-cause-report.sh` with its rule module `scripts/lib/delivery-cause.jq`, reached through a new `/telemetry --causes` sub-mode.

## Executive Summary

- The report is buildable as a read-only reader modelled on `conclusion-promotion-candidates.sh`, but three premises in the task record do not hold against the live ledger and change the design.
- **The normalised class cannot be the only input to a cause.** Rows that name a delivery surface span 305 normalised classes, 233 of them singletons. A class-only map leaves four of the six causes empty. The workable rule is the normalised class plus an optional text or tags discriminator, assigned per entry.
- **Row counts measure row-writing, not friction.** 38% of the ledger (3,188 of 8,291 issue rows) is written by scripts. `scope excursion`, the largest class at 2,374 rows, is 80% one task in one repository in November (1,895 rows) and fell from 2,266 rows in November to 108 in December. The report needs to count incidents (distinct repository and task) beside rows.
- **A recorded resolution is often a constant.** 422 of 523 `fixed_inline` and 308 of 463 `worked_around` values are hardcoded by three mechanical emitters. Among agent-written rows 88% carry no resolution. "Recorded" therefore needs a third state beside recorded and silent: written as a constant by the emitter.
- **Three causes have almost no ledger evidence**, because the delivery tools never write to the ledger and `/slice` runs outside any task directory: immutability deadlock (1 row), gate ordering (0 to 2), delivery transport (about 1). They are known from task records, and the report must say so instead of showing a clean zero.
- **The task-to-cause link has no home yet.** No task field links a task to a cause, and task numbers may not appear under `agent-system/**`. Recommended: a hand-maintained `specs/telemetry/cause-dispositions.json` that the report only reads.
- `file_scope` names `scripts/issue-grouping.sh`, which is `/review`'s finding clusterer and never reads the ledger. The real edit set is in `proposed_file_scope`.

## Context & Scope

The task asks for a closed delivery-cause taxonomy over the normalised issue class, aggregation per cause, a disposition per cause (answering task or stated ground, else reported as the gap), honest labelling of what each count rests on, and a strictly read-only report in `/telemetry`'s inquiry posture.

This round read the mechanism the task builds on, re-derived every figure the task record carries, and ran a prototype classifier over the live ledger so that the recommended rule is checked against the corpus it will run on. It did not write any source-store file.

All ledger figures below are from one snapshot of 8,291 issue-origin rows (8,346 lines including 55 event-origin rows), spanning 2026-11-11 to 2026-12-18.

## Findings

### 1. The mechanism the report builds on

- `scripts/lib/class-fold.jq` is the single read-time home of class normalisation (`fold_class`, `class_aliases`, `canon_class`, `most_frequent_raw`). Its alias table holds two entries. It never rewrites a stored value.
- `scripts/conclusion-promotion-candidates.sh` is a complete structural precedent: a foreground reader that imports the module with a probe-or-refuse check, groups by `canon_class`, emits JSON, suppresses nothing, and has a fixture test.
- `specs/central-errors.jsonl` is an envelope log (`central_id`, `recorded_at`, `origin_repo`, `origin_store`, `entry`). It rotates at 20,000 lines to `central-errors.jsonl.1`; no rotated generation exists yet.
- **Owning-repository skip**: rows written in this repository are never promoted into the central log (`central-log-lib.sh`, and `issue-log.md`'s Reading rule). This repository is absent from all 28 `origin_repo` values in the ledger. Its own friction lives in 500 task-local logs holding 3,208 issue rows from 2026-10-04 onward. A report that reads the central log alone can never list the owning repository.
- 55 rows originate from `events.jsonl` (`category == "blocker"`) and carry no `class` field at all.
- One row comes from `/tmp/accept_foreign` (an acceptance replay), and `sapience-app` appears under two different absolute paths (1,488 and 31 rows). `origin_repo` should be rendered verbatim, never by basename.

### 2. `issue-grouping.sh` is not a ledger reader

`scripts/issue-grouping.sh` clusters `/review` findings by file section, severity-derived issue type and key terms. Its only caller is `commands/review.md` Step 5.5. It reads neither `issues.jsonl` nor the central log and does not use `class`. Editing it would change `/review` and add nothing here.

### 3. Carried figures, re-derived

| Figure in the task record | Live measurement | Verdict |
|---|---|---|
| 7,964 entries | 8,346 lines (8,291 issue-origin) | Grown since the record was written |
| scope excursion 2,163; repository configuration 219; transport 107; design-record 92; gate collision 49 | Ledger-wide: 2,374; 432; 434; 236; 380. `sf1-engine` alone before 2026-12-17: 2,163; 224; 112; 87; 49 | The list is one repository's figures presented as ledger-wide |
| 6,633 null, 424 open, 470 fixed_inline, 437 worked_around | 6,864; 441; 523; 463 | Same shape, grown |
| 686 entries naming a slice, request, push, lock, worktree, contention or scope collision | 584 with word-bounded tokens, 770 with loose ones | [CARRIED-UNVERIFIED: task 868 description; the predicate is not stated, and "slice" also matches Python slices and plan slicing] |
| Month splits (113/93, 90/83, 222/166) | Not reproduced | [CARRIED-UNVERIFIED: task 868 description; predicate not stated] |
| Six spellings of one scope story | 1,731 raw classes fold to 1,554 | Confirmed in kind: the fold removes 10% of the spellings; the long tail is semantic |

### 4. Who writes the ledger

Eight scripts write issue rows mechanically: seven call sites and one shared library. They were found with `grep -rn -- '--class' --include=*.sh` over the core, sapience and git extensions, and cross-checked with `grep -rlE 'issue-record\.sh|issue_record |scope_excursion_record_emit' --include=*.sh` over every extension. The second pattern adds only files that mention the script without calling it, and one emitter of `win` rows.

| Class | Emitter | Rows | Resolution written |
|---|---|---|---|
| scope excursion | `git-commit-scoped.sh`, `git-commit-phase.sh` via `scope-excursion-record-lib.sh` | 2,339 | never set (null by construction) |
| repository configuration | `orchestrate-cycle-postflight.sh` (ignored `specs/` tree skip) | 423 | always `fixed_inline` |
| infrastructure/transport unavailable | `postflight-sapience-notes.sh`, `orchestrate-build-dispatch.sh` (vault transport) | 310 | always `worked_around` |
| roadmap regenerate blocked | `orchestrate-conclusion-roadmap.sh` | 59 | always `open` |
| orchestration defect, source store excursion, others | postflight and commit scripts | 57 | mixed |

- Signature-matched mechanical rows: 3,188 of 8,291 (38.5%). No field marks them; they are recognisable only by class plus a `what_happened` prefix.
- Agent-written rows: 5,103. Resolution: 4,505 null (88%), 342 open, 155 worked_around, 101 fixed_inline.
- So the task's fifth requirement needs refining. "An entry is self-reported by the agent that hit the friction" is true of 62% of rows. For the rest, a non-null resolution is a label the script always writes, and a null one is a field the script never sets.

### 5. Rows, events and incidents

- `scope excursion`: 2,374 rows, 2,548 events once `tags.occurrence.count` is applied, 143 distinct (repository, task) pairs. One pair holds 1,895 rows.
- All rows fell from 5,128 in November to 3,163 in December. Agent-written rows held at 2,563 and 2,540, over 20 and 18 days. The task's claim that volume is not falling is right for agent-reported friction and invisible in raw row totals.

### 6. The normalised class does not identify a delivery cause

- 584 rows name a delivery surface. They fall in 305 normalised classes; 233 classes hold one row each; the largest, `gate collision`, holds 37.
- The seed classes each straddle causes. In the prototype, `gate collision` splits into declaration drift 6, territory 2, authority 1 and unassigned 14; `cross-task ownership/territory` into territory 21 and declaration drift 3.
- `infrastructure/transport unavailable` is vault transport almost entirely. Of 12 rows the prototype's delivery-transport rule admitted, one was a delivery read (`gh pr view` returning no JSON).
- Consequence for the acceptance criteria: "every normalised delivery-shaped class maps to exactly one cause" holds only per entry. Stated per class it forces either a wrong merge or an empty report.

### 7. The delivery tools do not write to the ledger

`slice-series.sh` carries a closed table of named refusals (22 `target_not_ancestor`, 23 `path_unassigned`, 24, 25 `glob_empty`, 29 `locked_slice_paths`, 30, 33 `abandon_open_request`, 36 and others). Neither it nor `slice-ci-tracker.sh`, `slice-greenness.sh`, `please-grant.sh`, `guard-git-push.sh` or `git-push-granted.sh` calls `issue-record.sh` or `events-append.sh`. `/slice` is user-invoked in the primary session with no task directory, which `issue-record.sh` requires.

A delivery clash reaches the ledger only when a dispatched agent happens to narrate it. Central-ledger rows naming the refusals: `locked_slice_paths` 0, `abandon_open_request` 0, exit 33 one, `target_not_ancestor` 3, `path_unassigned` 11, `glob_empty` 11.

### 8. Prototype classifier, run over the live ledger

Rules are first-match-wins over (normalised class, optional text discriminator); text-only rules also require a delivery-surface token. Counts merge the two `sapience-app` paths.

| Cause or residue | Rows | Events | Incidents | Classes | Nov / Dec rows | Agent rows with a recorded resolution |
|---|---|---|---|---|---|---|
| declaration-vs-difference drift | 2,464 | 2,638 | 186 | 54 | 2,307 / 157 | 15 of 113 |
| territory contention | 117 | 117 | 95 | 53 | 64 / 53 | 16 of 117 |
| transport (delivery) | 12 | 12 | 11 | 1 | 7 / 5 | 0 of 6 |
| authority mismatch | 9 | 9 | 7 | 7 | 6 / 3 | 0 of 9 |
| immutability deadlock | 1 | 1 | 1 | 1 | 0 / 1 | 0 of 1 |
| gate ordering | 0 | 0 | 0 | 0 | - | - |
| Residue: delivery surface named, cause unassigned | 888 | 888 | 464 | 255 | 405 / 483 | 87 of 464 |
| Residue: backing-service transport, not delivery | 415 | 415 | 256 | 1 | 168 / 247 | 4 of 111 |

- Spot-checks by reading sampled rows, small samples only: territory 12 of 12 plausible; declaration drift (agent rows) about 9 of 12; authority 8 of 9, with one row that is really stacked refusals; immutability 1 of 1; delivery transport 1 of 12.
- 422 of the 888 unassigned rows are the mechanical `repository configuration` skip, which deserves its own named residue.
- Over this repository's own task logs the same rules gave: declaration drift 568 rows (487 mechanical, 193 incidents), territory 137, unassigned 461, backing transport 141, authority 2, immutability 2, gate ordering 1, delivery transport 1.
- The prototype is Python and is evidence, not the deliverable. The final jq rule set will differ in detail and must be re-run.

### 9. Where a disposition can live

- No task field links a task to an issue class or cause. The field census over `active_projects` shows `audit_verdict`, `dependency_rationale`, `roadmap_annotation` and similar, nothing cause-shaped.
- `audit-task-proposals.sh` matches a proposal against the backlog, but its header states it never decides; it is a recall-biased shortlist, not a declared link.
- `rules/no-task-references-in-deliverables.md` forbids task numbers under `agent-system/**`, so the cause-to-task map cannot be written into the rule module. It must live under `specs/**`.
- `specs/telemetry/` already exists as `/telemetry`'s own state directory.
- Task 902 depends on this task and needs "a cause that already has an open task" to be machine-readable.

Candidate dispositions, read from `specs/state.json` at research time, for the operator to confirm:

| Cause | Candidate answering tasks |
|---|---|
| declaration-vs-difference drift | 847 (completed), 862, 880 (not started) |
| authority mismatch | 855, 856 (completed), 857 (not started) |
| immutability deadlock | 866 (not started) |
| gate ordering | 861, 869 (completed), 897 (not started) |
| territory contention | 670, 671, 672, 674, 686 (hold), 897 (not started) |
| transport | none found - the gap, or a ground to be stated |

### 10. The `/telemetry` surface

- `telemetry-guardrails.md` defines four source tiers. Neither `issues.jsonl` nor the central log is one of them, so `/telemetry` does not read the issue ledger today.
- Sub-mode specifications are extracted to `context/patterns/telemetry-<submode>-submode.md` and reached by a one-line stub in `SKILL.md`, per `mode-gated-section-loading.md`.
- `--review` may write an optional `review-log.json`. The task requires that this report write nothing, so the new sub-mode must not inherit that option.
- No test or lint constrains the prose of `SKILL.md` or `commands/telemetry.md`.

### Generated/Derived Companion Surfaces

`.claude-extensions.json` declares no `coupled_generated_surfaces`. The surfaces below were found by tracing every reference to `conclusion-promotion-candidates` and `telemetry-review-submode` in the source store; the list is [COVERAGE-UNVERIFIED: `grep -rln 'conclusion-promotion-candidates'` and `grep -rln 'telemetry-review-submode'` over agent-system/ / both patterns follow one precedent each, and no structurally different sweep, such as running the deploy gates against a scratch addition, was made].

| Surface | Owner | Hand-authored part |
|---|---|---|
| `core/manifest.json` `provides.scripts` (new script, jq module, test) | `sync-manifest-scripts.sh` | none |
| `core/index-entries.json` entry and `line_count` for the new context file; `line_count` of any edited context file | `generate-context-line-counts.sh --write` for `line_count` | `summary`, `keywords`, `load_when` are hand-written |
| `scripts/tests/suite-classification.data` row for the new test | hand-edited data | whole file |
| `core/README.md` command row; `merge-sources/claudemd.md` command row (renders into `.claude/CLAUDE.md`) | hand-edited; CLAUDE.md is regenerated on deploy | both rows |
| `context/formats/issue-log.md`, "Where Normalisation Lives": its sentence naming the consumers of `class-fold.jq` gains a third | hand-edited; its `line_count` follows | whole sentence |
| `.claude/**` and `.claude-extensions.json` | `deploy-headless.sh` | none |

`scripts/tests/suite-cost-hints.txt` is advisory and is in sibling task 900's declared scope; leave it alone.

## Decisions

- **D1**: Assign causes per entry with a rule table keyed on the normalised class plus an optional discriminator. A class-only map was measured and rejected (Finding 6).
- **D2**: Do not edit `issue-grouping.sh`. Build a new reader and module beside `conclusion-promotion-candidates.sh`.
- **D3**: Report three units per cause - rows, occurrence-weighted events, incidents - and lead with incidents.
- **D4**: Never derive a cause's disposition from the `resolution` field. Disposition comes only from the dispositions file; `resolution` is rendered as evidence with its provenance.
- **D5**: Keep cause definitions in the source store and the task links under `specs/`, because of the task-reference rule.
- **D6**: Emitting delivery refusals into the ledger is real and needed, but it is outside this task's stated exclusions and scope; it is recorded as a follow-up, not folded in.
- **D7**: No `user_decision` is raised. Every choice above is reversible inside this repository and is recorded here for the planner.

## Recommendations

1. **Add `scripts/lib/delivery-cause.jq`** importing `class-fold`. It holds, as data: the six causes with their falsifiable statements; the named residues; the emitter-signature table from Finding 4; the ordered rule table; and a `classify` function returning one cause or residue per entry plus the rule that matched. The rule set was prototyped against the corpus (Finding 8); the final jq rules are [CORPUS-UNVERIFIED: specs/central-errors.jsonl and this repository's task logs / the jq rule table as finally written, which will differ from the Python prototype].

   Proposed falsifiable statements (the cause is present when the statement is false for a delivery step):
   - *declaration-vs-difference drift*: every path in the difference is matched by the declaration as authored, and every declared entry matches something.
   - *authority mismatch*: the verdict acted on was read from the forge at the time of the act.
   - *immutability deadlock*: a pushed or open slice can be repaired without a human closing its request.
   - *gate ordering*: no refusal is reached before the check whose result would have made it moot.
   - *territory contention*: each path is written by at most one run at a time.
   - *transport*: the remote a delivery step needed was reachable and answered.

   Named residues: `repository-configuration skip`, `backing-service transport`, `delivery surface named, cause unassigned`, `no class (event-origin row)`, and `not delivery-shaped` (a total only).

2. **Add `scripts/delivery-cause-report.sh`**, a foreground reader. It reads the central log, its rotated generation when present, and this repository's own task logs, labelling each source. It emits JSON by default and a text rendering on request. Per cause: rows, events, incidents, window, `origin_repo` values verbatim, evidencing entry ids, the class variants, and a class-by-cause cross-tab. It exits 0 whatever the counts are, and writes nothing.

3. **Label every figure with what it rests on**: `recorded by an agent`, `constant written by the emitter`, or `silent`. A cause whose agent-written evidence is entirely silent is rendered as undisposed in the ledger's own record, with that stated. A cause with fewer evidencing rows than a small stated floor is rendered with the note that its tools do not write to the ledger.

4. **Read dispositions from `specs/telemetry/cause-dispositions.json`**, keyed by cause id, each with a list of task numbers and an optional ground. Resolve each number against `specs/state.json` and the archive and render its live status. A cause with no resolvable task and no ground is the gap; so is every cause when the file is absent. For a completed answering task, also show rows recorded after its completion, with the caveat that other repositories receive a fix only on their next redeploy. The report never creates or edits this file. The alternative, a per-task field in `state.json`, serves task 902 more directly but needs a schema and writer change; the planner should choose with 902 in view.

5. **Add `/telemetry --causes`** as a fourth sub-mode, specified in `context/patterns/telemetry-causes-submode.md`: read-only, no mutation gate (the stated exemption `--review` already has), no log entry of any kind, and a funnel line that names `/task` or `/telemetry --meta` for a gap without invoking either. State there that the issue ledger is a source outside the four tiers.

6. **Test with a fixture ledger** (`scripts/tests/test-delivery-cause-report.sh`): spelling variants reach one cause; one class splits across causes by discriminator; an emitter constant is not counted as recorded; an all-silent cause is undisposed; occurrence weighting and incident counting; event-origin rows reach their residue; answered, grounded and gap dispositions; an unresolvable task number; absent ledger gives an empty report and exit 0; and a before-and-after checksum of the ledger, the dispositions file and the tree proving nothing was written.

7. **Suggested phases**: (1) module, reader and test; (2) dispositions and rendering; (3) sub-mode specification, skill and command edits, companion surfaces; (4) redeploy and `verify-deploy.sh`.

8. **Follow-ups outside this task**: have the delivery tools record their named refusal (through `events-append.sh`, which accepts a null task) so the three thin causes become measurable; add a `tags.emitter` marker to mechanical writers so provenance stops depending on text prefixes; add the six missing `suite-classification.data` rows.

## Risks & Mitigations

- **Text discriminators are heuristics over free prose.** Mitigation: every rule is data with a name; the report prints which rule matched each entry and the size of the unassigned residue, and the test pins each rule with a fixture row.
- **The unassigned residue is larger than most causes (464 agent rows).** Mitigation: it is a named, counted residue with its entries listed, which is the honest state; shrinking it is curation over time, not a reason to loosen rules.
- **A reader takes a thin cause for a solved one.** Mitigation: Recommendation 3's floor note, and D4.
- **Task numbers are renumbered by vault operations.** Mitigation: the dispositions file sits under `specs/` beside the other number-bearing records, and an unresolvable number renders as the gap instead of failing.
- **Shared tree.** Task 900 edits `verify-deploy.sh`, `run-all.sh` and `suite-cost-hints.txt` this cycle; task 902 later edits `SKILL.md` and `commands/telemetry.md` and is ordered after this task. Mitigation: touch none of 900's three files; re-read the telemetry files before editing.
- **The ledger moves while it is read.** Mitigation: read each file once into one jq pass and print the line count the figures are from.

## Context Extension Recommendations

None. This is a meta task; its own deliverables are the documentation.

## Appendix

- Normalised class census: `jq -L agent-system/extensions/core/scripts/lib -r 'import "class-fold" as cf; select(.origin_store=="issues.jsonl") | .entry.class | cf::canon_class' specs/central-errors.jsonl | sort | uniq -c | sort -rn`
- Emitter search: `grep -rn -- '--class' --include=*.sh` over `core/scripts`, `core/hooks`, `sapience/scripts`, `git`; cross-check `grep -rlE 'issue-record\.sh|issue_record |scope_excursion_record_emit'`.
- Delivery tools: `grep -n 'issue-record\|events-append\|system-defect'` over the git extension's scripts and hooks and the push guard and wrapper returned nothing.
- Prototype and its usage line: `specs/868_delivery_friction_causal_ledger/probes/cause-prototype.py`.
- `lint/lint-unit-integration-boundary.sh` reports 6 unclassified suites in the source store, including `test-conclusion-promotion-candidates.sh`; `verify-deploy.sh` does not run that lint.
