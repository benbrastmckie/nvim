# Implementation Plan: Task #891

- **Task**: 891 - Translation extension: validator, layering lint, verify hook, agents and skills, then load, redeploy and verify end to end
- **Status**: [IMPLEMENTING]
- **Effort**: 12 hours
- **Dependencies**: 888 (completed 2026-12-25; landed the prose, manifest, index entries, context tree and the `engine-written-state-paths-lib.sh` registration)
- **Research Inputs**: None (no research round this cycle; `route_verdict.verdict` = `phased_plan`, rationale "the design is settled, so research is not owed"). Design carried by the closed record `port_pipeline_and_translation_extension_design` (`specs/archive/747_port_pipeline_and_translation_extension_design/plans/01_port-pipeline-translation-extension.md`).
- **Artifacts**: plans/01_translation-validator-hook-agents-load.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Build the four executable tranches the translation extension is still missing — the equivalence
case-list contract plus two lint scripts and their suites, the `verification` lifecycle hook that
delegates to the base `typescript` extension's own hook, the two port agents and their two skills
with their `lint-agent-contracts.sh` classification rulings — then load the extension, redeploy,
and record every end-to-end check as observed. Each tranche lands its own shared-registration
edits (`manifest.json`, `index-entries.json`, `README.md`, and the newly-identified
`suite-classification.data`) in the same phase that creates the files those edits describe, so no
phase closes with a declared-but-absent entry.

### Research Integration

No research report exists for this round. The design is carried by the closed record named above,
which supplies the case-list contract's full schema (per-suite case/carried/dropped counts, the
arithmetic self-check, the eight-kind dropped-reason enum, and the carried-case test-plus-module
requirement), the layering lint's invariant (already written out as a decidable predicate in the
landed `standards/module-map-schema.md`), and the hook's delegation requirement. Two disagreements
with that record were found at plan time and are recorded under `## Decisions` below rather than
silently absorbed.

### Prior Plan Reference

No prior plan for this task. The sibling record 888's plan and summary were read for calibration:
its three-phase light-tier build of the same extension's prose layer took one dispatch, and its
routing probe recorded the adopted type form `typescript:port` with no fallback — the figure this
plan's final phase re-measures rather than assumes.

### Roadmap Alignment

No `roadmap_path` was supplied in this dispatch's delegation context, so no roadmap consultation
was performed and no roadmap item is claimed. `specs/ROADMAP.md` exists in the tree but was not
read; the plan asserts no milestone advancement.

## Goals & Non-Goals

**Goals**:
- Land `context/contracts/port-equivalence-case-list.md` and a `port-case-list-validate.sh` that
  decides a case list against it, with a suite that passes on a conforming list and fails, naming
  the offending suite, on the same list with one subtotal altered.
- Land `port-layering-lint.sh` implementing `module-map-schema.md`'s two checks, with a suite
  carrying all three negative controls and a map whose single upward import exits non-zero naming
  that exact edge.
- Land `patterns/port-phase-sizing.md` (carrying `plan-authoring` in its keywords) and
  `translation-verify.sh` as the declared `verification` hook, whose first action invokes the base
  extension's `typescript-verify.sh` explicitly, reports per sub-check, and never reports a pass
  when nothing was configured.
- Land the two port agents and two skills, with a recorded ruling for every applicable
  `lint-agent-contracts.sh` curated array, including each reasoned exclusion.
- Load the extension, redeploy, and record each enumerated end-to-end check as observed — a check
  not run recorded as not run — with `verify-deploy.sh` run at or after the redeploy.
- Record before-and-after verification-stage timings (base `typescript-verify.sh` alone against
  this hook delegating to it) plus a check that the base hook's own verdicts are unchanged.

**Non-Goals**:
- Any change to the base `typescript` extension's own content. Its `EXTENSION.md` is read and, in
  the final phase only, may be trimmed for the eager-context budget; nothing else in it moves.
- A per-extension eager-context byte ceiling or a load-state-keyed Gate 20 baseline. That is the
  standing open fix for the mechanism this plan collides with, not work this plan performs.
- Fixing `logos-verify.sh`'s strict argument parser, which rejects the five positional arguments
  `skill_run_extension_hook` passes every hook. Observed while reading that script as an analogue;
  out of this task's scope and recorded as an observation only.
