# Implementation Plan: Task #779

- **Task**: 779 - Tiered plans sized to the research verdict, ending in a plan verdict
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: 777 (route-verdict contract; completed)
- **Research Inputs**: specs/779_planner_tiers_and_plan_verdict/reports/01_planner-tiers-plan-verdict.md
- **Artifacts**: plans/01_planner-tiers-plan-verdict.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Plan Tier**: phased
- **Lean Intent**: false
- **Starting Commit**: c01ccafac2f5ebaefde3d578143526ed18093ebe

## Overview

Wire the plan side of the orchestration route-verdict series: a plan-level `**Plan Tier**:`
field (`light` | `phased`, absent means `phased`) that drives a tier-keyed required-sections
branch and a light-tier size gate in `scripts/validate-artifact.sh`; `planner-agent` reading the
task's stored research verdict out of `specs/state.json` and sizing its plan to it; and `next`
route-verdict emission added to both `planner-agent`'s and `reviser-agent`'s return contracts,
including the one-line fix to `validate-return-meta.sh` Check 7 that currently hard-rejects any
verdict `reviser-agent` emits. Scope is **emission plus tiering only** — no orchestrator script
learns to branch on a stored plan verdict here; that stays with the later
`orchestrator_route_policy` series member, consistent with `context/contracts/route-verdict.md`'s
own stated deferral.

All edits land in the source store (`agent-system/extensions/core/**`) and are published by a
single terminal redeploy phase. Every intermediate verification phase runs its suites with
`CORE_TEST_SUBJECT_MODE=source-store` so it reads its own edits rather than the stale deployed
mirror.

### Research Integration

The research report's seven recommendations are adopted substantially as given, with three
rulings where live re-measurement changed the picture (see `## Decisions`):

- Adopted: the `**Plan Tier**:` field name (visibly distinct from the pre-existing per-phase
  `**Verification Tier**:` vocabulary); optional-with-`phased`-default so no already-authored
  plan is retroactively failed; a tier-keyed `PLAN_SECTIONS_LIGHT`/`PLAN_SECTIONS` branch;
  WARN-level (advisory-first) posture for both new checks, matching the five `### Enforcement
  level` precedents already on `plan-format.md`; per-phase `**Files to modify**:` and
  `**Verification Tier**:` staying required under *both* tiers (harvest-criticality is
  independent of plan size); the planner reading `specs/state.json`'s `route_verdict` directly
  via `jq` rather than through a dispatch-builder change; reusing the existing
  `**Scope Hypothesis**:` / "Counts-are-hypotheses" mechanism for the light-tier
  measure-at-HEAD rule instead of inventing a parallel one; and one or two worked `next`
  examples per agent rather than six near-duplicate JSON blocks.
- Changed by re-measurement: the report's open `file_scope` question is already resolved; the
  report's size-growth concern about `plan-format.md` is now backed by a measured budget
  overage and resolved differently than the report proposed; and two out-of-scope documents
  carry claims this task falsifies.

### Premise Re-Validation (dispatch Carried-Figure extraction)

Each extracted line checked against live state at `c01ccafac`, per the dispatch's own
obligation. Results stated explicitly, including where the description is confirmed unchanged:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/\*\*"** — CONFIRMED.
   `.claude-extensions.json`'s `.extensions.core.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`, and every one of this task's
   seven declared `file_scope` entries sits under it.
2. **"light plan: ... target <= ~10KB; NO baseline measurement and NO re-verification of
   research"** — CONFIRMED as the task's own target, and CONFIRMED to be net-new mechanism:
   no byte-size check exists anywhere in `validate-artifact.sh` today, and `PLAN_SECTIONS` is
   a single flat 7-element array with no tier branch point.
3. **The sf1-engine evidence block (150 tasks, median figures, 30/150 and 65/150 ratios)** — NOT
   re-verifiable from this repository; it cites another repository's `specs/` history. Treated
   as the task's stated motivation, not as a figure any criterion in this plan depends on. No
   phase below asserts or re-derives any of those numbers.

Additionally re-measured, because two sibling tasks landed since the research round was written:

- **`file_scope` is now 7 entries, not the 5 the research report describes.** The research
  round's own `proposed_file_scope` was union-merged at research postflight (commit
  `bdb91caac`), adding `scripts/validate-return-meta.sh` and
  `scripts/tests/test-validate-return-meta.sh`. The report's Recommendation 6 scope question is
  therefore already answered mechanically — see `## Decisions`, D1.
- **`route_verdict` is `null` for this task.** No research-side producer exists yet (sibling 778
  is still mid-cycle), so this task's own plan round exercises exactly the absent-verdict
  fallback path it is adding. Noted as the live default, not a defect.
- **No suite re-validates real historical plans.** `test-specs-artifact-corpus.sh` reads the
  live `specs/` tree but asserts only artifact-path existence, non-zero length, and JSON/JSONL
  parseability — it never invokes `validate-artifact.sh`. The research report's claim holds;
  this re-check confirms it for the right reason rather than by inference from the suite's name.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context and `roadmap_flag` is not
set, so no roadmap consultation applies and no roadmap phases are added.

## Goals & Non-Goals

**Goals**:

- A plan-level `**Plan Tier**:` field with values `light` and `phased`, defaulting to `phased`
  when absent, documented in `plan-format.md` and `rules/plan-format-enforcement.md`.
- `scripts/validate-artifact.sh` validating both tiers: a `light` plan is not failed for
  omitting sections only the `phased` tier requires, and a `phased` plan's behavior is
  byte-identical to today's.
- A WARN-level light-tier size gate at ~10KB.
- `planner-agent` reading the task's stored `route_verdict` and selecting the tier from it, with
  a documented absent-verdict fallback.
- `next` route-verdict emission (`{verdict, rationale, evidence[], condition?}`) required on
  every plan-round return from `planner-agent` and `reviser-agent`, on both
  `.return-meta.json` and `.orchestrator-handoff.json`.
- `validate-return-meta.sh` Check 7 accepting a `reviser-agent` return's verdict.
- Fixture coverage for the new tier behavior and for the `revise`-phase acceptance.

**Non-Goals**:

- Any orchestrator-side action on a stored plan verdict. No `orchestrate-*.sh` file is touched;
  branching on the landed value belongs to `orchestrator_route_policy`.
- Changing `reviser-agent.md`'s documented `delegation_path` literal `"revise"`. That string is
  independently load-bearing in `command-gate-in.sh`, `command-gate-out.sh`, `skill-base.sh`,
  and `skills/skill-reviser/SKILL.md`; the validator's phase derivation is the narrow thing that
  has the signal wrong.
- Promoting either new check from WARN to ERROR. Both ship advisory-first with a recorded
  promotion criterion, matching every other recently-added plan check.
- Adding `**Plan Tier**:` to `PLAN_METADATA` (the hard-required metadata array). It stays
  optional; promoting it would retroactively fail every existing plan across every task type,
  since `validate-artifact.sh` is the one shared validator.
- Reducing `planner-agent`'s measured context-budget overage. The overage is pre-existing and
  larger than anything this task moves; this plan commits only to not making it materially
  worse (see D3).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| A pre-redeploy phase runs a suite that resolves the **deployed** copy and verifies stale logic, reporting a clean pass | H | H | Every pre-redeploy verification invocation in this plan sets `CORE_TEST_SUBJECT_MODE=source-store`, the first of the three true-read mechanisms `plan-format.md` names. `common_test_resolve_subject`'s own staleness guard also emits an unmissable stderr warning on the default path, so a missed export is visible rather than silent. |
