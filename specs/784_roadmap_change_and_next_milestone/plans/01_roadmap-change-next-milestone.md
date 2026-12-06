# Implementation Plan: Task #784

- **Task**: 784 - Roadmap tracks what changed and names the next natural milestone
- **Status**: [IMPLEMENTING]
- **Effort**: 7 hours
- **Dependencies**: None. The route-verdict infrastructure this task's GOAL mentions is a
  concurrent sibling in the same orchestration route-policy series; see Decision 1 below for why
  this plan degrades gracefully in its absence rather than declaring a hard dependency edge.
- **Research Inputs**: specs/784_roadmap_change_and_next_milestone/reports/01_roadmap_change_and_next_milestone.md
- **Artifacts**: plans/01_roadmap-change-next-milestone.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Three existing source-store mechanisms gain the behaviors the task's GOAL names, with no new
file created and no new data-tracking infrastructure invented. `orchestrate-conclusion-roadmap.sh`
already writes a per-invocation `roadmap_previous_batch` task-outcome record and emits a named
stdout outcome block; this plan attributes that record to roadmap milestones, adds a `changes:`
line and a `next milestone:` line to the block, and reads optional route-verdict and spawned-task
arrays defensively so the task lands independently of its sibling series tasks.
`lint-roadmap-batch-proposals.sh` gains a default scope (milestones the invocation touched) and a
default remedy-bearing class filter, with today's unconditional whole-state scan preserved behind
`--full`. `orchestrate-suggest-next-batch.sh` gains a stable-partition preference for the batches
of the milestone `milestone_maturity_candidate()` already names, applied at its TSV read seam and
touching none of its admission-probe machinery. Done when a run's conclusion shows both new
lines, the lint's default emits only touched-milestone remedy-bearing findings with `--full`
restoring the full scan, a synthetic suggester fixture asserts the milestone-completing
preference, `roadmap-update.md` documents the behavior, the three existing suites pass, and the
redeploy is clean.

### Research Integration

The research report settled the four mechanical questions this plan builds on, each re-verified
at authoring time against the starting commit (see Premise Re-Validation below): all four
`file_scope` targets exist and this is an enhancement rather than greenfield;
`milestone_maturity_candidate()` in `scripts/lib/milestone-maturity-lib.sh` already returns "the
first non-closed milestone in array order" and is consumed by neither target script; neither
route verdicts nor spawned tasks have any durable machine-readable record anywhere in the
codebase; and the lint's finding mix splits cleanly into remedy-bearing and diagnostic classes.
The report explicitly deferred two scope rulings to this stage, both taken below as Decision 1
and Decision 2. It also left one hazard class unexamined that authoring-time measurement
surfaced and that Decision 3 now rules on.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap phases are added (`roadmap_flag` absent). The live candidate
milestone at authoring time is `M4`, measured via `milestone_maturity_candidate specs/state.json`
— recorded here only because Phase 2 and Phase 3 both consume that function, not as a roadmap
alignment claim.

## Premise Re-Validation

The dispatch flagged one `## Description` line under Carried-Figure Discipline (the source-store
edit-target instruction). Re-checked and **confirmed unchanged**: all four declared `file_scope`
targets resolve under `agent-system/extensions/core/**` and exist on disk at the starting commit
(`orchestrate-conclusion-roadmap.sh` 472 lines, `lint/lint-roadmap-batch-proposals.sh` 608 lines,
`orchestrate-suggest-next-batch.sh` 1432 lines, `context/patterns/roadmap-update.md` 201 lines).
`.claude/` is a deployed mirror in this repository and is never an edit target here.

Three further figures carried into this plan were re-derived rather than trusted, since a plan's
figures drive execution:

1. **The description's "92 findings" is stale.** Live measurement at the starting commit emits
   **58** findings — 53 class (a), 3 class (g), 2 class (h) — with exit status 0. This confirms
   the research report's own re-measurement, not the description. No phase hard-codes 58 as a
   pass condition; see Phase 1's criteria for the invariance shape used instead.