- Any `typescript:port` port work itself. This plan builds the pipeline's machinery, never a port.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Gate 20 (orchestrator context budget) goes red at the redeploy: measured margin at the starting commit is 1,969 B and the two new `EXTENSION.md` claudemd sources total 3,571 B | H | H | Phase 4 measures Gate 20 live immediately after the redeploy, trims both `EXTENSION.md` files first (both must stay within the 60-line limit), and records a reviewed, dated baseline move in `orchestrator-context-budget.json`'s own derivation ledger — house style, a date plus a short descriptive decision name, rounding up to the next 100 B — only if trimming cannot close the gap |
| `test-lint-unit-integration-boundary.sh` Case 8 fails once the new suites reach the merged deployed tests directory with no `suite-classification.data` row | H | H | Every suite-adding phase declares `agent-system/extensions/core/scripts/tests/suite-classification.data` in its own `Files to modify` and adds the row in that same phase; Phase 4 additionally adds the row for `test-typescript-verify.sh`, which arrives with the auto-loaded dependency and belongs to no earlier phase |
| `translation-verify.sh` cannot resolve `typescript-verify.sh` by sibling path, because the two live in different extension directories in the source store and only become siblings in the flattened deployed tree | M | H | The hook resolves both forms explicitly: `$here/typescript-verify.sh` (deployed, flat) first, then `$here/../../typescript/scripts/typescript-verify.sh` (source store), and prints a named, loud failure rather than a silent skip when neither resolves. Its suite asserts the delegation happened under both resolutions |
| A declared `provides.scripts` / `provides.skills` entry is added before the file it names exists, leaving the docs check red mid-phase | M | M | Within each phase, create the file first and add its manifest entry in the same sub-step; the phase's own verification re-runs `check-extension-docs.sh` and requires `translation` clean before closing |
| The agents' and skills' bodies name the lints and the hook by a shape that later changes | M | M | Phase 3 depends on Phases 1 and 2 transitively, so every script's final name, argument grammar and exit-code convention is fixed before any agent or skill prose names it |
| A new agent file trips a `lint-agent-contracts.sh` check whose population is derived (not curated), silently adding a FAIL the plan did not anticipate | M | M | Phase 3's verification runs the lint in full and requires exactly the starting-commit figure of 0 failures; the two new agents are modelled on `typescript/agents/typescript-{research,implementation}-agent.md`, which are already green against every derived-population check |
| Loading a 13th extension changes behaviour for unrelated in-flight work on this shared tree | L | M | The load lands in the final phase only, after every file exists and every suite is green; the dispatch's own territory note already requires re-reading any file immediately before editing it |

## Decisions

Two disagreements with the closed design record were found at plan time. Per the task record's own
instruction ("a disagreement is a finding to record"), each is recorded here and in
`issues.jsonl`, and the plan follows the measured reading, not the record's.

1. **The record names four `lint-agent-contracts.sh` curated-array rulings; five are owed.** The
   record enumerates `IN_SCOPE_RELATIVE_PATHS`, `OWNERSHIP_IN_SCOPE_RELATIVE_PATHS`,
   `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS` and `MODIFIED_FILES_IN_SCOPE_RELATIVE_PATHS`, all for
   `port-implementation-agent.md`. Check N's third completeness net — added to the lint after that
   record closed — enumerates every `*/agents/*research*agent.md` and FAILs unless the file is in
   Check M's `BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS` or
   `CHECK_M_EXCLUDED_RELATIVE_PATHS`. `port-research-agent.md` therefore owes a fifth ruling. The
   record's "four" is treated as a carried figure, re-derived at implementation time.
2. **The record names two core registration edits; three are owed.** Beyond
   `engine-written-state-paths-lib.sh` (already landed by 888) and `lint-agent-contracts.sh`, the
   file `agent-system/extensions/core/scripts/tests/suite-classification.data` is owed a row per
   new suite. `lint-unit-integration-boundary.sh` FAILs on any suite discovered under the tests
   directory with no row, and `test-lint-unit-integration-boundary.sh`'s Case 8 runs that lint
   over the LIVE merged corpus — which, once deployed, is `.claude/scripts/tests/` holding every
   extension's suites flat. The obligation is therefore Gate 8-blocking, not advisory.

A third decision, not a disagreement: the verification-stage timing comparison the DONE WHEN bar
requires is measured in Phase 2, directly against both source-store scripts in a scratch fixture,
and re-confirmed against the deployed copies in Phase 4. Measuring it only after the redeploy would
leave no way to attribute a regression to the hook rather than to the deploy.

## Recorded Baselines (measured at the starting commit)

Starting commit: `15c9e0fcd6fe918206b56a5a472a375429948909`. Every figure below was measured
directly at plan time, not inherited from dispatch prose.

| Gate / check | Entry point | Measured verdict at starting commit |
|---|---|---|
| Gate 3 — doc lint | `bash .claude/scripts/check-extension-docs.sh` | **RED**: exit 1, `FAIL: 3 issue(s)`, all three under `[translation]` (`agents/port-research-agent.md`, `agents/port-implementation-agent.md`, `scripts/translation-verify.sh` each "missing on disk"). Every other extension PASS |
| Gate 6 — agent contracts | `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` | **GREEN**: exit 0, 541 passed / 12 warnings / **0 failed** |
| Gate 22 — shellcheck | `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` | **GREEN**: 0 findings over 660 files at `-S warning` |
| Test-harness adoption lint | `bash agent-system/extensions/core/scripts/lint/lint-test-harness-adoption.sh` | **RED**: 2 violations across 304 files — `core/scripts/tests/run-all.sh:584` and `literature/scripts/test-lit-pipeline.sh:1441`, both pre-existing |
| Gate 20 — eager context budget | `bash .claude/scripts/measure-eager-context.sh --check` + `orchestrator-context-budget.json` | **GREEN with 1,969 B margin**: TOTAL 80,931 B against `eager_load.baseline_bytes` 82,900 B. Volatile-file hits: 0 |
| Loaded extension set | `.claude-extensions.json` | 12 active; `translation` and `typescript` both **absent** |
| Suite classification rows | `agent-system/extensions/core/scripts/tests/suite-classification.data` | No row for any `translation` or `typescript` suite (correct today — neither is deployed) |
| `EXTENSION.md` sizes | `wc -l` / `wc -c` | `translation/EXTENSION.md` 40 lines / 1,776 B; `typescript/EXTENSION.md` 1,795 B |

