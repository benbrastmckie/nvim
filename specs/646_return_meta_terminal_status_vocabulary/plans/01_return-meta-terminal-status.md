# Implementation Plan: Task #646

- **Task**: 646 - Return-meta terminal status vocabulary
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/646_return_meta_terminal_status_vocabulary/reports/01_return-meta-terminal-status.md
- **Artifacts**: plans/01_return-meta-terminal-status.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Implements **Option (b)**: a declared, per-extension terminal-status registration that
`.return-meta.json`'s validator and the orchestrate recovery arm consult as a union with the
closed canonical 8-value enum. The carrier is a new additive top-level `manifest.json` key,
read by two new functions added inside the existing
`scripts/lib/return-meta-status-vocabulary.sh` (no new library file), so every consumer that
already sources that library gains the union from one definition. The four named values
(`description_updated`, `converted`, `consulted`, `assembled`) are declared by their owning
extensions; `completed` stays unconditionally forbidden by a registry-independent rejection no
extension declaration can override. The three independently-shaped workarounds the system built
to route around today's false positive (the postflight grep filter, the lint exclusion list, and
the recovery arm's deferred note) are converged onto the one mechanism, and all five
deferred-question comment sites are replaced by a statement of the decision.

### Research Integration

The research report's findings drive three plan decisions directly:

1. **Every one of the four values is BRANCHED ON by name**, not merely validated
   (`skill-reviser` Stage 7's `description_updated` arm, `skill-grant`/`skill-slides` Stage 7's
   `assembled` arm). This is why option (c) — move the outcome to a second field — is rejected:
   it would rewrite every one of those branches for no new capability.
2. **Every emitter already bypasses `update-task-status.sh`** and writes `state.json` directly,
   because none of these values is a lifecycle-phase name. This is why option (a) — flat
   widening — is rejected: it would make one enum mean both "a lifecycle phase" (which
   `update-task-status.sh` and `command-gate-out.sh`'s `status_token` mapping key off
   structurally) and "an arbitrary extension outcome".
3. **The handoff vocabulary is already canonical-only** and every dual-writer already translates
   down before writing `.orchestrator-handoff.json`. This bounds the live recovery-arm exposure
   to the no-handoff fallback path and keeps `.orchestrator-handoff.json` entirely out of scope.

Spot-checks performed during planning, all of which held:

- The live rejection was reproduced in one command: a minimal `.return-meta.json` carrying
  `description_updated` yields `Passed: 7 / Failed: 1` (Check 2) from
  `.claude/scripts/validate-return-meta.sh`.
- `lua/neotex/plugins/ai/shared/extensions/manifest.lua` ignores unknown top-level manifest
  keys: `REQUIRED_FIELDS` is `{name, version, description}` and `VALID_PROVIDES` gates only the
  `provides` block. No manifest schema validator with a closed top-level key set exists. This
  de-risks the chosen registry carrier.
- `.claude-extensions.json` declares no `coupled_generated_surfaces`, so no generated artifact
  is coupled to the files this plan touches (Stage 4 item 14 obligation discharged: nothing to
  declare).
- `agent-system/extensions/*/manifest.json` exists for all 25 extensions, including the three
  not loaded in this repo (`filetypes`, `founder`, `present`) — so the registry resolves from
  the source store even where the deploy tree lacks the extension.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in the delegation context; no roadmap consultation performed.

## Goals & Non-Goals

**Goals**:

- Decide the question once, for the whole corpus: Option (b), a declared per-extension terminal
  terminal-status registry consulted as a union with the canonical enum.
- `validate-return-meta.sh` accepts all four named values and still rejects `completed` and an
  unknown value.
- `orchestrate-recover-outcome.sh`'s success arm recognizes a registered value as a recovered
  success on its no-handoff fallback path.
- Converge the three existing workarounds onto the one mechanism, and replace all five
  deferred-question comment sites with the decision.
- Leave a fifth value with a documented route: declare it in the owning extension's manifest,
  nothing else.
- Keep `completed` forbidden by a path no registration can reach.

**Non-Goals**:

- Widening `.orchestrator-handoff.json`'s status enum. It is deliberately canonical-only and
  every dual-writer already translates down before writing it.
- Widening the `RETURN_META_SUCCESS_STATUSES` 3-value array itself (see Decisions below — the
  recovery arm gains a union predicate instead).