2. **The three target suites are each green at the starting commit** under the override Decision 3
   establishes: 70 passed / 0 failed, 25 passed / 0 failed, 40 passed / 0 failed respectively.
   Because all three are green, absolute per-suite criteria are correct and preferred for them
   (the baseline-relative rule's own escape hatch), and no suite baseline is held relative.
3. **`milestone_maturity_candidate()` and `task_is_ready()`/`task_readiness_reason()` exist with
   the signatures the research report named**, confirmed by direct read, so no phase writes a
   second milestone-candidate or readiness predicate.

**Recorded baseline (plan-time measurement, starting commit `3c4124e90`)**:

| Gate / measurement | Value at `3c4124e90` |
|--------------------|----------------------|
| `lint-roadmap-batch-proposals.sh --state specs/state.json` | 58 findings (53 (a), 3 (g), 2 (h)), exit 0, `batches=19` |
| `test-orchestrate-conclusion-roadmap.sh` (source-store mode) | 70 passed, 0 failed |
| `test-lint-roadmap-batch-proposals.sh` (source-store mode) | 25 passed, 0 failed |
| `test-orchestrate-suggest-next-batch.sh` (source-store mode) | 40 passed, 0 failed |
| `milestone_maturity_candidate specs/state.json` | `M4` |

The 58-finding figure is a repo-wide scan over `specs/state.json`, whose scope exceeds any
phase's edit scope and whose input moves under concurrent orchestration. Phase 1 therefore
phrases its live-state criterion as an **invariance assertion** — `--full` reproduces whatever
an unscoped run of the pre-change script reports against the same state, re-measured immediately
before the comparison — rather than freezing 58 as a pass condition. The table's figure is the
plan-time anchor for recognizing drift, not a target.

## Goals & Non-Goals

**Goals**:

- `orchestrate-conclusion-roadmap.sh`'s outcome block carries a `changes:` line naming what this
  invocation changed, attributed to roadmap milestones, and a `next milestone:` line naming the
  next natural milestone with its remaining ready and blocked tasks.
- `roadmap_previous_batch` carries the milestone attribution and the two optional
  degrade-gracefully arrays, so the rendered lines have a durable backing record.
- `lint-roadmap-batch-proposals.sh` defaults to touched-milestone scope AND remedy-bearing
  finding classes; `--full` restores today's unconditional whole-state, all-classes scan.
- `orchestrate-suggest-next-batch.sh` prefers a ready batch belonging to the milestone
  `milestone_maturity_candidate()` names, before falling through to authored array order.
- `context/patterns/roadmap-update.md` documents all of the above in its existing per-mode /
  live-callers / lint-disposition idiom.
- The three existing suites cover the new behavior and pass; the redeploy is clean.

**Non-Goals**:

- Designing, schema-ing, or emitting the route-verdict record itself — that is a sibling series
  task's deliverable (Decision 1).
- Building task-creation / task-spawn event tracking, which no task in the series owns
  (Decision 1).
- Any change to `orchestrate-batch-admit.sh` or to how admissibility is established; the
  suggester's binding constraint that admissibility is exclusively that script's to decide is
  preserved untouched.
- Editing `skills/skill-orchestrate/SKILL.md` or any other file inside a concurrent sibling's
  declared `file_scope`. The outcome block's two new lines are purely additive and SKILL.md
  invokes the script without parsing individual lines, so no SKILL.md edit is owed.
- Any edit under `.claude/**`, and any new file anywhere.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A pre-redeploy suite run silently tests the stale deployed copy and passes vacuously | H | H | Decision 3: every pre-redeploy phase invokes its own source-store suite file directly under `CORE_TEST_SUBJECT_MODE=source-store`; `verify-touched.sh` is deferred by name to Phase 6 |
| `index-entries.json` is shared territory with both concurrent siblings | M | H | Phase 5 re-reads the file immediately before editing and stages only this task's own hunk; `generate-context-line-counts.sh --write` rewrites the whole tree's counts, so its output is reviewed hunk-by-hunk, never staged wholesale |
| Reordering the suggester's batch walk changes the displayed "Authored roadmap batch N" ordinal's meaning | L | M | Phase 2 applies a stable partition at the `read_roadmap_batches` seam only and asserts in its fixture that a reorder with no candidate-milestone match leaves the rendered output byte-identical to today's |
| The remedy-bearing class filter suppresses a finding a user wanted | M | M | Decision 2 rules at class level, never per instance, and `--full` always restores every class; the filter's class list lives in one named place in the script so it is auditable in one read |
| Scoping the lint by touched milestones makes the conclusion stage emit nothing when the invocation touched no milestone-member task | M | M | Phase 4 renders an explicit "(no touched milestone this invocation)" line rather than an empty block, matching the script's existing degrade-gracefully posture |
| A sibling lands a change to `roadmap-entries-lib.sh`, `task-readiness-lib.sh`, or `milestone-maturity-lib.sh` mid-implementation | M | L | All three are read-shared and outside this task's `file_scope`; a failure in a file outside this plan's declared scope is treated as possibly a sibling's in-flight edit per the dispatch Territory block, reported rather than "fixed" |
| Three concurrent tasks each want a whole-tree redeploy | L | H | Phase 6 declares `` `__WHOLE_TREE__` `` honestly, which is exactly the signal `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension reads to serialize the three |

## Decisions

**Decision 1 — route verdicts and spawned tasks are read defensively, not produced here.**
Neither quantity has any durable machine-readable record in this codebase: `events.jsonl`'s live
event-type vocabulary contains no `route_verdict` or `task_spawned` type, no field on the
multi-task state file or on `roadmap_previous_batch` accumulates either, and
`context/contracts/route-verdict.md` does not exist yet. The research report deferred the
choice between (a) defensive degradation and (b) a hard dependency edge plus a narrowed
done-when. **This plan takes (a).** `roadmap_previous_batch` gains optional `route_verdicts` and
`spawned_tasks` arrays; the `changes:` line reads them when present and renders an explicit
"none recorded this invocation" when absent, which is this script's own universal posture (its
`absent`/`classic`/`stage`/`unknown` degrade arm and its `unknown` task-outcome fallback both
work this way). Grounds: (a) keeps this task's edit surface to its four declared targets, lets it
land whether or not the sibling route-verdict work has shipped, and avoids this task becoming the
accidental owner of task-creation event tracking that no task in the series claims; (b) would
make this task's completion contingent on a concurrently-planned sibling for no behavioral gain,
since a reader of the conclusion gains the milestone-attributed changes line either way.

**Decision 2 — the remedy-bearing filter is ruled at finding-class level, not per instance.**
Classes (a) territory under-inclusion, (c) MAX_TASKS overflow, (f) unresolved path citation, and
(i) milestone-ordering each state an action a reader can take directly from the finding text.
Classes (g) zero-ready-member and (h) non-dependency-closed are diagnostic: they describe a
structural state the batch is in, with nothing to do about it but wait. The default run therefore
emits (a)/(c)/(f)/(i) within touched milestones only; (g)/(h) are suppressed by default
**regardless of scope**, and `--full` restores every class at whole-state scope. Grounds: the
defect this task exists to fix is a findings wall nobody acted on, and a finding whose only
remedy is "wait" is precisely what makes a wall. Ruling at class level keeps the filter
mechanical and auditable in one read; a per-instance remedy heuristic would be unfalsifiable. The
live mix at the starting commit (53 (a), 3 (g), 2 (h)) means a default run today shows the (a)
findings narrowed to touched milestones and suppresses all 5 (g)/(h) findings — the class list is
recorded in the script as a named array so this ruling is visible where it is enforced.

**Decision 3 — every pre-redeploy phase gets its true read by invoking its own source-store suite
file directly under `CORE_TEST_SUBJECT_MODE=source-store`; `verify-touched.sh` is deferred by name
to Phase 6.** Authoring-time measurement found two independent staleness layers, both of which
would make an ordinary pre-redeploy `verify-touched.sh` run pass vacuously:

- *Layer 1 (the SUT).* All three target suites call `common_test_resolve_subject` with
  `deploy-tree-first`, which `scripts/lib/common.sh` documents as a *preference* rather than a
  correctness requirement, and which `CORE_TEST_SUBJECT_MODE` overrides in exactly that case.
  Without the override, a suite run after a source-store edit exercises the stale deployed copy.
- *Layer 2 (the suite file itself).* `tests/run-all.sh` auto-detects its mode from its own
  location, and `verify-touched.sh` resolves the **deployed** runner first. A deployed-mode run
  discovers only deployed suite *files*, so a phase's own newly added fixture in a source-store
  suite file is invisible to it — the override cannot help, because the edited file never runs.

This is the `## Verification Tiers` section's "Unmappable criterion" rung: the narrowing
invocation cannot reach the check a phase's criteria actually require, so the implementer runs
the named check directly, scoped to the phase's own files, and records that direct run as the
scoped discharge. Each non-final phase below therefore names
`CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/<suite>.sh`
as its in-phase check, with the suites chosen to match what `verify-touched.sh`'s own selector
returns over that phase's `Files to modify` set (measured per phase, recorded in each Tier
Justification). Phase 6, at and after the redeploy, runs `verify-touched.sh` over the whole
touched set, where both layers are resolved.

