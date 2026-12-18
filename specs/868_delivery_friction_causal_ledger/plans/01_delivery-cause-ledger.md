# Implementation Plan: Task #868

- **Task**: 868 - Give every delivery clash a cause: aggregate the ledger per cause and show each cause disposed or as the gap
- **Status**: [IMPLEMENTING]
- **Effort**: 6.75 hours
- **Dependencies**: 852 (completed) - the normalised class, read through `scripts/lib/class-fold.jq`
- **Research Inputs**: specs/868_delivery_friction_causal_ledger/reports/01_delivery-cause-ledger-research.md
- **Artifacts**: plans/01_delivery-cause-ledger.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

The issue ledger detects delivery friction and nothing turns it into causes or closes the loop
from a cause to a fix. This plan adds a read-only reader (`delivery-cause-report.sh`) with a jq
rule module (`lib/delivery-cause.jq`) that assigns every ledger entry to one of six falsifiably
defined delivery causes or a named residue, aggregates per cause, joins a hand-maintained
dispositions record, and renders each cause as answered, grounded, or the gap. It is reached
through a fourth `/telemetry` sub-mode, `--causes`. Done when the report renders over the live
ledger with every figure labelled by what it rests on, writes nothing, and the deploy gates pass
after the redeploy.

### Research Integration

Integrated from `reports/01_delivery-cause-ledger-research.md`:

- **Finding 6 / D1**: the normalised class alone cannot identify a cause (584 delivery-surface
  rows span 305 normalised classes). Causes are assigned per entry by an ordered rule table keyed
  on the normalised class plus an optional text discriminator.
- **Finding 4 / 5 / D3**: 38% of rows are written by scripts whose `resolution` is a constant;
  one task wrote 1,895 of the `scope excursion` rows. The report counts rows, occurrence-weighted
  events and incidents, leads with incidents, and labels resolution provenance in three states.
- **Finding 7**: the delivery tools never write to the ledger, so three causes have almost no
  evidence. A thin cause is rendered with that stated, never as a clean zero.
- **Finding 9 / D4 / D5**: no task field links a task to a cause, and task numbers may not appear
  under `agent-system/**`. Dispositions live in a `specs/`-side record the report only reads.
- **Finding 2 / D2**: `scripts/issue-grouping.sh` is `/review`'s finding clusterer and is not
  edited, although the task's declared `file_scope` names it.
- **Finding 10**: the issue ledger is outside `/telemetry`'s four source tiers; the new sub-mode
  says so.

### Premise Re-Validation

Checked at plan time against the research report and live state (ledger at 8,358 lines):

| Description line | Result |
|---|---|
| Source store is the edit target under `agent-system/extensions/core/` | Confirmed: `.claude-extensions.json` resolves `core`'s `source_dir` to this repository's own `agent-system/extensions/core` |
| 6,633 of 7,964 null, 424 open, 470 `fixed_inline`, 437 `worked_around` | Grown, same shape: re-derived now as 6,873 null, 441 open, 526 `fixed_inline`, 463 `worked_around` over 8,303 issue-origin rows |
| Class counts given as ledger-wide (2,163 / 219 / 107 / 92 / 49) | Refuted as ledger-wide by the report; re-derived now: `scope excursion` 2,375, `repository configuration` 435, `infrastructure/transport unavailable` 434, `gate collision` 380, `design record defect or ambiguity` 236 |
| Month splits 113/93, 90/83, 222/166 and the 686-entry subset | CARRIED-UNVERIFIED: task 868 description; the predicate is not stated. Nothing in this plan depends on them |
| Six spellings of one scope story | Confirmed in kind by the report (1,731 raw classes fold to 1,554) |
| "Each cause is disposed ... a cause with neither is the gap" and "a null resolution means unknown, never resolved" | Carried as requirements (Goals below), refined by Finding 4: "self-reported by the agent" holds for about 62% of rows, so provenance has three states, not two |

The report's "28 `origin_repo` values" is not carried: a plan-time re-derivation gives 17.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_path` was not provided in this dispatch; no roadmap consultation was made. Three
follow-ups for `/roadmap` or `/task` are listed under Artifacts & Outputs.

## Goals & Non-Goals

**Goals**:
- Six causes defined by a falsifiable statement each, in one rule module, as data.
- A total, single-valued classification: every ledger entry gets exactly one cause, one named
  residue, or the counted `not-delivery-shaped` total.
- Per cause: incidents, events, rows, window, repositories (verbatim `origin_repo`), evidencing
  entry ids, and the class variants that reached it.
- Per cause: a disposition of `answered` (task named with its live status), `grounded`, or `gap`.
- Every figure labelled `recorded by an agent`, `constant written by the emitter`, or `silent`.
- A reader that writes nothing, files nothing, and exits 0 whatever the counts are.
- `/telemetry --causes` as the surface, in `--review`'s read-only posture.