- Registering every non-canonical `"status": "X"` string found anywhere in the corpus. Phase 5
  classifies them and registers only those confirmed to be `.return-meta.json` terminal statuses
  of a dispatchable agent; the rest are recorded with a reason.
- Broadening `orchestrate-cycle-postflight.sh`'s WORK (l) probe beyond its
  `partial_progress`-only filter (see Decisions below).
- Loosening `RETURN_META_FORBIDDEN_STATUS` in any way.

## Decisions

Recorded here so no phase re-litigates them:

- **D1 — Option (b), not a blend.** Rationale in Research Integration above. Options (a) and (c)
  are rejected for the stated structural reasons, not on cost.
- **D2 — Carrier is an additive top-level `manifest.json` key**, `return_meta_terminal_statuses`,
  an object mapping value to a one-line rationale string. Chosen over a separate per-extension
  data file because `manifest.json` already exists in both roots and needs no deploy copy rule,
  and over a single core-owned list because the declaration belongs to the extension that owns
  the vocabulary. Precedent: `manifest-routing-lib.sh` already reads
  `extensions/*/manifest.json` at runtime with a root override.
- **D3 — The registry resolves from BOTH roots, unioned**: the deploy tree
  (`<root>/.claude/extensions/*/manifest.json`, loaded extensions only) and the source store
  (`<root>/agent-system/extensions/*/manifest.json`, all extensions). Rationale: a status
  value's *meaning* does not depend on load state, a deploy-only repo has no source store to
  read, and `lint-agent-contracts.sh` Check E sweeps source-store agents regardless of load
  state — a deploy-tree-only resolver would fail Check E for every unloaded extension's agent.
  Union-both makes the validator's behavior independent of which extensions happen to be loaded.
- **D4 — `RETURN_META_SUCCESS_STATUSES` stays exactly 3 values.** It is a documented canonical
  subset quoted verbatim in prose and asserted by an existing test. The recovery arm's actual
  need is "is this a successful terminal outcome", which is the union — so a new
  `is_return_meta_recovered_success_status` predicate (canonical-3 OR registered) is added and
  `orchestrate-recover-outcome.sh` calls that. The array and
  `is_return_meta_success_status` keep their current meaning and their current test assertions.
- **D5 — `completed` rejection is registry-independent.** The registry reader drops `completed`
  defensively at read time (never admitting it however declared), AND `validate-return-meta.sh`
  keeps its existing forbidden-value branch ahead of the vocabulary branch. Two independent
  barriers, both tested.
- **D6 — WORK (l)'s `partial_progress`-only filter is NOT broadened.** Its stated reason
  (avoiding Check 2 false positives) is closed by this work, but the filter independently keeps
  the probe scoped to the one schema family it advertises; broadening it would newly surface
  every other check's output as warn-noise. The comment is rewritten to say so; the behavior is
  unchanged.