**Decision 4 — the deployed-vs-source drift gate is deferred by name to Phase 6.** Phases 1-5
commit correct-but-undeployed source-store edits, which turns the drift gate red through this
task's own work. `scripts/gate-registry.data` identifies three gates whose `input_corpus` names
both `@extensions` and `.claude` — gate 3 (doc-lint), gate 5 (manifest category parity and
content-hash equality), and gate 13 (whole-tree orphan detection). No phase before Phase 6
asserts a clean pass on any of them; each defers them to Phase 6 by name. The one carve-out the
rule itself names applies: a source `index-entries.json` `line_count` staleness caused by Phase
5's own doc edit is fixable in Phase 5 via the already-deployed
`scripts/generate-context-line-counts.sh --write`, which writes to the source store and needs
only a pre-existing deployed `scripts/` tree, so Phase 5 fixes it rather than deferring it.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4 | 1, 3 |
| 3 | 5 | 2, 4 |
| 4 | 6 | 5 |

Phases within the same wave can execute in parallel. Phases 1, 2 and 3 edit three disjoint
scripts and their three disjoint suites, so Wave 1 is genuinely parallel-safe; Phase 4 needs both
Phase 1's new flag surface and Phase 3's new outcome-block structure to exist before it can wire
them together.

---

### Phase 1: Default-scoped, remedy-filtered lint with a `--full` escape [COMPLETED]