**Non-Goals**:
- Any change to `issue-record.sh`'s write-time schema, or any relabelling of stored entries.
- Any gate, refusal or exit status driven by a cause count.
- Making the delivery tools write their named refusals to the ledger (follow-up).
- A `tags.emitter` marker on mechanical writers (follow-up).
- Editing `scripts/issue-grouping.sh`, `verify-deploy.sh`, `run-all.sh` or
  `scripts/tests/suite-cost-hints.txt` (the last three are a concurrent task's territory).
- Reading this repository's own `specs/events.jsonl` blockers: they carry no class and would
  land only in a residue.
- A new field on task records in `specs/state.json`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Text discriminators are heuristics over free prose and misassign entries | M | H | Every rule is named data; the report prints the matching rule per entry and the size of the unassigned residue; Phase 1 re-runs the rule set over the live corpus and spot-reads samples before the test pins it |
| The jq rule set diverges from the Python prototype's figures | M | M | Phase 1 records its own per-cause counts and explains each divergence by a named rule difference; no rule is tuned to hit a carried number |
| A reader takes a thin cause for a solved one | H | M | Thin-evidence note below a stated floor; disposition never derived from `resolution` (D4) |
| Agent-seeded disposition links show a loop closed that is not | H | M | The dispositions record carries `operator_reviewed: false` until the operator sets it; the report prints that status in its header (D5) |
| Eager-context budget: 179 bytes of headroom (gate 20: 80,521 of 80,700) and `merge-sources/claudemd.md` is in the eager set | H | M | The command-row edit is held to a net growth of at most 20 bytes and gate 20 is re-run immediately after it in Phase 3; if siblings have consumed the headroom, tighten the row's wording to net zero instead of raising the baseline |
| Shared tree: other dispatches edit `manifest.json` and `index-entries.json` concurrently | M | H | Use the narrowed writers (`--write --only`) and single-row `Edit` insertions; never pipe either file whole through `jq`; re-read before editing |
| Candidate answering tasks are renumbered or merged by the open-backlog consolidation task | L | M | The record lives under `specs/`; an unresolvable number renders as unresolved and, with no other answer, as the gap |
| Task-number or draft-history language lands under `agent-system/**` | M | M | Fixtures use small synthetic numbers as JSON values only; gate 4 is run in Phases 3 and 4; the sub-mode file states the current design only |
| The ledger is appended while it is read | L | H | One pass per source; the report prints the line count its figures are from |

## Decisions

- **D1 - Per-entry classification.** The acceptance bar "every normalised delivery-shaped class
  maps to exactly one cause or a named residue" is met per entry, because the report's Finding 6
  measured that a per-class map forces a wrong merge or an empty report. The report also emits a
  class-by-cause cross-tab that marks every normalised class straddling more than one cause, so
  the per-class picture stays visible. Rejected: a class-only map.
- **D2 - Dispositions live in `specs/telemetry/cause-dispositions.json`.** Rejected: a per-task
  field in `specs/state.json` (needs a schema, validator and writer change in territory other
  dispatches are editing, and the reader's JSON output already gives a dependent task the
  machine-readable "this cause has an open task" answer); the rule module (the task-reference
  rule forbids task numbers under `agent-system/**`).
- **D3 - Three counting units, incidents first.** An incident is a distinct
  (`origin_repo`, `task_dir`) pair; an event applies `tags.occurrence.count`; a row is a line.
- **D4 - A disposition is never derived from `resolution`.** `resolution` is rendered as
  evidence with its provenance; the disposition comes only from the dispositions record.
- **D5 - The dispositions record is seeded once, by the implementer, and marked unreviewed.**
  The report never creates or edits it. No `user_decision` is raised: the links are reversible,
  hand-editable, and visibly labelled until the operator confirms them.
- **D6 - Pre-redeploy phases run the checks that own their edits; the selector-mapped suites run
  once, in Phase 4.** `suite_selection_select` maps the registry files to 50 and 58 existing
  suites by basename. Run before the redeploy they would execute against a deployed tree that
  lacks this task's files, so they run once after it, over the task's full touched set.
- **D7 - Own-repository rows are read from task-local logs.** The central log skips the owning
  repository by construction, so the reader reads `specs/central-errors.jsonl`, its rotated
  generation when present, and `specs/*/issues.jsonl` plus `specs/archive/*/issues.jsonl`, all
  under its own `REPO_ROOT`, labelling each source. The two sets are disjoint in every
  repository: an owning repository promotes nothing into its own central log, and a consuming
  repository holds no central log.

## Recorded Gate Baseline

Measured at plan time at commit `374304911` (the source store is byte-identical at `6245cc3b8`,
the head when measurement finished), with no uncommitted change under `agent-system/`:

| Check | Baseline |
|---|---|
| `verify-deploy.sh --only-gate` 1, 2, 3, 4, 5, 6, 7, 9, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 26, 27, 28, 29, 30, 33 | PASS, 0 failures (three runs, exit 0 each) |
| Gate 20 detail | eager load 80,521 B of an 80,700 B baseline |
| `sync-manifest-scripts.sh --check` | PASS, 0 missing, 0 absent |
| `generate-context-line-counts.sh --check` | PASS |
| `lint/lint-unit-integration-boundary.sh` | FAIL, 6 violations across 219 discovered suites (not part of `verify-deploy.sh`) |
| Gates 8, 31 (shell suites), 10, 25, 32 | Not measured: the full battery exceeds one foreground call on a tree shared with concurrent dispatches. Their criterion is `--fail-on-new` against `tests/known-failures.txt`, which is how `verify-touched.sh` and the orchestration close read them |

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel.

### Phase 1: Rule Module, Reader and Fixture Suite [COMPLETED]

**Goal**: A read-only reader classifies every ledger entry to one cause or residue, aggregates
per cause with honest provenance, and is pinned by a fixture suite and checked against the live
corpus.

**Tasks**:
- [x] Read the precedents before writing: `scripts/conclusion-promotion-candidates.sh` (reader
      shape, probe-or-refuse module load, `REPO_ROOT` / `deploy-root-guard.sh` handling),
      `scripts/lib/class-fold.jq`, `scripts/tests/test-conclusion-promotion-candidates.sh`
      (suite shape that satisfies gates 27, 29, 30 and 33), and `context/formats/issue-log.md`'s
      "Central Cross-Repo Log" section (envelope fields). *(completed)*
- [x] Write `scripts/lib/delivery-cause.jq`, importing `class-fold`. As data: the six causes
      (`declaration-drift`, `authority-mismatch`, `immutability-deadlock`, `gate-ordering`,
      `territory-contention`, `transport`), each with a name and the falsifiable statement in
      the report's Recommendation 1; the residues (`repository-configuration-skip`,
      `backing-service-transport`, `delivery-unassigned`, `no-class`) and the total-only
      `not-delivery-shaped`; the emitter-signature table (class plus `what_happened` prefix);
      the delivery-surface token pattern; the ordered, named rule table; the thin-evidence
      floor. As functions: `provenance` (`recorded` / `emitter-constant` / `silent`) and
      `classify` (one `{kind, id, rule}` per entry, first match wins; a text-only rule also
      requires a delivery-surface token). Start the rule table from
      `probes/cause-prototype.py` and add the `repository-configuration-skip` rule. The header
      states the read-time-only constraint `class-fold.jq` states. *(completed: thirteen named rules; a class_pattern field added for the territory spelling tail; canon restated locally around a jq 1.8.2 nested-import abort)*
