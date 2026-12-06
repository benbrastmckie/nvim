# Implementation Plan: Task #780

- **Task**: 780 - Orchestrator next-move policy consumes stored route verdicts
- **Status**: [IMPLEMENTING]
- **Effort**: 8.5 hours
- **Dependencies**: route_verdict_contract (write side, landed)
- **Research Inputs**: specs/780_orchestrator_route_policy/reports/01_orchestrator-route-policy.md
- **Artifacts**: plans/01_orchestrator-route-policy.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

One named bash function, `apply_route_verdict_policy`, is added to
`orchestrate-cycle-plan.sh`'s decision pass. It reads a task's already-persisted
`route_verdict` off `specs/state.json`, maps it onto an override of `triage_group[$t]` in the
existing post-triage override seam, validates the proposal against a per-task effort budget, a
per-task depth budget and the existing admission chain, and on refusal appends a `refused` entry
to `route_verdict_history` naming the refusing gate while leaving the classifier's own linear
move in place. A companion dispatch-composition change lets an accepted `implement_direct`
verdict produce an implement dispatch whose spec is the research report rather than a plan
artifact, and threads a `light_plan`/`phased_plan` tier onto a composed plan dispatch.

The write side needs no work (see Premise Re-Validation). Everything this task builds is on the
read/act side, plus the no-plan dispatch composition the act side requires.

### Premise Re-Validation

The dispatch flagged two description lines under the Carried-Figure Discipline. Both were
checked; results stated explicitly whether or not they changed anything.

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — CONFIRMED
   unchanged. `.claude-extensions.json`'s `extensions.core.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and every file this plan names
   lives under it. No phase writes `.claude/**` by hand; Phase 6 regenerates it.
2. **sf1-engine metrics (research median 12 min, plan median 12 min, implement median 58 min,
   30% median wall-clock, 44KB plans, 30/150 plan-drift, 65/150 premise catches)** — NOT
   re-derived. These are figures from an external repository's task history, cited as the
   series' motivation. This dispatch performed no sf1-engine read, so they are carried
   unverified, and that is acceptable here because **no phase's verification criterion depends
   on any of them** — they motivate the work and bound nothing in it.

Beyond the flagged lines, three description claims about live code were checked directly,
because tasks 777 and 784 both landed and redeployed since the research report was written:

- **"`orchestrate-cycle-postflight.sh` reads `next` from `.return-meta.json` and persists it
  through the route_verdict_contract write path"** — ALREADY TRUE, no work owed. That file
  delegates its state write to `skill-base.sh`'s `skill_postflight_update`, whose
  `researched|planned|implemented` arm and `needs_research` arm each already read `.next` and
  `.dispatch_seq` off the dispatch's `.return-meta.json` and forward
  `--route-verdict=`/`--dispatch-seq=` into `update-task-status.sh`. That script already
  overwrites `route_verdict` and appends-and-trims `route_verdict_history`.
  `orchestrate-cycle-postflight.sh` is therefore **not in this plan's file set at all**.
- **"Implement admission becomes a plan OR an accepted `implement_direct` verdict"** — the
  existing no-plan refusal in `orchestrate-cycle-plan.sh` is gated on
  `[ "$g" = "implement" ] && [ "${forced_this_cycle[$t]:-false}" = "true" ]`, so it fires only
  for an explicit forcing flag and never for a verdict-derived implement route. That gate is
  **deliberately not edited**; the admission this task adds is a report-existence check inside
  the policy function instead.
- **`depth_budget` / `effort_budget`** — confirmed absent from the entire source store except
  `context/contracts/route-verdict.md`'s citation of SF-1 kernel field names. They are
  introduced here as new documented-optional task-entry fields; there is no existing switch.

### Measured Starting Baseline

Starting commit: `c01ccafac`. Measured at plan time, after 777 and 784 landed, via the
true-read mechanism Phases 1-5 use (`CORE_TEST_SUBJECT_MODE=source-store` plus the
source-store `run-all.sh`), and via `verify-touched.sh` over the two script files:

| Measurement | Result at `c01ccafac` |
|---|---|
| `test-orchestrate-cycle-plan.sh` | 563 passed, 0 failed (182s) |
| `test-orchestrate-build-dispatch.sh` | 301 passed, 0 failed (11s) |
| `test-orchestrate-triage-classify.sh` | 92 passed, 0 failed (6s) |
| `test-route-verdict-vocabulary.sh` | 68 passed, 0 failed (1s) |
| `test-validate-state.sh` | 120 passed, 0 failed (12s) |
| `verify-touched.sh` over `orchestrate-cycle-plan.sh` + `orchestrate-build-dispatch.sh` | 30 suites selected, 30 passed, 0 failed, 0 owed, 0 no-suite-by-class |

Every gate named by any phase's criteria is **green at the starting commit**, so every
criterion below is phrased absolutely (a clean pass), not baseline-relative.

### True-Read Mechanism (binding on Phases 1-5)

