# Implementation Plan: Route-Verdict Vocabulary, Storage and Validation Contract

- **Task**: 777 - Route-verdict vocabulary, storage and validation contract
- **Status**: [IMPLEMENTING]
- **Effort**: 9 hours
- **Dependencies**: None declared
- **Research Inputs**: specs/777_route_verdict_contract/reports/01_route-verdict-contract.md
- **Artifacts**: plans/01_route-verdict-contract.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting Commit**: 3c4124e90

## Overview

This task defines the route-verdict contract that every later task in the orchestration
route-policy series consumes: two closed verdict sets (one ending a research round, one ending a
plan round), the `next` proposal key that carries a verdict on `.return-meta.json`, the
documented-optional current-verdict plus append-only history fields on a `specs/state.json` task
entry, and the mapping from each verdict onto the sf1-engine kernel's own move vocabulary. Scope
is contract document, executable vocabulary anchor, schema surfaces, validator checks, and
fixtures covering every verdict value in both sets — valid and rejected. No agent is wired to
emit a verdict and no orchestrator script acts on one; those are later series tasks. The
definition of done is that the new surfaces exist and are validated, every existing suite passes
unchanged when no verdict is written, and `deploy-headless.sh` redeploy is clean.

### Research Integration

Six findings from the research report drive this plan's structure.

1. The word "verdict" is already live in three distinct senses (`gate-verdict-extract-lib.sh`'s
   PASS/FAIL gate verdict; `state-write.sh`'s `audit_verdict` duplicate-detection
   classification; `return-metadata-file.md`'s informal `needs_research` planner verdict). Phase
   1 therefore opens the contract with a four-way disambiguation table and names the field and
   every identifier "route verdict", never bare "verdict", following the precedent
   `return-metadata-file.md` already set for "status"/"completed".
2. Ruling EC1 in sf1-engine's `vision/decisions/task-engine-architecture.md` already states that
   `.return-meta.json` and `.orchestrator-handoff.json` are in the cross-harness compatibility
   contract with "unknown keys are tolerated". That is cited by file and ruling id rather than
   re-derived, and it is the ground for why an additive optional `next` key is safe.
3. Ruling AT2 fixes the `next` key as the proposal carrier and fixes its three validation gates
   (depth budget, effort budget, admission) in that order, but does NOT fix the key's internal
   shape — it defers that to "the schema layer". The internal shape is therefore genuinely this
   task's to define, not a port.
4. `research_questions` is the closest existing precedent for the whole producer/consumer chain
   this task needs, and Phases 3 through 5 follow it step for step: a `.return-meta.json` field,
   read by `skill-base.sh` and `orchestrate-cycle-postflight.sh`, passed as a restricted
   `update-task-status.sh` flag, riding along inside that script's single existing
   `state-write.sh` invocation, landing on an `active_projects[]` entry field documented in
   `state-schema.json` and allowlisted in `validate-state.sh`'s `KNOWN_ENTRY_FIELDS`.
5. The report recommends bounding the verdict history's size, since no per-task history-array
   precedent exists on a state entry. Phase 3 sets that bound explicitly.
6. The report's open question 4 — whether the SF-1 kernel reader round-trips a verdict-carrying
   entry with no field lost — resolved at plan time and is recorded under `## Decisions` below.

### Premise Re-Validation

The dispatch flagged two description lines under Carried-Figure Discipline. Both were checked;
the results are stated explicitly even where they only confirm the description.

**Line 1 (source store is the edit target) — CONFIRMED unchanged.** `.claude-extensions.json`
declares `core`'s `source_dir` as `/home/benjamin/.config/nvim/agent-system/extensions/core`,
and that directory exists on disk with every named target file present except the new contract
file. No file in this plan is authored under `.claude/**`. The same read also established two
facts this plan depends on: `.claude-extensions.json` declares no `coupled_generated_surfaces`
key and no `verification_scope` key, so `validate-artifact.sh`'s coupled-surface check is inert
here and no declaration-resolved third narrowing form exists for this repository.

**Line 18 (sf1-engine metrics: 150 tasks, research/plan/implement medians, 44KB plan vs 8KB
summary, 30/150 plan drift, 65/150 stale premise) — CARRIED-UNVERIFIED, source named.** These
figures come from the task description's own Evidence paragraph and were not re-derived here:
re-deriving them means a metrics pass over 150 task records in
`/home/benjamin/Projects/Sapience/sf1-engine`'s `specs/` history, which is not cheap and which
nothing in this plan's scope depends on. They are motivation for the series, not inputs to any
phase: no phase count, file list, verification criterion, or schema decision in this plan is
derived from them. They are recorded here as carried so a later reader does not mistake them for
a plan-time measurement.

**A third premise, not flagged by the dispatch's lexical scan, was re-derived and found
partly stale.** The description's binding SF-1 COMPATIBILITY paragraph asserts the verdict
vocabulary is "a SUPERSET of that record's closed move union (research | plan | implement | pr |
deliver | ask | split)". That union exists only in the design record's prose. The live kernel
implements a structurally different model, read at plan time from
`/home/benjamin/Projects/Sapience/sf1-engine`:

- `sf1-v2/kernel/src/cycle-plan/policy.ts` exports `type Move` as a five-kind union —
  `dispatch` (carrying a phase) | `terminal` | `held` | `to_person` | `skipped` — with
  `MOVE_KINDS` listing exactly those five.
- `sf1-v2/kernel/src/admit/types.ts` defines `PHASES = ["research", "plan", "implement"]`.
- `sf1-v2/kernel/src/triage/types.ts` defines
  `GROUPS = ["research", "plan", "implement", "needs_human", "skip", "hold", "terminal"]`.
- No live `split`, `pr`, `deliver`, or `ask` move exists. `vision/design/adaptive-tasks.md`
  itself says of the one wired policy: "It never returns `deliver`, `ask` or `split` — those
  three moves exist in the union for a later policy to reach".

The report's related claims are correspondingly stale in a second, smaller way: it states the
kernel's `model/task.ts` has no `done_when` field and no `Move` type anywhere in code. Live
source has `done_when`, `effort_budget`, and `depth_budget` in `OPTIONAL_TASK_FIELDS`, and the
`Move` type above. Still absent, as the report said: any `next` field on the task model.