- [x] Write `scripts/delivery-cause-report.sh`: `--format json|text` (default `json`) and
      `--help`; honours a pre-set `REPO_ROOT`; probes the module and refuses loudly if it cannot
      load; reads each source in one tolerant pass (an unparseable line is counted, never
      fatal); keeps `kind == "issue"` rows from task-local logs. Emits `sources[]` (label, path,
      present, line count, unparseable count), `causes[]` (all six always present, zero rows
      included), `residues[]`, `not_delivery_shaped`, and `class_cross_tab[]`. Per cause:
      `incidents`, `events`, `rows`, `window`, `repositories[]` verbatim, `by_source`,
      `class_variants[]`, `resolution_basis` (the three provenance counts), `ledger_record`
      (`all-silent`, `some-recorded` or `no-agent-rows`), `thin_evidence`, and `evidence[]`
      (entry id, source, `origin_repo`, `task_dir`, matching rule). No file is written, no
      writer script is called, and the exit status is 0 for every count; 1 is a usage error. *(completed: text rendering of the Phase 1 fields included)*
- [x] Re-run the rule set over the live corpus from the source store
      (`REPO_ROOT="$(git rev-parse --show-toplevel)" bash agent-system/extensions/core/scripts/delivery-cause-report.sh`)
      and record the per-cause incidents, events and rows for the implementation summary. Read
      at least ten sampled rows per cause (all of them for a cause with fewer) and record how
      many are plausible. Explain any divergence from the report's Finding 8 table by a named
      rule difference; do not tune a rule to reach a carried figure. *(completed: 11,590 entries; spot-read tallies recorded in the progress file)*
- [x] Write `scripts/tests/test-delivery-cause-report.sh` over a fixture ledger, resolving its
      subjects `deploy-tree-first` and declaring each, as the precedent suite does. Cases:
      spelling variants reach one cause; one normalised class splits across two causes by
      discriminator and the cross-tab marks it straddling; rule order and the reported rule
      name; a text-only rule without a delivery-surface token does not fire; an emitter-signature
      row is `emitter-constant` even with a non-null resolution; an all-silent cause reports
      `all-silent`; occurrence weighting and incident counting; an event-origin row reaches
      `no-class`; each residue; two repositories sharing a basename stay distinct; the rotated
      generation and task-local logs are read and labelled, a `kind: win` row is excluded; an
      absent ledger gives six zero-row causes and exit 0; an unparseable line is counted; a
      checksum of every file in the fixture tree is identical before and after; unknown
      argument and `--help` exit 1. *(completed: 19 cases)*