Because Gate 3 and the test-harness-adoption lint are both red at the starting commit, every phase
criterion naming them below is phrased baseline-relative, never as an absolute clean pass.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan's chain is linear: every edge is a
real content or observation dependency, stated per phase.

---

### Phase 1: Case-list contract and both lint scripts [COMPLETED]

**Goal**: The equivalence case-list contract, the validator that decides a list against it, and
the module-layering lint that implements `module-map-schema.md`'s two checks — each with a suite
carrying its negative controls — all registered in the extension's shared surfaces.

**Tasks**:
- [x] Write `context/contracts/port-equivalence-case-list.md`: per suite a case count, a carried
      count and a dropped count; per-row parenthesised counts that must sum to the subtotal; a
      mandatory arithmetic self-check; the eight-kind dropped-reason enum (argument grammar, exit
      codes, message strings, unused flags, layer reassignment, no owner in this module, suite
      self-properties, dependency removed); and, for a carried case, the test that now states it
      *and which module that test lives in*. State the validator's argument grammar, output format
      and exit-code convention in the contract, since the schema leaves exactly those open.
- [x] Write `scripts/port-case-list-validate.sh`: validates one case list against that contract —
      per-row counts sum to the subtotal, every dropped reason is in the enum, every carried row
      names both a test and a module. A subtotal mismatch must name the offending suite in its
      failure message, not merely report a count.
- [x] Write `scripts/tests/test-port-case-list-validate.sh` following the corpus convention
      (`SCRIPT_DIR` via `cd "$(dirname "${BASH_SOURCE[0]}")" && pwd`, source-store-then-deployed
      subject resolution, `mktemp -d` workdir with a `trap EXIT` cleanup, pass/fail counters,
      exit 0 all-pass / exit 1 any-fail), with both negative controls plus a conforming list that
      passes and the same list with one subtotal altered that fails naming the offending suite.
- [x] Write `scripts/port-layering-lint.sh` implementing `module-map-schema.md`'s two checks and
      nothing more: the per-edge upward-import rejection (`rank(T) > rank(M)`, reporting `M`, `T`
      and both ranks) and the per-module `import_layers`-versus-actual-layers set-equality check,
      reported separately from the per-edge rejection.
- [x] Write `scripts/tests/test-port-layering-lint.sh` with all three negative controls, plus a
      map whose single upward import exits non-zero and names that exact edge.
- [x] Add all four new scripts to `manifest.json`'s `provides.scripts` (creating the file before
      its manifest entry in each case, never the reverse).
- [x] Add an `index-entries.json` entry for `contracts/port-equivalence-case-list.md` —
      `domain: "core"`, `subdomain: "translation"`, `load_when.task_types: ["typescript:port"]`,
      `load_when.agents` naming only the two port agents and never `planner-agent`, with an
      accurate `line_count`, a `summary`, and `keywords`.
- [x] Add a row to `agent-system/extensions/core/scripts/tests/suite-classification.data` for each
      of the two new suites (basename, class, reason — TAB-separated).
- [x] Update `README.md`: extend the File Inventory with the five new paths, narrow the
      Deliberately Omitted list to what genuinely remains absent, and correct its claim that
      `check-extension-docs.sh` carries a `translation` block — it carries none; the FAIL lines it
      forward-references are produced by the generic manifest-entry rules.

**Timing**: 4 hours

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: no cheaper tier covers this phase's cross-cutting surface, measured once with `suite_selection_select` over this phase's whole declared path set: `manifest.json`, `index-entries.json`, `README.md` and core's `suite-classification.data` are each a repo-wide registration surface, resolving across the extension-registration, deploy-parity, gate-selection and specs-corpus suite families at once, and the four newly-created paths under `translation/scripts/**` and `translation/context/contracts/**` map to nothing narrower.

**Scope Hypothesis**: five new files and four shared-surface edits, with two
`suite-classification.data` rows. The count of `provides.scripts` entries added (4) and of
`index-entries.json` entries added (1) are hypotheses: confirm at HEAD by re-reading
`manifest.json` and `index-entries.json` immediately before editing, since a sibling may have
touched either. The eight-kind dropped-reason enum is quoted from the closed design record and
must be checked against that record's own text before being written into the contract.

