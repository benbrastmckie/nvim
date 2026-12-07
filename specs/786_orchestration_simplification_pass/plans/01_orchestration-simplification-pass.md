# Implementation Plan: Orchestration Simplification Pass

- **Task**: 786 - Simplify the orchestration layer after the route policy lands
- **Status**: [IMPLEMENTING]
- **Effort**: 6 hours
- **Dependencies**: 778, 779, 780, 781, 782, 783, 784, 785 (all completed)
- **Research Inputs**: specs/786_orchestration_simplification_pass/reports/01_orchestration-simplification-audit.md
- **Artifacts**: plans/01_orchestration-simplification-pass.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-record-versioning-in-deliverables.md
  - .claude/rules/no-task-references-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: d06527365d3e207b0a97b736398f2c18f8053293

## Overview

The task's framing — delete four mechanisms the route-verdict policy supersedes, shrink two
named scripts, rewrite three docs — rests on a premise that the research report falsified and
that this plan re-confirmed at authoring time. Nothing in the named set is actually superseded,
and nothing removable was found in either script. What remains genuinely actionable is narrower
and fully measurable: record the corrected premise durably with evidence, clear the four
record-versioning findings the three target docs actually carry, build the one missing piece
(instrumentation that makes the retained mechanisms' removal condition mechanically checkable
instead of hand-re-derived), point the owning doc at that check site, and close with a clean
redeploy plus the figures DONE WHEN asks for. Done means: the correction is on durable record,
the four findings are zero, the census script exists and is tested and declared, the doc names
it, and the deploy gates pass.

### Research Integration

The report's premise correction is adopted in full: the `needs_research` fork and `--fast`'s
plan-first routing row are deliberately retained per the decision recorded in
`docs/architecture/orchestrate-state-machine.md`'s "The `--fast` Decision" section, with a named
removal condition on live agent behavior that is not met; `--force-phases` is an unrelated
user-explicit override, not a policy-covered default; and `orchestrate-recover-outcome.sh` is
already the de-duplicated form of three earlier recovery rules. The report's recommendation to
add detection instrumentation rather than remove speculatively becomes Phase 3.