- [x] Register the new files: `bash .claude/scripts/sync-manifest-scripts.sh --write --only`
      with the three new script paths, and add one TAB-separated row
      (`unit`, reason `-`) for the suite to `scripts/tests/suite-classification.data` in sorted
      position with the `Edit` tool. *(completed: three manifest rows via the narrowed writer after staging the files by explicit path; one classification row)*

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The phase adds three files nothing else imports and two registry rows, so its covering checks are the direct source-store run of the new fixture suite, `bash .claude/scripts/sync-manifest-scripts.sh --check` for the derived `provides.scripts` rows, and `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh` for the classification row; `suite_selection_select`, run once over this phase's whole declared path set at plan time, maps the two registry files to 50 existing suites by basename, and those run once in Phase 4's touched-path pass, after the redeploy gives them a deployed tree that contains this phase's files.

**Scope Hypothesis**: (a) The per-cause figures in the report's Finding 8 (declaration drift
2,464 rows / 186 incidents, territory 117 / 95, delivery transport 12 / 11, authority 9 / 7,
immutability 1 / 1, gate ordering 0) are carried from the research report at an 8,291-row
snapshot and are hypotheses; confirm by the live re-run above. (b) `provides.scripts` gains
exactly three entries; confirm with `sync-manifest-scripts.sh --check` before the write. If the
tool derives from the tracked tree and does not see untracked files, stage the three files by
explicit path first; if it still reports nothing, insert the three entries in `manifest.json`
by hand with `Edit`. (c) The emitter-signature table has the rows in the report's Finding 4;
confirm each prefix with a `grep` of the named emitter script before encoding it.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/delivery-cause.jq` - NEW: causes, residues, emitter signatures, rule table, and the provenance and classify functions
- `agent-system/extensions/core/scripts/delivery-cause-report.sh` - NEW: the read-only reader (classification, aggregation, provenance, JSON output)
- `agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh` - NEW: fixture suite
- `agent-system/extensions/core/manifest.json` - `provides.scripts` gains the three new entries (derived surface, reconciled in this phase)
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one row for the new suite

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh`
  exits 0 with every case passing. The explicit mode is the true read: no deployed copy of
  these files exists before Phase 4.
- `bash .claude/scripts/sync-manifest-scripts.sh --check` exits 0.
- `bash agent-system/extensions/core/scripts/lint/lint-unit-integration-boundary.sh` is
  baseline-unchanged at 6 violations (measured at `374304911`), none naming the new suite; read
  the violation list, not the exit status, which is non-zero at baseline.
- The live re-run emits all six causes and the residues, and the sum of every cause, residue
  and `not_delivery_shaped` row count equals the issue-row total the report prints for its
  sources.
- `grep -nE 'issue-record\.sh|events-append\.sh|state-write\.sh' agent-system/extensions/core/scripts/delivery-cause-report.sh`
  finds no call, and a read-through finds no redirection to a file.
- Gates 3, 5 and 13 (deployed-vs-source comparison) are deferred by name to Phase 4; they
  cannot pass before the redeploy and that is not a deviation.

---

### Phase 2: Dispositions, Honesty Labels and the Text Rendering [COMPLETED]

**Goal**: Each cause shows the task that answers it, the ground it stands on, or that it is the
gap; every rendered figure says what it rests on.

**Tasks**:
- [x] Extend the reader to read `specs/telemetry/cause-dispositions.json` under `REPO_ROOT`
      when present: `{"schema": 1, "operator_reviewed": false, "causes": {"<cause-id>":
      {"tasks": [{"number": N, "basis": "..."}], "ground": "..." }}}`. Resolve each number
      against `specs/state.json` `active_projects` and `specs/archive/state.json`
      (`completed_projects`, `archived_projects`) and attach title and live status. *(completed: an optional per-cause note field is also read)*
- [x] Compute `disposition` per cause: `answered` when at least one listed task resolves and is
      not abandoned; `grounded` when no task answers and `ground` is non-empty; `gap`
      otherwise. An unresolvable or abandoned number is listed as such and does not answer.
      Every cause is `gap` when the record is absent or unparseable, with that stated in
      `dispositions_file` (`present`, `parse_ok`, `operator_reviewed`). For an answering task
      whose status is completed, add `rows_after_completion` counted from that task's
      `last_updated` (or `archived_at`), with the caveat that another repository receives a
      fix only on its next redeploy; when no timestamp is available emit `null` and the reason. *(completed: rows after completion carry their own provenance split)*
- [x] Add `--format text`: a header (each source with its line count, the dispositions record's
      presence and review status); one block per cause in fixed order (name, falsifiable
      statement, incidents / events / rows, the provenance split in the words
      `recorded by an agent`, `constant written by the emitter`, `silent`, window,
      repositories, disposition, and the first ten evidence ids with a remainder count); the
      thin-evidence note for a cause under the floor; `undisposed in the ledger's own record`
      for an `all-silent` cause, never `fixed`; the residues; the straddling classes; and a
      closing line that the report files nothing and that a gap is filed through `/task` or
      `/telemetry --meta`. *(completed)*
- [x] Extend the fixture suite: answered by an open task; answered by a completed task with
      rows after completion; grounded; gap by omission; every cause a gap when the record is
      absent; unparseable record; unresolvable number; abandoned task; a task resolved from the
      archive; `operator_reviewed: false` rendered in the header; every count line of the text
      rendering carries a provenance label; the dispositions record's checksum is unchanged. *(completed: five cases, 24 in the suite)*