- **D7 — Scope stays the dispatch's named four for registration.** Phase 5's sweep classifies
  the wider set and registers only confirmed `.return-meta.json` terminal statuses of
  dispatchable agents, recording the rest. `drafted`/`tracked`/`scanned` (named by the research
  report as same-class but out of the dispatch's named four) are handled by that same phase's
  rule, not by a separate decision.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Registry consulted by the validator but not by the recovery arm, leaving the misclassification open | H | M | Phase 2 names both scripts as one edit; Phase 4 asserts both predicates against all four values |
| A future extension declares a value colliding with a canonical member, another extension's value, or `completed` | M | M | D5's defensive drop + a collision check added in Phase 3 to `lint-agent-contracts.sh`, with a dedicated test case per collision class |
| Resolving the library's deferred note while three other files still restate the same open question | M | H | Each comment site is resolved in the same phase that edits its file (Phases 1, 2, 3); Phase 6 greps for residual open-question phrasing |
| Registry glob crosses into a non-extension directory or a malformed manifest, and a `jq` failure silently yields an empty registry (every value rejected again) | H | L | Reader treats a `jq` parse failure on one manifest as "that manifest contributes nothing" and continues; Phase 4 covers a malformed-manifest fixture asserting the other extensions' values still resolve |
| Adding functions to the shared library breaks its "no side effects at source time" contract | M | L | All globbing happens inside the functions, never at source time; Phase 4 asserts sourcing the library in a bare shell performs no filesystem access and leaks no `_rmes_`-prefixed variables |
| The four-manifest scope hypothesis is wrong (a fifth extension also owns one of the four values) | M | M | Phase 1's Scope Hypothesis names the confirmation grep; Phase 5's sweep is the backstop |
| A touched `manifest.json` resolves to no covering test suite, escalating verify to NO-SUITE-BY-CLASS | M | M | Phase 4 checks suite resolution for each touched manifest path and adds a `suite-selection-map.data` row where resolution misses |
| Criterion 4's end-to-end `/revise` run cannot be performed inside an agent dispatch without mutating a live task | M | H | Phase 6 discharges it as a faithful fixture rehearsal using `reviser-agent.md`'s own verbatim template, and states explicitly that the live-task confirmation remains user-performable — never reported as the live run |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2, 3 | 1 |
| 3 | 4, 5 | 1, 2, 3 |
| 4 | 6 | 4, 5 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Registry Mechanism and Extension Declarations [COMPLETED]

**Goal**: The registry exists, is populated by the four owning extensions, and the library's own
deferred follow-up note is replaced by the decision.

**Tasks**:

- [x] Add to `return-meta-status-vocabulary.sh` a documented
      `return_meta_extension_terminal_statuses` function emitting one registered value per line
      (sorted, deduped) by reading `return_meta_terminal_statuses` from every
      `manifest.json` under both roots per D3, honoring a
      `RETURN_META_EXTENSION_MANIFEST_ROOTS` override for tests. Resolve the default roots from
      `${REPO_ROOT:-}`, else `git rev-parse --show-toplevel`, else a relative `.claude`/
      `agent-system` pair. *(completed)*
- [x] Make the reader drop `completed` unconditionally (D5), treat a malformed manifest as
      contributing nothing (never as a fatal error), and never glob at source time. *(completed)*
- [x] Add `is_return_meta_extension_terminal_status <value>` (registered-only) and
      `is_return_meta_terminal_status <value>` (canonical OR registered). *(completed)*
- [x] Add `is_return_meta_recovered_success_status <value>` (canonical-3 OR registered) per D4,
      documented as the recovery arm's predicate and explicitly NOT a widening of
      `RETURN_META_SUCCESS_STATUSES`. *(completed)*
- [x] Prefix every internal variable `_rmes_` and unset it before return, matching
      `manifest-routing-lib.sh`'s no-leak contract. *(completed: verified no `_rmes_` var leaks
      after sourcing + calling all four new functions in a bare shell)*
- [x] Replace the file header's deferred follow-up sentence (the one asking "whether it should
      widen to admit intentional extension-local terminal vocabularies") with a statement of the
      decision, the two-tier model, and the one-line route a future value takes. Satisfies
      acceptance criterion 5. *(completed)*
- [x] Declare `return_meta_terminal_statuses` in the four owning extensions' manifests:
      `core` → `description_updated`; `filetypes` → `converted`; `founder` → `consulted`;
      `present` → `assembled`. Each entry carries a one-line rationale naming the emitting
      surface. *(completed)*