The consequence for this plan is concrete and is handled in Phase 1: the mapping table maps each
route verdict onto **both** vocabularies in separate columns — the design record's ruled union
(the compatibility surface the description binds to) and the live `GROUPS` vocabulary (what the
kernel's code actually classifies into) — rather than asserting a single mapping onto a
vocabulary that does not exist in code.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap phases are included.

### Recorded Baselines

Measured at plan time against starting commit `3c4124e90`, for the gates whose scope exceeds any
single phase's edit scope. Recorded here so the implementer compares against numbers this plan
committed to.

| Gate / check | Baseline at 3c4124e90 | Phrasing obligation |
|---|---|---|
| `validate-state.sh` (default) | 11 PASS, 12 WARN, 0 FAIL, exit 0. Two of the WARNs are unknown-entry-field warnings for `audit_override` and `audit_verdict` | Baseline-relative: WARN count must not rise above 12 |
| `verify-deploy.sh --only-gate 3` (doc-lint) | PASS | Absolute after redeploy; deferred by name before it |
| `verify-deploy.sh --only-gate 5` (manifest parity + content-hash equality) | PASS | Absolute after redeploy; deferred by name before it |
| `verify-deploy.sh --only-gate 13` (whole-tree orphan detection) | PASS | Absolute after redeploy; deferred by name before it |
| `verify-deploy.sh --only-gate 4` (task-reference lint) | PASS | Absolute |
| `verify-deploy.sh --only-gate 20` (orchestrator context budget) | **FAIL.** Eager-load total 75398 B against recorded baseline 72700 B. Both per-file ceilings PASS: `commands/orchestrate.md` 23020 B under 23500 B, `skills/skill-orchestrate/SKILL.md` 28812 B under 29000 B | Baseline-relative per-check: Gate 20 eager-load total unchanged at 75398 B, both per-file ceilings PASS. Never an absolute `verify-deploy.sh` exit-0 claim |

Gate 20's pre-existing red is unrelated to this task and must not be absorbed by it: every file
this plan creates under `context/` is `on_demand: true` with an empty `load_when`, and no
`rules/*.md` file or `CLAUDE.md` in the eager parent chain is edited, so the eager-load total is
expected to stay exactly at 75398 B.

## Goals & Non-Goals

**Goals**:
- A new contract document, `context/contracts/route-verdict.md`, defining the two closed route-verdict sets, the four-way "verdict" disambiguation, the `hold_until` condition vocabulary, the per-verdict mapping onto both SF-1 move vocabularies, and the verdict-history bound.
- One executable vocabulary anchor, `scripts/lib/route-verdict-vocabulary.sh`, that every validator sources instead of hardcoding a private copy of either set.
- Documented-optional schema surfaces: the `next` key on `.return-meta.json` and on `.orchestrator-handoff.json`, and `route_verdict` plus `route_verdict_history` on a `specs/state.json` task entry.
- Validator checks that reject an unknown verdict value, a `hold_until` carrying no condition, and a verdict drawn from the wrong set for the phase.
- Fixtures covering every verdict value in both sets, in valid and rejected form.
- A write path through `update-task-status.sh` into the existing single `state-write.sh` invocation, with no raw `jq` write to `specs/state.json`.
- A documented fixture proving the shared-contract shape survives the SF-1 kernel's reader with no field lost.

**Non-Goals**:
- Wiring any agent to EMIT a route verdict. Research and plan agents emitting verdicts belong to the later series tasks named in the description.
- Wiring the orchestrator to ACT on a verdict (routing, tier selection, the three validation gates, refusal journalling). That is the orchestrator-route-policy task's scope.
- Building an evaluator for a `hold_until` condition. This task defines and shape-validates the condition vocabulary; nothing evaluates it yet.
- Extending `transient-blocker-lib.sh`'s `clears_when` predicate family with a command-executing kind. See `## Decisions`.
- Abandoning `adaptive_task_orchestration_for_comparison`. Already abandoned; the contract records the supersession in prose only.
- Any edit under `.claude/**`, which is a disposable deploy artifact regenerated from the source store.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A fourth sense of "verdict" collides with the three live ones, and a future reader or a grep-based tool conflates them | M | H | Phase 1 opens the contract with the four-way disambiguation table; every identifier this task introduces is spelled `route_verdict`/`route-verdict`, never bare `verdict` |
| The description's SF-1 "SUPERSET" claim names a move union the live kernel does not implement, so a single-column mapping table would assert a mapping onto a vocabulary that does not exist in code | H | H | Already materialized, not hypothetical — see `### Premise Re-Validation`. Phase 1's table carries two separate mapping columns (ruled union, live `GROUPS`) and states the divergence in prose |
| An unbounded per-task `route_verdict_history[]` grows `specs/state.json` indefinitely on a long-lived task | M | M | Phase 3 sets an explicit bound (last 10 entries, trimmed by the writer) and states it in both the schema description and the contract document |
| Adding entry fields to `state-schema.json` without adding them to `validate-state.sh`'s hand-synced `KNOWN_ENTRY_FIELDS` produces a validator that disagrees with the schema it enforces — the exact drift that file's own NOTE warns about, and the live cause of the two `audit_verdict`/`audit_override` baseline WARNs | M | M | Phase 4 edits both in the same phase, and its verification asserts the `validate-state.sh` WARN count stays at the recorded baseline of 12 |
| Task 598 (`v10_containment_remedy_for_coupled_pair_paths`) declares `agent-system/extensions/core/scripts/update-task-status.sh` in its own `file_scope`, the same file Phase 5 edits | M | L | Re-checked at plan time: 598 is `not_started` and is NOT a concurrent sibling this cycle (the dispatch's territory block names only 783 and 784, neither overlapping this plan's paths). If 598 has started by the time Phase 5 runs, add the ordering edge via `update-task-status.sh --depends-on-add` and run as a sequence rather than excluding either task |
| A new surface silently inflates the orchestrator eager-load budget, which Gate 20 already fails at baseline | M | L | Every new `context/` file is authored `on_demand: true` with empty `load_when`; no eager-chain file is edited; Phase 6's criterion asserts the eager-load total unchanged at the recorded 75398 B rather than an absolute Gate 20 pass |
| An existing suite breaks even though no verdict is written anywhere | H | L | Every new field is absent-by-default and every new check is guarded on presence. Phases 3 through 5 each assert byte-for-byte no-op behaviour when the key is absent, and Phase 6 re-asserts it across the full suite set |

## Decisions

- **The SF-1 kernel round-trip resolves by construction, so the documented-fixture route is
  chosen deliberately rather than as a fallback.** The research report left open whether the
  kernel's `state-read` verb can be driven read-only against a copied state fixture. Plan-time
  reading of `sf1-v2/kernel/src/model/task.ts` settles the underlying question without needing
  to run anything: `TaskSchema` is `passthrough(...)`, and that file's own header states "Every
  object schema here is open: a key the kernel does not know stays on the value and is written
  back untouched." `stateRead` with the default `view: "task"` returns the task entry the parser
  produced, so a task entry carrying `route_verdict` and `route_verdict_history` survives the
  reader with no field lost as a property of the schema layer, not as an accident. Phase 6
  therefore builds the documented fixture the DONE WHEN criterion's own fallback clause permits
  and cites that mechanism by file and quoted header sentence, plus an optional read-only
  `bun`-driven confirmation that is explicitly not load-bearing. Rejected alternative: making
  the DONE WHEN turn on driving the kernel CLI, which needs a live dispatch file and would make
  this repository's task depend on another repository's runtime for a fact its source already
  settles.

- **`hold_until`'s condition vocabulary is modelled on `clears_when` but is its own schema, and
  `clears_when` is not extended.** `orchestrator-handoff-schema.json`'s `blockers[].clears_when`
  is an existing, live, fail-closed, bounded predicate family with exactly the shape
  `hold_until` needs — two kinds today, `task_status_is` and `path_absent`, evaluated by
  `scripts/lib/transient-blocker-lib.sh`. The description's `hold_until` additionally wants "a
  command exits 0", and that library's header states as an invariant that its predicates execute
  nothing. Adding a command-executing kind to `clears_when` would change that invariant for
  `orchestrate-triage-classify.sh`, which re-evaluates it every cycle. `hold_until` therefore
  gets its own closed kind set — `task_status_is`, `path_exists`, `command_exits_zero`,
  `date_after`, and `human_only` — defined in the new contract file, shape-validated only, with
  the executability difference from `clears_when` stated explicitly and `human_only` declared as
  the deliberately non-machine-checkable member. Rejected alternative: reusing `clears_when`
  verbatim, which cannot express two of the five condition kinds the description names.

- **`deliver` has no route verdict mapping, stated affirmatively.** Per the report's
  recommendation 5, the contract says so in the mapping table rather than leaving the gap to be
  inferred: `deliver` is reached through the `done_when` gate (ruling AT5), never through a
  dispatched child's `next` proposal. The same table states affirmatively that the live kernel
  implements no `deliver` move at all today.

- **`hold_until`'s condition is kept distinct from SF-1's `done_when`.** Both are "a condition
  gates a transition", but `done_when` declares when a task is FINISHED while `hold_until`
  declares when a paused plan round RESUMES. The contract notes the structural kinship and
  explicitly declines to unify the two condition schemas in this task.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 4 |
| 5 | 6 | 5 |

Phases within the same wave can execute in parallel. Phases 2 and 3 touch disjoint file sets
apart from `index-entries.json`; if both run concurrently, each stages only its own hunks of that
file per the dispatch's concurrency note.

---

### Phase 1: Route-Verdict Contract Document [COMPLETED]

- **Goal:** Establish `context/contracts/route-verdict.md` as the prose source of truth for both
  closed verdict sets, the disambiguation, the condition vocabulary, and the dual mapping table,
  so every later phase and every later series task reads one definition.

- **Tasks:**
  - [x] Create `agent-system/extensions/core/context/contracts/route-verdict.md`. *(completed)*
  - [x] Open with the four-way disambiguation table listing all four senses of "verdict" in this
        codebase — gate verdict (`scripts/lib/gate-verdict-extract-lib.sh`), audit verdict
        (`state-write.sh --audit-verdict`, the `audit_verdict` entry field), the informal planner
        `needs_research` verdict (`context/formats/return-metadata-file.md`), and the route
        verdict this file defines — each with its own owner, grain, and consumer. Mirror the
        shape of `return-metadata-file.md`'s "Three distinct vocabularies sharing the same words"
        section and cross-link it as a fourth instance of the same phenomenon. *(completed)*
  - [x] Define the research-round verdict set as a closed five-member enum:
        `needs_more_research`, `implement_direct`, `light_plan`, `phased_plan`, `divide`. *(completed)*
  - [x] Define the plan-round verdict set as a closed six-member enum: `research`, `probe`,
        `revise`, `divide`, `hold_until`, `implement`. *(completed)*
  - [x] State the wrong-set rule explicitly: a research-round return may carry only a
        research-set value and a plan-round return only a plan-set value, and `divide` is the one
        member of both sets. *(completed)*
  - [x] Define the per-verdict payload: the verdict value, a one-line `rationale`, and an
        `evidence` array naming the signals that produced it; plus `condition` required when and
        only when the verdict is `hold_until`. *(completed)*
  - [x] Define the `hold_until` condition vocabulary as a closed five-kind set —
        `task_status_is`, `path_exists`, `command_exits_zero`, `date_after`, `human_only` — with
        each kind's required fields. State the relationship to
        `orchestrator-handoff-schema.json`'s `blockers[].clears_when`: same predicate-object
        shape, deliberately a separate schema, and `clears_when`'s non-executing invariant
        (`scripts/lib/transient-blocker-lib.sh`'s header) is why `command_exits_zero` does not
        go there. State that `human_only` is deliberately not machine-checkable, and that
        nothing in this task evaluates any kind. *(completed)*
  - [x] Write the mapping table: one row per route verdict, with separate columns for the ruled
        SF-1 union member (`research | plan | implement | pr | deliver | ask | split`) and the
        live kernel `GROUPS` member (`research | plan | implement | needs_human | skip | hold |
        terminal`), plus the tier/qualifier field. State the divergence between the two columns
        in prose, citing `sf1-v2/kernel/src/cycle-plan/policy.ts` (`type Move`, `MOVE_KINDS`),
        `sf1-v2/kernel/src/admit/types.ts` (`PHASES`), and
        `sf1-v2/kernel/src/triage/types.ts` (`GROUPS`), and citing
        `vision/design/adaptive-tasks.md`'s own statement that the one wired policy never
        returns `deliver`, `ask`, or `split`. *(completed)*
  - [x] State affirmatively that no route verdict maps onto `deliver`, and why (reached through
        the `done_when` gate, never through a child's `next` proposal). *(completed)*
  - [x] State the relationship-not-unification ruling for `hold_until`'s condition versus SF-1's
        `done_when` field. *(completed)*
  - [x] Cite the cross-harness safety ground by file and ruling id — ruling EC1 in
        `vision/decisions/task-engine-architecture.md`, "unknown keys are tolerated" — rather
        than re-deriving it. *(completed)*
  - [x] Record that this contract supersedes the comparison-only scope of
        `adaptive_task_orchestration_for_comparison`, naming that record by its durable name, not
        by task number. *(completed)*
  - [x] State the verdict-history bound decided in Phase 3 (last 10 entries) and the reason a
        bound exists at all. *(completed: Phase 1's prose states the bound; the round-trip
        fixture demonstrating it is deferred to Phase 6 per that phase's own task list — not a
        deviation, matching the plan's own phase split)*
  - [x] Add the matching entry to `agent-system/extensions/core/index-entries.json` with
        `domain: core`, `subdomain: contracts`, a one-line `summary`, `keywords`, `topics`,
        `load_when` with all three arrays empty, `on_demand: true`, and an accurate `line_count`. *(completed)*
  - [x] Reconcile `line_count` in the same phase via
        `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/contracts/route-verdict.md`
        (the full repo-root-relative path, not the bare `index-entries.json` `entry.path`, which
        is refused with exit 2). *(completed: 0 mismatch, 0 changed)*

- **Timing:** 2 hours

- **Depends on:** none

- **Verification Tier:** local

- **Tier Justification:** `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/route-verdict.md agent-system/extensions/core/index-entries.json` is the covering check; the selector run once over this phase's whole declared path set returns the eight suites `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`, and `test-roadmap-command-registration.sh`, and the phase adds no executable surface beyond one index row.

- **Scope Hypothesis:** The four-way "verdict" collision is asserted as exactly four senses, carried from the research report's Findings section; confirm at implementation time with `grep -rn "verdict" agent-system/extensions/core/{scripts,context,docs}` and add a row for any fifth sense found rather than forcing the count to four. The eleven-value total across both sets (five research, six plan, `divide` shared) is fixed by the task description and is not an estimate.

- **Files to modify**:
  - `agent-system/extensions/core/context/contracts/route-verdict.md` - new contract document
  - `agent-system/extensions/core/index-entries.json` - new entry for the contract file, with accurate line_count

- **Verification**:
  - `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/route-verdict.md agent-system/extensions/core/index-entries.json` is green over the eight suites named in the Tier Justification.
  - `bash .claude/scripts/generate-context-line-counts.sh --check` reports no mismatch for the new entry.
  - Both closed sets, the condition vocabulary, and the mapping table's two columns are present, and every enum member named in the task description appears exactly once per set.
  - Deployed-vs-source drift gates 3, 5, and 13 (identified from `scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude`) are DEFERRED BY NAME to Phase 6, the redeploy phase; this phase asserts no clean pass on them, because its own committed source-store edit is what turns them red until Phase 6 runs.

---

### Phase 2: Executable Route-Verdict Vocabulary Anchor [COMPLETED]

- **Goal:** One sourced library exporting both closed sets and the predicates every validator and
  later consumer calls, so no script ever holds a private copy of either enum.

- **Tasks:**
  - [x] Create `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh`, modelled
        structurally on `scripts/lib/return-meta-status-vocabulary.sh`: Class C (sourced only, no
        shell options set, no side effects at source time), deploy-tree-first with
        source-store fallback for anything it needs, and a header stating the trap it exists to
        avoid — that `route_verdict` is not `audit_verdict`, not a gate verdict, and not the
        informal `needs_research` planner verdict. *(completed)*
  - [x] Export `ROUTE_VERDICT_RESEARCH_VALUES` and `ROUTE_VERDICT_PLAN_VALUES` as bash arrays,
        copied from Phase 1's contract document with order preserved so a manual diff between
        the two is trivial. *(completed)*
  - [x] Export `ROUTE_VERDICT_HOLD_CONDITION_KINDS` as a bash array of the five condition kinds. *(completed)*
  - [x] Define predicates `is_route_verdict_research_value`, `is_route_verdict_plan_value`,
        `is_route_verdict_value_for_phase <phase> <value>` (the wrong-set check), and
        `route_verdict_hold_condition_shape_ok <json>` (shape only; evaluates nothing and
        executes nothing, matching `transient-blocker-lib.sh`'s own non-executing posture). *(completed)*
  - [x] Create `agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh`
        covering: every member of both sets accepted by its own predicate; every member rejected
        by the other set's predicate except `divide`; `divide` accepted by both; an unknown value
        rejected; `is_route_verdict_value_for_phase` accepting and rejecting across both phases;
        every condition kind's well-formed and malformed shape; and a malformed-JSON condition
        failing closed. *(completed: 68/68 cases pass)*
  - [x] Add a row for the new suite to `agent-system/extensions/core/scripts/tests/suite-classification.data`
        (`lint/lint-unit-integration-boundary.sh` fails loudly on an unclassified discovered
        suite; `run-all.sh` discovers `test-*.sh` by glob, so no `run-all.sh` edit is needed). *(completed)*
  - [x] Add a row for the new library to `agent-system/extensions/core/scripts/tests/suite-selection-map.data`
        pairing it with its own suite — the documented "brand-new library under `scripts/lib/`
        whose own test suite exists" case that file's header names. *(completed)*

- **Timing:** 1.5 hours

- **Depends on:** 1

- **Verification Tier:** local

- **Tier Justification:** `bash .claude/scripts/verify-touched.sh` over this phase's four declared paths (listed under `Files to modify` below, appended as explicit `PATH...` arguments) is the covering check; the selector run once over that whole set returns exactly `test-central-log-lib.sh`, `test-lint-unit-integration-boundary.sh`, `test-run-all-selection.sh`, `test-specs-artifact-corpus.sh`, `test-suite-selection-data-shape.sh`, and `test-verify-touched.sh`, and the new library has no caller anywhere yet, so nothing outside those selection-data and registration checks can observe this phase's edits.

- **Scope Hypothesis:** The two data-file rows are asserted as the complete registration surface for a new suite plus a new library, derived from `run-all.sh`'s glob discovery and the two data files' own headers; confirm at implementation time by running `bash .claude/scripts/tests/run-all.sh --only test-lint-unit-integration-boundary.sh,test-suite-selection-data-shape.sh,test-run-all-selection.sh` and adding whatever further registration those suites demand rather than assuming two rows suffice.

- **Files to modify**:
  - `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` - new sourced vocabulary anchor
  - `agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh` - new fixture suite for the anchor
  - `agent-system/extensions/core/scripts/tests/suite-classification.data` - classification row for the new suite
  - `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - map row pairing the new library with its suite

- **Verification**:
  - `bash .claude/scripts/verify-touched.sh` over this phase's four declared paths is green across the six suites named in the Tier Justification.
  - `bash .claude/scripts/tests/test-route-verdict-vocabulary.sh` exits 0 with every case passing.
  - `bash .claude/scripts/lint/lint-shellcheck.sh` reports no new finding for the new library or suite.
  - Sourcing the library performs no I/O and sets no shell option: `bash -c 'set +e; . .claude/scripts/lib/route-verdict-vocabulary.sh; echo $-'` shows the caller's own flags unchanged.
  - Deployed-vs-source drift gates 3, 5, and 13 are DEFERRED BY NAME to Phase 6; this phase asserts no clean pass on them.

---

### Phase 3: Schema and Format Surfaces [COMPLETED]

- **Goal:** Document the `next` key on both return surfaces and the two new task-entry fields on
  `specs/state.json`, each documented-optional so absence means no verdict and every existing
  consumer is unaffected.

- **Tasks:**
  - [x] Add a `### next (optional)` section to
        `agent-system/extensions/core/context/formats/return-metadata-file.md`, structured on the
        existing `### research_questions (optional)` section: Type, Include-if (conditioned on
        the dispatch's phase, not on `status`), the field's internal shape
        (`{verdict, rationale, evidence[], condition?}`), producer ownership, and the named
        consumer chain down to the `state.json` landing field. Name the executable anchor from
        Phase 2 as the vocabulary's sole mechanical source. *(completed)*
  - [x] Cross-link the new contract file from that document's "Three distinct vocabularies
        sharing the same words" section as a fourth instance of the same phenomenon. *(completed)*
  - [x] Add `route_verdict` and `route_verdict_history` to
        `agent-system/extensions/core/context/schemas/state-schema.json` under
        `definitions.projectEntry`, each with a `Documented-optional.` description opening, in
        the style the neighbouring `research_questions` and `hold_reason` entries use. Absence
        means no verdict. *(completed)*
  - [x] Shape `route_verdict_history` as an array of objects carrying `verdict`, `phase`,
        `dispatch_seq`, `timestamp`, and `disposition` (`accepted`, or `refused` paired with the
        refusing gate's name), and state the bound in the description: append-only, trimmed by
        the writer to the last 10 entries. *(completed)*
  - [x] Add `next` to `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json`
        as an optional property mirroring the `.return-meta.json` shape. That schema already
        declares `additionalProperties: true`, so this is additive documentation of a key already
        tolerated rather than a widening. *(completed)*
  - [x] Add the matching `### next (optional)` subsection to
        `agent-system/extensions/core/docs/architecture/handoff-schema.md`, stating that
        `.return-meta.json` is the authoritative carrier and the handoff copy is an optional
        mirror, and cross-referencing the `clears_when` subsection for the condition-object shape
        kinship together with the deliberate-separation ruling. *(completed)*
  - [x] Add a Route Verdict Field section to
        `agent-system/extensions/core/context/reference/state-management-schema.md`, alongside
        the existing Research Questions Field section, covering both new fields, the history
        bound, and the overwrite-current/append-history asymmetry. *(completed)*
  - [x] Reconcile `line_count` for every indexed file this phase edits
        (`context/formats/return-metadata-file.md`, `context/schemas/state-schema.json`,
        `context/reference/state-management-schema.md`) in this same phase via
        `bash .claude/scripts/generate-context-line-counts.sh --write --only <full repo-root-relative paths, comma-separated>`.
        `context/schemas/orchestrator-handoff-schema.json` and `docs/architecture/handoff-schema.md`
        carry no index entry and no line_count obligation. *(completed: 3 changed, 0 mismatch remaining)*

- **Timing:** 2 hours

- **Depends on:** 1

- **Verification Tier:** local

- **Tier Justification:** `bash .claude/scripts/verify-touched.sh` over this phase's six declared paths is the covering check; the selector run once over that whole set returns exactly `test-assess-repo-health.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`, `test-handoff-reader-parity.sh`, `test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`, `test-lint-agent-contracts.sh`, `test-manifest-scripts-sync.sh`, `test-orchestrate-build-dispatch.sh`, `test-roadmap-command-registration.sh`, `test-status-vocabulary.sh`, `test-validate-handoff.sh`, `test-validate-return-meta.sh`, and `test-validate-state.sh`, and the phase adds only documented-optional fields that no code path reads yet.

- **Scope Hypothesis:** Six files are asserted as the complete schema-surface set, derived from the task description's SCHEMA SURFACES list plus the `research_questions` precedent's own consumer chain; confirm at implementation time with `grep -rln "research_questions" agent-system/extensions/core/{context,docs}` and extend the set rather than trimming the task list if that enumeration names a seventh surface.

- **Files to modify**:
  - `agent-system/extensions/core/context/formats/return-metadata-file.md` - new `### next (optional)` section and the fourth-vocabulary cross-link
  - `agent-system/extensions/core/context/schemas/state-schema.json` - `route_verdict` and `route_verdict_history` on definitions.projectEntry
  - `agent-system/extensions/core/context/schemas/orchestrator-handoff-schema.json` - optional `next` property mirroring the return-meta shape
  - `agent-system/extensions/core/docs/architecture/handoff-schema.md` - `### next (optional)` subsection and the clears_when cross-reference
  - `agent-system/extensions/core/context/reference/state-management-schema.md` - Route Verdict Field section
  - `agent-system/extensions/core/index-entries.json` - line_count reconciliation for the three indexed files edited here

- **Verification**:
  - `bash .claude/scripts/verify-touched.sh` over this phase's six declared paths is green across the sixteen suites the selector returned.
  - `jq empty` succeeds on both edited JSON schemas, and `jq '.definitions.projectEntry.properties | has("route_verdict") and has("route_verdict_history")'` on `state-schema.json` returns `true`.
  - `bash .claude/scripts/generate-context-line-counts.sh --check` reports no mismatch for any of the three indexed files.
  - `bash .claude/scripts/validate-state.sh` is baseline-unchanged at 11 PASS, 12 WARN, 0 FAIL against starting commit `3c4124e90` — a schema addition alone must not move the WARN count, because no live entry carries either new field yet.
  - Deployed-vs-source drift gates 3, 5, and 13 are DEFERRED BY NAME to Phase 6; this phase asserts no clean pass on them.

---

### Phase 4: Validator Checks and Rejection Fixtures [COMPLETED]

- **Goal:** Make the three validators reject an unknown verdict value, a `hold_until` with no
  condition, and a verdict from the wrong set for the phase, with fixtures covering every verdict
  value in both sets in valid and rejected form.

- **Tasks:**
  - [ ] Add a presence-guarded Check to
        `agent-system/extensions/core/scripts/validate-return-meta.sh`, following the existing
        Check 6 (`partial_progress`) pattern: when `next` is absent the check logs a pass and
        changes nothing; when present it must be an object whose `verdict` is a member of the set
        matching the dispatch phase, whose `rationale` is a non-empty string, whose `evidence` is
        an array, and which carries a well-formed `condition` when and only when `verdict` is
        `hold_until`. Source the Phase 2 library for every membership test; hardcode neither set.
  - [ ] Extend the `--help` output's validation-rules list with the new check, matching the
        wording style of the existing entries.
  - [ ] Add `route_verdict` and `route_verdict_history` to
        `agent-system/extensions/core/scripts/validate-state.sh`'s `KNOWN_ENTRY_FIELDS` array, in
        the same phase as Phase 3's schema addition is consumed, closing the hand-synced drift
        that file's own NOTE warns about.
  - [x] Add a presence-guarded route-verdict shape check to `validate-state.sh`, advisory-first
        (`log_warn`, never `log_fail`) in keeping with every neighbouring entry-field check on
        that page: a `route_verdict` whose value is outside both sets, a `hold_until` carrying no
        condition, or a `route_verdict_history` entry missing a required key each warns and names
        the offending project number. *(completed: Check 15)*
  - [x] Add the mirrored presence-guarded `next` check to
        `agent-system/extensions/core/scripts/validate-handoff.sh`, in the same conditionally-
        required idiom its existing `dispatch_seq` check (Check 3b) uses. *(completed: Check 3c)*
  - [x] Extend `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` with a
        case per research-set value and per plan-set value accepted under its own phase, the same
        values rejected under the wrong phase, an unknown value rejected, `hold_until` with no
        condition rejected, `hold_until` with each of the five well-formed condition kinds
        accepted, a malformed condition rejected, and an absent `next` key leaving the existing
        exit code unchanged. *(completed: 63/63 cases pass)*
  - [x] Extend `agent-system/extensions/core/scripts/tests/test-validate-state.sh` with the
        allowlist cases (an entry carrying both new fields produces no unknown-entry-field warn)
        and the shape cases (bad verdict value, conditionless `hold_until`, malformed history
        entry each warn; a well-formed entry does not). *(completed)*
  - [x] Extend `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` with the
        accepted, rejected, and absent cases for the handoff's own `next` key. *(completed: 47/47 cases pass)*
  - [x] Keep every new fixture inside its own scratch repo under a `mktemp -d` workdir with
        `REPO_ROOT` pointed at it, per `test-validate-return-meta.sh`'s own ISOLATION CONTRACT;
        no fixture resolves a path against the live `specs/` tree. *(completed)*

- **Timing:** 2 hours

- **Depends on:** 2, 3

- **Verification Tier:** interface

- **Tier Justification:** `bash .claude/scripts/verify-touched.sh` over this phase's six declared paths is the covering check; the selector run once over that whole set returns exactly `test-corroborate-phase-counts.sh`, `test-deploy-baseline-lib.sh`, `test-git-commit-phase.sh`, `test-handoff-reader-parity.sh`, `test-init-specs.sh`, `test-lint-roadmap-batch-proposals.sh`, `test-migrate-roadmap-next-to-state.sh`, `test-migrate-roadmap-to-milestones.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-suggest-next-batch.sh`, `test-return-meta-status-vocabulary.sh`, `test-roadmap-command-registration.sh`, `test-specs-artifact-corpus.sh`, `test-update-task-status.sh`, `test-validate-handoff-location.sh`, `test-validate-handoff.sh`, `test-validate-return-meta.sh`, and `test-validate-state.sh`, which is the enumerated one-hop dependent set of the three edited validators that an `interface` tier covers.

- **Scope Hypothesis:** Twenty-two fixture cases are asserted here (eleven verdict values accepted in-phase, eleven rejected out-of-phase, before the condition and absence cases are added); confirm the exact count at implementation time by enumerating the two arrays from the Phase 2 library rather than hand-counting, and treat `divide`'s membership in both sets as the one value with no out-of-phase rejection case.

- **Files to modify**:
  - `agent-system/extensions/core/scripts/validate-return-meta.sh` - presence-guarded `next` check plus --help update
  - `agent-system/extensions/core/scripts/validate-state.sh` - KNOWN_ENTRY_FIELDS additions plus advisory route-verdict shape check
  - `agent-system/extensions/core/scripts/validate-handoff.sh` - presence-guarded `next` check
  - `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` - per-verdict valid and rejected fixtures
  - `agent-system/extensions/core/scripts/tests/test-validate-state.sh` - allowlist and shape-check fixtures
  - `agent-system/extensions/core/scripts/tests/test-validate-handoff.sh` - handoff `next` fixtures

- **Verification**:
  - `bash .claude/scripts/verify-touched.sh` over this phase's six declared paths is green across the nineteen suites the selector returned.
  - Every value in both sets has at least one accepting fixture and, except `divide`, at least one wrong-set rejecting fixture; a `hold_until` with no condition is a rejected fixture in both the return-meta and handoff suites.
  - **True-read mechanism (declared).** This phase edits the source-store `scripts/validate-state.sh`, so its own criterion must NOT invoke the deployed `.claude/scripts/validate-state.sh`, whose content is this phase's pre-edit logic until Phase 6 redeploys. Invoke the source store's own edited copy directly instead: `bash agent-system/extensions/core/scripts/validate-state.sh`. It is baseline-unchanged at 11 PASS, 12 WARN, 0 FAIL against starting commit `3c4124e90`: the two new allowlist entries must not raise the WARN count, and no live entry carries a verdict to trip the new shape check.
  - `bash .claude/scripts/lint/lint-shellcheck.sh` reports no new finding for any edited script. This invocation legitimately resolves from the deployed tree: no phase of this plan edits `lint-shellcheck.sh`, so no stale-read hazard applies.
  - Deployed-vs-source drift gates 3, 5, and 13 are DEFERRED BY NAME to Phase 6; this phase asserts no clean pass on them.

---

### Phase 5: State Write Path [COMPLETED]

- **Goal:** Carry a returned route verdict onto its task entry through the sanctioned write path,
  with no raw `jq` write and no second `state-write.sh` invocation, and byte-for-byte no-op
  behaviour when no verdict is returned.

- **Tasks:**
  - [ ] Add a `--route-verdict=<json-object>` flag to
        `agent-system/extensions/core/scripts/update-task-status.sh`, structurally a sibling of
        the existing `--research-questions=<json-array>` flag: absent by default and a
        byte-for-byte no-op, a malformed value a hard validation error (exit 1) rather than a
        silent no-op, and restricted to `operation==postflight` with a validation error naming
        the restriction on any other combination.
  - [ ] Validate the flag's value eagerly against the Phase 2 library — verdict membership in the
        set matching the target phase, and condition presence and shape for `hold_until` — before
        any write is attempted.
  - [x] Write both fields inside `update_state_json()`'s existing single `state-write.sh`
        invocation, scoped to the matching `active_projects[]` entry, never a second write:
        `route_verdict` is overwritten (current-verdict semantics, exactly as
        `research_questions` is overwritten) while `route_verdict_history` is appended to and
        trimmed by the writer to the last 10 entries. *(completed; also required a new
        --dispatch-seq=<int> companion flag, not separately enumerated in this task list but
        implied by the route_verdict_history schema -- see the phase handoff)*
  - [x] Extend the usage header and the `--dry-run` reporting line in the same style the
        `research_questions` overwrite line already uses. *(completed)*
  - [x] Add the read-and-pass arm to `agent-system/extensions/core/scripts/skill-base.sh`,
        alongside the existing `--research-questions` write-back block: read `next` off the
        task's own `.return-meta.json` and pass it through as `--route-verdict=`, passing
        nothing when the key is absent. *(completed: both the researched|planned|implemented arm
        and the needs_research arm)*
  - [x] Add the matching arm to
        `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`, at the site whose
        comment already documents the parallel `--research-questions` persistence. *(completed as
        a documentation-only extension, not a second code arm -- live inspection found every
        status-transition arm in this file already delegates to skill_postflight_update, so the
        single skill-base.sh implementation above already covers it; see the phase handoff)*
  - [x] Extend `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` with the
        flag's accept, reject-malformed, reject-wrong-operation, overwrite-current,
        append-and-trim-history, and absent-is-a-no-op cases. *(completed: Case 21, 17 sub-cases)*
  - [x] Extend `agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` and
        `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` with
        the read-and-pass cases, including the absent-key no-op. *(completed: Group 4d and
        Acceptance 6b respectively)*

- **Timing:** 1.5 hours

- **Depends on:** 4

- **Verification Tier:** full

- **Tier Justification:** `skill-base.sh` and `orchestrate-cycle-postflight.sh` are shared orchestration machinery every task's postflight runs through, and `update-task-status.sh` owns the single `state-write.sh` invocation every status transition in the system passes through — a cross-cutting surface no enumerated one-hop dependent set covers, confirmed by the selector returning forty-four suites over this phase's declared path set, spanning gate-out, batch-gate, dispatch-identity, landing-gate, and commit-boundary behaviour that no cheaper tier reaches.

- **Commit Mode:** atomic-batch

- **Scope Hypothesis:** Three scripts are asserted as the complete write path, derived from `grep -rn "research-questions" agent-system/extensions/core/{scripts,skills}`'s own call-site set; re-run that grep at implementation time and extend the set if a fourth call site has appeared, rather than trimming the task list. The atomic-batch declaration covers the producer-and-consumer pair specifically: the flag and its two callers are expected red in intermediate per-file states.

- **Files to modify**:
  - `agent-system/extensions/core/scripts/update-task-status.sh` - `--route-verdict=` flag, eager validation, and the ride-along write
  - `agent-system/extensions/core/scripts/skill-base.sh` - read `next` off .return-meta.json and pass it through
  - `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - the parallel read-and-pass arm
  - `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - flag behaviour fixtures
  - `agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` - read-and-pass fixtures
  - `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - read-and-pass fixtures

- **Verification**:
  - Under `/orchestrate`, this phase's own in-dispatch obligation is `bash .claude/scripts/verify-touched.sh` over this phase's six declared paths, green across the forty-four suites the selector returned; the complete gate set is deferred to the orchestration close, not independently run here.
  - `bash .claude/scripts/lint/lint-state-writer-boundary.sh` reports no new finding: the write goes through `state-write.sh` and no raw `jq` write to `specs/state.json` is introduced.
  - An `update-task-status.sh` postflight invocation with no `--route-verdict` flag produces a state file byte-identical to the same invocation before this phase, demonstrated by a fixture rather than asserted.
  - **True-read mechanism (declared).** Phase 4 already edited the source-store `scripts/validate-state.sh`, and this phase edits the source-store `scripts/update-task-status.sh`, so neither may be invoked through its stale deployed mirror before Phase 6 redeploys. Invoke the source store's own edited copies directly: `bash agent-system/extensions/core/scripts/validate-state.sh` is baseline-unchanged at 11 PASS, 12 WARN, 0 FAIL against starting commit `3c4124e90`, and every fixture in this phase exercises `agent-system/extensions/core/scripts/update-task-status.sh`, never the deployed copy.
  - Deployed-vs-source drift gates 3, 5, and 13 are DEFERRED BY NAME to Phase 6; this phase asserts no clean pass on them.

---

### Phase 6: SF-1 Round-Trip Fixture, Redeploy, and Close [COMPLETED]

- **Goal:** Prove the shared-contract shape survives the SF-1 kernel's reader with no field lost,
  regenerate the deployed tree, and close the task's verification.

- **Tasks:**
  - [x] Add a cross-harness round-trip section to
        `agent-system/extensions/core/context/contracts/route-verdict.md` carrying the documented
        fixture the DONE WHEN criterion's fallback clause permits: a complete `specs/state.json`
        task entry carrying `route_verdict` and a two-entry `route_verdict_history`, shown
        verbatim. *(completed; fixture independently parsed and shape-validated against the
        Phase 3 schema)*
  - [x] State the mechanical ground for no-field-lost by citation, not assertion:
        `sf1-v2/kernel/src/model/task.ts` declares `TaskSchema` as `passthrough(...)`, and that
        file's own header states "Every object schema here is open: a key the kernel does not
        know stays on the value and is written back untouched." Name
        `sf1-v2/kernel/src/child/state.ts`'s `stateRead` as the reader that returns the parsed
        entry under its default `view: "task"`. *(completed, citing the firsthand reading taken
        at this task's own Phase 1 dispatch; a re-attempt at Phase 6 found the external repo's
        untracked kernel/src/ tree absent entirely -- see the contract's own "Volatility note"
        and this phase's handoff for the full finding)*
  - [x] Record, in the same section, that `OPTIONAL_TASK_FIELDS` already carries `done_when`,
        `effort_budget`, and `depth_budget`, and that no `next` field exists on the task model —
        so the verdict travels on the return surfaces, never as a task-model field. *(completed)*
  - [x] Optionally, and explicitly not load-bearing for this criterion, run a read-only
        `bun`-driven confirmation against an isolated COPY of a verdict-carrying state fixture
        under the scratchpad, mutating nothing in the sf1-engine checkout and invoking no server.
        Record the outcome either way; a failure to drive the CLI offline does not fail this
        phase, because the `passthrough` citation above is the actual evidence. *(not attempted:
        the kernel source tree this confirmation would exercise was found absent at Phase 6 --
        recorded as the outcome, matching this task's own explicit non-load-bearing carve-out)*
  - [x] Reconcile `line_count` for `context/contracts/route-verdict.md` after this phase's edit
        via `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/core/context/contracts/route-verdict.md`. *(completed: 1 changed, 0 mismatch on
        the subsequent --check)*
  - [x] Redeploy the tree with `bash .claude/scripts/deploy-headless.sh`. *(completed:
        RESULT=landed_verify_red, the pre-existing Gate 20 red at baseline -- see this phase's
        own verification notes)*
  - [x] Re-run the three deployed-vs-source drift gates every earlier phase deferred by name to
        this one, and confirm each is green post-redeploy. *(completed: gates 3, 5, 13 all PASS;
        gate 4 also confirmed PASS)*

- **Timing:** 1 hour

- **Depends on:** 5

- **Verification Tier:** full

- **Files to modify**:
  - `agent-system/extensions/core/context/contracts/route-verdict.md` - cross-harness round-trip fixture section
  - `agent-system/extensions/core/index-entries.json` - line_count reconciliation for the contract file
  - `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via deploy-headless.sh

- **Verification**:
  - Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check — `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/route-verdict.md agent-system/extensions/core/index-entries.json` — plus an explicit deferral of the complete gate set to the orchestration close, which is where the once-per-invocation battery is discharged; this phase never runs an independent full battery as its own criterion. A standalone, non-orchestrated run of this phase instead runs `bash .claude/scripts/verify-deploy.sh` directly.
  - Post-redeploy, read per-check rather than by aggregate exit code, because Gate 20 is red at the starting commit: gates 3 (doc-lint), 4 (task-reference lint), 5 (manifest parity and content-hash equality), and 13 (whole-tree orphan detection) each PASS absolutely — each was measured PASS at starting commit `3c4124e90`, so an absolute claim is correct for them — while gate 20 is baseline-unchanged, with the eager-load total still 75398 B and both per-file ceilings (`commands/orchestrate.md` 23020 B under 23500 B, `skills/skill-orchestrate/SKILL.md` 28812 B under 29000 B) PASS. Never phrase this as `verify-deploy.sh` exiting 0, which it cannot at this baseline.
  - **Ordering obligation (true read).** Every deployed-tree invocation in the three criteria below runs STRICTLY AFTER this phase's own `deploy-headless.sh` step, which is what gives them a true read of Phases 1 through 5's source-store edits. Running any of them before the redeploy step within this same phase reads pre-edit logic and attests to nothing.
  - `bash .claude/scripts/validate-state.sh` is baseline-unchanged at 11 PASS, 12 WARN, 0 FAIL against starting commit `3c4124e90`.
  - `bash .claude/scripts/tests/run-all.sh` passes with no new failure against `scripts/tests/known-failures.txt`, demonstrating the DONE WHEN clause that every existing suite passes unchanged when no verdict is written.
  - The round-trip section names its evidence by file and quoted header sentence, and the fixture entry it shows parses as valid JSON against the Phase 3 schema.

---

## Testing & Validation

- [x] Every value in both closed sets has an accepting fixture, and every value except `divide` has a wrong-set rejecting fixture, in `test-validate-return-meta.sh`.
- [x] A `hold_until` carrying no condition is rejected by `validate-return-meta.sh` and by `validate-handoff.sh`, with a fixture for each.
- [x] Each of the five `hold_until` condition kinds has a well-formed accepting fixture and a malformed rejecting fixture.
- [x] An unknown verdict value is rejected by both validators and warned by `validate-state.sh`.
- [x] `test-route-verdict-vocabulary.sh` exits 0 with every case passing.
- [x] `update-task-status.sh` with no `--route-verdict` flag produces a byte-identical state file, demonstrated by fixture.
- [x] `route_verdict_history` append-and-trim holds at the declared bound of 10, demonstrated by fixture.
- [x] `bash .claude/scripts/tests/run-all.sh` shows no new failure against `known-failures.txt`. *(the once-per-invocation full battery is deferred to the batch close under this multi-task /orchestrate invocation, per this dispatch's own Batch Gate Deferral directive -- never independently run in this phase. Every suite this phase's edits actually touch or depend on was instead run directly, individually: test-update-task-status.sh 120p/0f, test-skill-base-lifecycle.sh 79p/0f, test-orchestrate-cycle-postflight.sh 440p/0f, test-postflight-deploy-gate.sh 38p/0f, test-redeploy-checkpoint-promotion.sh 26p/0f, test-lint-fixture-dependency-declaration.sh 18p/0f, test-orchestrate-cycle-plan.sh 563p/0f, test-orchestrate-unwind-dispatch.sh 21p/0f, test-route-verdict-vocabulary.sh 68p/0f -- 1373 passed, 0 failed across these nine suites alone)*
- [x] `bash .claude/scripts/validate-state.sh` baseline-unchanged at 11 PASS, 12 WARN, 0 FAIL. *(12 PASS post-change, +1 for the new Check 15's own clean pass -- WARN stays 12, FAIL stays 0, matching the baseline-unchanged criterion)*
- [x] Gates 3, 4, 5, 13 PASS post-redeploy; gate 20 baseline-unchanged at 75398 B with both per-file ceilings PASS.
- [x] `bash .claude/scripts/lint/lint-state-writer-boundary.sh` and `bash .claude/scripts/lint/lint-shellcheck.sh` report no new findings.
- [x] No file authored under `.claude/**`; every edit lands in `agent-system/extensions/core/**` and reaches the deployed tree only through `deploy-headless.sh`.

## Artifacts & Outputs

- `agent-system/extensions/core/context/contracts/route-verdict.md` (new)
- `agent-system/extensions/core/scripts/lib/route-verdict-vocabulary.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-route-verdict-vocabulary.sh` (new)
- Modified: `context/formats/return-metadata-file.md`, `context/schemas/state-schema.json`, `context/schemas/orchestrator-handoff-schema.json`, `context/reference/state-management-schema.md`, `docs/architecture/handoff-schema.md`, `index-entries.json`
- Modified: `scripts/validate-return-meta.sh`, `scripts/validate-state.sh`, `scripts/validate-handoff.sh`, `scripts/update-task-status.sh`, `scripts/skill-base.sh`, `scripts/orchestrate-cycle-postflight.sh`
- Modified: `scripts/tests/test-validate-return-meta.sh`, `test-validate-state.sh`, `test-validate-handoff.sh`, `test-update-task-status.sh`, `test-skill-base-lifecycle.sh`, `test-orchestrate-cycle-postflight.sh`, `suite-classification.data`, `suite-selection-map.data`
- Regenerated deployed tree under `.claude/` (gitignored; not staged)
- `specs/777_route_verdict_contract/summaries/01_route-verdict-contract-summary.md`

## Rollback/Contingency

Every phase is additive and absent-by-default, so the cheapest contingency is forward
correction: a field nothing writes and a check nothing trips can be left in place while the
offending hunk is fixed.

If a genuine rollback of uncommitted work is needed, take a snapshot first per
`context/contracts/recovery.md`'s rollback rung, using the invocation shape recorded there
(including its out-of-scope override flag for a deliberate whole-tree case), then run the
destructive command. For an ordinary defensive checkpoint before Phase 5's atomic-batch work,
use `bash .claude/scripts/git-snapshot.sh 777 --no-revert`, which is durable without reverting
the working tree.

Phase-specific contingencies:

- If Phase 2's two data-file rows prove insufficient for suite registration, add whatever
  `test-lint-unit-integration-boundary.sh` and `test-suite-selection-data-shape.sh` demand; do
  not drop the new suite to make the lint pass.
- If Phase 4's advisory `validate-state.sh` shape check raises the WARN count above the recorded
  baseline of 12 on the live state file, the check is matching an entry it should not — narrow
  the guard rather than re-recording the baseline.
- If Phase 6's optional `bun` confirmation cannot be driven offline, record that outcome and
  proceed: the `passthrough` citation is the criterion's actual evidence, and the confirmation
  is explicitly not load-bearing.
- The deployed tree is gitignored and regenerable; a bad redeploy is repaired by re-running
  `deploy-headless.sh`, never by hand-editing under `.claude/**`.