- [x] Seed `specs/telemetry/cause-dispositions.json` with `operator_reviewed: false`. For each
      candidate below, read the task's description and keep the link only if the description
      addresses the cause's falsifiable statement, writing that reason as `basis`; leave a
      cause with no kept link and no ground you can state without an entry, so it renders as
      the gap. *(completed: 847, 862, 880 / 855, 856 / 880 / 861, 869, 897 / 670, 686 kept; 857 and 866 dropped as abandoned, 671, 672, 674 as enabling work, 897 under territory; transport left as the gap)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select`, run once over this phase's whole declared path set at plan time, returns `__FULL_SWEEP__` alone, because the three source files do not exist before Phase 1 and nothing maps a `specs/telemetry/` record; once Phase 1 lands they are covered by this phase's own fixture suite (its third `Files to modify` entry, extended here), whose direct source-store run plus `jq empty` over the seeded record is the covering check.

**Scope Hypothesis**: The candidate answering tasks are carried from the report's Finding 9 and
were re-derived against `specs/state.json` at plan time: declaration drift 847 (completed),
862, 880 (not started); authority mismatch 855, 856 (completed), 857 (not started);
immutability deadlock 866 (not started); gate ordering 861, 869 (completed), 897 (not
started); territory contention 670, 671, 672, 674, 686 (hold), 897; transport none. Whether
each task actually answers its cause is a hypothesis; confirm by reading each description, and
re-read statuses, since the open-backlog consolidation task may merge or renumber them.
`last_updated` as a completed task's completion time is also a hypothesis; confirm by reading
one completed record.

**Files to modify**:
- `agent-system/extensions/core/scripts/delivery-cause-report.sh` - dispositions join, `--format text`
- `agent-system/extensions/core/scripts/lib/delivery-cause.jq` - any shared constant the rendering needs: the thin-evidence floor wording and the fixed cause order
- `agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh` - disposition and rendering cases
- `specs/telemetry/cause-dispositions.json` - NEW: the seeded, hand-maintained dispositions record

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh`
  exits 0 with every Phase 1 and Phase 2 case passing.
- `jq empty specs/telemetry/cause-dispositions.json` exits 0, and every `number` in it resolves
  in `specs/state.json` or `specs/archive/state.json`.
- The live text rendering from the source store shows all six causes, each with exactly one of
  `answered`, `grounded` or `gap`, and no count line without a provenance label.
- `git status --short specs/telemetry` after a live run shows only the seeded record this phase
  itself wrote; the reader changed nothing.

---

### Phase 3: The Causes Sub-Mode and Companion Surfaces [COMPLETED]

**Goal**: `/telemetry --causes` reaches the reader, and every surface that enumerates the
sub-modes or the consumers of `class-fold.jq` is true again.

**Tasks**:
- [x] Write `context/patterns/telemetry-causes-submode.md` as the complete specification,
      modelled on `telemetry-review-submode.md`: strictly read-only; the stated exemption from
      the mutation gate; no log entry of any kind (it does not inherit `--review`'s optional
      log); the one invocation (`delivery-cause-report.sh --format text`, in the chained
      relative form `telemetry-guardrails.md` requires); `--dry-run` a no-op; `--verbose`
      adding the class cross-tab and full evidence from the JSON form; the funnel rule (names
      `/task` or `/telemetry --meta` for a gap, invokes neither); the statement that the issue
      ledger is a source outside the four tiers; how to read incidents, the three provenance
      labels, the thin-evidence note, and the dispositions record's review status. State the
      current design only: no task numbers, no draft-history phrasing. *(completed)*
- [x] Edit `skills/skill-telemetry/SKILL.md`: frontmatter `description`, the opening paragraph
      and its source list, the skeleton's sub-mode counts, the stated exemptions (now three
      read-only sub-modes), a `### Sub-Mode: causes` stub in the existing one-line form, the
      dispatch-table row, and a line under the log schemas that `causes` writes no log. *(completed)*
- [x] Edit `commands/telemetry.md`: purpose, the dispatch list and its counts, the parse block,
      the section table, the results block, the log step, both error lists (usage string,
      available flags), and the reads list (the issue ledger and the dispositions record);
      nothing is added to the writes list. *(completed)*
- [x] Edit `context/standards/telemetry-guardrails.md`: both sub-mode enumerations, and one
      short statement that the issue ledger is not one of the four tiers and is read only by
      `--causes`, through the reader. *(completed)*
- [x] Edit `context/formats/issue-log.md`, "Where Normalisation Lives": the sentence naming the
      consumers of `class-fold.jq` gains the reader. *(completed)*
- [x] Add the index entry for the new pattern file to `index-entries.json` (copy the shape of
      the `patterns/telemetry-review-submode.md` entry; `load_when.commands` `/telemetry`,
      `on_demand` true) with the `Edit` tool, then reconcile derived counts with
      `bash .claude/scripts/generate-context-line-counts.sh --write --only` naming the new file,
      `telemetry-guardrails.md` and `issue-log.md`. *(completed)*