**Goal**: `lint-roadmap-batch-proposals.sh` accepts a touched-milestone scope and emits only
remedy-bearing classes by default, with `--full` restoring today's unconditional whole-state
all-classes scan byte-for-byte.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` in full
      immediately before editing (concurrency discipline — see this dispatch's Territory block). *(completed)*
- [x] Add a `--touched-milestones <csv>` option and a `--full` flag to the existing option parser
      (which today handles only `--verbose` and `--state`), keeping both spellings' error
      handling consistent with the existing refusal style. *(completed)*
- [x] Introduce one named array constant holding the remedy-bearing finding classes
      (`a`, `c`, `f`, `i`) so Decision 2's ruling is enforced in a single auditable place; derive
      the suppressed set as its complement rather than listing it twice. *(completed: `REMEDY_BEARING_CLASSES=(a c f i)`)*
- [x] Gate each finding's emission on both predicates: its class is remedy-bearing, and its
      milestone is in the touched set. `--full` disables both predicates together. *(completed: `finding_emit_allowed()` gates all six finding sites — (a),(c),(f),(g),(h),(i))*
- [x] Make the default behavior with NO `--touched-milestones` argument explicit and documented
      in the script's own usage header: an absent scope argument means "no milestone touched", so
      the scoped run emits no scoped findings — not "every milestone", which would silently
      reproduce today's wall. The caller supplies the scope; see Phase 4. *(completed)*
- [x] Update the `Scan complete.` summary line to report which scope and class filter were in
      effect, so a reader can never mistake a scoped count for a full one. *(completed: `scope=full|touched:CSV|none classes=all|remedy-bearing`)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh`
      with cases over its existing synthetic scratch fixtures: `--full` reproduces the pre-change
      output; a scoped run emits only in-scope remedy-bearing findings; a (g)/(h)-only fixture
      emits nothing by default and both findings under `--full`; an unknown milestone id in the
      scope csv is refused loudly rather than silently matching nothing. *(completed: 7 new cases, 32 passed / 0 failed total)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh`'s selector returns exactly
`test-lint-roadmap-batch-proposals.sh` and `test-orchestrate-conclusion-roadmap.sh` over this
phase's two declared paths (measured at authoring time via a single
`suite_selection_select` call over the whole set), and both are run directly from the source
store under `CORE_TEST_SUBJECT_MODE=source-store` per Decision 3, since `verify-touched.sh`'s own
deployed-mode runner cannot see this phase's edited suite file before Phase 6's redeploy.

**Scope Hypothesis**: The remedy-bearing / diagnostic split is four classes to two
((a)/(c)/(f)/(i) vs (g)/(h)), and the live state exercises only three of the six classes (53 (a),
3 (g), 2 (h) — plan-time measurement at starting commit `3c4124e90`, carried from this plan's own
Premise Re-Validation table rather than from the research report). Confirm at implementation time
by re-reading each of the six finding-emission sites in the script and checking that its message
text does or does not name an action, before trusting the four-vs-two split; if any class's text
has changed, re-rule it and record the change in the phase's completion notes.

**Files to modify**:

- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - add
  `--touched-milestones`/`--full`, the remedy-bearing class array, the two emission predicates,
  and the scope-aware summary line
- `agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh` - add the
  five cases above

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-lint-roadmap-batch-proposals.sh`
  passes with zero failures (absolute criterion: this suite is green at the starting commit at
  25 passed / 0 failed, so the baseline-relative rule's escape hatch applies), and the added
  cases are visible in its own output rather than merely assumed to have run.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`
  passes with zero failures (70 passed / 0 failed at the starting commit) — this phase changes
  the lint's option surface, and that suite exercises the lint through the conclusion script's
  scratch tree.
- Invariance check against live state, phrased relative to a measurement taken immediately
  before the comparison rather than to a frozen number: capture the pre-change script's unscoped
  output against `specs/state.json`, then confirm the post-change `--full` run reports the same
  finding count and the same per-class breakdown. The plan-time anchor for recognizing drift is
  58 findings (53 (a), 3 (g), 2 (h)) at `3c4124e90`; a different count with matching pre/post
  values is concurrent state movement, not a regression, and is recorded as such.
- Gates 3, 5 and 13 (the `@extensions`+`.claude` drift gates) are NOT asserted clean here; they
  are deferred by name to Phase 6 per Decision 4.

---

### Phase 2: Suggester prefers the milestone-completing batch [COMPLETED]

**Goal**: `orchestrate-suggest-next-batch.sh` probes ready batches belonging to the milestone
`milestone_maturity_candidate()` names before any other milestone's batches, with its
admission-probe machinery untouched.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` in full
      immediately before editing. *(completed)*
- [x] Source `scripts/lib/milestone-maturity-lib.sh` alongside the libraries the script already
      sources, using the same guarded-source-with-loud-refusal idiom its existing five source
      sites use. The library sets no shell options and never calls `exit`, so sourcing it is
      safe at that point. *(completed)*
- [x] Resolve the candidate milestone id once, via `milestone_maturity_candidate "$STATE_FILE"`,
      and never re-derive "first non-closed milestone" inline. *(completed)*
- [x] Apply a **stable partition** at the `read_roadmap_batches()` seam: emit the candidate
      milestone's batches first, in their own authored order, then every other batch in its own
      authored order. Do not sort, score, or rank — a stable partition is the minimum change that
      expresses the preference and is a no-op when the candidate milestone has no batch.
      *(completed via an `awk` stable partition; empirically and mathematically confirmed a
      no-op for every well-formed milestone-shape store today, since
      `milestone_maturity_candidate()` and `roadmap_entries_batches()`'s own walk share the
      identical filter/order predicate — recorded as a win via `issue-record.sh`, forward
      scaffolding against a future, more sophisticated candidate predicate)*
- [x] Leave `suggest_from_roadmap_batches()`'s probe loop, `suggest_from_candidates()`,
      `effective_target_for()`, and every `orchestrate-batch-admit.sh` interaction unchanged.
      *(completed — confirmed via `git diff --stat`, the diff touches only the source-block and
      `read_roadmap_batches()` itself)*
- [x] Note in a comment at the partition site that `batches_total` is a count of batches *walked*,
      not an authored array index, and that the partition therefore changes which batch carries
      which displayed ordinal — intended, and asserted in the fixture below. *(completed)*
- [x] Add fixtures to `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh`
      over a small synthetic `roadmap_milestones` state, never the live repository state: a state
      whose candidate milestone's last remaining batch is ready but sits later in authored order
      than another milestone's ready batch renders the candidate milestone's batch; a state with
      no candidate-milestone batch renders byte-identically to the pre-change output; a state
      whose every milestone is closed (no candidate) renders byte-identically. *(completed: cases
      (gg)/(hh)/(ii), 43 passed / 0 failed total)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh`'s selector returns exactly
`test-orchestrate-suggest-next-batch.sh` and `test-task-readiness-lib.sh` over this phase's two
declared paths (measured at authoring time as a single `suite_selection_select` call over the
whole set, and confirmed by an actual `verify-touched.sh` run at the starting commit), and both
are run directly from the source store under `CORE_TEST_SUBJECT_MODE=source-store` per
Decision 3.

**Scope Hypothesis**: The change is confined to adding one guarded source line, one candidate-id
resolution, and a stable partition inside `read_roadmap_batches()` — no edit to the probe loop or
to any admission call site. Confirm at implementation time with a diff review asserting that no
hunk falls inside `suggest_from_candidates`, `probe_candidate_set`, `effective_target_for`, or
any line naming `orchestrate-batch-admit.sh`; if a hunk does, the approach has drifted from the
plan and the phase stops to re-scope rather than proceeding.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` - guarded source of
  `milestone-maturity-lib.sh`, one candidate-id resolution, and the stable partition at the
  `read_roadmap_batches()` seam
- `agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh` - add the
  three synthetic fixtures above

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-suggest-next-batch.sh`
  passes with zero failures (absolute criterion: 40 passed / 0 failed at the starting commit), and
  the three added fixtures appear by name in its output.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-task-readiness-lib.sh`
  passes with zero failures.
- The milestone-completing fixture's assertion is independent of the mechanism it checks: it
  asserts on the *rendered batch description and milestone id* in the suggester's own stdout, not
  on the partition's internal ordering, so it cannot pass by re-reading the same partition logic
  it is meant to verify.
- Gates 3, 5 and 13 are NOT asserted clean here; deferred by name to Phase 6 per Decision 4.

---

### Phase 3: Changes line and next-milestone line on the conclusion outcome block [COMPLETED]

**Goal**: `roadmap_previous_batch` carries milestone attribution plus the two optional
degrade-gracefully arrays, and the outcome block gains a `changes:` line and a `next milestone:`
line naming the candidate milestone's remaining ready and blocked tasks.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` in full
      immediately before editing. *(completed)*
- [x] Source `scripts/lib/milestone-maturity-lib.sh` if it is not already reachable at the
      composition site, using the script's existing source idiom. *(completed, alongside
      task-classification-lib.sh and task-readiness-lib.sh for task_is_ready()/
      task_readiness_reason())*