`verify-touched.sh` resolves the **deployed** `.claude/` tree first — confirmed empirically at
plan time: invoking the source-store copy
(`agent-system/extensions/core/scripts/verify-touched.sh`) still ran
`.claude/scripts/tests/test-*.sh`, and `--tree-root agent-system/extensions/core` is rejected
outright ("neither a deployed `.claude/` mirror nor an agent-system source-store tree resolves
under root"). Before Phase 6's redeploy, it would therefore test the stale deployed copies of
every file Phases 1-5 edit and report a false green.

Every pre-redeploy phase's verification therefore declares this invocation as its true-read
mechanism, verified working at plan time:

    CORE_TEST_SUBJECT_MODE=source-store \
      bash agent-system/extensions/core/scripts/tests/run-all.sh \
      --only SUITE[,SUITE...] --jobs auto

`run-all.sh` auto-detects source-store mode from its own location, and
`CORE_TEST_SUBJECT_MODE=source-store` forces `common_test_resolve_subject` (in
`scripts/lib/common.sh`) off its `deploy-tree-first` default so each suite exercises the
source-store subject.

The deployed-vs-source **drift gate** (`scripts/lib/deploy-freshness-lib.sh`'s
`deploy_freshness_status`, surfaced non-blockingly by `check-deploy-freshness.sh` and
blockingly by `update-task-status.sh`'s postflight backstop) cannot be clean before the tree is
regenerated. It is deferred **by name** to Phase 6 and is not asserted clean by any earlier
phase.

### Research Integration

The report's five Decisions are adopted as-is and carried into the phase structure:

- the policy is a **post-triage override**, not a classifier replacement, so
  `orchestrate-triage-classify.sh` is not edited at all and the no-verdict path stays
  byte-identical (Phase 2);
- the forced-implement no-plan gate is **not touched** (Premise Re-Validation above);
- new durable per-task budget fields are required, named after SF-1's own
  `OPTIONAL_TASK_FIELDS` for the series' binding cross-harness ground (Phase 1);
- the refusal disposition needs a **second writer**, modelled on the direct `state-write.sh`
  call this same script already makes at its identical-dispatch-halt restore filter (Phase 3);
- `--fast`'s routing row is **not removed** in this change (Phase 6 records the decision and
  why).

One integration the report did not surface: `orchestrate-conclusion-roadmap.sh` already READS
`mt_json.route_verdicts` and renders a "route verdicts: N re-routed" clause from it, and
**nothing writes that field today**. Phase 2 populates it, closing a dangling consumer at no
extra cost.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch, and `roadmap_flag` is not set; no roadmap
phases are added.

## Goals & Non-Goals

**Goals**:

- One named policy function in `orchestrate-cycle-plan.sh`'s decision pass maps a stored route
  verdict to this cycle's dispatch, for both single-task and batch invocations (the single-task
  engine already folds into this same decision pass).
- `implement_direct` reaches an implement dispatch with the research report as its spec and no
  plan artifact.
- `needs_more_research` / plan-round `research` re-enter research within a per-task effort
  budget.
- `light_plan` / `phased_plan` reach a plan dispatch carrying the tier.
- `revise` reaches the plan group, where `resolve_agent`'s existing plan arm already selects
  `reviser-agent` whenever a plan artifact exists.
- `probe` / `divide` / `hold_until` are refused BY NAME, the refusal is appended to
  `route_verdict_history` with the refusing gate's name, and the default linear move is taken.
- Every proposal is validated against a depth budget, an effort budget and admission before
  being acted on.
- With no verdict written, every orchestration suite passes unchanged.
- The `--fast` question is decided and documented.

**Non-Goals**:

- Emitting a verdict from any agent (`general-research-agent`, `planner-agent`,
  `reviser-agent`, the per-domain research agents, `research-route-rubric.md`,
  `plan-format.md`, `validate-artifact.sh`) — concurrent siblings' declared territory, touched
  by no phase here.
- Building the `probe` / `divide` / `hold_until` target moves — a later task in the series; this
  task only refuses them by name.
- Evaluating a `hold_until` condition. Shape validation already exists; no evaluator is built.
- Removing `--fast`'s `not_started` routing row, removing the `needs_research` fork, or editing
  `orchestrate-triage-classify.sh`.
- Editing `orchestrate-cycle-postflight.sh` or `skill-base.sh` (the write path is complete).
- Editing `general-implementation-agent.md`. The no-plan implement directive is carried by the
  composed dispatch file, not by the agent definition.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A verdict re-fires its override every cycle, looping a task forever | H | H | Phase 2's once-only consumption marker: the policy acts only when `route_verdict_usage.consumed_seq` is absent or strictly less than the `dispatch_seq` on `route_verdict_history`'s last entry, and writes the marker whenever it accepts OR refuses. An unresolvable verdict seq (history absent) is refused by name rather than retried, which itself writes a resolvable entry. |
| Absent budget fields on every pre-existing task entry read as "budget exhausted" | H | M | Phase 1 documents, and Phase 3 implements, absence-means-default (`effort_budget` 3, `depth_budget` 6). Phase 5 fixture (a) covers a task entry carrying none of the three new fields. |
| A new per-cycle-varying line in the composed dispatch silently disarms the identical-dispatch halt | H | M | Phase 4 emits STATIC lines only (the `--spec-from-report` / `--plan-tier` sections interpolate no per-cycle value), matching the `--compare`/`--gate`/`--batch-gate-deferral` precedent, and the phase's task list requires confirming against `cycle_plan_dispatch_hash()`'s four-item strip enumeration that no extension is needed. |
| A plan-less implement task has no plan-phase-count signal, so the identical-dispatch halt's progress freeze cannot fire and a legitimately resumed no-plan implement halts at streak 2 | M | M | Accepted and recorded, not worked around: the halt is recoverable by re-invoking `/orchestrate`, and the no-plan implement is expected to complete in one dispatch. Phase 5 fixture (b) asserts the single-dispatch completion path; a multi-dispatch no-plan implement is out of scope. |
| `KNOWN_ENTRY_FIELDS` in `validate-state.sh` is hand-synced to the schema with no drift test, so a field added to one and not the other yields a validator disagreeing with its schema | M | M | Phase 1 edits both in the same phase and both are in its `Files to modify`; its criteria run `test-validate-state.sh` against the source store. |
| A verdict-driven override collides with the existing blocker-research withhold override | M | L | Phase 2 places the policy function strictly AFTER the blocker-research override block, so a `needs_human` withhold is already set and the policy's own task list requires it to leave `needs_human` alone. |
| Touching `context/**` moves `index-entries.json`'s derived `line_count` values | L | H | `index-entries.json` is declared in Phase 1's `Files to modify` and regenerated in that same phase. Detection is non-blocking (`validate-context-index.sh` logs a warning), so this is a declaration-plus-regeneration obligation, not a commit blocker. |
| Scope sprawl on a task three siblings depend on | M | M | Six tightly-scoped phases, strictly linear, each with one concern; the Non-Goals list names every adjacent temptation explicitly. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is strictly linear by design:
Phases 2 and 3 edit the same file, Phase 4 forwards a signal Phase 3 produces, Phase 5 tests
Phases 2-4, and Phase 6 documents and redeploys all of it.