- [x] Registration-description review: read the `summary` of the `standards/telemetry-guardrails.md`
      and `formats/issue-log.md` entries in `index-entries.json` against the edited content and
      revise each or record why it still holds; confirm by `grep` whether `README.md` carries a
      row for either context file and reach the same conclusion there. *(completed: guardrails summary revised to name the ledger's place outside the tiers; issue-log summary still holds, since only a consumer was added; README.md carries no row for either context file)*
- [x] Edit the `/telemetry` command row in `README.md` and in `merge-sources/claudemd.md`
      (usage gains `--causes`; the description names the per-cause report). Hold the
      `claudemd.md` row to a net growth of at most 20 bytes by tightening its wording, then run
      gate 20 at once. *(completed: claudemd.md row grew 2 bytes; gate 20 at 80,523 B of 80,700 B)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-deploy.sh --only-gate 4,15,19,20,24,26 "$(git rev-parse --show-toplevel)"` together with `bash .claude/scripts/generate-context-line-counts.sh --check` covers this phase's prose, index and budget edits from the source store alone (task-reference lint, lifecycle status-variable lint, branch-gated section threshold, eager-context budget, dead-command recommendations, README table), every one green at the recorded baseline; `suite_selection_select`, run once over this phase's whole declared path set at plan time, maps these registry and skill files to 58 existing suites by basename, and those run once in Phase 4's touched-path pass after the redeploy.

**Scope Hypothesis**: (a) The sub-mode enumerations sit at `commands/telemetry.md` lines 7, 26,
32 and 67, `skills/skill-telemetry/SKILL.md` lines 9, 31 and 54, and
`context/standards/telemetry-guardrails.md` lines 4 and 172 (found at plan time with
`grep -nE 'three|3 sub-modes|--dream'`); re-run the grep before editing, since a later task
edits the first two files. (b) No file outside the eight listed below enumerates the sub-modes:
`grep -rln -- '--dream' agent-system/` returned seven files at plan time, six of the eight
below plus `telemetry-dream-submode.md`, which needs no edit; re-run to confirm. (c) The eager-context
estimate: gate 20 stood at 80,521 B at plan time; with this phase's growth held to at most
20 bytes the total is 80,541 B. Confirm with the gate itself, not arithmetic.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/telemetry-causes-submode.md` - NEW: the complete `--causes` specification
- `agent-system/extensions/core/skills/skill-telemetry/SKILL.md` - fourth sub-mode: description, counts, exemptions, stub, dispatch row, no-log line
- `agent-system/extensions/core/commands/telemetry.md` - fourth sub-mode: parsing, table, results, errors, reads
- `agent-system/extensions/core/context/standards/telemetry-guardrails.md` - sub-mode enumerations; the issue ledger as a source outside the four tiers
- `agent-system/extensions/core/context/formats/issue-log.md` - third consumer of `class-fold.jq`
- `agent-system/extensions/core/index-entries.json` - new entry; derived `line_count` for the three context files; `summary` review targets for the guardrails and issue-log entries
- `agent-system/extensions/core/README.md` - `/telemetry` command row; registration-description review target
- `agent-system/extensions/core/merge-sources/claudemd.md` - `/telemetry` command row, within the eager-context budget

**Verification**:
- The Tier Justification's gate subset exits 0, with gate 20 reporting an eager load at or
  under 80,700 B. All six gates were green at `374304911`, so the criterion is absolute.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0.
- `grep -c 'causes' agent-system/extensions/core/skills/skill-telemetry/SKILL.md agent-system/extensions/core/commands/telemetry.md`
  is non-zero for both, and `grep -rnE 'three (vault-independent )?(telemetry )?sub-modes|3 sub-modes'`
  over the three edited telemetry files finds nothing.
- Read-through of the new pattern file: it names no task number and uses no draft-history
  phrasing (`no longer`, `previously`, `formerly`, a version label).
- The `summary` review reached a stated conclusion for both entries, recorded for the summary.
- Gate 3 (doc-lint, which also compares the deployed tree), gate 5 and gate 13 are deferred by
  name to Phase 4. The source-side `line_count` half of gate 3 is discharged here by the
  `--check` above.

---

### Phase 4: Redeploy, Live Render and the Close [COMPLETED WITH EXCLUSIONS]

**Goal**: The source-store edits reach the deployed tree, the deferred drift gates are
discharged against a tree that matches, and the report renders over the live ledger from its
deployed path.

**Tasks**:
- [x] Re-read `git status --short` first. The tree is shared: if another dispatch's
      source-store edits are present and uncommitted, stop and report it instead of deploying
      over an in-flight state. *(completed: dispatch 9 took the stop branch; on resume `git status --short -- agent-system/` printed nothing)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` under the bounded-wait idiom in
      `context/patterns/bounded-build-waiter.md` (detached, hard timeout, liveness by
      `kill -0` on the captured PID). *(deviation: altered — not run by this task: task 900's Phase 4 deploy (09:28Z) and the inter-cycle redeploy (10:11Z) both ran after this task's last source-store commit and carried its files; no source file is newer than the deployed tree, so a third whole-tree deploy would change nothing)*
- [x] Confirm the deployed mirrors exist and match: `diff` each of the three new scripts and
      the new pattern file against its `.claude/` copy, and confirm
      `.claude/context/index.json` carries the new pattern row. *(completed: those four plus five edited files byte-identical; one index row)*
- [x] If the redeploy or a sibling's landing moved a derived count, reconcile narrowly:
      `generate-context-line-counts.sh --write --only` for this task's three context files and
      `sync-manifest-scripts.sh --write --only` for its three scripts. *(completed: contingency not needed — both `--check` forms exit 0; core 194 of 194 line counts exact, 525 of 525 scripts declared)*
- [x] Discharge gates 3, 5 and 13, deferred by name from Phases 1 and 3. *(completed: gates 3 and 5 PASS; gate 13 reports one finding, `tmp/mail-guard-audit.log`, a path this task did not touch — recorded per this phase's Verification carve-out, see Reasoned Exclusions)*
- [ ] Run the deployed reader over the live ledger
      (`bash .claude/scripts/delivery-cause-report.sh --format text`) and copy the per-cause
      table (incidents, events, rows, provenance split, disposition) into the implementation
      summary, with the line count it was computed from. *(completed: exit 0, 11,612 entries classified from 8,373 + 503 + 4,040 lines; `git status --short` identical before and after)*
- [x] Run the touched-path pass over this task's full touched set, detached under the same
      bounded-wait idiom: `bash .claude/scripts/verify-touched.sh` followed by every path in
      Phases 1-3's `Files to modify` blocks as explicit arguments. *(completed: ran to its end over 14 paths; 88 of 90 selected suites passed, 2 NEW failures on causes outside this task — see Reasoned Exclusions; the OWED fallback set ran 102 passed, 0 failed)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: full

**Scope Hypothesis**: `deploy-headless.sh` rewrites `.claude-extensions.json`
(`installed_files` and the index path list gain this task's four deployed files); confirm with
`git diff --stat .claude-extensions.json` after the run. The two narrow reconciliations are
contingencies that may not be needed; their targets are declared below either way.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree; declared with the reserved sentinel
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration
- `agent-system/extensions/core/index-entries.json` - contingency: narrowed `line_count` reconciliation
- `agent-system/extensions/core/manifest.json` - contingency: narrowed `provides.scripts` reconciliation

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Gate 13 exit status inside `verify-deploy.sh --only-gate 3,5,13` (exit 1) | Its one finding names a path this task did not touch; the Verification bullet below makes the criterion absolute only for paths this task touched. No repair is available inside this task's scope: the file is the email extension's audit trail and the exclusion list belongs to the orphan detector. | `[FAIL] whole-tree orphan detection reported 1 finding(s) ... - orphan file: tmp/mail-guard-audit.log`; `agent-system/extensions/email/hooks/mail-guard.sh` line 43 sets `AUDIT_LOG=".claude/tmp/mail-guard-audit.log"`; file mtime 2026-12-18 00:13 local, last commit to the hook 2026-08-07; the same finding is in task 900's `issues.jsonl` at 09:30Z. Gates 3 and 5 print `[PASS]`. |
| `verify-touched.sh` PASS verdict, as far as it depends on `test-verify-deploy-context-budget.sh` | The suite's baseline fixture reads the live deployed tree, and its one failing case is that same gate 13 finding. No path this task touched appears in the failure. | `[FAIL] baseline fixture is not clean (rc=1, gate20 finding lines=0)` followed by `FINDING gate13 orphan file: tmp/mail-guard-audit.log` and `[verify-deploy] FAIL -- 1 of 41 check(s) failed`; the suite's other cases: `14 passed, 1 failed`. Task 877's description already names isolating this fixture from the live deployed tree. |
| `verify-touched.sh` PASS verdict, as far as it depends on `test-lint-unit-integration-boundary.sh` | Its live-corpus case fails on sixteen deployed suites that have no classification row, none of them this task's. This task's own suite has its row. Writing rows for other work's suites is outside this plan, which lists it as a follow-up. | `lint-unit-integration-boundary: 16 violation(s) across 271 discovered suite(s)` against the deployed tree; the sixteen are six core suites (`test-check-stranded-research.sh`, `test-conclusion-promotion-candidates.sh`, `test-discharge-blocker.sh`, `test-offload-run-probe-lib.sh`, `test-plan-cloud-target-harvest.sh`, `test-validate-load-generator.sh`), nine solver suites (`test-guard-local-solve.sh` and eight `test-solver-offload-*.sh`) and one git suite (`test-slice-ci-tracker.sh`), each first committed between 2026-12-10 and 2026-12-16 by other work (`git log --diff-filter=A`); `test-delivery-cause-report.sh` is not among the sixteen and `grep -c test-delivery-cause-report .claude/scripts/tests/suite-classification.data` prints 1; the suite's own tally is `14 passed, 1 failed`. |

Both suites stay red for any run that selects them, including the batch-close gate set, until
their causes are repaired by other work. They are excluded from this phase's criterion, not
declared green.

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 "$(git rev-parse --show-toplevel)"`
  exits 0. All three were green at `374304911`, so the criterion is absolute for every path
  this task touched; a finding that names only a path this task did not touch is recorded
  with its owning dispatch and left for that dispatch.
- `bash .claude/scripts/verify-touched.sh` over the full touched set prints its narrowed PASS
  verdict (it runs `--fail-on-new` against `tests/known-failures.txt`). This is the phase's
  own in-dispatch obligation under `/orchestrate`, and it is where the suites Phases 1 and 3
  deferred actually run.
- The live rendering shows all six causes, each with a disposition, a provenance-labelled
  count, a window and its repositories; every thin cause carries the thin-evidence note.
- `bash .claude/scripts/tests/run-all.sh --only test-delivery-cause-report.sh` passes from the
  deployed tree.
- The complete gate set is deferred to the orchestration close, the once-per-invocation
  batch-gate stage (`context/contracts/batch-gate-stage.md`), which is where the task's bar
  "verify-deploy.sh passes after the redeploy" is discharged under `/orchestrate`. If this plan
  is executed standalone, run `bash .claude/scripts/verify-deploy.sh` in full here instead.

## Testing & Validation

- [x] The fixture suite passes from the source store (Phases 1-2) and from the deployed tree
      (Phase 4). *(completed)*
- [x] The six causes are present in the module with one falsifiable statement each, and the
      classification is total: cause, residue and `not_delivery_shaped` rows sum to the
      issue-row total. *(completed: 11,612 on the live ledger)*
- [x] Per cause, the live report shows incidents, events, rows, window, repositories and
      evidencing entry ids. *(completed)*
- [x] Each cause shows `answered` with a named task and its live status, `grounded`, or `gap`;
      an absent dispositions record makes all six the gap. *(completed: five answered, transport the gap)*
- [x] Every rendered count carries one of the three provenance labels; an all-silent cause
      reads `undisposed in the ledger's own record`. *(completed)*
- [x] The fixture tree's checksums are identical before and after a run, and the reader calls
      no writer script. *(completed)*
- [x] Gate 20 stays at or under 80,700 B; gate 4 finds no task reference under
      `agent-system/**`. *(completed: 80,523 B measured in Phase 3 from the source store; in Phase 4 the context-budget suite's live-tree baseline reported zero gate 20 findings)*
- [ ] Gates 3, 5 and 13 pass after the redeploy; the complete set passes at the orchestration
      close. *(not met: gates 3 and 5 pass; gate 13 is red on `tmp/mail-guard-audit.log`, a path this task did not touch, recorded in Phase 4's Reasoned Exclusions; the complete set has not been run by this task and will carry that finding)*

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/delivery-cause-report.sh` (new)
- `agent-system/extensions/core/scripts/lib/delivery-cause.jq` (new)
- `agent-system/extensions/core/scripts/tests/test-delivery-cause-report.sh` (new)
- `agent-system/extensions/core/context/patterns/telemetry-causes-submode.md` (new)
- `specs/telemetry/cause-dispositions.json` (new, hand-maintained, seeded unreviewed)
- Edits to `agent-system/extensions/core/`: `manifest.json`, `index-entries.json`,
  `scripts/tests/suite-classification.data`, `skills/skill-telemetry/SKILL.md`,
  `commands/telemetry.md`, `context/standards/telemetry-guardrails.md`,
  `context/formats/issue-log.md`, `README.md`, `merge-sources/claudemd.md`
- A regenerated `.claude/**` tree and the deploy-rewritten `.claude-extensions.json`
- `specs/868_delivery_friction_causal_ledger/summaries/01_delivery-cause-ledger-summary.md`,
  carrying the live per-cause table, the rule-set divergences from the prototype, the
  spot-check tallies, and a note that the seeded dispositions await operator review
- Follow-ups to record in the summary for `/task` or `/roadmap`, none created by this task:
  the delivery tools recording their named refusals so the three thin causes become
  measurable; a `tags.emitter` marker so provenance stops depending on text prefixes; rows for
  the six suites `lint-unit-integration-boundary.sh` reports unclassified

## Rollback/Contingency

Each phase commits independently. Phases 1-3 add files and rows that nothing else reads until
the sub-mode stub lands, so reverting is `git revert <sha>` of the phase's commit; after Phase 4
also re-run `bash .claude/scripts/deploy-headless.sh` to bring the deployed tree back into
step. No stored ledger entry, state record or schema is changed by any phase, so a revert
leaves no orphaned data; `specs/telemetry/cause-dispositions.json` is inert without the reader.

If the eager-context budget cannot be met even at net-zero wording, leave the
`merge-sources/claudemd.md` row unedited, keep the `README.md` row and the command file as the
discoverable surface, and record the omission as a reasoned exclusion in Phase 3.

If a phase must be abandoned mid-edit with uncommitted work present, take a durable
non-reverting checkpoint first (`bash .claude/scripts/git-snapshot.sh 868 --no-revert`); only a
genuine rollback uses the reverting form, per `context/contracts/recovery.md`'s rollback rung,
including its out-of-scope override flag for the deliberate whole-tree case.