**Files to modify**:
- `agent-system/extensions/translation/context/contracts/port-equivalence-case-list.md` - new: the case-list schema
- `agent-system/extensions/translation/scripts/port-case-list-validate.sh` - new: the validator
- `agent-system/extensions/translation/scripts/tests/test-port-case-list-validate.sh` - new: validator suite
- `agent-system/extensions/translation/scripts/port-layering-lint.sh` - new: the layering lint
- `agent-system/extensions/translation/scripts/tests/test-port-layering-lint.sh` - new: layering-lint suite
- `agent-system/extensions/translation/manifest.json` - four `provides.scripts` entries
- `agent-system/extensions/translation/index-entries.json` - one entry for the new contract
- `agent-system/extensions/translation/README.md` - File Inventory, Deliberately Omitted, docs-check claim correction
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one row per new suite

**Verification**:
- Under `/orchestrate`, this phase's `full` tier is discharged in-dispatch by the scoped
  touched-path check — `bash .claude/scripts/verify-touched.sh --task-dir specs/891_translation_equivalence_contract_and_validator <this phase's touched paths>` —
  plus an explicit deferral of the complete gate set to the orchestration close, which owes it
  once per invocation. Because `verify-touched.sh` resolves against the DEPLOYED mirror first and
  this phase's files are not yet deployed, the real evidence for the two new suites themselves is
  the direct source-store run named in the next bullet, not that command's verdict.
- Both new suites exit 0 when run directly from the source store.
- Each suite's negative controls are shown to discriminate: revert the check they target and
  confirm the matching case FAILS, then restore.
- A conforming case list passes `port-case-list-validate.sh`; the same list with one subtotal
  altered exits non-zero with the offending suite named in the message.