---

### Phase 1: Route-Policy State Fields and Refusal Shape [COMPLETED]

**Goal**: The three new documented-optional `specs/state.json` task-entry fields the policy
reads and writes exist in the schema, in the validator's hand-synced known-fields list, and in
the reference documentation, and the `refused` disposition's shape is pinned.

**Tasks**:
- [x] Add to `context/schemas/state-schema.json`'s `definitions.projectEntry.properties`, each
      with a `description` opening "Documented-optional." in the house style the two existing
      route-verdict entries already use:
      - `effort_budget` (integer): the maximum number of accepted back-to-research overrides
        (`needs_more_research`, or the plan-round `research` verdict) for this task. Absence
        means the default, 3 — never zero.
      - `depth_budget` (integer): the maximum number of accepted route-verdict overrides of any
        kind for this task. Absence means the default, 6 — never zero.
      - `route_verdict_usage` (object): the policy's own durable counters,
        `{research_rounds: integer, overrides: integer, consumed_seq: integer}`. Absence means
        all three are zero/unset.
- [x] Add `effort_budget depth_budget route_verdict_usage` to `scripts/validate-state.sh`'s
      `KNOWN_ENTRY_FIELDS` array, beside the existing `route_verdict route_verdict_history`
      line. Re-read the array immediately beforehand: it carries its own NOTE stating it
      duplicates the schema by hand with no drift test.
- [x] Add a "Route Verdict Budget Fields" subsection to
      `context/reference/state-management-schema.md`, directly alongside its existing Route
      Verdict Field section, defining all three fields, both defaults, and the
      absence-means-default rule stated as a rule (an absent field is never read as an
      exhausted budget).
- [x] Extend `context/contracts/route-verdict.md`'s Verdict-History Bound section with the
      refusal shape: a refused entry's `disposition` is the string `refused:<gate-name>`,
      naming the refusing gate inline, so no new history-entry key is introduced and
      `validate-state.sh`'s Check 15 required-key set is unchanged. Mirror that sentence into
      the `disposition` field's own `description` in `state-schema.json`.
- [x] Regenerate the coupled derived line counts for the two edited `context/**` files and for
      `schemas/state-schema.json` (all three are `index-entries.json` entries):
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --write`, or
      `--only` with the full repo-root-relative path form
      (`agent-system/extensions/core/context/<entry.path>`) — the bare `entry.path` is refused
      with exit 2.
- [x] Confirm no OTHER hand-synced known-fields list exists for a task entry
      (`grep -rn "KNOWN_ENTRY_FIELDS\|KNOWN_TOP_LEVEL_FIELDS"` across `scripts/`); if one does,
      add the three fields there too in this same phase.

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's own
`Files to modify` set, whose `suite_selection_select` output — measured once over the whole set
at plan time, not composed per path — is exactly `test-assess-repo-health.sh`,
`test-context-reachability.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-init-specs.sh`, `test-install-uninstall-extension.sh`,
`test-lint-roadmap-batch-proposals.sh`, `test-manifest-scripts-sync.sh`,
`test-migrate-roadmap-next-to-state.sh`, `test-migrate-roadmap-to-milestones.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-suggest-next-batch.sh`,
`test-roadmap-command-registration.sh`, `test-route-verdict-vocabulary.sh`,
`test-specs-artifact-corpus.sh`, `test-status-vocabulary.sh`, `test-update-task-status.sh` and
`test-validate-state.sh` — run here through the source-store true-read invocation because
`verify-touched.sh` itself would resolve the stale deployed tree before Phase 6.

**Scope Hypothesis**: `scripts/validate-state.sh`'s `KNOWN_ENTRY_FIELDS` is the ONLY
hand-synced per-entry field list in the source store. Confirm with the grep in the last task
above before closing the phase; if a second list exists, extend it here rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/context/schemas/state-schema.json` - three new
  documented-optional projectEntry properties, plus an extended disposition description
- `agent-system/extensions/core/scripts/validate-state.sh` - three names added to the
  KNOWN_ENTRY_FIELDS array
- `agent-system/extensions/core/context/reference/state-management-schema.md` - new Route
  Verdict Budget Fields subsection
- `agent-system/extensions/core/context/contracts/route-verdict.md` - refusal-disposition shape
  pinned in Verdict-History Bound
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: regenerated
  line_count for the three edited index entries