- [x] Build the task-to-milestone map by the same derivation the lint's class-(i) jq program
      already uses (`roadmap_milestones[].batches[].task_ids` inverted), rather than inventing a
      second milestone-membership structure, and join this invocation's own roster (already
      resolved from `.dispatch_start_ts` keys) against it to get the touched-milestone set.
      *(completed: `TASK_TO_MILESTONE_JSON`)*
- [x] Extend the `roadmap_previous_batch` record composition with a `milestones` field (the
      touched set) and per-task milestone attribution, plus `route_verdicts` and `spawned_tasks`
      arrays read defensively from the multi-task state file per Decision 1 — absent means an
      empty array, never a failure. *(completed)*
- [x] Keep the existing write path exactly as it stands: a single `state-write.sh
      '.roadmap_previous_batch = $rec'` REPLACE, its existing `0|1|8|9` commit-code tolerance,
      and its `--dry-run` and no-dispatch skip arms unchanged. *(completed — untouched)*
- [x] Add a `changes:` line to the outcome block naming tasks completed, route verdicts that
      re-routed work, and new tasks spawned, each attributed to a milestone, rendering
      "none recorded this invocation" per absent ingredient rather than omitting the line.
      *(completed)*
- [x] Add a `next milestone:` line resolving `milestone_maturity_candidate()` and classifying
      that milestone's remaining members through `task_is_ready()` / `task_readiness_reason()` —
      never a third readiness classifier — into a ready list and a blocked list with reasons.
      *(completed)*
- [x] Render both lines on every verdict arm, including the degrade arms: the two lines read
      authored `roadmap_milestones` entries in `specs/state.json`, not the rendered roadmap file,
      exactly as the advisory lint already does, so a hand-authored roadmap store still gets them.
      *(completed — both lines sit above the verdict `case` statement)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`
      with cases over its existing scratch-tree fixtures: both lines present on the `generated`
      arm; both present on a degrade arm; `changes:` renders the "none recorded" wording when
      `route_verdicts`/`spawned_tasks` are absent and the real values when present;
      `next milestone:` renders a no-candidate wording when every milestone is closed; the
      existing byte-identity checksum guard over the real `specs/` files still holds.
      *(completed: cases NM-A/B/C/D, 78 passed / 0 failed total; Isolation case unaffected)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh`'s selector returns exactly
`test-milestone-review-handoff.sh`, `test-orchestrate-conclusion-roadmap.sh` and
`test-orchestrate-recap.sh` over this phase's two declared paths (measured at authoring time as a
single `suite_selection_select` call over the whole set), and all three are run directly from the
source store under `CORE_TEST_SUBJECT_MODE=source-store` per Decision 3.

**Scope Hypothesis**: The two new lines are purely additive to the outcome block, and
`skills/skill-orchestrate/SKILL.md` invokes this script without parsing individual outcome lines,
so no SKILL.md edit is owed and no concurrent sibling's territory is entered. Confirm at
implementation time by grepping the source-store `SKILL.md` for any line-level parse of this
script's stdout (today: a bare invocation at its Move 4 finalize sequence and nothing more); if a
parse exists, stop and re-scope rather than editing `SKILL.md`, which is a declared member of a
concurrent sibling's `file_scope`.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` - milestone
  attribution and the two optional arrays on the `roadmap_previous_batch` composition, plus the
  `changes:` and `next milestone:` outcome-block lines on every verdict arm
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - add the
  five cases above

**Verification**:

- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh`
  passes with zero failures (absolute criterion: 70 passed / 0 failed at the starting commit),
  including its existing checksum guard confirming the real `specs/ROADMAP.md`,
  `specs/events.jsonl` and `specs/state.json` are byte-identical to how the suite found them.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/test-milestone-review-handoff.sh`
  and `.../test-orchestrate-recap.sh` each pass with zero failures.
- The outcome block is read once by eye on a scratch fixture to confirm both new lines sit inside
  the `=== orchestrate-conclusion-roadmap: outcome ===` / `=== end outcome ===` delimiters and go
  to stdout, not stderr.
- Gates 3, 5 and 13 are NOT asserted clean here; deferred by name to Phase 6 per Decision 4.

---

### Phase 4: Wire the conclusion stage to the lint's new default scope [COMPLETED]