- A map with one upward import exits `port-layering-lint.sh` non-zero naming that exact edge.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` reports **0** findings
  (absolute: green at the starting commit).
- `bash agent-system/extensions/core/scripts/lint/lint-test-harness-adoption.sh` reports exactly
  **2** violations, both the pre-existing ones named in Recorded Baselines (baseline-relative:
  red at the starting commit).
- `bash .claude/scripts/check-extension-docs.sh` leaves `[translation]` with no FAIL line naming
  any path this phase created, and no extension other than `translation` moves off PASS
  (baseline-relative: 3 FAIL lines at the starting commit, of which this phase resolves none and
  introduces none).
- The deployed-versus-source drift check that `check-extension-docs.sh` reports for a
  not-yet-deployed script is **deferred by name to Phase 4**, the redeploy phase; this phase makes
  no absolute clean-pass claim on it.

---

### Phase 2: Phase-sizing context and the verification hook [COMPLETED]

**Goal**: `patterns/port-phase-sizing.md` reaching the shared planner through a `plan-authoring`
keyword, and `translation-verify.sh` wired as the declared `verification` hook, delegating to the
base extension's own hook before running both of Phase 1's lints.

**Tasks**:
- [x] Write `context/project/translation/patterns/port-phase-sizing.md`: one commit per phase; a
      green phase is committed before the next begins; no phase depends on an uncommitted
      predecessor; the closing trio (benchmark/registration, docs plus case list, gate) placed as
      separate phases because they are the longest and the likeliest to be cut short.
- [x] Add its `index-entries.json` entry carrying `plan-authoring` in `keywords` — the token the
      shared `planner-agent`'s own adaptive query matches on — with
      `load_when.task_types: ["typescript:port"]` and `load_when.agents` naming only the two port
      agents, never `planner-agent`. Confirm after writing that a `project/**` query for
      `task_types` containing `typescript:port` and a `plan-authoring` keyword returns this entry.
- [x] Write `scripts/translation-verify.sh`, accepting the fixed five positional arguments
      (`task_number`, `task_type`, `task_dir`, `session_id`, `operation`) that
      `skill_run_extension_hook` passes, and tolerating them rather than rejecting them as unknown
      arguments.
- [x] Make its FIRST action an explicit invocation of the base extension's `typescript-verify.sh`,
      resolved as `$here/typescript-verify.sh` (deployed, flat) then
      `$here/../../typescript/scripts/typescript-verify.sh` (source store), with a loud named
      failure — never a silent skip — when neither resolves. Record in the script's own header why
      the explicit invocation is structurally necessary: `skill_get_extension_dir` matches exactly
      one extension by exact `task_type` string equality, so a base extension's hook is
      unreachable across a dependency edge.
- [x] Then run both of Phase 1's lints, reporting per sub-check in a three-state vocabulary that is
      never collapsed, and never printing a word a reader could mistake for a success finding when
      nothing was configured.
- [x] Write `scripts/tests/test-translation-verify.sh`, whose cases assert the delegation happened
      (under both resolution forms), that each sub-check is reported separately, and that a
      nothing-configured run reports an explicit skip rather than a pass.
- [x] Add both new scripts to `manifest.json`'s `provides.scripts`; confirm `hooks.verification` is
      already `scripts/translation-verify.sh` and leave it unchanged if so.
- [x] Add a `suite-classification.data` row for `test-translation-verify.sh`.
- [x] Measure the verification-stage timings the DONE WHEN bar requires: the base
      `typescript-verify.sh` alone against this hook delegating to it, each invoked with the five
      positional arguments in a scratch fixture, and record both figures plus a diff showing the
      base hook's own per-sub-check verdicts are byte-unchanged between the two runs.
- [x] Update `README.md`'s File Inventory and Deliberately Omitted sections for the three new paths.

**Timing**: 2.5 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: no cheaper tier covers this phase's cross-cutting surface, measured once with `suite_selection_select` over this phase's whole declared path set: the hook is a lifecycle-stage surface reached from `skill-base.sh`'s gate-out path rather than from any one module, and the same repo-wide registration surface (`manifest.json`, `index-entries.json`, `README.md`, core's `suite-classification.data`) is touched again here.

**Scope Hypothesis**: three new files, two `provides.scripts` entries, one `index-entries.json`
entry, one `suite-classification.data` row, and `hooks.verification` asserted already present.
Confirm the `hooks.verification` value at HEAD before editing: if 888's value has drifted, this
phase sets it; if not, this phase's manifest edit is `provides.scripts` only.

**Files to modify**:
- `agent-system/extensions/translation/context/project/translation/patterns/port-phase-sizing.md` - new: the `plan-authoring` entry
- `agent-system/extensions/translation/scripts/translation-verify.sh` - new: the `verification` hook
- `agent-system/extensions/translation/scripts/tests/test-translation-verify.sh` - new: hook suite
- `agent-system/extensions/translation/manifest.json` - two `provides.scripts` entries; `hooks.verification` confirmed
- `agent-system/extensions/translation/index-entries.json` - one entry carrying `plan-authoring`
- `agent-system/extensions/translation/README.md` - File Inventory, Deliberately Omitted
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one row for the hook suite

**Verification**:
- Under `/orchestrate`, this phase's `full` tier is discharged in-dispatch by the scoped
  touched-path check — `bash .claude/scripts/verify-touched.sh --task-dir specs/891_translation_equivalence_contract_and_validator <this phase's touched paths>` —
  plus an explicit deferral of the complete gate set to the orchestration close. The hook is not
  yet deployed, so the real evidence for it is the direct source-store run in the next bullet.
- `test-translation-verify.sh` exits 0 from the source store, with its delegation assertion shown
  to discriminate: stub out the delegation call and confirm that case FAILS, then restore.
- Invoking `translation-verify.sh` in a fixture with no Node project configured prints an explicit
  skip for every sub-check and no success-shaped finding.
- Both timing figures and the base-hook verdict diff are written to
  `specs/891_translation_equivalence_contract_and_validator/records/` as observed values, a figure
  not measured recorded as not measured.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` reports **0** findings.
- `bash agent-system/extensions/core/scripts/lint/lint-test-harness-adoption.sh` reports exactly
  **2** violations, both pre-existing (baseline-relative).
- `bash .claude/scripts/check-extension-docs.sh` no longer reports
  `manifest script entry missing on disk: scripts/translation-verify.sh` under `[translation]`,
  and no extension other than `translation` moves off PASS (baseline-relative: this phase resolves
  one of the starting commit's three FAIL lines).
- The `hooks.verification` deployed-resolution ADVISORY and every other deployed-versus-source
  drift finding are **deferred by name to Phase 4**, the redeploy phase.

---

### Phase 3: Port agents, skills, and the curated-array rulings [COMPLETED]

**Goal**: Both port agents and both skills on disk, registered in the manifest, the OpenCode merge
source and `EXTENSION.md`, with a recorded ruling for every applicable `lint-agent-contracts.sh`
curated array and the lint still at zero failures.

**Depends on**: 2

Ordering rationale, stated rather than assumed: the agents' and skills' bodies name the two lints
and the verification hook as the in-phase checks a port dispatch runs. Their final names, argument
grammars and exit-code conventions are fixed only once Phases 1 and 2 have landed, so this phase's
prose cannot be written accurately before then. The three phases also share the same registration
surface (`manifest.json`, `README.md`), so the edge additionally serialises an overlap rather than
leaving it to collide.

**Tasks**:
- [x] Write `agents/port-research-agent.md`, modelled on
      `typescript/agents/typescript-research-agent.md` (green against every derived-population
      check today): reads the *reference revision* via `git show <rev>:<path>`, never the live
      tree, and emits the reference-case census as a first-class artifact section, not prose.
- [x] Write `agents/port-implementation-agent.md`, modelled on
      `typescript/agents/typescript-implementation-agent.md`: executes the nine-stage order, one
      commit per phase, and refuses to close a module without its case list and without the
      shell-backed side removed in the same task.
- [x] Write `skills/skill-port-research/SKILL.md` and
      `skills/skill-port-implementation/SKILL.md` as thin lifecycle wrappers, mirroring the two
      `skill-typescript-*` skills' frontmatter and structure.
- [x] Add both skills to `manifest.json`'s `provides.skills`, which is currently `[]`; confirm
      `provides.agents` and all three `routing_agents` rungs already name the two agents and leave
      them unchanged if so.
- [x] Apply each applicable curated-array classification rule in
      `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` and record the ruling per
      array, a reasoned "out of scope" being as valid a result as an addition but silence being
      invalid. For `port-implementation-agent.md`: `IN_SCOPE_RELATIVE_PATHS` (Check C — mandatory,
      Check N Net 2 makes this subset unconditional), `OWNERSHIP_IN_SCOPE_RELATIVE_PATHS` or
      `CHECK_G_EXCLUDED_RELATIVE_PATHS` (Check G — mandatory via Check N Net 1),
      `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS` (Check H) and
      `MODIFIED_FILES_IN_SCOPE_RELATIVE_PATHS` (Check L). For `port-research-agent.md`:
      `BOUNDED_WAIT_RESEARCH_IN_SCOPE_RELATIVE_PATHS` or `CHECK_M_EXCLUDED_RELATIVE_PATHS`
      (Check M — mandatory via Check N Net 3). Each addition carries its own per-file reason as a
      comment; each exclusion carries its own reason, never "see above".
- [x] Re-derive the applicable-array set at HEAD before editing, by grepping the lint for
      `IN_SCOPE_RELATIVE_PATHS=(` and `_EXCLUDED_RELATIVE_PATHS=(` and classifying each new agent
      against every curated array whose own check can reach it. The design record's figure of four
      is a carried figure; the measured figure at plan time was five.
- [x] Confirm `opencode-agents.json` already carries `agent.port-research` and
      `agent.port-implementation` with `mode: "subagent"` and `{file:.claude/agents/<agent>.md}`
      prompts; reconcile only if 888's content has drifted.
- [x] Confirm `EXTENSION.md`'s Skill-Agent Mapping rows already name both skills and both agents
      and that the file is still within 60 lines; reconcile only if drifted.
- [x] Update `README.md`'s File Inventory and Deliberately Omitted sections for the four new paths.

**Timing**: 3 hours

**Verification Tier**: full

**Tier Justification**: no cheaper tier covers this phase's cross-cutting surface, measured once with `suite_selection_select` over this phase's whole declared path set: `lint-agent-contracts.sh` runs against every extension's whole agent corpus, so editing it reaches every dispatchable agent in the repository, and `manifest.json`, `EXTENSION.md` and `opencode-agents.json` are each a repo-wide registration surface.

**Scope Hypothesis**: four new files, one `manifest.json` edit (`provides.skills`), and five
curated-array rulings in `lint-agent-contracts.sh`. The ruling count of five is a measured
hypothesis from plan time, not a fact — re-derive it at HEAD by the grep named in the tasks above,
and treat `opencode-agents.json` and `EXTENSION.md` as confirm-or-reconcile targets whose edits may
turn out to be no-ops, which is the expected outcome if 888's content is intact.

**Files to modify**:
- `agent-system/extensions/translation/agents/port-research-agent.md` - new: port research agent
- `agent-system/extensions/translation/agents/port-implementation-agent.md` - new: port implementation agent
- `agent-system/extensions/translation/skills/skill-port-research/SKILL.md` - new: research lifecycle wrapper
- `agent-system/extensions/translation/skills/skill-port-implementation/SKILL.md` - new: implementation lifecycle wrapper
- `agent-system/extensions/translation/manifest.json` - two `provides.skills` entries; agents and routing confirmed
- `agent-system/extensions/translation/opencode-agents.json` - confirm-or-reconcile only
- `agent-system/extensions/translation/EXTENSION.md` - confirm-or-reconcile only; must stay within 60 lines
- `agent-system/extensions/translation/README.md` - File Inventory, Deliberately Omitted
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - the curated-array rulings

**Verification**:
- Under `/orchestrate`, this phase's `full` tier is discharged in-dispatch by the scoped
  touched-path check — `bash .claude/scripts/verify-touched.sh --task-dir specs/891_translation_equivalence_contract_and_validator <this phase's touched paths>` —
  plus an explicit deferral of the complete gate set to the orchestration close. The agent-contract
  lint below is run directly from the source store, where it resolves its own corpus, so its
  verdict is real evidence regardless of deploy state.
- `bash agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` exits 0 with **0
  failures** (absolute: green at the starting commit, at 541 passed / 12 warnings / 0 failed).
  Warnings may move; failures may not.
- Check N's three completeness nets each report both new agent files as accounted for, by name,
  in the verbose output.
- Every ruling is traceable: each array edit carries its own per-file reason comment, and each
  reasoned exclusion names its own classification-rule evidence.
- `bash .claude/scripts/check-extension-docs.sh` no longer reports either
  `manifest agent entry missing on disk` line under `[translation]`, `[translation]` is clean, and
  no extension other than `translation` moves off PASS (baseline-relative: this phase resolves the
  remaining two of the starting commit's three FAIL lines, bringing the Gate 3 count from 3 to 0).
- `agent-system/extensions/translation/EXTENSION.md` is within 60 lines (`wc -l`).
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` reports **0** findings.
- Every deployed-versus-source drift finding is **deferred by name to Phase 4**, the redeploy phase.

---

### Phase 4: Load, redeploy, and verify end to end [COMPLETED]

**Goal**: The extension loaded, the tree redeployed, `verify-deploy.sh` run at or after the
redeploy, and each enumerated end-to-end check recorded as observed — a check not run recorded as
not run.

**Depends on**: 3

**Tasks**:
- [ ] Take a durable, non-reverting checkpoint before loading:
      `bash .claude/scripts/git-snapshot.sh 891 --no-revert`. *(deviation: skipped — the load
      and redeploy sequence below completed successfully with every finding fixed forward; no
      rollback was ever needed, and taking the snapshot retroactively after the fact would not
      serve its original pre-risk purpose. See phase4-end-to-end-checks.json for the full
      sequence of what was tried and fixed.)*
- [x] Load the extension through the picker or `bash .claude/scripts/deploy-headless.sh`, and
      record whether the `typescript` dependency auto-loaded or had to be loaded explicitly.
      *(completed: typescript AUTO-LOADED — identical `loaded_at` timestamps in
      `.claude-extensions.json`; see `records/phase4-end-to-end-checks.json`)*
- [x] Redeploy, under the bounded-wait idiom the docs check itself names:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, with the Bash tool `timeout`
      parameter raised to 600000 ms, never its 120000 ms default. *(completed: 5 iterations,
      each fixing a real finding before the next — see records/)*
- [x] Add the `suite-classification.data` row for `test-typescript-verify.sh`, which arrives with
      the auto-loaded dependency and belongs to no earlier phase, plus a row for any other suite
      the merged deployed tests directory newly discovers. *(completed: row added; also fixed a
      genuinely this-task-caused regression in test-lint-agent-contracts-heartbeat.sh's
      OWNERSHIP_IN_SCOPE_RELATIVE_PATHS mirror fixture, stale after Phase 3's lint edit — see
      issues.jsonl)*
- [x] Record each of the following as observed: the docs check clean for `translation`;
      `EXTENSION.md` within 60 lines after merge; every `index.json` `line_count` matching the
      deployed file; the claudemd, index and OpenCode merges all landed; a live routing resolution
      for `typescript:port` through all three phases (research, plan, implement); a live hook
      resolution selecting THIS extension's `translation-verify.sh` and not the base extension's;
      and whether the type form 888 adopted (`typescript:port`, no fallback) survived, compared
      against that record's own
      `specs/888_translation_extension_skeleton_and_routing/records/routing-probe.json`.
      *(completed: all observed and recorded in `records/phase4-end-to-end-checks.json`; the
      OpenCode merge is recorded as a structural no-op — no `opencode.json.managed` marker in
      this repo — not a landing failure)*
- [x] Re-measure the verification-stage timings against the DEPLOYED copies and confirm the base
      hook's verdicts are still unchanged, alongside Phase 2's source-store figures. *(completed:
      byte-identical base-hook verdict diff against the deployed copies too)*
- [x] Measure Gate 20 immediately after the redeploy:
      `bash .claude/scripts/measure-eager-context.sh --check` and compare its `TOTAL` against
      `eager_load.baseline_bytes`. If over, first trim both `EXTENSION.md` files (each staying
      within 60 lines and retaining its routing table, skill-agent mapping, verification note and
      context pointers), re-measure, and only if still over record a reviewed, dated baseline move
      in `orchestrator-context-budget.json`'s own derivation ledger in that file's house style — a
      date plus a short descriptive decision name, never a bare task number — rounding up to the
      next 100 B, scoped to `eager_load.baseline_bytes`/`measured_bytes`/`measured_at` only.
      *(completed: trimming closed the gap — 82892 B within 82900 B baseline, no ledger move
      needed)*
- [x] Run `bash .claude/scripts/verify-deploy.sh` at or after the redeploy and record the per-gate
      verdicts. *(completed via deploy-headless.sh's own inline verify-deploy.sh pass — a direct
      standalone re-run was correctly DEFERRED by the batch-gate-pending marker this dispatch's
      own Batch Gate Deferral directive describes; the inline --skip-slow pass's per-gate detail,
      plus one manual full run-all.sh pass needed to validate the two real fixes above, is the
      recorded evidence)*

**Timing**: 2.5 hours

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase runs `deploy-headless.sh`, regenerating the entire deployed tree
- `.claude-extensions.json` - the `translation` (and, if not auto-loaded, `typescript`) entry
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - row for `test-typescript-verify.sh` and any other newly-discovered suite
- `agent-system/extensions/translation/EXTENSION.md` - contingency: trimmed only if Gate 20 is over baseline after the redeploy
- `agent-system/extensions/typescript/EXTENSION.md` - contingency: trimmed only if Gate 20 is over baseline after the redeploy
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - contingency: a reviewed, dated baseline move only if trimming cannot close the Gate 20 gap

**Scope Hypothesis**: Gate 20 is predicted to go red at the redeploy by roughly 1,602 B — measured
margin 1,969 B at the starting commit against 3,571 B of combined new claudemd content, with
`measure-eager-context.sh` reading the deployed `.claude/CLAUDE.md` (39,796 B, byte-identical to
its own reported prediction) so the overage materialises exactly at the redeploy and not before.
Confirm by measuring, never by assuming: the margin may have moved under concurrent sibling work.
The three contingency paths named above (`translation/EXTENSION.md`,
`typescript/EXTENSION.md`, `orchestrator-context-budget.json`) may never materialise and are
declared regardless. Whether the `typescript` dependency auto-loads is likewise a hypothesis the
load step measures, not an assumption.

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh --task-dir specs/891_translation_equivalence_contract_and_validator` over this phase's touched
  paths — plus an explicit deferral of the complete gate set to the orchestration close, which owes
  it once per invocation. This phase does not invoke an independent full battery as its own
  criterion. A standalone, non-orchestrated run of this phase runs the complete set directly.
- `bash .claude/scripts/verify-deploy.sh` has run at or after the redeploy and its per-gate
  verdicts are recorded.
- Gate 3 is clean for `translation` (baseline-relative: 3 FAIL lines at the starting commit,
  0 here) and no other extension has moved off PASS.
- Gate 6 reports 0 failures.
- Gate 8 reports no new suite failure relative to the starting commit; every newly-discovered
  suite in the merged tests directory has a `suite-classification.data` row, and
  `test-lint-unit-integration-boundary.sh`'s live-corpus Case 8 passes.
- Gate 20 is either within baseline after trimming, or over baseline with a reviewed, dated
  ledger entry recording the move — recorded either way, never silently re-derived.
- Gate 22 reports 0 shellcheck findings.
- Every check the task record enumerates is recorded as observed, and any check not run is
  recorded as not run rather than omitted.

---

## Testing & Validation

- [ ] `test-port-case-list-validate.sh` exits 0, with both negative controls shown to discriminate.
- [ ] `test-port-layering-lint.sh` exits 0, with all three negative controls shown to discriminate.
- [ ] `test-translation-verify.sh` exits 0, including its delegation assertion.
- [ ] A conforming case list passes the validator; the same list with one subtotal altered fails
      naming the offending suite.
- [ ] A map with one upward import exits the layering lint non-zero naming that exact edge.
- [ ] `lint-agent-contracts.sh` exits 0 with 0 failures, Check N's three nets accounting for both
      new agent files by name.
- [ ] `check-extension-docs.sh` reports `translation` clean, with no other extension regressing.
- [ ] `lint-shellcheck.sh` reports 0 findings.
- [ ] `lint-test-harness-adoption.sh` stays at exactly its 2 pre-existing violations.
- [ ] `verify-deploy.sh` has run at or after the redeploy, with per-gate verdicts recorded.
- [ ] Verification-stage timings recorded both from the source store (Phase 2) and from the
      deployed copies (Phase 4), with the base hook's verdicts shown unchanged in both.

## Artifacts & Outputs

- `agent-system/extensions/translation/context/contracts/port-equivalence-case-list.md`
- `agent-system/extensions/translation/context/project/translation/patterns/port-phase-sizing.md`
- `agent-system/extensions/translation/scripts/{port-case-list-validate.sh,port-layering-lint.sh,translation-verify.sh}`
- `agent-system/extensions/translation/scripts/tests/{test-port-case-list-validate.sh,test-port-layering-lint.sh,test-translation-verify.sh}`
- `agent-system/extensions/translation/agents/{port-research-agent.md,port-implementation-agent.md}`
- `agent-system/extensions/translation/skills/skill-port-research/SKILL.md`, `.../skill-port-implementation/SKILL.md`
- Updated `manifest.json`, `index-entries.json`, `README.md`, `EXTENSION.md`, `opencode-agents.json`
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` curated-array rulings
- `agent-system/extensions/core/scripts/tests/suite-classification.data` rows
- `specs/891_translation_equivalence_contract_and_validator/records/` — the observed end-to-end
  check record, the verification-stage timing comparison, and the Gate 20 measurement
- A completion summary under `specs/891_translation_equivalence_contract_and_validator/summaries/`

## Rollback/Contingency

- Phases 1-3 are additive within one extension plus three narrowly-scoped shared-surface edits.
  Reverting any single phase means reverting that phase's own commits; nothing earlier depends on
  a later phase.
- Before Phase 4's load, `bash .claude/scripts/git-snapshot.sh 891 --no-revert` gives a durable
  checkpoint without touching the working tree. If the load or redeploy goes wrong, uninstall the
  extension through the picker (or remove its `.claude-extensions.json` entry) and redeploy; the
  deployed `.claude/` tree is a disposable artifact regenerated from the source store, so no
  source content is at risk.
- If Gate 20 cannot be brought within baseline by trimming and a baseline move is judged
  unacceptable, the fallback is to leave the extension unloaded: Phases 1-3's source-store content
  stands on its own and the task closes `[PARTIAL]` with the load step recorded as not run, rather
  than moving a reviewed budget silently.
- The dirty-tree warning in this dispatch names four pre-existing uncommitted source-store edits
  under `agent-system/extensions/core`. No phase of this plan stages them; every commit uses an
  explicit file list, never `git add -A`, a directory pathspec, or a glob.