One of the report's findings is corrected rather than adopted. Its finding #6 names the
`conclusion-stage.md` Step 7-before-Step-6 file ordering as accretion drift worth a cosmetic
renumber. Re-derived at plan time: that Step 7 section carries an explicit parenthetical stating
the ordering is deliberate ("the number is this step's stable identity across this contract and
its callers, not a claim about textual ordering"), and the numbers are cited as stable identities
by `orchestrate-recap.sh`, `orchestrate-conclusion-aggregate.sh`,
`hooks/orchestrate-conclusion-backstop.sh`, `context/standards/postflight-tool-restrictions.md`,
`context/patterns/orchestrate-batch-results-template.md`, and three test suites. A renumber would
break roughly ten citation sites to fix a non-defect. The report's single named actionable defect
is therefore itself a non-defect, and Phase 1 records that correction alongside the others.

The report's finding #7 (the three docs may already be substantially compliant) was confirmed and
sharpened from hand-grep to a measured lint run — see "Recorded Plan-Time Baselines" below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context; no roadmap consultation was performed
and no roadmap phases are included.

### Recorded Plan-Time Baselines

All figures measured at starting commit `d06527365` and held fixed as this plan's comparison
points. Re-measure at HEAD where a phase's Scope Hypothesis says so; never inherit one of these
as a substitute for the phase's own measurement.

| Subject | Measured at d06527365 | Phrasing consequence |
|---------|------------------------|----------------------|
| `check-record-versioning.sh` on `commands/orchestrate.md` | 0 BLOCKING, 3 ADVISORY (lines 41, 157, 225) | absolute per-file criterion (Phase 2) |
| `check-record-versioning.sh` on `context/contracts/conclusion-stage.md` | 0 BLOCKING, 1 ADVISORY (line 479) | absolute per-file criterion (Phase 2) |
| `check-record-versioning.sh` on `skills/skill-orchestrate/SKILL.md` | 0 BLOCKING, 0 ADVISORY | already clean; no edit owed |
| `check-record-versioning.sh` on `docs/architecture/orchestrate-state-machine.md` | 0 BLOCKING, 0 ADVISORY | absolute per-file criterion (Phase 4) |
| `check-record-versioning.sh` repo-wide | 3 BLOCKING, 963 ADVISORY — NOT green | no phase may assert an absolute repo-wide pass; every criterion here is file-scoped via `PATH_SCOPE`. This lint is not a `verify-deploy.sh` numbered gate, so the orchestration close does not owe it at full scope either |
| Gate 3 (doc-lint, `input_corpus` `@extensions,.claude`) | PASS | green at start, so an absolute criterion is correct — but only at or after Phase 5's redeploy |
| Gate 4 (task-reference lint, `@repo,!specs/**`) | PASS, 0 occurrences | absolute criterion (Phase 5) |
| Gate 20 (orchestrator context budget, hard mode) | PASS: eager load 75545/75600 B; `commands/orchestrate.md` 23020/23500 B; `skills/skill-orchestrate/SKILL.md` 31104/31500 B | absolute criterion; the 480 B per-file headroom on `commands/orchestrate.md` is Phase 2's binding constraint |
| Eager-load composition | parent chain + assembled CLAUDE.md + `rules/**` only | `commands/orchestrate.md`, `SKILL.md`, and `docs/architecture/orchestrate-state-machine.md` do not contribute to the 55 B eager-load headroom; the first two are governed by their own per-file ceilings and the third by no ceiling at all |
| `scripts/orchestrate-cycle-plan.sh` | 4438 lines, 22 functions, 0 unreferenced anywhere in the source store | no dead-code reduction available |
| `scripts/orchestrate-cycle-postflight.sh` | 3178 lines, 4 functions, 0 unreferenced anywhere in the source store | no dead-code reduction available |
| `route_verdict_history` population | 5 tasks in `specs/state.json`, 0 in `specs/archive/state.json`; verdict tally `phased_plan` 5, `implement` 3, `implement_direct` 0, `light_plan` 0 | removal condition NOT met; measurement population degenerate |
| `index-entries.json` entry for `contracts/conclusion-stage.md` | `line_count` 678, matching the file | Phase 2 must keep the pair reconciled |

Two description figures could not be re-derived here and are carried unverified: the 150-task
sf1-engine baseline (30% median research+plan wall-clock share, 44KB median plan) and the
derived per-task evidence figures both come from a different repository's `specs/` history,
named in the task description as their source. They are not load-bearing on any phase below —
Phase 5 records the measurement's deferral rather than comparing against them.

## Goals & Non-Goals

**Goals**:
- Put the corrected premise, with its evidence, on a durable record, and narrow DONE WHEN to
  what is achievable.
- Bring `commands/orchestrate.md` and `context/contracts/conclusion-stage.md` to zero
  record-versioning findings.
- Make the retained mechanisms' removal condition mechanically checkable by a tested, declared
  census script, so no future task re-derives it by hand.
- Point `docs/architecture/orchestrate-state-machine.md` at that check site and at the
  measurement's deferral condition.
- Close with a clean redeploy and the recorded verdict-accuracy figures.

**Non-Goals**:
- Removing the `needs_research` fork or `--fast`'s plan-first routing row. The removal condition
  is unmet; removing either now would contradict the landed decision, break the no-verdict
  invariance fixture, and strand a never-researched task with no fast path.
- Merging or retiring `--force-phases`. It is a user-explicit override that structurally bypasses
  the triage classifier by design, not a default the verdict mapping could cover.
- Consolidating `orchestrate-recover-outcome.sh`. It is already the consolidated form.
- Renumbering `conclusion-stage.md`'s Step 6/Step 7, or reducing its approval-gate count. The
  ordering is deliberate and the numbers are cited as stable identities; a gate reduction trades
  against the mechanically-proven Exactly-One-Channel Rule and is not attempted here.
- Reducing `orchestrate-cycle-plan.sh` or `orchestrate-cycle-postflight.sh` line counts. Zero
  unreferenced functions exist in either; the growth is the route-verdict machinery this task
  was framed as cleaning up after.
- Taking the MEASUREMENT section's wall-clock and plan-size figures. The population is five
  route-policy-series meta tasks, not a representative batch.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| An implementer reads the task description without this plan and attempts the four removals | H | M | Phase 1 is the first phase and writes the correction to a durable record before any mechanical work; every removal is listed as a Non-Goal above with its evidence |
| Phase 2's rewrite grows `commands/orchestrate.md` past its 23500 B gate-20 ceiling (480 B headroom) | M | M | Phase 2's criteria include a gate-20 run; the three rewrites replace existing clauses rather than adding prose, and the phase re-measures the file's byte size before committing |
| A phase asserts a clean gate 3 before Phase 5's redeploy, since Phases 2-4 commit source-store edits that turn it red | M | M | Phases 2, 3, and 4 each defer gate 3 to Phase 5 by name; only Phase 5 asserts it absolutely |
| Phase 4 invokes the new census script from the deployed tree, where Phase 3's edit has not yet landed | M | M | Phase 4 invokes the source-store copy by explicit path (a declared true-read mechanism), never the deployed one |
| The new script and test add lines while DONE WHEN asked for a reduction | L | H | Phase 1's record retires the line-count criterion with its own measured evidence rather than leaving the contradiction implicit |
| `route_verdict_history` has moved since plan time, changing the census output | L | H | Each affected phase carries a Scope Hypothesis instructing a re-measurement at HEAD; no criterion is phrased against a plan-time tally |

## Decisions

- **The correction's carrier is a file under this task's `records/` directory, not the task
  description in `specs/state.json`.** Both are sanctioned durable carriers. `records/` was
  chosen because it holds the full evidence without a state write, and because a description
  rewrite mid-task would make the dispatch files already composed from the old description
  silently inconsistent with the record.
- **Instrumentation instead of speculative removal.** The removal condition is a condition on
  live agent behavior. Adding the check that reads it costs one small script and makes a future
  task's decision evidence-based; removing the row now would act against the evidence that
  exists.
- **The two script line counts are measured and recorded, not reduced.** The measurement (zero
  unreferenced functions in either file) is the deliverable that closes the criterion, which is
  the honest outcome available given what the files actually contain.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4 | 3 |
| 3 | 5 | 1, 2, 4 |

Phases within the same wave can execute in parallel. Phase 5 depends on Phase 3 transitively
through Phase 4.

### Phase 1: Record the premise correction and the measured script audit [COMPLETED]

**Goal**: Replace the task's four-item supersession premise with a durable, evidenced correction
record, and state the narrowed DONE WHEN this plan actually executes against.

**Tasks**:
- [x] Create `specs/786_orchestration_simplification_pass/records/` if it does not exist. *(completed)*
- [x] Write `records/premise-correction.md` with four sections: (a) each of the four supersession
      claims and why it is false or not actionable, citing the authoritative source by durable
      anchor (a filename plus section heading, never a bare record number); (b) the re-derived
      figures, as a table, measured at HEAD; (c) the narrowed DONE WHEN, naming what this plan's
      phases actually deliver; (d) the retired line-count criterion with the function-reference
      measurement that retires it. *(completed)*
- [x] Include, in section (a), the correction of the research report's own finding #6: the
      `conclusion-stage.md` Step 7-before-Step-6 ordering is deliberate per that section's own
      parenthetical, and roughly ten cross-file sites cite the step numbers as stable identities,
      so the named "cosmetic renumber" is a non-defect. *(completed: 8 live sites counted at HEAD, consistent in order of magnitude with "roughly ten")*
- [x] Re-run the two enumerations before writing section (b): `wc -l` on both target scripts, and
      the per-script unreferenced-function sweep over the source store. Record what they return at
      HEAD, not this plan's figures. *(completed: 4438/3178 lines unchanged, 22/4 functions all referenced, unchanged)*
- [x] Use no task-number references and no record-versioning language in the record's own prose
      beyond what `specs/**` exempts. *(completed)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: the selector, run at plan time over this phase's one declared path,
returns the no-suite-covers-this sentinel and nothing else; the path is under `specs/**` and is
not a report/plan/summary artifact, so the covering check is the `prose` row's diff read-through
confirming every changed hunk is prose.

**Scope Hypothesis**: the four supersession claims, the 4438/3178 line counts, and the
zero-unreferenced-function result are plan-time measurements against `d06527365` (see Recorded
Plan-Time Baselines). Confirm each at HEAD with the commands named in the tasks above and record
whatever they actually return; a figure that moved is corrected in the record, not carried.

**Files to modify**:
- `specs/786_orchestration_simplification_pass/records/premise-correction.md` - new; the durable correction record

**Verification**:
- The file exists, is non-empty, and contains all four sections (a)-(d).
- Diff read-through confirms every hunk is prose.
- `bash .claude/scripts/check-record-versioning.sh` is a no-op on this path by design (`specs/**`
  is that lint's one path-level exemption), so the record's compliance rests on the read-through
  rather than on a lint verdict.

---

### Phase 2: Clear the four advisory record-versioning findings [COMPLETED]

**Goal**: Bring `commands/orchestrate.md` and `context/contracts/conclusion-stage.md` to zero
record-versioning findings, each stating the current design only, without growing
`commands/orchestrate.md` past its gate-20 ceiling.

**Tasks**:
- [x] Re-run the two per-file scans at HEAD to confirm the finding set before editing:
      `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/commands/orchestrate.md`
      and the same command against
      `agent-system/extensions/core/context/contracts/conclusion-stage.md`. *(completed: confirmed 0/3 and 0/1, matching baseline)*
- [x] Rewrite `commands/orchestrate.md`'s three findings to state the current design directly,
      with no phrasing relative to an unstated past: the `--failed-tasks` threading clause, the
      dispatch block's single-engine statement, and the session-mint relocation note. *(completed)*
- [x] Rewrite `context/contracts/conclusion-stage.md`'s one finding (the authored-batch
      short-circuit clause) to state the current conditional behavior directly. *(completed)*
- [x] Measure `commands/orchestrate.md`'s byte size with `stat -c %s` after the rewrite and
      confirm it is at or below its 23500 B ceiling before committing; shorten further if it is
      not. *(completed: 22904 B, under 23500 B ceiling)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `index-entries.json`'s `contracts/conclusion-stage.md` line count with the edited file. That
      script writes to the source store and needs only the pre-existing deployed `scripts/` tree,
      so it is correctly run here rather than deferred to the redeploy phase. *(completed: line_count 678 -> 679)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's three declared paths is the covering check — the selector, run once at plan time over
that whole declared set, maps it entirely to real suites with no unmapped residue, so the
narrowed run it drives covers both the markdown edits and the regenerated index.

**Scope Hypothesis**: exactly four advisory findings exist across the two files (three in
`commands/orchestrate.md` at lines 41, 157, 225; one in `conclusion-stage.md` at line 479), and
`commands/orchestrate.md` has 480 B of ceiling headroom — all measured at `d06527365`. Confirm by
re-running both per-file scans and `stat -c %s` at HEAD before editing; the line numbers in
particular are expected to have drifted.

**Files to modify**:
- `agent-system/extensions/core/commands/orchestrate.md` - rewrite three clauses to drop record-versioning phrasing; must not grow past 23500 B
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - rewrite one clause to drop record-versioning phrasing
- `agent-system/extensions/core/index-entries.json` - coupled generated surface; the edited contract file moves its indexed line count, regenerated in this same phase

**Verification**:
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/commands/orchestrate.md`
  reports 0 BLOCKING, 0 ADVISORY (absolute: the per-file baseline at `d06527365` was 0/3, and
  clearing it is this phase's own declared scope).
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/context/contracts/conclusion-stage.md`
  reports 0 BLOCKING, 0 ADVISORY (per-file baseline 0/1).
- No repo-wide assertion is made: that scan is NOT green at the starting commit (3 BLOCKING, 963
  ADVISORY) and lies outside this phase's blast radius; file-scoped `PATH_SCOPE` scanning covers
  the edit, and this lint is not a `verify-deploy.sh` numbered gate.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 20 <repo_root>` PASSes with
  `commands/orchestrate.md` reported under its ceiling (absolute: gate 20 is green at
  `d06527365`).
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared
  paths passes.
- Gate 3 (doc-lint; `gate-registry.data` gives it an `input_corpus` naming both `@extensions` and
  `.claude`, so it structurally compares the deployed tree against the source store) is DEFERRED
  BY NAME to Phase 5, the phase declaring the whole-tree sentinel. It is not asserted clean here:
  this phase's committed source-store edits turn it red until that redeploy runs.
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close.

---

### Phase 3: Add the removal-condition census instrumentation [COMPLETED]

**Goal**: Make the retained mechanisms' removal condition mechanically checkable, so a future
task reads it from a command rather than re-deriving it by hand from state.

**Tasks**:
- [x] Create `scripts/orchestrate-route-verdict-census.sh`: read `specs/state.json` and, when
      present, `specs/archive/state.json`; tally every `route_verdict_history[].verdict` by value
      and by round (research-round versus plan-round); print the tally plus one explicit verdict
      line stating whether the removal condition — at least one research-round `implement_direct`
      emission — is MET or NOT MET, with the observed count. Exit 0 on a successful census
      whichever way the condition resolves; exit 2 on an environment error (a missing `jq`, an
      unreadable or malformed state file). Source `scripts/lib/route-verdict-vocabulary.sh` for
      the closed verdict sets rather than hardcoding them. *(completed; also guards against
      "implement_direct" drifting out of the research-round set)*
- [x] Create the companion suite at
      `scripts/tests/test-orchestrate-route-verdict-census.sh` with fixtures covering: a state
      file with zero history entries; a history containing only `phased_plan`; a history
      containing one research-round `implement_direct` (condition MET); an absent or malformed
      state file (exit 2); and the active-plus-archive union. *(completed: 14 assertions, all PASS)*
- [x] Run `bash .claude/scripts/sync-manifest-scripts.sh --write` to declare the new script in
      `manifest.json`'s `provides.scripts`. An undeclared script is refused by
      `check-extension-docs.sh`'s Rule Q, which gate 3 runs. *(completed: both new files declared,
      --check clean)*
- [x] State the script's own output contract in its header, so Phase 4's doc pointer does not
      need to restate it. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: `manifest.json`'s `provides.scripts` is global deploy, install, and
routing configuration that every extension-load and deploy path reads, and no enumerated one-hop
dependent set covers a surface that broad.

**Scope Hypothesis**: five tasks carry `route_verdict_history` in `specs/state.json` and zero in
`specs/archive/state.json` at `d06527365`, with the tally `phased_plan` 5, `implement` 3,
`implement_direct` 0, `light_plan` 0. Confirm by re-running the same two `jq` queries at HEAD; the
new script's own output must reproduce whatever they return then, never these figures.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-route-verdict-census.sh` - new; the census and removal-condition check
- `agent-system/extensions/core/scripts/tests/test-orchestrate-route-verdict-census.sh` - new; the five-fixture regression suite
- `agent-system/extensions/core/manifest.json` - coupled generated surface; regenerated in this same phase via `sync-manifest-scripts.sh --write` to declare the new script

**Verification**:
- The new suite exits 0 with every assertion PASS, invoked by its source-store path.
- `bash .claude/scripts/sync-manifest-scripts.sh --check` reports the new script declared.
- `bash agent-system/extensions/core/scripts/orchestrate-route-verdict-census.sh` run against the
  live state prints a tally and a MET/NOT MET line, and its tally agrees with a hand-run `jq`
  query over the same two state files. That query uses a different extraction shape than the
  script's own, so it is an independent confirmation rather than a re-run of the same logic.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared
  paths passes.
- Gate 3 is DEFERRED BY NAME to Phase 5, for the same reason as Phase 2.
- Under `/orchestrate`, this phase's `full` declaration is discharged in-dispatch by the scoped
  touched-path check above, with the complete gate set deferred to the orchestration close. A
  standalone, non-orchestrated run instead invokes `bash .claude/scripts/verify-deploy.sh`
  directly.

---

### Phase 4: Name the check site and the deferred measurement in the state-machine doc [COMPLETED]

**Goal**: Make the removal condition and the deferred MEASUREMENT discoverable from the document
that owns the retention decision, so neither is re-derived by hand again.

**Tasks**:
- [x] In `docs/architecture/orchestrate-state-machine.md`'s "The `--fast` Decision" section, add a
      pointer naming the new census script as the check site for the removal condition, stating
      that the plan-first row is removed only on a MET verdict. Keep it pointer-shaped; do not
      restate the script's output contract. *(completed)*
- [x] In the same document, record the MEASUREMENT deferral: the pre-implementation wall-clock
      share, the plan-size comparison, and the verdict-accuracy figures are taken once a
      population of non-route-policy-series tasks has accumulated enough rounds to be
      non-degenerate, and the census script is where that population's size is read. *(completed)*
- [x] Smoke-read the census script by invoking its source-store copy explicitly
      (`bash agent-system/extensions/core/scripts/orchestrate-route-verdict-census.sh`) to confirm
      the name in the pointer resolves to a working command. Do NOT invoke the deployed copy:
      Phase 3's edit has not been deployed yet, so a deployed-tree read resolves to nothing. This
      explicit source-store invocation is the declared true-read mechanism for this step.
      *(completed: resolves and prints the tally correctly)*
- [x] Use no record-versioning language in either addition. *(completed: check-record-versioning.sh reports 0/0)*

**Timing**: 45 minutes

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's one declared path is the covering check — the selector, run at plan time over that path,
maps it entirely to real suites with no unmapped residue.

**Scope Hypothesis**: the "The `--fast` Decision" section exists in this file at plan time.
Confirm at HEAD by grepping the file for that heading; if the heading has moved or been renamed,
place both additions in whichever section carries the retained-row decision rather than creating a
new section.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - add the census check-site pointer and the measurement-deferral record

**Verification**:
- Grepping the edited file for the census script's basename returns at least one hit.
- `bash .claude/scripts/check-record-versioning.sh agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
  reports 0 BLOCKING, 0 ADVISORY (absolute: this file's per-file baseline at `d06527365` is
  already 0/0, so the criterion is a no-regression assertion on a gate that is green at the
  starting commit).
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's one declared
  path passes.
- Gate 20 is not asserted for this file: it carries no per-file ceiling and does not contribute to
  the eager-load total, whose composition was measured at plan time as the parent chain plus the
  assembled CLAUDE.md plus `rules/**` only.
- Gate 3 is DEFERRED BY NAME to Phase 5, for the same reason as Phase 2.
- Under `/orchestrate`, the complete gate set is deferred to the orchestration close.

---

### Phase 5: Redeploy, close the gates, and record the figures [COMPLETED]

**Goal**: Regenerate the deployed tree from the source store, discharge the deployed-vs-source
drift gate that Phases 2-4 deferred, and record the figures DONE WHEN asks for.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree. *(completed:
      RESULT=landed_verify_clean, 42 checks, 0 failures)*
- [x] Run the census from the now-current deployed tree
      (`bash .claude/scripts/orchestrate-route-verdict-census.sh`) and record its full output in
      the implementation summary: the verdict tally, the MET/NOT MET verdict, and the observed
      counts of `implement_direct` emissions and of `light_plan` rounds that later needed
      revision. These are DONE WHEN's verdict-accuracy figures, recorded as the census reports
      them rather than asserted. *(completed: 0/0 on both populations)*
- [x] Re-measure both target scripts' line counts at HEAD and record them in the summary against
      this plan's recorded baselines (4438 and 3178), stating explicitly that the
      line-count-reduction criterion was retired with evidence in Phase 1's record rather than
      met, and why. *(completed: both unchanged at HEAD)*
- [x] Record in the summary that the wall-clock-share and plan-size measurement is deferred,
      naming the condition under which it becomes takeable (a non-degenerate population of
      non-route-policy-series tasks, read via the census) and the carried-unverified status of the
      150-task baseline figures. *(completed)*
- [x] Record in the summary that the four removals the task description named were not performed,
      each with its one-line reason, pointing at Phase 1's record for the evidence. *(completed)*
- [x] Write the implementation summary to the path below. *(completed)*

**Timing**: 1 hour

**Depends on**: 1, 2, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed tree
- `specs/786_orchestration_simplification_pass/summaries/01_orchestration-simplification-pass-summary.md` - new; the implementation summary carrying the recorded figures

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --only-gate 3 <repo_root>` PASSes. Absolute criterion:
  gate 3 is green at `d06527365`, and this phase's redeploy clears the drift Phases 2-4
  introduced. This is the discharge point for every by-name gate-3 deferral above.
- `bash .claude/scripts/verify-deploy.sh --only-gate 4,20 <repo_root>` PASSes. Absolute criteria:
  gate 4 is green at `d06527365` at 0 occurrences, and gate 20 is green with eager load
  75545/75600 B, `commands/orchestrate.md` 23020/23500 B, and `SKILL.md` 31104/31500 B.
- `bash .claude/scripts/orchestrate-route-verdict-census.sh` exits 0 and its output is quoted in
  the summary.
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over this
  phase's own touched paths, plus the explicit statement that the complete gate set is deferred to
  the orchestration close (the once-per-invocation batch gate stage) rather than independently run
  here. A standalone, non-orchestrated run instead invokes
  `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/test-orchestrate-route-verdict-census.sh` exits 0, every assertion PASS.
- [ ] `bash .claude/scripts/check-record-versioning.sh` on each of `commands/orchestrate.md`, `context/contracts/conclusion-stage.md`, and `docs/architecture/orchestrate-state-machine.md` reports 0 BLOCKING, 0 ADVISORY.
- [ ] `bash .claude/scripts/sync-manifest-scripts.sh --check` reports no undeclared script.
- [ ] `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,20 <repo_root>` PASSes after Phase 5's redeploy.
- [ ] `bash .claude/scripts/orchestrate-route-verdict-census.sh` exits 0 and its tally agrees with a hand-run `jq` query over `specs/state.json` and `specs/archive/state.json`.
- [ ] The complete gate set runs once for this invocation, at the orchestration close.

## Artifacts & Outputs

- `specs/786_orchestration_simplification_pass/plans/01_orchestration-simplification-pass.md` (this file)
- `specs/786_orchestration_simplification_pass/records/premise-correction.md`
- `specs/786_orchestration_simplification_pass/summaries/01_orchestration-simplification-pass-summary.md`
- `agent-system/extensions/core/scripts/orchestrate-route-verdict-census.sh`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-route-verdict-census.sh`
- Edits to `agent-system/extensions/core/commands/orchestrate.md`, `agent-system/extensions/core/context/contracts/conclusion-stage.md`, `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`, `agent-system/extensions/core/manifest.json`, and `agent-system/extensions/core/index-entries.json`

## Rollback/Contingency

Every phase is independently revertible by its own commit, and no phase mutates task state or
deletes an existing mechanism, so the ordinary contingency is a targeted revert of the offending
commit followed by a redeploy.

- **Phase 2 cannot clear a finding without growing `commands/orchestrate.md` past its ceiling**:
  leave that one finding in place, record it as a reasoned exclusion on the phase with the
  measured byte figures as evidence, and close the phase `[COMPLETED WITH EXCLUSIONS]`. The
  ceiling is a reviewed gate-20 target; moving it is a separate decision with its own
  justification, not this task's to take silently.
- **Phase 3's census cannot source `route-verdict-vocabulary.sh` cleanly**: have the script read
  the vocabulary through that library's sanctioned interface rather than duplicating the closed
  sets inline; if that is genuinely unavailable, stop and record the blocker rather than
  hardcoding a second copy of the enum.
- **Phase 5's redeploy leaves gate 3 red**: diff the deployed tree against the source store for
  each named path before attributing the failure to this task's edits — a concurrent sibling's
  undeployed edit produces the same symptom. Fix forward; never discard uncommitted work to reach
  a passing gate.
- **A genuine rollback of uncommitted work** uses the snapshot-then-rollback recipe in
  `context/contracts/recovery.md`'s rollback rung, including its out-of-scope override flag for
  the deliberate whole-tree case; a precautionary checkpoint before risky work uses
  `bash .claude/scripts/git-snapshot.sh 786 --no-revert` instead.