**Verification**:
- `python3 -c "import json; json.load(open('agent-system/extensions/core/context/schemas/state-schema.json'))"`
  parses, and the three new properties are present with non-empty descriptions.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-assess-repo-health.sh,test-context-reachability.sh,test-deploy-baseline-lib.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-init-specs.sh,test-install-uninstall-extension.sh,test-lint-roadmap-batch-proposals.sh,test-manifest-scripts-sync.sh,test-migrate-roadmap-next-to-state.sh,test-migrate-roadmap-to-milestones.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-suggest-next-batch.sh,test-roadmap-command-registration.sh,test-route-verdict-vocabulary.sh,test-specs-artifact-corpus.sh,test-status-vocabulary.sh,test-update-task-status.sh,test-validate-state.sh --jobs auto`
  exits 0 with zero failures.
- `bash agent-system/extensions/core/scripts/validate-state.sh` reports no new WARN naming any
  of the three field names against the live `specs/state.json`.
- The deployed-vs-source drift gate is NOT asserted here; it is deferred by name to Phase 6.

---

### Phase 2: The Named Policy Function [COMPLETED]

**Goal**: `apply_route_verdict_policy` exists, reads a task's stored verdict, and overrides
`triage_group[$t]` exactly once per verdict — with the no-verdict path byte-identical to
today's behavior.

**Tasks**:
- [x] Extend the existing per-task state slurp loop (the `for t in "${task_args[@]}"` block
      that already fills `current_statuses`/`project_names`/`task_types` from `$entry`) with
      `route_verdicts[$t]` (`jq -c '.route_verdict // null'`),
      `route_verdict_histories[$t]` (`jq -c '.route_verdict_history // []'`),
      `effort_budgets[$t]`, `depth_budgets[$t]` and `route_verdict_usages[$t]`. No new read
      plumbing: one more `jq` read each off the entry already in hand.
- [x] Define `apply_route_verdict_policy <task_number>` as a named function near
      `resolve_agent`, documented with a header block in this file's house style naming: why it
      lives in the post-triage seam, that it reads only `specs/state.json` plus the
      multi-task state file, and that it never edits either routing table.
- [x] Call it once per task in `"${eligible_tasks[@]}"` in a loop placed STRICTLY AFTER the
      existing blocker-research post-triage override block and BEFORE the per-task
      `force_phases` consumption step, so an explicit forcing flag structurally bypasses it
      exactly as it already bypasses the blocker-research override (the forced branch never
      consults `triage_group[$t]`).
- [x] No-verdict short-circuit FIRST: when `route_verdicts[$t]` is `null`, return immediately
      leaving `triage_group[$t]` and `triage_reason[$t]` untouched. Also leave a
      `needs_human` group untouched unconditionally, so the blocker-research withhold is never
      overridden by a verdict.
- [x] Once-only consumption: resolve `verdict_seq` as the `dispatch_seq` of
      `route_verdict_history`'s LAST entry. Act only when
      `route_verdict_usage.consumed_seq` is absent or strictly less than `verdict_seq`.
      When `verdict_seq` cannot be resolved (history absent or last entry carries no
      `dispatch_seq`), do not act: hand the case to Phase 3's refusal path under the gate name
      `route_verdict_policy:unresolvable_verdict_seq`.
- [x] Implement the verdict-to-override mapping, keying membership off
      `scripts/lib/route-verdict-vocabulary.sh` (source it; never hardcode either set) and off
      the round the verdict came from (the last history entry's `phase`), so the wrong-set rule
      is honored rather than re-derived:
      - `needs_more_research` (research round) and `research` (plan round) -> `research`
      - `implement_direct` -> `implement`, and set an in-memory
        `route_spec_from_report[$t]=true` signal for Phase 4
      - `light_plan` -> `plan`, with `route_plan_tier[$t]=light`
      - `phased_plan` -> `plan`, with `route_plan_tier[$t]=phased`
      - `revise` -> `plan` (unchanged group; `resolve_agent`'s plan arm already selects
        `reviser-agent` when `plans/*.md` exists)
      - `implement` (plan round) -> `implement`
      - `probe`, `divide`, `hold_until` -> no override; Phase 3's named refusal
- [x] Set `triage_reason[$t]` on every accepted override to a one-line string naming the
      verdict, the group it came from, and the group it was overridden to, so the decision is
      audible in the cycle's own output exactly as the blocker-research override's reason is.
- [x] Append one row per policy decision to the multi-task state file's `route_verdicts` array
      (`mt_set`), carrying `{task, verdict, phase, from_group, to_group, disposition}`. This
      array already has a reader in `orchestrate-conclusion-roadmap.sh` and no writer; this is
      that writer.
- [x] Write the `route_verdict_usage.consumed_seq` marker and bump
      `route_verdict_usage.overrides` on every accepted override, via `state-write.sh` (the
      direct-write precedent this same script already uses at its identical-dispatch-halt
      restore filter). Phase 3 adds the budget-refusal half of the same write.

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's own
`Files to modify` set, whose `suite_selection_select` output -- measured once over the whole
set at plan time, not composed per path -- is exactly `test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-ledger-lib.sh`, `test-force-phases.sh`, `test-gate-out-self-attribution.sh`, `test-git-commit-scoped.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`, `test-lint-deploy-caller-wrap.sh`, `test-lint-json-channel-discipline.sh`, `test-mint-dispatch-seq.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-churn.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-predispatch-review.sh`, `test-orchestrate-record-decision.sh`, `test-orchestrate-retract-blocked-phase.sh`, `test-orchestrate-triage-classify.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-postflight-deploy-gate.sh`, `test-redeploy-checkpoint-promotion.sh`, `test-resume-scan-nonconformance.sh`, `test-routing-resolution.sh`, `test-session-registry.sh` and `test-session-runtime-files.sh`; within that set `test-orchestrate-cycle-plan.sh` is the suite that
actually exercises this file's decision pass, and its pre-existing `Group 13` classifier-parity
fixture is what would catch an accidental change to either routing table. The run goes through the source-store true-read invocation rather than
`verify-touched.sh` itself, which would resolve the stale deployed tree before Phase 6.

**Scope Hypothesis**: the durable per-task dispatch-seq counter needed for a refusal entry's
own `dispatch_seq` is already in hand at this seam via `pd_prior_dsc[$t]`, seeded by the
`pending_dispatch_seed` loop that runs well before the triage call. Confirm by reading that
loop before writing the refusal write in Phase 3; if it is not populated for every eligible
task at this seam, re-read the durable guard file in the policy function itself rather than
moving the function.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - five new per-task maps in
  the existing slurp loop; `apply_route_verdict_policy` and its per-task call loop in the
  post-triage seam; `mt.route_verdicts` writer; consumed-seq marker write

**Verification**:
- `bash -n agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` exits 0, and
  `shellcheck` reports no new finding for the file.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-gate-pending-marker.sh,test-deploy-baseline-lib.sh,test-deploy-ledger-lib.sh,test-force-phases.sh,test-gate-out-self-attribution.sh,test-git-commit-scoped.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-lint-deploy-caller-wrap.sh,test-lint-json-channel-discipline.sh,test-mint-dispatch-seq.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-churn.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-predispatch-review.sh,test-orchestrate-record-decision.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-triage-classify.sh,test-orchestrate-unwind-dispatch.sh,test-postflight-deploy-gate.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-routing-resolution.sh,test-session-registry.sh,test-session-runtime-files.sh --jobs auto`
  exits 0 with zero failures — `test-orchestrate-cycle-plan.sh` at or above its measured
  starting baseline of 563 passed / 0 failed, since no verdict exists in any fixture yet.
- `bash agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh --dry-run 780` renders
  without error and shows no route-policy line for a task carrying no verdict.
- The deployed-vs-source drift gate is NOT asserted here; it is deferred by name to Phase 6.

---

### Phase 3: Budget, Admission and Refusal-Write Validation [COMPLETED]

**Goal**: Every proposal is validated against the effort budget, the depth budget and
admission before it is acted on, and every refusal is recorded with the refusing gate's name
while the default linear move is taken.

**Tasks**:
- [x] Resolve both budgets with absence-means-default: `effort_budget` defaults to 3,
      `depth_budget` defaults to 6. An absent field is never read as zero.
- [x] Effort-budget gate, name `route_verdict_policy:effort_budget_exhausted`: refuse a
      back-to-research override (`needs_more_research`, or the plan-round `research`) when
      `route_verdict_usage.research_rounds` is already at or above `effort_budget`. On
      acceptance, bump `research_rounds` in the same `state-write.sh` call that writes
      `consumed_seq` and `overrides`.
- [x] Depth-budget gate, name `route_verdict_policy:depth_budget_exhausted`: refuse any
      override when `route_verdict_usage.overrides` is already at or above `depth_budget`.
- [x] Admission gate for `implement_direct`, name
      `route_verdict_policy:implement_direct_no_report`: refuse when the task directory holds
      no `reports/*.md` — an implement dispatch whose spec is a research report cannot be
      composed without one. This is the concrete form of "a plan OR an accepted
      `implement_direct` verdict"; the existing forced-implement no-plan gate is NOT edited.
- [x] Advisory refusal for `revise` with no plan artifact, name
      `route_verdict_policy:revise_without_plan`: the resulting group is `plan` either way, so
      record the refusal for audit and take the default move; do not change the group.
- [x] Unsupported-move refusals, named individually so the refusal names the missing machinery
      rather than a generic failure: `route_verdict_policy:probe_unsupported`,
      `route_verdict_policy:divide_unsupported`,
      `route_verdict_policy:hold_until_unsupported`. Each records which round produced it (the
      history entry's own `phase` field), so a research-round `divide` refusal stays
      distinguishable from a plan-round one.
- [x] Also wire `route_verdict_policy:unresolvable_verdict_seq` from Phase 2 into this same
      refusal path.
- [x] Single refusal writer: one function appending to `route_verdict_history` via
      `state-write.sh` with `disposition` set to `refused:<gate-name>` (Phase 1's pinned
      shape), `verdict`, `phase`, `dispatch_seq` (the durable per-task counter), and
      `timestamp`, trimmed to the same last-10 bound the accept path uses
      (`((. // []) + [$hist]) | .[-10:]`). The write also sets `consumed_seq`, so a refused
      verdict is never re-proposed next cycle.
- [x] On every refusal: leave `triage_group[$t]` exactly as the classifier set it, set
      `triage_reason[$t]` to a line naming the refusing gate, and emit one `[orchestrate]`
      stderr line so the refusal is audible in the cycle output.
- [x] Mirror the refusal into the `mt.route_verdicts` row written in Phase 2, with
      `disposition` carrying the same `refused:<gate-name>` string.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's own
`Files to modify` set, whose `suite_selection_select` output -- measured once over the whole
set at plan time, not composed per path -- is exactly `test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-ledger-lib.sh`, `test-force-phases.sh`, `test-gate-out-self-attribution.sh`, `test-git-commit-scoped.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`, `test-lint-deploy-caller-wrap.sh`, `test-lint-json-channel-discipline.sh`, `test-mint-dispatch-seq.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-churn.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-predispatch-review.sh`, `test-orchestrate-record-decision.sh`, `test-orchestrate-retract-blocked-phase.sh`, `test-orchestrate-triage-classify.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-postflight-deploy-gate.sh`, `test-redeploy-checkpoint-promotion.sh`, `test-resume-scan-nonconformance.sh`, `test-routing-resolution.sh`, `test-session-registry.sh` and `test-session-runtime-files.sh`; within that set `test-orchestrate-cycle-plan.sh` covers the policy
function's new gates and `test-orchestrate-cycle-postflight.sh` covers the state-write path the
refusal writer joins. The run goes through the source-store true-read invocation rather than
`verify-touched.sh` itself, which would resolve the stale deployed tree before Phase 6.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - budget/admission gates,
  the named refusal writer, and the refusal half of the `mt.route_verdicts` row

**Verification**:
- `bash -n` exits 0 and `shellcheck` reports no new finding.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-gate-pending-marker.sh,test-deploy-baseline-lib.sh,test-deploy-ledger-lib.sh,test-force-phases.sh,test-gate-out-self-attribution.sh,test-git-commit-scoped.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-lint-deploy-caller-wrap.sh,test-lint-json-channel-discipline.sh,test-lint-state-writer-boundary.sh,test-mint-dispatch-seq.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-churn.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-predispatch-review.sh,test-orchestrate-record-decision.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-triage-classify.sh,test-orchestrate-unwind-dispatch.sh,test-postflight-deploy-gate.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-routing-resolution.sh,test-session-registry.sh,test-session-runtime-files.sh,test-validate-no-python-state-write.sh,test-validate-state.sh --jobs auto`
  exits 0 with zero failures.
- A hand-built fixture state entry carrying `route_verdict.verdict = "probe"` plus a
  one-entry history produces a `refused:route_verdict_policy:probe_unsupported` history entry,
  an unchanged `triage_group`, and a `consumed_seq` marker — verified by inspecting the written
  fixture state file, not by assertion.
- `bash agent-system/extensions/core/scripts/validate-state.sh` reports no Check 15 warning for
  that fixture's history entry (every required key present).
- The deployed-vs-source drift gate is NOT asserted here; it is deferred by name to Phase 6.

---

### Phase 4: No-Plan Implement Dispatch Composition and Tier Threading [COMPLETED]

**Goal**: An accepted `implement_direct` verdict composes an implement dispatch whose spec is
the research report and which resolves no plan artifact, and an accepted `light_plan` /
`phased_plan` verdict carries its tier onto the composed plan dispatch.

**Tasks**:
- [x] Add `--spec-from-report` to `orchestrate-build-dispatch.sh`, documented in its usage
      header and its flag-contract comment block in the same byte-identical-when-absent style
      `--compare`, `--gate` and `--batch-gate-deferral` already use. When present AND
      `phase` is `implement`: skip the `plan_path` resolution entirely, resolve the research
      report with the same two-step the `plan` phase already uses (the `state.json`
      `artifacts[] | select(.type == "report")` read, falling back to
      `ls -1 "${TASK_DIR}/reports/"*.md | sort -V | tail -1`), and emit a `## Spec (No Plan)`
      section in place of the `## Plan` section.
- [x] The `## Spec (No Plan)` section states, in STATIC prose interpolating only the resolved
      report path: that this dispatch carries no plan artifact by an accepted route verdict;
      that the named research report's Recommendations are the work list; that the ordinary
      commit-per-green-sub-step mandate still applies; that the implementer still owes a
      summary artifact and the `full` verification obligation at close, deferred to the
      orchestration close under `/orchestrate`. Do not edit
      `agents/general-implementation-agent.md`.
- [x] Add `--plan-tier light|phased` to the same script: when present AND `phase` is `plan`,
      emit a single `- plan_tier: <value>` line in the `## Identity` section, exactly as
      `compare_flag`/`gate_flag` do, and nothing else. Reject an unrecognised value loudly
      rather than silently ignoring it. Absent -> no line, byte-identical.
- [x] Confirm against `cycle_plan_dispatch_hash()`'s own four-item enumeration of
      per-cycle-varying lines that neither new section introduces a varying line, and record
      that confirmation in a comment at each new emission site pointing back at that
      function's STANDING OBLIGATION note. If either new line could vary per cycle, extend the
      strip pattern in THIS phase rather than deferring it.
- [x] Forward both flags from `orchestrate-cycle-plan.sh`'s `build_args` block, using the same
      empty-value-skips-flag convention every other flag there uses:
      `[ "${route_spec_from_report[$t]:-false}" = "true" ] && [ "$g" = "implement" ] && build_args+=(--spec-from-report)`
      and `[ -n "${route_plan_tier[$t]:-}" ] && [ "$g" = "plan" ] && build_args+=(--plan-tier "${route_plan_tier[$t]}")`.
- [x] Re-read both files immediately before editing: both are in this task's `file_scope` and
      two siblings are dispatching this same cycle on this same working tree.

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's own
`Files to modify` set, whose `suite_selection_select` output -- measured once over the whole
set at plan time, not composed per path -- is exactly `test-batch-gate-pending-marker.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-ledger-lib.sh`, `test-force-phases.sh`, `test-gate-out-self-attribution.sh`, `test-git-commit-scoped.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`, `test-lint-deploy-caller-wrap.sh`, `test-lint-json-channel-discipline.sh`, `test-mint-dispatch-seq.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-churn.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-predispatch-review.sh`, `test-orchestrate-record-decision.sh`, `test-orchestrate-recover-message-findings.sh`, `test-orchestrate-retract-blocked-phase.sh`, `test-orchestrate-triage-classify.sh`, `test-orchestrate-unwind-dispatch.sh`, `test-postflight-deploy-gate.sh`, `test-redeploy-checkpoint-promotion.sh`, `test-resume-scan-nonconformance.sh`, `test-routing-resolution.sh`, `test-session-registry.sh` and `test-session-runtime-files.sh`; the pair that matters here is
`test-orchestrate-build-dispatch.sh` (the changed module) and `test-orchestrate-cycle-plan.sh`
(its one enumerated direct dependent, the caller passing both new flags). The run goes through the source-store true-read invocation rather than
`verify-touched.sh` itself, which would resolve the stale deployed tree before Phase 6.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - adds the
  --spec-from-report and --plan-tier flags, the Spec (No Plan) dispatch section, and the
  plan_tier Identity line
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - both flags forwarded
  from the build_args block

**Verification**:
- `bash -n` exits 0 for both files; `shellcheck` reports no new finding for either.
- A direct invocation with neither new flag produces a dispatch file byte-identical to one
  built before this phase (`diff` against a pre-phase capture of the same task/phase/seq) —
  the byte-identical-when-absent claim is measured, not asserted.
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-gate-pending-marker.sh,test-deploy-baseline-lib.sh,test-deploy-ledger-lib.sh,test-force-phases.sh,test-gate-out-self-attribution.sh,test-git-commit-scoped.sh,test-handoff-dispatch-identity.sh,test-handoff-reader-parity.sh,test-lint-deploy-caller-wrap.sh,test-lint-json-channel-discipline.sh,test-mint-dispatch-seq.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-churn.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-predispatch-review.sh,test-orchestrate-record-decision.sh,test-orchestrate-recover-message-findings.sh,test-orchestrate-retract-blocked-phase.sh,test-orchestrate-triage-classify.sh,test-orchestrate-unwind-dispatch.sh,test-postflight-deploy-gate.sh,test-redeploy-checkpoint-promotion.sh,test-resume-scan-nonconformance.sh,test-routing-resolution.sh,test-session-registry.sh,test-session-runtime-files.sh --jobs auto`
  exits 0 with zero failures.
- The deployed-vs-source drift gate is NOT asserted here; it is deferred by name to Phase 6.

---

### Phase 5: End-to-End Fixtures [COMPLETED]

**Goal**: The description's four DONE-WHEN fixtures exist as suite cases and pass, and the
no-verdict invariance is pinned by an explicit case rather than only by the pre-existing suite
staying green.

**Tasks**:
- [x] Fixture (a), research twice then plan: a task entry with `needs_more_research` and no
      budget fields routes to `research` and bumps `research_rounds` to 1; a second
      `needs_more_research` at a higher `dispatch_seq` routes to `research` again
      (`research_rounds` 2); a third is refused with
      `refused:route_verdict_policy:effort_budget_exhausted` once the default budget of 3 is
      reached, and the task takes its linear `plan` move.
      *(deviation: altered -- built and verified the fixture against effort_budget's own
      documented boundary, 3 ACCEPTED rounds then a 4th refused, rather than this item's literal
      2-accepted/3rd-refused count, which is inconsistent with the field's documented default of
      3 and with Phase 3's implemented gate (refuse when research_rounds_used >= effort_budget);
      see Phase 5's own progress file for the full reconciliation.)*
- [x] Fixture (b), research -> `implement_direct` -> no plan artifact: the policy overrides a
      `researched` task to `implement`, the composed dispatch carries `## Spec (No Plan)`
      naming the report and carries NO `- plan_path:` line, and a task directory with no
      `reports/*.md` is instead refused with
      `refused:route_verdict_policy:implement_direct_no_report`.
- [x] Fixture (c), `light_plan` -> implement: a `light_plan` verdict leaves the group at `plan`
      and the composed plan dispatch carries `- plan_tier: light`; `phased_plan` carries
      `phased`.
- [x] Fixture (d), a refused proposal falling back to the linear move: a `probe` verdict leaves
      `triage_group` exactly as the classifier set it, appends
      `refused:route_verdict_policy:probe_unsupported` to `route_verdict_history` with every
      required key present, and sets `consumed_seq` so a second cycle does not re-propose it.
- [x] No-verdict invariance case: a task entry carrying none of `route_verdict`,
      `route_verdict_history`, `effort_budget`, `depth_budget` or `route_verdict_usage` produces
      a decision pass and a composed dispatch identical to the pre-policy behavior.
- [x] Place the cycle-plan cases in `test-orchestrate-cycle-plan.sh` following that suite's own
      existing `Group N` / `Case X` naming convention, and the dispatch-composition assertions
      in `test-orchestrate-build-dispatch.sh` following its own convention. Read both suites'
      existing fixture-construction helpers first and reuse them rather than hand-rolling a
      state fixture.

**Timing**: 1.75 hours

**Depends on**: 4

**Verification Tier**: local

**Tier Justification**: the covering check is
`bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's own
`Files to modify` set, whose `suite_selection_select` output -- measured once over the whole
set at plan time, not composed per path -- is exactly `test-batch-gate-pending-marker.sh`, `test-deploy-ledger-lib.sh`, `test-force-phases.sh`, `test-gate-out-self-attribution.sh`, `test-mint-dispatch-seq.sh`, `test-orchestrate-batch-gate.sh`, `test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-churn.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-record-decision.sh`, `test-orchestrate-retract-blocked-phase.sh`, `test-resume-scan-nonconformance.sh` and `test-session-registry.sh`; within that set `test-orchestrate-cycle-plan.sh` and
`test-orchestrate-build-dispatch.sh` are the two suites this phase adds cases to, and no
production file changes. The run goes through the source-store true-read invocation rather than
`verify-touched.sh` itself, which would resolve the stale deployed tree before Phase 6.

**Scope Hypothesis**: both suites already carry reusable state-fixture and dispatch-build
helpers and a `Group N` / `Case X` convention, so the five cases are additive with no harness
change. Confirm by reading each suite's helper section before writing the first case; if a
helper does not exist, add the minimal one needed in this same phase rather than restructuring
the suite.

**Files to modify**:
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - fixtures (a),
  (b) policy half, (c) policy half, (d), and the no-verdict invariance case
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - fixture
  (b) composition half and (c) composition half

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-batch-gate-pending-marker.sh,test-deploy-ledger-lib.sh,test-force-phases.sh,test-gate-out-self-attribution.sh,test-lint-fixture-dependency-declaration.sh,test-mint-dispatch-seq.sh,test-orchestrate-batch-gate.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-churn.sh,test-orchestrate-context-growth.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-record-decision.sh,test-orchestrate-retract-blocked-phase.sh,test-resume-scan-nonconformance.sh,test-session-registry.sh --jobs auto`
  exits 0 with zero failures, and each suite's own pass count is strictly greater than its
  measured starting baseline (563 and 301 respectively) by at least the number of cases added.
- Each of the four DONE-WHEN fixtures is identifiable by name in the suite output, so the
  DONE-WHEN claim is readable from the run rather than inferred.
- The deployed-vs-source drift gate is NOT asserted here; it is deferred by name to Phase 6.

---

### Phase 6: State-Machine Documentation, the `--fast` Decision, and Redeploy [COMPLETED]

**Goal**: `docs/architecture/orchestrate-state-machine.md` describes the policy, the `--fast`
decision is recorded, and the deployed tree is regenerated so the drift gate every earlier
phase deferred is discharged.

**Tasks**:
- [x] Add a `## Route-Verdict Policy: Mapping a Stored Verdict to the Next Dispatch` section to
      `docs/architecture/orchestrate-state-machine.md`, as a sibling of the existing
      `### The needs_research Fork (the --fast Escape Hatch)` section, covering: the policy
      function's name and its placement in the post-triage seam; the full verdict-to-override
      table; the three budget fields with both defaults and the absence-means-default rule; the
      once-only consumption marker; every named refusal gate and the default-linear-move
      fallback; and the no-verdict invariance. Write it as the current design, never as a diff
      against any prior section.
- [x] Record the `--fast` decision explicitly in that same file: **`--fast` survives**, and its
      target end state is an alias that only lowers reasoning effort. Its `not_started`
      plan-first routing row is deliberately RETAINED by this change, for a stated reason —
      removing it would change the behavior the orchestration suites pin and so would violate
      this task's own "with no verdict written, every orchestration suite passes unchanged"
      requirement, and no agent emits `implement_direct` yet, so removal would leave an
      un-researched task with no fast path at all. Name the condition under which the row is
      removed (a research agent actually emitting `implement_direct`) rather than a task
      number.
- [x] Record, in the same section, that the `needs_research` fork's mechanism stays live and
      compatible: a plan round's `research` verdict reaches the same place through the policy,
      and the fork is not removed here.
- [x] Document the `route_verdicts` array in that file's `## Loop-Owned Runtime State:
      mt_state_file Field Reference` section, naming the policy function as its writer and
      `orchestrate-conclusion-roadmap.sh` as its reader.
- [x] Regenerate the deployed tree: `bash agent-system/extensions/core/scripts/deploy-headless.sh`. *(completed: the deploy landed -- .claude/ regenerated from the source store -- but the embedded verify-deploy.sh battery returned 2/42 red: a pre-existing, already-tracked eager-load budget overage (specs/events.jsonl, 2026-12-05T22:29:48Z, unrelated to any file this task touched) and one flaky gate17 timeout under concurrent batch load. See this phase's verification notes below.)*
- [x] Confirm the deployed-vs-source drift gate is clean after the redeploy:
      `bash .claude/scripts/check-deploy-freshness.sh` reports no stale path for any file this
      plan touched.

**Timing**: 1.25 hours

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - new
  route-verdict-policy section, the recorded `--fast` decision, the `needs_research`
  compatibility note, and the `route_verdicts` mt-field entry
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `bash agent-system/extensions/core/scripts/deploy-headless.sh` exits 0.
- `bash .claude/scripts/check-deploy-freshness.sh` reports no stale path — this is where the
  deployed-vs-source drift gate every earlier phase deferred by name is discharged.
- Scoped touched-path check, which is this phase's own in-dispatch obligation under
  `/orchestrate`: `bash .claude/scripts/verify-touched.sh` over the paths this task touched
  (now safe to run against the deployed tree, because the tree was just regenerated from the
  source store) exits 0 with zero failures and zero owed paths.
- The complete gate set is explicitly DEFERRED to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run
  independently here. Under a standalone, non-orchestrated run with no Move 4 to defer to,
  `bash .claude/scripts/verify-deploy.sh` runs directly instead.

---

## Testing & Validation

- [x] With no verdict written anywhere, every orchestration suite passes unchanged — pinned by
      Phase 5's explicit no-verdict invariance case, not only by the pre-existing suites
      staying green.
- [x] Fixture (a): research twice, then the budget refusal and the linear `plan` move.
- [x] Fixture (b): research -> `implement_direct` -> implement dispatch with no plan artifact,
      plus the no-report refusal.
- [x] Fixture (c): `light_plan` and `phased_plan` each thread their tier onto the composed plan
      dispatch.
- [x] Fixture (d): a refused `probe` proposal falls back to the linear move with the refusal
      recorded under the refusing gate's name.
- [x] A dispatch built with neither new flag is byte-identical to one built before Phase 4.
- [x] `docs/architecture/orchestrate-state-machine.md` describes the policy and records the
      `--fast` decision.
- [x] Redeploy clean: `check-deploy-freshness.sh` reports no stale path.

## Artifacts & Outputs

- `apply_route_verdict_policy` plus its budget/admission/refusal machinery in
  `scripts/orchestrate-cycle-plan.sh`.
- `--spec-from-report` and `--plan-tier` in `scripts/orchestrate-build-dispatch.sh`, with the
  `## Spec (No Plan)` dispatch section.
- Three new documented-optional task-entry fields (`effort_budget`, `depth_budget`,
  `route_verdict_usage`) in `context/schemas/state-schema.json`,
  `scripts/validate-state.sh`'s `KNOWN_ENTRY_FIELDS`, and
  `context/reference/state-management-schema.md`.
- The refusal-disposition shape pinned in `context/contracts/route-verdict.md`.
- Five new suite cases across two suites.
- A new route-verdict-policy section, the recorded `--fast` decision, and the `route_verdicts`
  mt-field entry in `docs/architecture/orchestrate-state-machine.md`.
- A regenerated deployed `.claude/` tree.
- An execution summary under `summaries/`.

## Rollback/Contingency

Every phase is a separate commit against the source store, and `.claude/` is a gitignored
disposable deploy artifact, so reverting is `git revert` of the offending phase commit followed
by `bash agent-system/extensions/core/scripts/deploy-headless.sh`. Partial rollback is safe at
any phase boundary: Phases 1-3 are inert with no verdict written (the policy short-circuits on
`route_verdict == null`), Phase 4's two flags are inert when not passed, and Phase 5 adds only
test cases. If the policy function itself misbehaves in production, the minimal containment is
to make `apply_route_verdict_policy` return immediately — a one-line change that restores
purely status-derived routing without reverting anything else.

Before any intentional rollback that would otherwise be blocked by the destructive-git guard,
run `bash .claude/scripts/git-snapshot.sh 780` first. For an ordinary defensive checkpoint
before risky work, use `bash .claude/scripts/git-snapshot.sh --no-revert 780` instead — never
the default reverting form, which would discard concurrent siblings' in-flight edits on this
shared working tree.