| The light-tier size gate shipped as a hard error fails a legitimately small plan a few hundred bytes over ~10KB before the figure is validated against real use | M | M | WARN-level only in default mode; `--strict` promotes it through the pre-existing `total_issues = errors + warnings` branch. No new strictness logic. Promotion criterion recorded in `plan-format.md` for a future task. |
| An unrecognized `**Plan Tier**:` value silently selects the relaxed light set, letting a typo'd plan skip four required sections | M | L | Unknown values warn loudly and fall back to the **phased** (stricter) set, never to `light`. Fail-safe direction is toward more enforcement, not less. |
| Adding the tier section to `plan-format.md` worsens `planner-agent`'s already-red context budget row | M | H | Measured: `planner-agent` is at 34344 tokens against a 15000 cap. The new section is capped at ~50 added lines and the rationale is kept out of the eager-loaded file (D3). Phase 1's criterion is baseline-relative against the measured 10-violation baseline — no new violation class, no new red row. |
| Editing three index-registered context files drifts `index-entries.json`'s `line_count` values | M | H | `agent-system/extensions/core/index-entries.json` is declared in the `Files to modify` block of **both** phases that edit an index-registered file (1 and 6), and each runs `generate-context-line-counts.sh --write` in-phase. Measured zero drift at the starting commit, so the post-edit assertion is absolute. |
| `planner-agent.md` / `reviser-agent.md` edits break `lint-agent-contracts.sh`, which lists both in Check C's in-scope set, but which the suite selector does **not** return for those paths | M | M | Phases 4 and 5 name `test-lint-agent-contracts.sh` explicitly in their `Verification` blocks, over and above the selector's narrower output. The selector gap itself is recorded in this task's `issues.jsonl` rather than fixed here (out of scope). |
| Two out-of-scope documents assert "no agent emits a route verdict yet", which this task falsifies, and sibling 778 falsifies the same two claims from the research side with no declared scope for them either | M | H | Phase 6 corrects both, behind the sanctioned mid-dispatch `--file-scope-add` widening, and phrases each correction so it is correct whichever of 778/779 lands first (D2). |
| A sibling task's in-flight edit on this shared working tree is mistaken for a regression, or is swept into this task's commits | M | M | Per the dispatch Territory block: re-read every file immediately before editing; stage explicit file lists only, never a directory or glob; never run `git-snapshot.sh` in its reverting default mode; treat a failure outside this task's `file_scope` as possibly a sibling's. Declared scopes for 778 and 780 are disjoint from all seven of this task's paths. |

## Decisions

**D1. The flagged `file_scope` question is already resolved; no widening request is needed for
the validator fix.** The dispatch asked for an explicit ruling on
`scripts/validate-return-meta.sh` Check 7 being outside scope. Re-measuring
`specs/state.json`'s task entry shows `file_scope` now carries **7** entries, including both
`scripts/validate-return-meta.sh` and `scripts/tests/test-validate-return-meta.sh`: the research
round's `proposed_file_scope` was union-merged at research postflight (commit `bdb91caac`, which
added both lines to the entry). The research report's "exactly five files" statement was
accurate when written and is now stale. **Ruling: the validator fix lands in this task, in
Phase 2, inside the declared scope.** The report's alternative (b) — ship `reviser-agent`
documentation instructing an emission the live validator rejects — is rejected: it is the
foreseeable-broken-contract outcome the report itself warned against, and the narrower blocker
that motivated it no longer exists.