**Goal**: the conclusion stage invokes the lint with this invocation's touched milestones, so the
advisory block shows only scoped remedy-bearing findings, and says so explicitly when the
invocation touched no milestone.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` in full
      immediately before editing (it was last edited by Phase 3; re-read, do not assume).
      *(completed)*
- [x] Replace the unflagged `bash "$LINT_SCRIPT" 2>&1` invocation with one carrying
      `--touched-milestones` built from the touched-milestone set Phase 3 already derived — reuse
      that value, do not re-derive it. *(completed: reuses `pw_milestones_json`)*
- [x] Preserve the existing capture idiom exactly: stderr folded into stdout, exit code captured
      and never acted on, output rendered under the existing
      `--- advisory batch-proposal lint findings (never acted on) ---` header. *(completed)*
- [x] Update that header's wording to name the active scope and class filter, so a reader cannot
      mistake a scoped block for a full scan, and keep the `(none)` arm for genuinely empty output.
      *(completed)*
- [x] Render an explicit "(no touched milestone this invocation)" line when the touched set is
      empty, rather than an empty advisory block. *(completed)*
- [x] Add cases to `test-orchestrate-conclusion-roadmap.sh`: a fixture whose invocation touches
      one milestone shows only that milestone's remedy-bearing findings; a fixture touching no
      milestone-member task shows the explicit no-touched-milestone line; the lint's non-zero
      exit still never affects this script's own exit status. *(completed: cases P4-A/B/C, 85
      passed / 0 failed total)*

**Timing**: 1 hour

**Depends on**: 1, 3

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh`'s selector returns exactly
`test-lint-roadmap-batch-proposals.sh`, `test-milestone-review-handoff.sh`,
`test-orchestrate-conclusion-roadmap.sh` and `test-orchestrate-recap.sh` over this phase's three
declared paths (measured at authoring time as a single `suite_selection_select` call over the
whole set), and all four are run directly from the source store under
`CORE_TEST_SUBJECT_MODE=source-store` per Decision 3.