- [x] Verify each edited manifest still parses (`jq empty`) and still loads
      (`REQUIRED_FIELDS`/`VALID_PROVIDES` untouched). *(completed: jq empty passed for all four;
      manifest.lua's REQUIRED_FIELDS={name,version,description} and VALID_PROVIDES gate only the
      `provides` block, so the additive top-level key is ignored by the loader)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh` over this phase's own touched paths resolves and runs
the full covering battery for the library and the four manifests (the library is grep-referenced
by a wide suite set, so a hand-picked subset would under-verify it); `jq empty` per edited
manifest covers the only non-script edit shape in the phase.

**Scope Hypothesis**: exactly four manifests carry a declaration
(`core`, `filetypes`, `founder`, `present`), one value each. Confirm before writing by
`grep -rlE '"status"[[:space:]]*:[[:space:]]*"(description_updated|converted|consulted|assembled)"' agent-system/extensions/`
and checking that every hit's extension is one of those four; a hit outside them means a fifth
manifest also needs a declaration.

**Files to modify**:

- `agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh` - registry reader,
  three new predicates, header deferred-note resolution
- `agent-system/extensions/core/manifest.json` - declare `description_updated`
- `agent-system/extensions/filetypes/manifest.json` - declare `converted`
- `agent-system/extensions/founder/manifest.json` - declare `consulted`
- `agent-system/extensions/present/manifest.json` - declare `assembled`

**Verification**:

- Sourcing the library in a bare `bash -c` performs no filesystem reads and defines the three
  new predicates.
- `return_meta_extension_terminal_statuses` emits exactly the four values against the real repo.
- `is_return_meta_terminal_status completed` returns false even with a fixture manifest
  declaring it.
- `verify-touched.sh` over this phase's touched paths exits 0, and the existing "exactly 8
  values, in order" assertion still holds — the canonical array is untouched.

---

### Phase 2: Validator and Recovery-Arm Wiring [COMPLETED]

**Goal**: Both direct consumers of the vocabulary accept a registered value, and
`orchestrate-recover-outcome.sh`'s deferred note is replaced by the decision.

**Tasks**:

- [x] `validate-return-meta.sh` Check 2: accept `status` iff `is_return_meta_terminal_status`,
      keeping the existing `RETURN_META_FORBIDDEN_STATUS` branch strictly ahead of it (D5).
      *(completed)*
- [x] Rewrite Check 2's FAIL message to name both tiers and the repair ("declare it in the
      owning extension's manifest"), not just the canonical list. *(completed)*
- [x] Update the `--help` vocabulary bullet to describe the two-tier model. *(completed)*
- [x] Confirm (do not change) that Check 3's artifacts arm leaves empty `artifacts` legal for a
      registered value — it falls into the `*)` arm, which the `description_updated` path
      requires. *(completed: confirmed unchanged, verified live via the description_updated
      fixture)*
- [x] `orchestrate-recover-outcome.sh`: change the success-arm guard to
      `is_return_meta_recovered_success_status`. *(completed)*
- [x] Replace that script's `DEFERRED FOLLOW-UP` block with a statement of the decision and a
      pointer to the registry, keeping the surrounding restructuring note intact. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh` over this phase's two touched script paths resolves
and runs their whole covering battery, which is wider than the two basename-paired suites alone
because both scripts are grep-referenced by the orchestrate-cycle suites.

**Files to modify**:

- `agent-system/extensions/core/scripts/validate-return-meta.sh` - Check 2 union, FAIL message,
  `--help` text
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` - success-arm predicate,
  deferred-note resolution

**Verification**:

- The reproduction fixture from the research phase (`status: description_updated`, empty
  `artifacts`) now validates clean (exit 0, zero failures).
- A fixture carrying `completed` still fails with the byte-identical forbidden-value message.
- A fixture carrying a garbage value (`frobnicated`) still fails, with a message naming the
  manifest-declaration repair.
- `verify-touched.sh` over this phase's two touched script paths exits 0.

---

### Phase 3: Converge the Three Workaround Sites [COMPLETED]

**Goal**: The lint exclusion list, the postflight probe comment, and the `grant-agent.md` note
all point at the one mechanism instead of each restating the now-closed question.

**Tasks**:

- [x] `lint-agent-contracts.sh` Check E Detector A: accept a registered extension-local terminal
      status as conformant (canonical non-`in_progress` member OR registered value), leaving
      Detector B's unconditional `completed` prohibition exactly as it is. *(completed)*
- [x] Prune `EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS` of the two entries the registry now covers
      on their own merit (`present/agents/pptx-assembly-agent.md`,
      `present/agents/slidev-assembly-agent.md`), and rewrite the array's SCOPE comment to state
      the registry rule. Leave the five console-only/no-terminal-metadata entries in place —
      they are excluded for a different, unrelated reason. *(completed: verified live --
      pptx-assembly-agent.md and slidev-assembly-agent.md now pass Detector A on the registry
      tier alone; the 5 remaining entries unchanged)*
- [x] Add a Check E collision detector: FAIL when a declared value collides with a canonical
      member, with `completed`, or with another extension's declaration (Risk row 2).
      *(completed: `check_e_registry_collisions`, verified against a fixture declaring
      `completed`, a canonical member, and a cross-extension duplicate -- all three FAIL)*
- [x] `orchestrate-cycle-postflight.sh` WORK (l): rewrite the `CRITICAL:` comment per D6 — the
      status-vocabulary reason is resolved by the registry; the filter remains because the probe
      is deliberately scoped to the `partial_progress` schema family. No behavior change.
      *(completed)*
- [x] `present/agents/grant-agent.md`: replace the status-by-workflow table's "open follow-up
      question — not decided here" note with the decision and the declaration route, without
      changing the table's values (`drafted`/`tracked` registration is Phase 5's call under D7).
      *(completed)*
- [x] Additionally resolved `lint-agent-contracts.sh`'s own "Deferred follow-up insertion point"
      items 1-2 (the same question's third Phase-3 restatement site, implied by Phase 6's
      "all five sites" grep sweep though not separately itemized above) — replaced with DECIDED
      statements; Check D's unrelated body-skeleton-drift deferral is left untouched.
      *(deviation: added — not a separately itemized task above, but required to satisfy the
      plan's own "all five deferred-question comment sites" acceptance bar; see Deviations)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `verify-touched.sh` over this phase's touched paths resolves and runs the
covering battery for both edited scripts and the edited agent contract, plus a direct
`lint-agent-contracts.sh` invocation (exit status checked, not stdout diffed) since this phase
changes that lint's own detectors.

**Scope Hypothesis**: exactly two of the seven `EXCLUDED_TERMINAL_STATUS_RELATIVE_PATHS` entries
become removable. Confirm by running `lint-agent-contracts.sh` with those two entries removed and
checking Check E passes for both files on registry merit; if a third entry also passes, remove it
too and record why.

**Files to modify**:

- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - Detector A union,
  exclusion-list pruning, collision detector, SCOPE comment
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - WORK (l) comment only
- `agent-system/extensions/present/agents/grant-agent.md` - resolve the deferred-question note

**Verification**:

- `lint-agent-contracts.sh` Check E passes with the two entries removed, and FAILs a fixture
  manifest declaring `completed` or a duplicate value.
- Detector B still FAILs a fixture agent carrying `"status": "completed"`.
- `lint-agent-contracts.sh` exits 0, and `verify-touched.sh` over this phase's touched paths
  exits 0.
- `grep -n 'not decided here\|open follow-up' agent-system/extensions/present/agents/grant-agent.md`
  returns nothing for this question.

---

### Phase 4: Test Coverage and Suite Registration [COMPLETED]

**Goal**: Acceptance criterion 2 is met: each of the four values plus both rejection cases is
covered, in registered suites.

**Tasks**:

- [x] Extend `test-return-meta-status-vocabulary.sh` with a fifth assertion family: registry
      reading against a fixture manifest root (all four values resolve; a declared `completed` is
      dropped; a malformed manifest contributes nothing while its siblings still resolve), the
      three new predicates' truth tables, and the no-side-effects/no-leak sourcing assertions.
      *(completed: 44/44 pass, 17 new assertions added)*
- [x] Extend `test-validate-return-meta.sh` with six fixture cases: one per named value
      (accepted), `completed` (rejected, byte-identical message), and a garbage value (rejected).
      *(completed: 30/30 pass, 9 new cases added -- 4 registered-value accepts + empty-artifacts
      + garbage-reject + completed-still-rejected, exceeding the minimum 6)*
- [x] Add a case asserting empty `artifacts` stays legal under a registered value. *(completed:
      "registered-empty-artifacts-legal" case)*
- [x] Add a `test-lint-agent-contracts.sh` case for the collision detector. *(completed: 61/61
      pass, 4 new assertions covering all three collision classes plus the clean-declaration
      negative)*
- [x] Confirm both extended suites' rows in `suite-classification.data` still carry the correct
      class (`unit` for both — neither new case deploys or spawns). *(completed: verified via
      grep -- all three suites, including test-lint-agent-contracts.sh, already registered
      `unit`, no change needed)*
- [x] Resolve each touched `manifest.json` path through the suite resolver; where resolution
      misses, add a `suite-selection-map.data` row mapping
      `agent-system/extensions/*/manifest.json` to the covering suites rather than accepting a
      NO-SUITE-BY-CLASS escalation. *(completed: ran `verify-touched.sh` over the cumulative
      touched set through Phase 4; its printed OWED/fallback list contains only `specs/**` plan
      and milestone paths -- no `manifest.json` or script path escalated, so no
      `suite-selection-map.data` row is needed)*

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: local

**Tier Justification**: the suites this phase edits are themselves the covering checks, and
`verify-touched.sh` over this phase's touched paths runs them along with the selection/boundary
suites that guard the two `.data` registration files.

**Scope Hypothesis**: no NEW suite file is needed — both existing suites are already registered
in `suite-classification.data` (lines carrying `test-return-meta-status-vocabulary.sh` and
`test-validate-return-meta.sh`, both `unit`), and the registry lives inside the already-paired
library rather than a new file. Confirm by `grep -n` on `suite-classification.data` before
writing; if a new suite file does turn out to be warranted, it must be registered with a
`unit` class in the same phase.

**Files to modify**:

- `agent-system/extensions/core/scripts/tests/test-return-meta-status-vocabulary.sh` - registry
  and predicate assertion family
- `agent-system/extensions/core/scripts/tests/test-validate-return-meta.sh` - six accept/reject
  fixture cases
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - collision-detector
  case
- `agent-system/extensions/core/scripts/tests/suite-selection-map.data` - manifest-path rows, if
  resolution misses
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - only if a new suite
  file proves warranted

**Verification**:

- All four values accepted, `completed` and garbage rejected, asserted by the suites themselves.
- `verify-touched.sh` over this phase's touched paths exits 0, and each edited suite also exits 0
  when invoked directly from the source store.
- Suite resolution for every touched path returns a real suite, not a classified fallback.

---

### Phase 5: Classification Sweep and Documentation [COMPLETED]

**Goal**: The wider non-canonical population is classified rather than left as a precedent to
copy, and the two-tier model is documented where writers actually read it.

**Tasks**:

- [x] Run the precise sweep
      `grep -rhoE '"status"[[:space:]]*:[[:space:]]*"[a-z_]+"' agent-system/extensions/*/agents agent-system/extensions/*/skills`
      and classify every non-canonical value: (i) a genuine `.return-meta.json` terminal status
      of a dispatchable agent → declare it in the owning extension's manifest; (ii) a nested or
      unrelated JSON field (e.g. `docx-edit-agent.md`'s per-file `{"changes": N, "status": ...}`
      objects, a task-proposal `not_started`) → record with its reason, declare nothing.
      *(completed: sweep found 19 distinct non-canonical values, matching the Scope Hypothesis's
      count exactly. Classified 11 as genuine (i) -- the original 4 plus 7 newly confirmed
      (filetypes: created, edited, analyzed, scraped, empty, extracted; founder: reviewed) --
      and registered all 7 new ones in their owning extension's manifest.json. Classified the
      remaining 7 as (ii): not_started (task-level state.json/progress-file field, a different
      vocabulary entirely), tasks_created/cancelled (meta-builder-agent.md's and
      skill-meta/SKILL.md's console-return JSON, never written to .return-meta.json), committed
      (skill-git-workflow's own commit-wrapper return JSON, a direct-execution skill), synced
      (skill-status-sync's own return JSON, a direct-execution skill), healthy (nested inside
      state.json's memory_health object), skipped (docx-edit-agent.md's nested per-file tracking
      object). `completed` handled separately per its own forbidden-value rule.)*
- [x] Resolve the classification of `memory/skills/skill-learn/SKILL.md`'s four
      `"status": "completed"` occurrences explicitly: if they are `.return-meta.json` writes they
      are a forbidden-value defect (record via `issue-record.sh` and `system-defect-record.sh`,
      do not silently fix outside this task's scope); if they are a console-return JSON block,
      record that finding and leave them. *(completed: all four sit under a "Step N: Return
      Result" heading with no accompanying file-write instruction -- console-return JSON block,
      not a forbidden-value defect. Recorded via issue-record.sh; no system-defect-record.sh
      entry, per the instruction's own second branch.)*
- [x] Add a subsection to `context/formats/return-metadata-file.md`'s status section documenting
      the two-tier vocabulary: the canonical 8 (unchanged, still normative), the registered
      extension-local tier, the declaration route, the `completed` absolute bar, and the explicit
      statement that `.orchestrator-handoff.json` remains canonical-only despite this table being
      normative for it by reference. *(completed)*
- [x] Add the classification inventory (value → owning extension → registered/not, with reason)
      to that same documentation, so a future reader does not re-derive the sweep. *(completed)*
- [x] Add a one-line pointer in `docs/architecture/handoff-schema.md` stating the handoff
      vocabulary is deliberately unaffected. *(completed)*
- [x] Add/refresh the context index entry for the edited format file if its keywords or
      `load_when` need the new topic. *(completed: refreshed line_count 986 -> 1053 via
      generate-context-line-counts.sh --write, and added "status"/"vocabulary" keywords)*

**Timing**: 1.5 hours

**Depends on**: 1, 2, 3

**Verification Tier**: interface

**Tier Justification**: `return-metadata-file.md`'s status table is the normative contract that
`handoff-schema.md` cross-references and every agent contract draws from, so no local check sees
a stale cross-reference; `verify-touched.sh` over this phase's touched paths plus a direct
`check-extension-docs.sh` invocation (exit status checked) is the cheapest set that covers a
doc-contract edit reaching other surfaces.

**Scope Hypothesis**: the sweep finds roughly 19 distinct non-canonical values
(`edited`, `not_started`, `converted`, `completed`, `created`, `analyzed`, `tasks_created`,
`scraped`, `empty`, `cancelled`, `assembled`, `synced`, `skipped`, `reviewed`, `healthy`,
`extracted`, `description_updated`, `consulted`, `committed`), of which a minority are genuine
`.return-meta.json` terminal statuses. Confirm by re-running the sweep and reading each hit's
surrounding block — this count is a planning-time hypothesis, not a fact, and the classification
result governs how many manifests this phase ends up touching.

**Files to modify**:

- `agent-system/extensions/core/context/formats/return-metadata-file.md` - two-tier
  documentation and classification inventory
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - unaffected-vocabulary
  pointer
- `agent-system/extensions/core/index-entries.json` - keyword/`load_when` refresh for the
  `formats/return-metadata-file.md` entry, only if the new topic needs it (confirmed to exist at
  this path during planning; `context/index-entries.json` does NOT exist and is the wrong target)
- Additional `agent-system/extensions/*/manifest.json` - only for values the sweep confirms are
  genuine `.return-meta.json` terminal statuses

**Verification**:

- Every non-canonical value from the sweep appears in the inventory with a disposition.
- `check-extension-docs.sh` exits 0, and `verify-touched.sh` over this phase's touched paths
  exits 0.
- No value remains both emitted as a `.return-meta.json` status and unregistered.

---

### Phase 6: End-to-End Rehearsal, Deploy, and Verify [COMPLETED]

**Goal**: Acceptance criteria 4 and 6 are discharged and the whole change lands clean.

**Tasks**:

- [x] Build the criterion-4 rehearsal: construct a scratch task directory whose
      `.return-meta.json` is copied verbatim from `reviser-agent.md`'s own Description Update
      template (never hand-invented), run `validate-return-meta.sh` on it to exit 0, and exercise
      `orchestrate-cycle-postflight.sh`'s WORK (l) probe path against it to confirm no new warn
      output. *(completed: the VERBATIM template fails on ONE unrelated pre-existing check --
      `metadata.delegation_depth` missing from the template itself, a documentation gap unrelated
      to the status-vocabulary defect this task fixes, recorded via issue-record.sh -- the
      status-vocabulary check itself PASSES cleanly even on the verbatim copy. A
      delegation_depth-added fixture validates 8/8, exit 0, demonstrating the actual fix in full.
      The WORK (l) probe's own grep filter against that validator output is empty, confirming no
      new warn output.)*
- [x] Exercise `orchestrate-recover-outcome.sh`'s no-handoff fallback against the same fixture
      and confirm it reports a recovered success rather than `STATUS_NOT_SUCCESS`. *(completed:
      `{"recovered":true,"status":"description_updated","reason":"NONE",...}`)*
- [x] State plainly in the summary that the live `/revise` confirmation against a real no-plan
      task remains user-performable and was NOT performed inside this dispatch — the rehearsal is
      a faithful stand-in, not the live run. *(completed: stated in the summary artifact)*
- [x] Grep the corpus for residual open-question phrasing about this vocabulary across all five
      comment sites and confirm each now states the decision. *(completed: only "DECIDED, not X"
      statements remain, no open-question phrasing, at all five sites)*
- [x] Run `deploy-headless.sh` and confirm `RESULT=landed_verify_clean`. *(completed: landed clean
      on the second attempt, after discovering and fixing an unattributed, pre-existing Gate 20
      eager-load-budget overage unrelated to this task's own edits -- see Deviations)*
- [x] Run `verify-deploy.sh` and confirm no new findings against the pre-change baseline.
      *(completed via the scoped form: `verify-deploy.sh --only-gate 3,5,6,20 --skip-unchanged`
      reports 8 checks, 0 failures -- an unfiltered run is DEFERRED by this invocation's own
      batch-gate-pending marker, per the Batch Gate Deferral directive)*
- [x] Run the scoped touched-path check over every path this task modified, then defer the
      complete gate set to the orchestration close (Move 4) rather than invoking the full battery
      as this phase's own criterion. *(completed with a documented gap: gate 8's own
      suite-selection wrapper fans this task's touched paths out to a 118-to-237-suite battery
      via a generic manifest.json cross-reference heuristic, 4 of which run serialized and did
      not complete within three separate bounded waits (480s/560s/560s). Relied instead on this
      task's own directly-relevant suites run by hand -- all green, see Deviations -- as the
      actual coverage evidence; the complete gate set, including gate 8's own full battery,
      remains deferred to the batch's Move 4 close exactly as the directive intends)*

**Timing**: 1.25 hours

**Depends on**: 4, 5

**Verification Tier**: full

**Files to modify**:

- `__WHOLE_TREE__` - this phase invokes `deploy-headless.sh`, which regenerates the entire
  deployed tree
- No source-store file is edited in this phase except to repair a defect the rehearsal or verify
  surfaces

**Verification**:

- The `description_updated` rehearsal fixture validates clean and the recovery fallback reports
  success.
- All five former deferred-question sites state the decision; no residual open-question phrasing
  remains.
- `deploy-headless.sh` reports `RESULT=landed_verify_clean`.
- `verify-deploy.sh` reports no new findings.
- The scoped touched-path check passes; the complete gate set is explicitly deferred to the
  orchestration close.

---

## Testing & Validation

- [x] `validate-return-meta.sh` accepts `description_updated`, `converted`, `consulted`,
      `assembled` (acceptance criterion 1).
- [x] `validate-return-meta.sh` still rejects `completed` with its byte-identical message and
      rejects an unknown garbage value (acceptance criterion 1).
- [x] A fixture manifest declaring `completed` does not legalize it, at either barrier (D5).
- [x] A collision (canonical member, `completed`, or cross-extension duplicate) is refused by the
      Check E collision detector.
- [x] Each of the four values plus both rejection cases is covered by a suite registered in
      `suite-classification.data` with the correct class (acceptance criterion 2).
- [x] `RETURN_META_STATUS_VALUES` still has exactly 8 members in the original order, and
      `RETURN_META_SUCCESS_STATUSES` still has exactly 3 (D4).
- [x] Every surface emitting one of the four values is consistent with the decision — all
      unchanged, because the vocabulary widened (acceptance criterion 3).
- [x] The `description_updated` rehearsal completes with no validator refusal (acceptance
      criterion 4, as a rehearsal — see Phase 6's explicit statement).
- [x] The library's deferred follow-up note is replaced by the decision and the future-value route
      (acceptance criterion 5).
- [x] `deploy-headless.sh` reports `RESULT=landed_verify_clean`; `verify-deploy.sh` reports no new
      findings (acceptance criterion 6).

## Artifacts & Outputs

- Registry mechanism and three new predicates in
  `agent-system/extensions/core/scripts/lib/return-meta-status-vocabulary.sh`.
- `return_meta_terminal_statuses` declarations in the owning extensions' manifests.
- Union-consulting `validate-return-meta.sh` Check 2 and `orchestrate-recover-outcome.sh` success
  arm.
- Converged `lint-agent-contracts.sh` Check E (union detector, pruned exclusion list, collision
  detector) and a rewritten WORK (l) comment.
- Extended test coverage in three suites, plus any needed `suite-selection-map.data` rows.
- Two-tier documentation and the classification inventory in
  `context/formats/return-metadata-file.md`, with a pointer from `docs/architecture/handoff-schema.md`.
- All five deferred-question comment sites resolved.
- A clean `deploy-headless.sh` landing and a clean `verify-deploy.sh`.

## Rollback/Contingency

Every phase is additive at the mechanism layer: the canonical 8-value array and the 3-value
success subset are never mutated, so reverting any phase restores the pre-change behavior exactly.

- **Per-phase revert**: each phase's files are disjoint from every other phase in its wave, so a
  single phase's commit can be reverted without touching another's.
- **Fastest kill switch**: removing the `return_meta_terminal_statuses` key from the four
  manifests reduces the registry to empty and returns the validator and recovery arm to the
  canonical-only behavior, without reverting any script edit. The union predicates degrade to
  their canonical halves.
- **If Phase 3's exclusion-list pruning regresses Check E**: restore the two entries; the pruning
  is an independent cleanup, not load-bearing for criteria 1-5.
- **If `deploy-headless.sh` does not land clean**: take a defensive checkpoint with
  `bash .claude/scripts/git-snapshot.sh 646 --no-revert` before any repair attempt, repair at the
  source store (never in `.claude/**`), and redeploy. A genuine rollback to a pre-task tree uses
  `git-snapshot.sh`'s default reverting form per `context/contracts/recovery.md`.