**D2. The two out-of-scope prose corrections are made in this task, behind the sanctioned
mid-dispatch widening — not deferred.** `context/contracts/route-verdict.md:5` ("No agent emits
a route verdict yet and no orchestrator script acts on one") and
`context/formats/return-metadata-file.md:796` ("No agent is wired to emit this key yet") both
become false the moment Phases 4 and 5 land. Neither is in this task's `file_scope`, and
`proposed_file_scope` is documented as "unused and absent for `plan` operations", so a planner
cannot propose the widening. The available sanctioned path is the mid-dispatch one
`return-metadata-file.md` documents for the `implement` operation:
`update-task-status.sh preflight 779 implement <session_id> --file-scope-add='[...]'`, which on
an already-`implementing` task resolves to the status-no-op branch and performs only the
union-merge. Phase 6 uses exactly that, then commits the corrections.

Both corrections are phrased to stay accurate under either landing order relative to sibling
778: each states that **emission is wired on the plan side** and that **no orchestrator script
acts on a landed verdict yet** (which remains true after both tasks), rather than asserting
anything about whether the research side is wired. `state-management-schema.md:609`'s own claim
("no orchestrator script acts on the landed value yet") stays true and is deliberately left
alone — it is not a third correction site.

Rejected alternative: defer both to a follow-up task. Rejected because it knowingly ships a
contract document whose first paragraph contradicts the behavior the same commit introduces,
and because the correction is one sentence in each file.

**D3. The tier vocabulary goes inline in `plan-format.md`, compactly — not into a new
`context/standards/plan-tier-sizing.md`.** The research report flagged this as a judgment call
on size grounds (`plan-format.md` is 1547 lines). Live measurement sharpens it into a real gate
collision and then resolves it the other way:

- `validate-context-budgets.sh` reports **10 violations** at the starting commit, among them
  `planner-agent` at **34344 tokens against a 15000 cap (OVER:19344)**. `plan-format.md` is
  declared in that agent's eager `load_when.agents` set, so growing it does worsen that row's
  magnitude.
- But a new standards file carrying empty `load_when` arrays lands as a **dead entry**, and the
  dead-entry check is a discrete violation count (currently 4 such entries): it would take the
  total from 10 to 11. A new file with `load_when.agents: ["planner-agent"]` instead adds its
  lines to the same budget row inlining would, plus a file.
- Cheapest option by violation count is therefore inline. **Ruling: inline, with the added
  content capped at ~50 lines** — the field spelling, the required-sections-by-tier table, the
  default rule, the size target, the naming-collision note against the per-phase
  `**Verification Tier**:` vocabulary, and pointers. The verdict-to-tier mapping and the
  light-tier measurement clarification go where they are actually executed (the agent prompt and
  the enforcement checklist), not restated a second time in the format document.

**D4. Only `light_plan` maps to the light tier.** `light_plan` -> `light`; every other stored
verdict value, and an absent or `null` `route_verdict`, maps to `phased`. Rejected alternative:
also mapping `implement_direct` -> `light`. Rejected because if research concluded
"implement directly" and a plan round was dispatched anyway, the dispatch overrode the verdict,
and the conservative reading of an override is the stricter tier. The absent case is the live
default today (this task's own `route_verdict` is `null`) and must be the backward-compatible
one.

**D5. Per-phase `**Files to modify**:` and `**Verification Tier**:` stay required under both
tiers.** `plan-file-scope-harvest.sh` reads only the former, so a phase omitting it is invisible
to the admission-overlap gate regardless of how short the plan is; the latter governs in-phase
strictness, which is also independent of plan length. Neither becomes tier-conditional.

**D6. The plan artifact does not gain a required verdict section.** The plan-round verdict
obligation is a *return-contract* obligation (`.return-meta.json` and
`.orchestrator-handoff.json`), not an artifact-content one. Adding a required `## Plan Verdict`
section to `PLAN_SECTIONS` would retroactively fail every existing plan. `plan-format.md` gets a
cross-reference only.

**D7. The `**Tier Justification**:` selector run stays required under both tiers.** The
light-tier "no baseline measurement" rule removes plan-time *gate and suite execution*, not the
selector call: `suite_selection_select` costs roughly what a `grep` costs (no build, no test
execution, no filesystem mutation), and `plan-format.md`'s own enforcement subsection says so.
Exempting light-tier plans from it would re-open precisely the fabricated-selector-output defect
that check exists to close.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 4, 5 | 1 (phase 3); 1, 2 (phases 4, 5) |
| 3 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phase 2 is independent of the tier work
entirely (it fixes the validator's phase derivation), which is why it sits in Wave 1 alongside
the format standard rather than behind it.

**Measured baseline for every phase below** (starting commit
`c01ccafac2f5ebaefde3d578143526ed18093ebe`):

- All **28** suites the selector returns across this plan's phases pass, measured in three
  narrowed runs: the 18-suite union over the seven declared `file_scope` paths
  (`18 passed, 0 failed (0 expected, 0 NEW), 0 skipped`); `test-lint-agent-contracts.sh` and
  `test-route-verdict-vocabulary.sh` (`2 passed, 0 failed`); and the eight additional suites the
  `index-entries.json` path pulls in — `test-context-reachability.sh`,
  `test-deploy-orphans.sh`, `test-engine-written-state-paths-lib.sh`,
  `test-generate-context-line-counts.sh`, `test-index-entries-schema.sh`,
  `test-install-uninstall-extension.sh`, `test-manifest-scripts-sync.sh`,
  `test-roadmap-command-registration.sh` (`8 passed, 0 failed`). Absolute per-phase suite
  assertions are therefore permissible throughout; none needs baseline-relative phrasing.
- `generate-context-line-counts.sh` (check mode): `605 entries checked, 605 exact, 0 numeric
  mismatch, 0 null, 0 missing source — CHECK PASSED`.
- `validate-context-budgets.sh`: **FAIL, 10 violations** — 8 agent-budget `OVER` rows (including
  `planner-agent` 34344/15000), 1 double-loading redundancy
  (`standards/source-store-deploy-boundary-narrative.md`), and the dead-entry group (4 entries,
  counted as 1 violation class). This gate's scope exceeds every phase's edit scope and it is
  **not green at the starting commit**, so every criterion naming it below is phrased
  baseline-relative against these figures, never as an absolute clean pass.

---

### Phase 1: Plan-Tier Vocabulary in the Format Standard [COMPLETED]

**Goal**: `plan-format.md` and `rules/plan-format-enforcement.md` define the `**Plan Tier**:`
field, the required-sections-by-tier split, the light-tier size target, and the light-tier
measurement rule — so the validator in Phase 3 has a fixed field spelling and section list to
implement against.

**Tasks**:

- [x] Re-read `context/formats/plan-format.md` and `rules/plan-format-enforcement.md`
      immediately before editing (a sibling may have changed either; see the Territory block). *(completed)*
- [x] Add a compact `## Plan Tiers` section to `context/formats/plan-format.md`, positioned
      after `## Plan Metadata Schema` and before `## Structure` (it governs which `## Structure`
      items are required). Content, capped at ~50 added lines total:
      - The field: `- **Plan Tier**: light` or `- **Plan Tier**: phased`, an **optional**
        plan-level metadata field. Absent means `phased`. Both `**Plan Tier**:` and
        `**Plan Tier:**` punctuation forms are accepted, matching the convention
        `rules/plan-format-enforcement.md` already states for the per-phase fields.
      - A required-sections-by-tier table: `phased` requires all seven of today's sections
        (`Overview`, `Goals & Non-Goals`, `Risks & Mitigations`, `Implementation Phases`,
        `Testing & Validation`, `Artifacts & Outputs`, `Rollback/Contingency`); `light` requires
        only `Overview`, `Implementation Phases`, `Testing & Validation`. State that the four
        light-optional sections are permitted, not discouraged, in a light plan.
      - Per `## Decisions` D5: per-phase `**Files to modify**:` and `**Verification Tier**:` are
        required under **both** tiers, with the harvest-criticality reason named in one clause.
      - The `Dependency Analysis` wave table: expected for `phased`; may be a single-row table
        or omitted outright for a genuinely single-phase `light` plan. Note that it is not
        validator-enforced under either tier (it is not a `PLAN_SECTIONS` member today).
      - Size target: a `light` plan targets <= ~10KB. State the enforcement level inline
        (WARN in default mode, `--strict` promotes) and the promotion criterion: promote to
        error once a default-mode sweep of every non-terminal, plan-linked task under `specs/`
        shows zero `light` plans newly warning. Record that this criterion is for a future task
        to execute, matching the existing `### Enforcement level (Tier Justification
        measurement)` subsection's own shape.
      - A light-tier measurement rule stated as a **cross-reference**, not a parallel mechanism:
        a `light` plan does not measure gate or suite baselines at plan time and does not
        re-verify its research report's findings; it states counts, file lists, and scope
        estimates as `**Scope Hypothesis**:` lines per the existing `### Counts-are-hypotheses
        obligation`, and the implementer measures at HEAD. Name the one carve-out from D7
        explicitly: the `**Tier Justification**:` selector call is still required under both
        tiers, because it costs a `grep` rather than a gate run.
      - A naming-collision note: `**Plan Tier**:` is plan-level and orthogonal to the per-phase
        `**Verification Tier**:` vocabulary (`prose` < `local` < `interface` < `full`) defined
        under `## Verification Tiers`. State that the two do not collide at
        `validate-artifact.sh`'s literal-match level and that the distinct spelling exists for
        human readability, so a future editor does not "simplify" it to a bare `**Tier**:`.
      - A one-line pointer, per D6, that the plan-round route verdict is a return-contract
        obligation on `.return-meta.json`/`.orchestrator-handoff.json` (see
        `context/contracts/route-verdict.md`), not a required section of the plan artifact.
- [x] Add `- **Plan Tier**: {light|phased}` to `## Example Metadata Block` and to the
      `## Example Skeleton` section's metadata block. *(completed)*
- [x] Add the matching checklist items to `rules/plan-format-enforcement.md`: the optional
      `**Plan Tier**` field with its `phased` default and the accepted punctuation forms; the
      tier-conditional required-sections split; the light-tier size target; and a
      **Current enforcement level** paragraph stating WARN-in-default / `--strict`-enforces for
      both new checks, in the same shape the file's existing enforcement-level paragraphs use. *(completed)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to repair
      `index-entries.json`'s `line_count` for `formats/plan-format.md`. This invokes the
      **deployed** copy deliberately: the regenerator's own `deploy-root-guard.sh` refuses to run
      from the source store, and its write target is the source-store `index-entries.json`, so
      this is a source-store write made through a deployed tool, not a deployed-tree edit. *(completed: used --only agent-system/extensions/core/context/formats/plan-format.md narrowing, per dispatch directive 4)*
- [x] Commit this phase's files by explicit file list. *(completed)*

**Timing**: 1.25 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's three declared paths returns
exactly `test-context-reachability.sh`, `test-deploy-orphans.sh`,
`test-engine-written-state-paths-lib.sh`, `test-generate-context-line-counts.sh`,
`test-index-entries-schema.sh`, `test-install-uninstall-extension.sh`,
`test-lean-challenge-snapshot.sh`, `test-manifest-scripts-sync.sh`,
`test-orchestrate-build-dispatch.sh`, `test-phase-heading-patterns.sh`,
`test-plan-file-scope-harvest.sh`, `test-resume-scan-nonconformance.sh`,
`test-roadmap-command-registration.sh` and `test-validate-artifact.sh` — a prose-only standards
edit plus a regenerated `index-entries.json`, whose mechanical consumers (`validate-artifact.sh`'s
section arrays and the index-entry schema/line-count surface) are covered by that set, with no
cross-cutting surface a `full` sweep would reach that these fourteen do not.

**Scope Hypothesis**: the new `## Plan Tiers` section fits in ~50 added lines to a 1547-line
`plan-format.md`, and the enforcement-rule additions in ~20 lines to an 85-line
`plan-format-enforcement.md`. Confirm at implementation time with `wc -l` before and after; if
the section cannot be written within ~50 lines without dropping a required element from the task
list above, move the overflow to the agent prompt (Phase 4) or the enforcement checklist rather
than growing the eager-loaded format document further, and record the deviation — the ~50-line
cap is the mitigation for D3's measured budget overage, not a stylistic preference.

**Files to modify**:
- `agent-system/extensions/core/context/formats/plan-format.md` - new `## Plan Tiers` section; `**Plan Tier**` added to both example metadata blocks
- `agent-system/extensions/core/rules/plan-format-enforcement.md` - `**Plan Tier**` checklist items, tier-conditional required-sections split, size target, enforcement-level paragraph
- `agent-system/extensions/core/index-entries.json` - `line_count` for `formats/plan-format.md`, regenerated (coupled generated surface; declared per plan-format.md's coupled-generated-surface obligation)

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-snapshot.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-dispatch.sh,test-phase-heading-patterns.sh,test-plan-file-scope-harvest.sh,test-resume-scan-nonconformance.sh,test-roadmap-command-registration.sh,test-validate-artifact.sh --quiet` exits 0 with `14 passed, 0 failed` (absolute; all fourteen measured green at the starting commit — the six format/plan suites plus the eight the regenerated `index-entries.json` path pulls in). `CORE_TEST_SUBJECT_MODE=source-store` is the declared true-read mechanism — without it `common_test_resolve_subject` resolves the stale deployed copy.
- `bash .claude/scripts/generate-context-line-counts.sh` (check mode, no `--write`) reports `0 numeric mismatch, 0 null, 0 missing source` and `CHECK PASSED` (absolute; measured `605/605 exact` at the starting commit).
- `bash .claude/scripts/validate-artifact.sh specs/779_planner_tiers_and_plan_verdict/plans/01_planner-tiers-plan-verdict.md plan` still exits 0 — this plan declares `**Plan Tier**: phased`, and the field must remain inert until Phase 3 teaches the validator about it.
- `bash .claude/scripts/validate-context-budgets.sh` reports **no more than 10 violations and no new violation class** relative to the recorded baseline (8 agent-budget `OVER` rows, 1 double-loading redundancy, 1 dead-entry class). Baseline-relative per `plan-format.md`'s "Baseline-relative criteria for a gate that is not green at the starting commit": this gate is measured FAIL/10-violations at `c01ccafac` and its scope far exceeds this phase's edit scope. `planner-agent`'s row growing in magnitude is expected and is not a new violation; a **new** `OVER` row for any other agent, or an 11th violation, is a real regression.

---

### Phase 2: Accept a Reviser-Round Verdict in `validate-return-meta.sh` [COMPLETED]

**Goal**: Check 7 stops hard-rejecting a plan-round `next` emitted by `reviser-agent`, whose
documented `delegation_path[1]` is the literal `"revise"` — making `reviser-agent`'s half of the
task's DONE WHEN bar mechanically satisfiable without touching the load-bearing `"revise"`
string anywhere else.

**Tasks**:

- [x] Re-read `scripts/validate-return-meta.sh` and `scripts/tests/test-validate-return-meta.sh`
      immediately before editing. *(completed: found Check 8 already landed by task 778 as a
      separate, independent check appended after Check 7 — unaffected by this fix; test file is
      69 cases at baseline, not 63)*
- [x] In Check 7, split the phase derivation into a raw read and a normalized value: keep
      `dispatch_phase_raw=$(jq -r '.metadata.delegation_path[1] // ""' "$META_FILE")`, then set
      `dispatch_phase` to `plan` when the raw value is exactly `revise`, and to the raw value
      otherwise. Leave the `is_route_verdict_value_for_phase "$dispatch_phase" "$next_verdict"`
      call unchanged — the wrong-set rule must still be enforced, now under the normalized phase. *(completed)*
- [x] Update the rejection message so it names the **raw** value and states the three accepted
      values (`research`, `plan`, `revise`), rather than the current two-value text. *(completed)*
- [x] Update the `log_pass` line so it reports the normalized phase, and the preceding block
      comment, which currently documents `metadata.delegation_path[1]` as the phase signal
      without the normalization. Name the precedent in that comment:
      `update-task-status.sh`'s `ROUTE_VERDICT_PHASE` derivation and `command-gate-out.sh`'s own
      `revise -> plan` *target_status* mapping already treat a revise round as a plan round, so
      this normalization aligns Check 7 with two existing consumers rather than inventing a
      third convention. *(completed: log_pass already referenced the normalized variable
      $dispatch_phase, so only the block comment needed the new paragraph)*
- [x] Add fixture cases to `scripts/tests/test-validate-return-meta.sh`, adjacent to the
      existing cases 23-41 `next` block: each of the six plan-set values accepted under
      `delegation_path: ["orchestrator", "revise"]` (including `hold_until` with a well-formed
      condition, following the existing separate-case convention for that value); and at least
      one research-set value (`light_plan`) still **rejected** under that same path, proving the
      normalization did not disable the wrong-set rule. *(completed: 7 new assert_exit cases
      41a-41g plus 1 assert_output_contains; suite rose from 69 to 77 passing, 0 failed)*
- [x] Commit this phase's files by explicit file list. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's two declared paths returns
exactly `test-git-commit-phase.sh`, `test-orchestrate-build-dispatch.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-return-meta-status-vocabulary.sh`,
`test-validate-handoff.sh` and `test-validate-return-meta.sh` — the change is one phase-string
normalization inside a single check of one validator, and that set covers both the validator
itself and every sibling consumer of the same return-meta surface.

**Scope Hypothesis**: the normalization is a 2-3 line insertion plus two message-string edits in
`validate-return-meta.sh`, and ~7 new `assert_exit` fixture cases. Confirm by reading the
surrounding block at implementation time; if the change needs more than a local edit to Check 7,
stop and report rather than refactoring the check.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-return-meta.sh` - Check 7 phase derivation normalizes `revise` to `plan`; rejection and pass messages updated; block comment records the two existing precedents
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` - revise-phase acceptance cases for all six plan-set values plus a wrong-set rejection case under the same path

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-git-commit-phase.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-return-meta-status-vocabulary.sh,test-validate-handoff.sh,test-validate-return-meta.sh --quiet` exits 0 with `6 passed, 0 failed` (absolute; all six measured green at the starting commit).
- The new fixture cases are present and asserted: the suite's own pass count for `test-validate-return-meta.sh` rises by the number of cases added, and no pre-existing case changes verdict.
- A hand-run negative check: a `.return-meta.json` carrying `delegation_path: ["orchestrator", "revise"]` and `next.verdict: "light_plan"` is still rejected with the wrong-set message, confirming normalization did not widen the accepted set.

---

### Phase 3: Tier-Keyed Required Sections and Light-Tier Size Gate in `validate-artifact.sh` [COMPLETED]

**Goal**: `validate-artifact.sh` reads `**Plan Tier**:` and validates both tiers, with
byte-identical behavior for a `phased` or tier-absent plan.

**Tasks**:

- [x] Re-read `scripts/validate-artifact.sh` and `scripts/tests/test-validate-artifact.sh`
      immediately before editing. *(completed)*
- [x] Add `PLAN_SECTIONS_LIGHT=("Overview" "Implementation Phases" "Testing & Validation")`
      beside the existing arrays. **Leave `PLAN_SECTIONS` untouched** as the phased set, so no
      other reader of that name changes meaning, and add a block comment explaining the
      two-array split and the default-to-phased rule in the same voice as the existing
      `PLAN_METADATA` / `PLAN_SECTIONS_OPTIONAL` comments. *(completed)*
- [x] In the `plan)` arm of the type-dispatch `case`, detect the tier before selecting
      `required_sections`. Accept both punctuation forms with a single `grep -oE` over
      `\*\*Plan Tier\*\*:[[:space:]]*[A-Za-z]+|\*\*Plan Tier:\*\*[[:space:]]*[A-Za-z]+`,
      mirroring the per-phase `**Verification Tier**` extraction's grammar verbatim rather than
      inventing a third one. Selection: `light` -> `PLAN_SECTIONS_LIGHT`; empty/absent ->
      `PLAN_SECTIONS`; any other value -> `log_warn` naming the unrecognized value, then
      `PLAN_SECTIONS` (fail-safe toward the stricter set, per the Risks table). *(completed)*
- [x] Add the light-tier size check, gated on the resolved tier being `light`: `wc -c` on the
      artifact, `log_warn` when it exceeds 10240 bytes, naming both the measured size and the
      target. Place it with the other plan-specific checks so it inherits the existing
      `total_issues = errors + warnings` strictness branch without new logic. *(completed)*
- [x] Confirm the `--fix` auto-repair path is unaffected: it is driven by `metadata_fields`, and
      `**Plan Tier**` is deliberately not a `PLAN_METADATA` member, so `--fix` must never insert
      a `- **Plan Tier**: TBD` placeholder. Verify by reading the anchor-search construction,
      which builds its alternation from `metadata_fields` itself. *(completed: confirmed by
      reading; PLAN_METADATA unchanged, field_alt built only from it)*
- [x] Extend `scripts/tests/test-validate-artifact.sh`. Add a `tier_line` parameter to
      `make_plan_fixture` following the existing optional-trailing-parameter convention (an
      unset value must leave every current call site byte-identical in behavior), or add a
      sibling builder if threading the parameter would disturb the existing callers. Cases:
      - a `light` fixture omitting all four light-optional sections exits 0 with no error;
      - the same fixture with `**Plan Tier:**` punctuation behaves identically;
      - a tier-absent fixture omitting those sections still errors on each missing section
        (the backward-compatibility assertion);
      - an explicit `phased` fixture behaves identically to the tier-absent one;
      - an unrecognized value (e.g. `- **Plan Tier**: lite`) warns and is validated against the
        phased set — i.e. still errors on the omitted sections;
      - a `light` fixture padded past 10240 bytes warns, exits 0 in default mode, and exits
        non-zero under `--strict`;
      - a `light` fixture under 10240 bytes emits no size warning;
      - a `light` fixture still errors when a phase omits `**Files to modify**:`, and still
        warns when a phase omits `**Verification Tier**:` (the D5 assertion that neither became
        tier-conditional). *(completed: added a sibling builder, make_tiered_plan_fixture, since
        the light-tier cases need to OMIT sections make_plan_fixture bakes in unconditionally;
        all 8 enumerated cases plus 2 extra sub-assertions added, suite rose to 202 passed, 0
        failed)*
- [x] Commit this phase's files by explicit file list. *(completed)*

**Timing**: 1.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's two declared paths returns
exactly `test-gate-out-derived-staleness.sh`, `test-gate-out-repair-reporting.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-run-all-selection.sh`,
`test-specs-artifact-corpus.sh`, `test-suite-selection-dual-copy.sh` and
`test-validate-artifact.sh` — that set covers the validator, its own suite, and every gate-out
consumer that invokes it, and the change adds no cross-cutting surface beyond them.

**Scope Hypothesis**: one new array, one tier-detection block in the `plan)` arm, one size
check, and ~8 new fixture cases. The claim that `--fix` needs no change rests on
`metadata_fields` driving its anchor alternation; confirm that by reading the `--fix` block
at implementation time rather than assuming it, and if `**Plan Tier**` does leak into the
auto-fix path, fix it in this phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/scripts/validate-artifact.sh` - `PLAN_SECTIONS_LIGHT` array, tier detection and section-array selection in the `plan)` arm, light-tier `wc -c` WARN check
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` - tier-aware fixture builder and the eight cases enumerated above

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-orchestrate-cycle-postflight.sh,test-run-all-selection.sh,test-specs-artifact-corpus.sh,test-suite-selection-dual-copy.sh,test-validate-artifact.sh --quiet` exits 0 with `7 passed, 0 failed` (absolute; all seven measured green at the starting commit).
- Backward compatibility, asserted directly rather than inferred: `bash agent-system/extensions/core/scripts/validate-artifact.sh specs/779_planner_tiers_and_plan_verdict/plans/01_planner-tiers-plan-verdict.md plan` exits 0, and so does the same invocation against at least two other existing plans under `specs/` that carry no `**Plan Tier**` field at all.
- The DONE WHEN size bar, demonstrated rather than asserted: a purpose-built light-tier fixture plan (three required sections, one phase with `**Files to modify**:` and `**Verification Tier**:`) validates clean under the source-store validator **and** measures under 10240 bytes via `wc -c`. Record both numbers in the phase's commit message.

---

### Phase 4: `planner-agent` Reads the Verdict, Sizes the Plan, and Emits `next` [COMPLETED]

**Goal**: `planner-agent.md` reads the task's stored `route_verdict`, selects and declares a
`**Plan Tier**`, and ends every plan round with a `next` route verdict on both its
`.return-meta.json` and its `.orchestrator-handoff.json`.

**Tasks**:

- [x] Re-read `agents/planner-agent.md` immediately before editing. *(completed)*
- [x] Add a new Stage 1.6 ("Read the Stored Research Verdict and Select the Plan Tier"),
      positioned after Stage 1.5's `--fast` assessment and before Stage 2, stating:
      - the read:
        `jq -r '.active_projects[] | select(.project_number==<N>) | .route_verdict.verdict // "absent"' specs/state.json`,
        using the task number already present in the delegation context;
      - why `specs/state.json` and not the research round's `.return-meta.json`: the latter is
        overwritten dispatch-to-dispatch and is not guaranteed to survive to the plan round,
        which is exactly why `route-verdict.md` makes the state entry the durable record;
      - the D4 mapping: `light_plan` -> `**Plan Tier**: light`; every other value, and an
        absent or `null` verdict, -> `**Plan Tier**: phased`;
      - that an absent verdict is the normal case today, not an error — no research-side
        producer is wired yet — so the fallback is the common path and must never warn or block. *(completed: phrased as a fully-supported ordinary case rather than asserting producer
        wiring state, since this task's own re-measurement showed task 778 has since landed
        research-side emission broadly even though this task's own route_verdict stays null)*
- [x] Add `- **Plan Tier**: {light|phased}` to the Stage 5 plan skeleton's metadata block. *(completed)*
- [x] Add a light-tier authoring instruction to Stage 4: a `light` plan carries phases, file
      targets, and acceptance checks only; it does not measure gate or suite baselines at plan
      time and does not re-verify the research report's findings, stating counts and scope as
      `**Scope Hypothesis**:` lines for the implementer to measure at HEAD. State the D7
      carve-out explicitly in the same breath: the `**Tier Justification**:` selector call
      survives into the light tier. Cross-reference `plan-format.md`'s `## Plan Tiers` section
      rather than restating the table. *(completed: item 15)*
- [x] Add `next` to Stage 6b's return shape: a top-level `{verdict, rationale, evidence[],
      condition?}` sibling of `artifacts` and `dispatch_seq`. State that it is **required** on
      every plan-round return (this is the task's DONE WHEN bar), that `verdict` comes from the
      six-member plan-round set, that `rationale` is one non-empty line, that `evidence` must be
      present as an array and may be empty, and that `condition` is present when and only when
      `verdict` is `hold_until`. Point at `context/contracts/route-verdict.md` for the sets
      rather than copying either enum into the prompt. *(completed)*
- [x] Add two worked examples, in the spirit of Stage 6c's existing complete-JSON convention
      rather than prose-only: the ordinary `implement` case, and the conditional `hold_until`
      case with a well-formed `condition` object. *(completed: both validated as live fixtures
      against validate-return-meta.sh)*
- [x] Add `next` to Stage 6c's `needs_research` shape, with `verdict: "research"`. Note that the
      pairing is intended, not a mismatch: `needs_research` (the informal status) and
      `next.verdict: "research"` (the formal route verdict) describe the same event, and
      `update-task-status.sh`'s own phase derivation already maps `target_status in {plan,
      needs_research}` to phase `plan`. *(completed)*
- [x] Add `next` to the `.orchestrator-handoff.json` section, noting that `validate-handoff.sh`
      Check 3c shape-validates it against the handoff's own top-level `.phase` field, and that
      the same payload goes in both files. *(completed)*
- [x] Add the `next` obligation to the `## Critical Requirements` **MUST DO** list, and a
      **MUST NOT** entry against emitting a research-set value from a plan round (the wrong-set
      rule). *(completed: MUST DO item 10, MUST NOT item 15)*
- [x] Commit this phase's file by explicit file list. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's one declared path returns
exactly `test-plan-file-scope-harvest.sh` — a single-file agent-prompt edit with no script or
schema change, whose mechanical surface that suite covers and for which no cheaper tier exists.

**Scope Hypothesis**: one new stage, four stage-local additions, two worked JSON examples, and
two `## Critical Requirements` entries on a 723-line file. The selector's narrow output for this
path is itself a measured anomaly, not an assumption — see the Verification block.

**Files to modify**:
- `agent-system/extensions/core/agents/planner-agent.md` - new Stage 1.6; Stage 4 light-tier instruction; `**Plan Tier**` in the Stage 5 skeleton; `next` in Stage 6b, Stage 6c and the handoff section; two worked `next` examples; `## Critical Requirements` entries

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-plan-file-scope-harvest.sh --quiet` exits 0 (absolute; measured green at the starting commit).
- **Named in addition to the selector's output, deliberately**: `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh --quiet` exits 0 with `1 passed, 0 failed` (absolute; measured green at the starting commit). `lint-agent-contracts.sh`'s Check C in-scope list names `core/agents/planner-agent.md` explicitly, but `suite_selection_select` does **not** return that suite for this path — measured, and recorded in this task's `issues.jsonl`. Do not drop this invocation on the grounds that the selector omitted it.
- `bash .claude/scripts/validate-return-meta.sh` accepts a hand-built fixture matching each of the two new worked examples byte-for-byte, under `delegation_path: ["orchestrator", "plan", "planner-agent"]`. This is the check that the examples shipped in the prompt are actually valid, not merely plausible.

---

### Phase 5: `reviser-agent` Emits `next` and Preserves the Plan Tier [COMPLETED]

**Goal**: `reviser-agent.md` ends every plan-revision round with a `next` route verdict, and a
revision preserves the revised plan's tier unless the stored verdict says otherwise.

**Tasks**:

- [x] Re-read `agents/reviser-agent.md` immediately before editing. *(completed)*
- [x] Add `next` to Stage 6's **For Plan Revision** shape, with the same field contract and the
      same pointer to `context/contracts/route-verdict.md` that Phase 4 establishes for
      `planner-agent`. Include one worked example (the `revise` case is the natural one for
      this agent). *(completed: worked example validated as a live fixture against
      validate-return-meta.sh)*
- [x] Add `next` to Stage 6's **For Description Update** shape. Rule explicitly in the prompt
      which verdict that mode carries and why: the mode runs because no plan exists to revise,
      so the round's honest verdict is `research` (the task needs a research round before a plan
      can be written), not `implement`. State it as a rule, not a suggestion, so the two Stage 6
      shapes are not left to a judgment call at return time. *(completed)*
- [x] Add `next` to the `.orchestrator-handoff.json` section, within the existing
      two-call-path framing that section already carries: the `aux_dispatch[]` row runs with
      `orchestrator_mode: false` and writes no handoff at all, so the handoff-side `next`
      obligation applies only on the `dispatch[]` `plan`-phase path. *(completed)*
- [x] Record, in the Stage 6 prose, that `validate-return-meta.sh` Check 7 accepts this agent's
      documented `delegation_path[1]` value `"revise"` as a plan-round phase (Phase 2's fix),
      and that the `"revise"` literal itself must not be changed — it is independently
      load-bearing in `command-gate-in.sh`, `command-gate-out.sh`, `skill-base.sh` and
      `skills/skill-reviser/SKILL.md`. State this as a MUST NOT, so a future editor does not
      "align" the string and break four consumers. *(completed)*
- [x] Add a Stage 5a instruction: a revised plan carries forward the revised plan's own
      `**Plan Tier**` value unless the task's stored `route_verdict` maps to a different tier
      under the D4 mapping, in which case the revision adopts the mapped tier and says so in its
      own Overview. An absent tier on the plan being revised means `phased`. *(completed: added
      as Stage 5a step 8, inside the existing numbered list, not a disconnected new heading)*
- [x] Commit this phase's file by explicit file list. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `suite_selection_select` over this phase's one declared path returns
exactly `test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh` and
`test-orchestrate-cycle-plan.sh` — a single-file agent-prompt edit whose only mechanical
consumers are the two dispatch builders and the cycle-plan admission rule that routes to this
agent, all three in that set.

**Scope Hypothesis**: two Stage 6 shape additions, one worked example, one handoff addition, one
MUST NOT, and one Stage 5a instruction on a 287-line file.

**Files to modify**:
- `agent-system/extensions/core/agents/reviser-agent.md` - `next` in both Stage 6 shapes and in the handoff section; one worked example; the `"revise"`-literal MUST NOT; Stage 5a tier-preservation instruction

**Verification**:
- `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-plan.sh --quiet` exits 0 with `3 passed, 0 failed` (absolute; all three measured green at the starting commit).
- **Named in addition to the selector's output**, for the same measured reason as Phase 4 (`lint-agent-contracts.sh`'s Check C in-scope list names `core/agents/reviser-agent.md`): `CORE_TEST_SUBJECT_MODE=source-store timeout 590 bash .claude/scripts/tests/run-all.sh --only test-lint-agent-contracts.sh --quiet` exits 0.
- `bash .claude/scripts/validate-return-meta.sh` accepts a hand-built fixture matching the new worked example under `delegation_path: ["orchestrator", "revise", "reviser-agent"]` — the end-to-end proof that Phase 2's fix and this phase's contract agree. Before Phase 2 this same fixture is rejected; assert both directions if the phases are run in sequence.

---

### Phase 6: Reconcile the Falsified Claims, Redeploy, and Discharge the Gate Set [COMPLETED WITH EXCLUSIONS]

**Goal**: the two out-of-scope documents that assert no agent emits a route verdict are
corrected behind a sanctioned `file_scope` widening; the source store is published to the
deployed tree; and the complete gate set is discharged.

**Tasks**:

- [x] Widen this task's declared `file_scope` through the sanctioned mid-dispatch path, so the
      two corrections can be committed at all (`git-commit-scoped.sh`'s containment guard reads
      the currently-declared scope and would otherwise veto them):
      `bash .claude/scripts/update-task-status.sh preflight 779 implement "$session_id" --file-scope-add='["agent-system/extensions/core/context/contracts/route-verdict.md","agent-system/extensions/core/context/formats/return-metadata-file.md"]'`.
      On an already-`implementing` task this resolves to the status-no-op branch and performs
      only the union-merge — no status, `last_updated`, plan-file, or gate side effects. *(deviation: this task's own premise was stale by the time it reached implementation —
      re-checking `specs/state.json` showed `file_scope` already carries BOTH files, added by
      `plan-file-scope-harvest.sh` at this plan's own creation-time postflight (commit
      `508c6459a`, which harvested every phase's declared `Files to modify` block across the
      whole plan, Phase 6 included, not only the 7 files the plan's own D2 prose believed were
      scoped). The mid-dispatch widening call is therefore a no-op here and was skipped as
      unnecessary rather than run for ceremony; verified via
      `jq '.active_projects[]|select(.project_number==779)|.file_scope'` before editing.)*
- [x] Re-read both files immediately before editing. *(completed; also re-ran the Scope
      Hypothesis's own grep — still exactly 2 hits in 2 files, unchanged from the plan's
      recorded count)*
- [x] Correct `context/contracts/route-verdict.md`'s opening paragraph: replace the "No agent
      emits a route verdict yet and no orchestrator script acts on one" clause with a statement
      that plan-round emission is wired (`planner-agent`, `reviser-agent`) and that no
      orchestrator script acts on a landed verdict yet. Phrase it to assert nothing about the
      research side, so it stays accurate whichever of 778/779 lands first (D2). *(completed)*
- [x] Correct `context/formats/return-metadata-file.md`'s `### next (optional)` **Producer**
      paragraph the same way: name `planner-agent` and `reviser-agent` as live producers, and
      keep the "no orchestrator script acts on the landed value yet" statement, which remains
      true. Also widen the **Include if** clause to cover a revise round, matching Phase 2's
      normalization. *(completed)*
- [x] Leave `context/reference/state-management-schema.md:609` alone and record why in the
      commit message: its claim is about the *consumer* side and stays true after this task.
      It is deliberately not a third correction site. *(completed: confirmed unchanged, left
      alone)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to repair
      `index-entries.json`'s `line_count` for `contracts/route-verdict.md` and
      `formats/return-metadata-file.md`. *(completed, narrowed via --only per dispatch
      directive 4)*
- [x] Redeploy the source store: `bash .claude/scripts/deploy-headless.sh`. This is the phase's
      whole-tree-regeneration step and the reason this phase declares `` `__WHOLE_TREE__` ``.
      It is also the discharge point for every pre-redeploy step in Phases 1-5 that read its own
      edits through `CORE_TEST_SUBJECT_MODE=source-store`: from here on, the deployed tree and
      the source store agree, and the ordinary `deploy-tree-first` resolution is a true read
      again. *(completed: first attempt caught a self-caused doc-lint FAIL from the
      "migration_marker.sql" worked-example path tripping check-extension-docs.sh's .sh/.sql
      script-reference scan; fixed in planner-agent.md and re-deployed clean on that front — see
      Reasoned Exclusions below for the one remaining, pre-existing finding)*
- [x] Confirm the deployed tree actually carries the changes: `grep` for `**Plan Tier**` in
      `.claude/context/formats/plan-format.md` and for `next` in
      `.claude/agents/planner-agent.md`, and confirm the deploy's own line_count auto-repair
      line reports `0 entry/entries corrected` (it should, because the previous task already
      repaired them). *(completed: 5 Plan Tier matches, 16 next matches, 0 entries corrected)*
- [x] Commit this phase's files by explicit file list. *(completed)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Phase 6's "`deploy-headless.sh` exits 0" verification sub-criterion | `deploy-headless.sh`'s embedded `verify-deploy.sh` fast-gate step (Gate 20, "orchestrator context budget lock" / `measure-eager-context.sh`) reports an eager-load-total overage (75398 B vs. a 72700 B baseline) that is pre-existing, dated before this task's own starting commit, and touches none of this task's `file_scope` files -- not introduced by this phase. The deploy itself still landed (`RESULT=landed_verify_red`; files on disk match the source store; `line_count auto-repair: 0 entry/entries corrected`). | `grep -n "\[FAIL\]"` on the second (post-fix) `deploy-headless.sh` run shows exactly one remaining failure: `eager-load total (75398 B) exceeds recorded baseline (72700 B)`. Task 780's own summary (`specs/780_orchestrator_route_policy/summaries/01_orchestrator-route-policy-summary.md`, Follow-ups) already documents this identical overage as pre-existing and "tracked separately... neither is this task's own scope," dated before this task's dispatch began. `git log --oneline -3` on each of the 9 files `measure-eager-context.sh` counts as eager (the `rules/*.md` set) plus `CLAUDE.md`, `commands/orchestrate.md`, and `skills/skill-orchestrate/SKILL.md` shows no commit from this task or either immediately-prior sibling (778, 780) touching any of them -- confirming this task's own edits contribute nothing to the overage. Recorded non-fatally via `issue-record.sh` (class "gate collision") in this task's own `issues.jsonl`. |

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Scope Hypothesis**: exactly two correction sites, in two files, each one sentence or clause.
The enumeration comes from
`grep -rn "No agent emits\|No agent is wired to emit\|emits a route verdict yet"` across the
source store, which returned three hits in two files — two in `return-metadata-file.md:796-797`
(one sentence spanning two lines) and one in `route-verdict.md:5`. Re-run that grep at
implementation time before editing: a sibling task may have added or already corrected a site,
and the count is a hypothesis, not a fact.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/route-verdict.md` - opening paragraph's no-producer claim corrected (requires the widening above)
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - `### next (optional)` Producer paragraph corrected; Include-if clause widened to a revise round (requires the widening above)
- `agent-system/extensions/core/index-entries.json` - `line_count` for both corrected files, regenerated
- `` `__WHOLE_TREE__` `` - this phase runs `deploy-headless.sh`, regenerating the entire deployed `.claude/**` tree

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` exits 0, and its `line_count auto-repair` line reports `0 entry/entries corrected` (the in-phase regeneration already ran).
- `bash .claude/scripts/generate-context-line-counts.sh` (check mode) reports `0 numeric mismatch, 0 null, 0 missing source` and `CHECK PASSED` (absolute; measured `605/605 exact` at the starting commit).
- **Scoped touched-path check** over the full 28-suite union of this plan's per-phase selector outputs — run it after the redeploy, so plain `deploy-tree-first` resolution is already a true read; `CORE_TEST_SUBJECT_MODE=source-store` is harmless but no longer needed here: `timeout 590 bash .claude/scripts/tests/run-all.sh --only test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate-out-derived-staleness.sh,test-gate-out-repair-reporting.sh,test-generate-context-line-counts.sh,test-git-commit-phase.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-challenge-snapshot.sh,test-lint-agent-contracts.sh,test-manifest-scripts-sync.sh,test-orchestrate-build-aux-dispatch.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-plan.sh,test-orchestrate-cycle-postflight.sh,test-phase-heading-patterns.sh,test-plan-file-scope-harvest.sh,test-resume-scan-nonconformance.sh,test-return-meta-status-vocabulary.sh,test-roadmap-command-registration.sh,test-route-verdict-vocabulary.sh,test-run-all-selection.sh,test-specs-artifact-corpus.sh,test-suite-selection-dual-copy.sh,test-validate-artifact.sh,test-validate-handoff.sh,test-validate-return-meta.sh --quiet` exits 0 with `28 passed, 0 failed` (absolute; all 28 measured green at the starting commit). If the run exceeds 590s, split it and report both halves rather than dropping suites.
- **The complete gate set is owed once per orchestration invocation and is explicitly deferred to the orchestration close (Move 4), not invoked as this phase's own criterion.** Under a standalone, non-orchestrated run of this plan — where there is no Move 4 to defer to — run the complete set directly here instead.
- `bash .claude/scripts/validate-context-budgets.sh` reports **no more than 10 violations and no new violation class** relative to the recorded baseline. Baseline-relative, same justification as Phase 1: measured FAIL/10-violations at `c01ccafac`, scope far exceeding this phase's edit scope.
- No `git push`, no PR, no `/slice`: this task's terminus is `[COMPLETED]`, per `rules/pr-prohibition.md`.

## Testing & Validation

- [ ] **DONE WHEN, both tiers validate**: a `light`-tier fixture plan omitting `Goals &
      Non-Goals`, `Risks & Mitigations`, `Artifacts & Outputs` and `Rollback/Contingency`
      validates clean under `validate-artifact.sh`; a `phased`-tier and a tier-absent plan
      omitting the same sections still error on each one.
- [ ] **DONE WHEN, light plan under the size target**: the purpose-built light-tier fixture plan
      measures under 10240 bytes via `wc -c` and validates clean. Both numbers recorded in the
      Phase 3 commit message.
- [ ] **DONE WHEN, both return contracts require `next`**: `planner-agent.md` Stage 6b and
      Stage 6c, and `reviser-agent.md` Stage 6's two shapes, each require a `next` object; each
      agent's handoff section requires the same payload on
      `.orchestrator-handoff.json`; and every worked example shipped in either prompt is
      accepted by `validate-return-meta.sh` as a live fixture.
- [ ] **DONE WHEN, fixtures exist for each plan verdict value**: `test-validate-return-meta.sh`
      covers all six plan-round values under both `delegation_path[1] == "plan"` (pre-existing)
      and `delegation_path[1] == "revise"` (new in Phase 2), plus a wrong-set rejection under
      the revise path.
- [ ] **DONE WHEN, existing suites pass**: the 28-suite union exits 0 with `0 failed`, measured
      against the all-green starting-commit baseline.
- [ ] **DONE WHEN, redeploy clean**: `deploy-headless.sh` exits 0 and the deployed tree carries
      the new field and the new return-contract text.
- [ ] Backward compatibility, asserted not assumed: at least three existing plans under
      `specs/` that carry no `**Plan Tier**` field still validate exactly as they did before.
- [ ] No task-number reference and no record-versioning language lands in any file under
      `agent-system/**` — `rules/no-task-references-in-deliverables.md` and
      `rules/no-record-versioning-in-deliverables.md` apply to every path in this plan's
      `Files to modify` blocks. The Phase 6 corrections in particular must state the current
      design ("plan-round emission is wired") without narrating what the document previously
      said.

## Artifacts & Outputs

- `agent-system/extensions/core/context/formats/plan-format.md` — `## Plan Tiers` section
- `agent-system/extensions/core/rules/plan-format-enforcement.md` — tier checklist items
- `agent-system/extensions/core/scripts/validate-artifact.sh` — `PLAN_SECTIONS_LIGHT`, tier
  branch, light-tier size gate
- `agent-system/extensions/core/scripts/validate-return-meta.sh` — Check 7 revise-phase
  normalization
- `agent-system/extensions/core/agents/planner-agent.md` — Stage 1.6, tier selection, `next`
  emission
- `agent-system/extensions/core/agents/reviser-agent.md` — `next` emission, tier preservation
- `agent-system/extensions/core/scripts/tests/test-validate-artifact.sh` — tier fixtures
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` — revise-phase
  fixtures
- `agent-system/extensions/core/context/contracts/route-verdict.md`,
  `agent-system/extensions/core/context/formats/return-metadata-file.md` — falsified-claim
  corrections (Phase 6, behind the declared widening)
- `agent-system/extensions/core/index-entries.json` — regenerated `line_count` values
- Regenerated deployed `.claude/**` tree (Phase 6)
- `specs/779_planner_tiers_and_plan_verdict/summaries/01_*-summary.md` at implementation close

## Rollback/Contingency

Each phase commits independently and every phase but 6 is a pure source-store edit, so reverting
is `git revert` of the offending phase commit followed by a redeploy. No schema migration, no
state mutation, and no destructive operation is involved.

Two specific contingencies:

- **If the `file_scope` widening in Phase 6 is refused**, drop the two prose corrections from
  this task, record them as a follow-up naming both files and both claim texts by section
  heading, and complete Phases 1-5 plus the redeploy in full. Say explicitly in the summary that
  two documents were left carrying a claim this task falsified, and why — do not complete the
  task silently with the corrections dropped.
- **If a rollback must discard uncommitted work**, take the snapshot first:
  `bash .claude/scripts/git-snapshot.sh 779`, then the destructive command. That reverting
  default form belongs to a genuine rollback only; for an ordinary defensive checkpoint before
  risky work use `bash .claude/scripts/git-snapshot.sh 779 --no-revert`, which is durable
  without touching the working tree. See `context/contracts/recovery.md`'s rollback rung for the
  full invocation shape, including its out-of-scope override flag.

Given concurrent siblings 778 and 780 on this shared working tree, never use the reverting
default form as a routine checkpoint: it would revert their in-flight work along with this
task's.