**Scope Hypothesis**: `lint-roadmap-batch-proposals.sh` is read-only in this phase — the wiring is
a call-site change on the conclusion script alone, with no second edit to the lint. Confirm at
implementation time from this phase's own `git diff --stat`: the lint script should show zero
changed lines. If it shows any, the call site uncovered a defect in Phase 1's parser, and that fix
lands here together with a re-run of Phase 1's own suite rather than being silently absorbed.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` - pass
  `--touched-milestones` at the lint call site, rename the advisory header to name the active
  scope, add the no-touched-milestone arm
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-roadmap.sh` - add the
  three cases above
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` - read-only in this
  phase (declared because the wiring's correctness depends on its option surface); edit only if
  the call site reveals a defect in Phase 1's parser, in which case the fix lands here with its
  own Phase 1 suite re-run

**Verification**:

- All four suites named in the Tier Justification pass with zero failures under
  `CORE_TEST_SUBJECT_MODE=source-store` (absolute criteria; each is green at the starting commit).
- A scratch-fixture run shows the advisory block's header naming the active scope and the
  findings under it belonging only to touched milestones.
- The conclusion script's own exit code remains 0 when the lint exits non-zero, asserted directly
  rather than inferred.
- Gates 3, 5 and 13 are NOT asserted clean here; deferred by name to Phase 6 per Decision 4.

---

### Phase 5: Document the behavior in `roadmap-update.md` [COMPLETED]

**Goal**: `context/patterns/roadmap-update.md` documents the changes line, the next-milestone
line, and the lint's new default scope in its existing idiom, with its `index-entries.json`
`line_count` row reconciled in the same phase.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/context/patterns/roadmap-update.md` in full
      immediately before editing. *(completed)*
- [x] Extend the existing `## The Advisory Batch Lint's Disposition` section with the new default
      scope, the remedy-bearing class filter and Decision 2's grounds, and the `--full` escape —
      this section already owns the lint's disposition, so no new section is created for it.
      *(completed)*
- [x] Add one new subsection documenting the conclusion stage's `changes:` and `next milestone:`
      lines and the `roadmap_previous_batch` fields backing them, following the file's existing
      per-mode / caller-contract style. *(completed: "## The `changes:` and `next milestone:`
      Outcome Lines")*
- [x] Preserve the existing cross-reference division of labor with
      `context/contracts/conclusion-stage.md`: this file states caller contracts,
      `conclusion-stage.md` states the step's place in the four-move loop. Point at
      `conclusion-stage.md`'s Step 5 by name; do not duplicate its narrative here. No edit to
      `conclusion-stage.md` is owed and none is made. *(completed — not edited)*
- [x] Update `## Related` with pointers to `scripts/lib/milestone-maturity-lib.sh` and
      `scripts/lib/task-readiness-lib.sh` as the two reused primitives. *(completed)*
- [x] Write no task-number reference and no record-versioning language: this file lands under
      `agent-system/**`, where both `no-task-references-in-deliverables.md` and
      `no-record-versioning-in-deliverables.md` apply in full. State the current design only —
      never "previously", "no longer", or a supersession note. *(completed — confirmed via grep
      over the diff)*
- [x] Re-read `agent-system/extensions/core/index-entries.json` immediately before touching it
      (shared territory — both concurrent siblings edit indexed `context/**` files and therefore
      move their own rows in this same file). *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile the
      `line_count` row for `patterns/roadmap-update.md` (201 at the starting commit). This writes
      to the source store and needs only the already-deployed `scripts/` tree, so it works
      pre-redeploy — the carve-out Decision 4 names. *(completed: 201 -> 263)*
- [x] Review that script's diff hunk-by-hunk and stage **only** this task's own row. The script
      rewrites every indexed file's count in one pass, so a sibling's already-landed context edit
      would otherwise be swept into this task's commit; never a directory or glob `git add`.
      *(completed — the full-file diff confirmed exactly one row changed, matching the Scope
      Hypothesis)*

**Timing**: 1 hour

**Depends on**: 2, 4

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh`'s selector returns a MIXED output over this phase's
two declared paths — the real suites `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-manifest-scripts-sync.sh` and `test-roadmap-command-registration.sh` alongside the
`__FULL_SWEEP__` sentinel for the unmapped markdown path (measured at authoring time as a single
`suite_selection_select` call over the whole set) — so the honest claim names those eight real
suites and not the sentinel, with the markdown edit additionally covered by the `prose` row's
diff read-through.

**Scope Hypothesis**: Exactly one `index-entries.json` row moves as a result of this phase
(`patterns/roadmap-update.md`, `line_count` 201 at the starting commit — plan-time measurement,
carried from this plan's own Premise Re-Validation context rather than from the research report).
Confirm at implementation time by diffing `index-entries.json` after running the line-count
generator and checking that no row other than that one differs; any additional differing row is a
concurrent sibling's edit and is left unstaged, not committed and not reverted.

**Files to modify**:

- `agent-system/extensions/core/context/patterns/roadmap-update.md` - extend the advisory-lint
  disposition section and add the conclusion-stage changes/next-milestone subsection
- `agent-system/extensions/core/index-entries.json` - reconcile the `line_count` row for
  `patterns/roadmap-update.md`, which this phase's prose edit moves (coupled generated surface;
  the detecting check is not commit-blocking in this repository — no `pre-commit` hook is
  installed — but the generator runs here anyway, since it is available pre-redeploy)

**Verification**:

- A diff read-through of the markdown edit confirms every changed hunk is prose, carries no
  task-number reference, and carries no record-versioning language.
- All eight suites named in the Tier Justification pass with zero failures under
  `CORE_TEST_SUBJECT_MODE=source-store`.
- `git diff --staged -- agent-system/extensions/core/index-entries.json` shows exactly the one
  expected row changed, reviewed before the commit per the required `git status --short` /
  `git diff --staged` flow.
- Gates 3, 5 and 13 are NOT asserted clean here; deferred by name to Phase 6 per Decision 4.

---

### Phase 6: Redeploy and close the verification obligation [COMPLETED WITH EXCLUSIONS]

**Goal**: the deployed tree reflects every source-store edit from Phases 1-5, the drift gates
Phases 1-5 deferred are discharged, and the complete gate set is accounted for.

**Tasks**:

- [x] Confirm every prior phase is committed and the working tree holds no unstaged edit of this
      task's own (a sibling's uncommitted edit is left alone and reported, never staged or
      reverted — see this dispatch's Territory block). *(completed)*
- [x] Take a durable, non-reverting checkpoint before the whole-tree regeneration:
      `bash .claude/scripts/git-snapshot.sh 784 --no-revert`. This is a defensive checkpoint, not
      a rollback — the default reverting form is never used here. *(completed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed `.claude/**` tree
      from the source store. *(completed, twice: a first run surfaced one own-caused shellcheck
      finding (SC2034 on `STATE_FILE`, fixed with the same inline-disable idiom
      `lint-roadmap-batch-proposals.sh` already uses), re-run afterward landed clean of own-caused
      findings — see deviation note)*
- [x] Confirm the three gates Decision 4 deferred are now clean against the redeployed tree:
      gate 3 (doc-lint), gate 5 (manifest category parity and content-hash equality) and gate 13
      (whole-tree orphan detection) — the three whose `input_corpus` in
      `scripts/gate-registry.data` names both `@extensions` and `.claude`. *(completed: re-derived
      the set from the registry, confirmed unchanged at 3/5/13; `verify-deploy.sh --only-gate
      3,5,13 --skip-unchanged` passes 4 checks, 0 failures)*
- [x] Run `bash .claude/scripts/verify-touched.sh` with this task's own touched paths passed as
      explicit arguments — never the no-argument form, whose default derivation would sweep in
      both concurrent siblings' edits on this shared tree. *(completed with `--task-dir`; selected
      102 suites, 101 passed, 1 pre-existing unrelated failure — see deviation note)*
- [x] Re-run the three target suites against the redeployed tree with **no** environment
      override, confirming the deployed copies now carry the new behavior — the read that Decision
      3's pre-redeploy override deliberately could not give. *(completed: 85/0, 32/0, 43/0)*
- [x] Re-run the live-state invariance check from Phase 1 against the deployed lint, and record
      the resulting finding count and class breakdown alongside the plan-time anchor of 58
      (53 (a), 3 (g), 2 (h)) at `3c4124e90`. *(completed: deployed `--full` run now reports 63
      (58 (a), 3 (g), 2 (h)) — one fewer than Phase 1's own 64-finding measurement, since the
      single (f) finding on `roadmap_context.overview[1]` is no longer present; concurrent state
      movement under live orchestration, not a regression)*

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Scope Hypothesis**: Exactly three gates have an `input_corpus` naming both `@extensions` and
`.claude` in `scripts/gate-registry.data` — gate 3 (doc-lint), gate 5 (manifest category parity
and content-hash equality) and gate 13 (whole-tree orphan detection) — plan-time measurement at
starting commit `3c4124e90`. Confirm at implementation time by re-deriving the set from
`gate-registry.data` rather than trusting this list, since a gate added or re-scoped between
authoring and execution would change it; use whatever the registry then says, and record the
difference if the set has moved.

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`,
  which is an implicit scope claim over the entire deployed tree that no real declared path can
  express; declared with the reserved sentinel so
  `orchestrate-batch-admit.sh`'s `whole_tree_claim` dimension can serialize this task against any
  concurrent task making the same claim

**Verification**:

- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh <this
  task's own touched paths, passed explicitly>` completes with every selected suite passing, plus
  `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` passing
  — discharging the three drift gates Phases 1-5 deferred to this phase by name.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch
  gate stage, `context/contracts/batch-gate-stage.md`), not independently invoked as this phase's
  own criterion. The obligation is deferred and never forgiven; this phase records in its
  completion notes that the full set was deferred to that close rather than run here.
- Each of `test-orchestrate-conclusion-roadmap.sh`,
  `test-lint-roadmap-batch-proposals.sh` and `test-orchestrate-suggest-next-batch.sh` passes with
  zero failures against the deployed tree with no `CORE_TEST_SUBJECT_MODE` set.
- A run of the deployed conclusion script against a scratch fixture shows both new outcome lines
  and the scope-named advisory header.

#### Reasoned Exclusions

| Item | Reason | Evidence |
|---|---|---|
| `verify-touched.sh`'s "every selected suite passing" criterion | `test-validate-handoff-location.sh` fails (4 of 14 cases) for a cause wholly outside this task's `file_scope` and predating this task's own first commit | Diffed the test file, `agent-system/extensions/core/scripts/validate-handoff.sh`, and `agent-system/extensions/core/hooks/validate-handoff-location.sh` against their content at commit `972f9c084` (immediately before this task's own Phase 1 commit) — all three byte-identical; most recent landed touches are sibling tasks' own work ("task 337 phase 3: add write-time required-field gate to validate-handoff-location.sh", "task 777 phase 4: validator checks and rejection fixtures"). Recorded via `issue-record.sh`, not fixed here. |
| `deploy-headless.sh`'s fast-gate "eager-load context budget" check | `measure-eager-context.sh --check` reports 75398 B against a 72700 B recorded baseline — a pre-existing overage from CLAUDE.md/rules content this task never edits | `git log` on `CLAUDE.md` and every `agent-system/extensions/*/rules/*.md` file shows the most recent landed commit is a sibling task's own documentation phase ("task 753 phase 7: documentation, redeploy, and the complete gate set"), not any of this task's Phase 1-5 commits. Recorded via `issue-record.sh`, not fixed here (re-deriving the baseline is a deliberate, reviewed decision this task does not own). |

Both exclusions satisfy the five-condition admission test (`context/standards/status-markers.md`):
the gap is named and evidenced above rather than silently passed over; every item this task
itself owns is fully verified green (gates 3/5/13 clean; the three target suites clean against
the deployed tree with no override; the scratch-fixture outcome-block check passes); and nothing
is claimed done that was not actually verified.

---

## Testing & Validation

- [ ] All three target suites pass under `CORE_TEST_SUBJECT_MODE=source-store` at each
      pre-redeploy phase, and again with no override after Phase 6's redeploy.
- [ ] The lint's `--full` output is invariant across the change (pre/post comparison against the
      same `specs/state.json`, measured immediately before the comparison).
- [ ] A default lint run emits only touched-milestone remedy-bearing findings; a (g)/(h)-only
      fixture emits nothing by default and both findings under `--full`.
- [ ] The suggester's synthetic fixture prefers the milestone-completing batch, and renders
      byte-identically to today when no candidate-milestone batch exists.
- [ ] The conclusion outcome block carries a `changes:` line and a `next milestone:` line on
      every verdict arm, with the "none recorded this invocation" wording when the optional
      arrays are absent.
- [ ] `roadmap-update.md` documents all three behaviors, with no task-number reference and no
      record-versioning language.
- [ ] Gates 3, 5 and 13 pass after Phase 6's redeploy.
- [ ] No file under `.claude/**` was hand-edited at any point; no new file was created anywhere.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-conclusion-roadmap.sh` - milestone-attributed
  previous-work record, `changes:` and `next milestone:` outcome lines, scoped lint call site
- `agent-system/extensions/core/scripts/lint/lint-roadmap-batch-proposals.sh` -
  `--touched-milestones` / `--full`, remedy-bearing class filter, scope-aware summary
- `agent-system/extensions/core/scripts/orchestrate-suggest-next-batch.sh` -
  milestone-completing batch preference
- `agent-system/extensions/core/context/patterns/roadmap-update.md` - documentation of all three
- `agent-system/extensions/core/index-entries.json` - reconciled `line_count` row
- The three existing test suites, extended with the cases each phase names
- Regenerated `.claude/**` deployed tree (Phase 6, via `deploy-headless.sh`)

## Rollback/Contingency

Each phase commits independently, so a bad phase is reverted by reverting its own commit without
disturbing earlier phases. Phase 6 is the only phase that mutates the whole deployed tree, and its
own first step takes a durable non-reverting checkpoint (`git-snapshot.sh 784 --no-revert`) before
the regeneration; `.claude/**` is a disposable deploy artifact regenerated from the source store,
so recovering it needs only a re-run of `deploy-headless.sh` rather than a tree-level revert.

Should a genuine rollback of uncommitted work become necessary, follow
`context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback invocation
shape — including its out-of-scope override flag for a deliberate whole-tree case — rather than
the plain reverting snapshot form. Under the concurrency this dispatch declares, a reverting
snapshot would discard both concurrent siblings' in-flight edits on this shared working tree, so
no rollback here is taken without first confirming via `git log` and `git status` that the work
being discarded is this task's own.

If the sibling route-verdict work lands mid-implementation, nothing in this plan needs revising:
Decision 1's defensive read picks up the real arrays automatically the moment they are populated,
and the "none recorded this invocation" wording simply stops appearing.
