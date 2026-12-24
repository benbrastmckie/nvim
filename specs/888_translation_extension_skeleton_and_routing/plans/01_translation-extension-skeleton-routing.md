# Implementation Plan: Task #888

- **Task**: 888 - Translation extension skeleton and routing
- **Status**: [IMPLEMENTING]
- **Effort**: 3.5 hours
- **Dependencies**: None
- **Research Inputs**: None this round; design carried by the closed design record
  `specs/archive/747_port_pipeline_and_translation_extension_design/plans/01_port-pipeline-translation-extension.md`
  (section "The Extension Design") and its report `reports/01_port-pipeline-translation-extension.md`
- **Artifacts**: plans/01_translation-extension-skeleton-routing.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Author the translation extension's seventeen prose and declaration files under
`agent-system/extensions/translation/` -- five root files and twelve context files -- register
its `index-entries.json` in core's engine-written-state path set, and close with the routing
probe for the compound task type `typescript:port`. Three phases, ordered by two real edges:
`index-entries.json` cannot carry accurate `line_count` values until the context files exist, and
the engine-written-state registration must land before `index-entries.json` is first committed.
The probe runs last because it measures the manifest this task commits.

### Research Integration

No research round ran this cycle. The design record's "The Extension Design" section supplies the
complete intended `manifest.json`, the per-file inventory with one-line purposes, and the
`index-entries.json` field rules (`load_when.task_types` is `["typescript:port"]` on every entry;
`load_when.agents` names only the two port agents, never `planner-agent`).

### Prior Plan Reference

No prior plan for this task. The design record is a settled design, not a template: its per-task
split placed the context files in two successor records (both since archived, their scope
absorbed here) and placed the `routing_agents` agent entries and the `hooks` manifest entry in two
later records. See Risks for the disagreement that second placement creates.

### Roadmap Alignment

No roadmap context was supplied with this dispatch.

## Goals & Non-Goals

**Goals**: the five root files at their named source-store paths, with `manifest.json` carrying
`name`, `task_type: "typescript:port"`, `dependencies: ["core","typescript"]`, all three
`routing_agents` phases explicit, `merge_targets` mirroring the typescript extension, and a
top-level `hooks` block naming `scripts/translation-verify.sh`; twelve context files, each with one
`index-entries.json` entry whose `line_count` matches the file; the translation
`index-entries.json` registered in `engine_written_state_paths()`;
`standards/module-map-schema.md` stating the import-direction invariant precisely enough that the
successor layering lint needs no further design; and the routing probe's five rungs resolved
through the live ladder, recorded verbatim, with the adopted type form stated.

**Non-Goals**: `patterns/port-phase-sizing.md` (deliberately outside this task's twelve context
files -- it belongs to the record that lands the verification hook); the two port agents, the two
skills, the two lints, `scripts/translation-verify.sh`, the equivalence-case contract, and the
`lint-agent-contracts.sh` classification rulings; loading the extension, redeploying, or any
`.claude/**` write.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The task's three acceptance criteria are mutually unsatisfiable this round (see below) | H | H | Resolved in favour of the FILES spec and the probe; the gate criterion is phrased with exactly three named, later-discharging exceptions |
| The stated member count for `engine_written_state_paths()` is one low | M | H | Phase 2's Scope Hypothesis re-measures at HEAD and updates the suite's hardcoded literal in the same phase |
| The probe cannot resolve against the live deployed tree (translation unloaded, typescript unloaded) | M | H | Probe runs the real ladder with `ROUTE_MANIFEST_ROOT` pointed at a staged root holding a copy of the committed source manifest |
| A sibling task edits the same core library concurrently | M | L | Re-read `engine-written-state-paths-lib.sh` immediately before editing; stage only this task's own hunks |

**The contradiction, stated plainly.** `check-extension-docs.sh` cannot be wholly clean for
`translation` this round. Rule B fails a `routing_agents` target resolvable to no
`provides.agents` entry and not deployed; Rule W fails a `hooks` script whose basename is absent
from `provides.scripts`; and `check_manifest_entries` fails any `provides` entry with no file on
disk. The FILES spec requires `routing_agents` entries naming two agents a later record owns and a
`hooks` block naming a script a later record owns, so some rule fails whichever way the manifest is
written. This plan commits the manifest the FILES spec describes -- because the probe measures that
manifest, which is the whole point of declaring all three phases explicitly -- declares the three
forward-referenced files in `provides.agents`/`provides.scripts` so Rules B and W pass, and accepts
exactly three named `check_manifest_entries` failures that discharge when their owning records land.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |

### Phase 1: The Twelve Context Files [COMPLETED]

**Goal**: Every context file exists with authored content, so Phase 2 can measure line counts.

**Tasks**:
- [x] Read the design record's "Per-file inventory" table for each file's one-line purpose; each
      file states that purpose as its own subject, never as a restatement of the table. *(completed)*
- [x] Write the context `README.md` (pointer index, loading strategy, scope boundary against the
      base `typescript` context tree), the five `domain/` idiom files, and the five `patterns/`
      files, each to its inventory purpose. *(completed)*
- [x] Write `standards/module-map-schema.md`: ordered layer names, per-module `imports` and
      `import_layers`, and the import-direction invariant -- a module may import any lower layer,
      and a same-layer module only when its own `imports` list names it. State the invariant as a
      decidable predicate over the schema's own fields, with the rejection condition for each half,
      so the successor layering lint has nothing left to design.

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: One selector pass over `scripts/tests/suite-selection-map.data` and
`suite-selection-noclass.data` across this phase's whole declared path set returns no row matching
`agent-system/extensions/translation/context/**`, and no basename-paired suite exists for a context
markdown file, so the covering check is the authoring read itself and the once-per-batch close owns
the OWED classification.

**Scope Hypothesis**: Twelve files, exactly the twelve context paths `specs/state.json`'s
`file_scope` for this task names. Confirm at HEAD, before writing, that
`patterns/port-phase-sizing.md` is absent from that set -- it is a later record's deliverable, and
writing it here would duplicate it.

**Files to modify**:
- `agent-system/extensions/translation/context/project/translation/README.md` - new: pointer index
- `agent-system/extensions/translation/context/project/translation/domain/argument-parsing.md` - new
- `agent-system/extensions/translation/context/project/translation/domain/exit-code-conventions.md` - new
- `agent-system/extensions/translation/context/project/translation/domain/jq-to-typed-data.md` - new
- `agent-system/extensions/translation/context/project/translation/domain/flock-to-typed-lock.md` - new
- `agent-system/extensions/translation/context/project/translation/domain/subprocess-policy.md` - new
- `agent-system/extensions/translation/context/project/translation/patterns/test-strategy-translation.md` - new
- `agent-system/extensions/translation/context/project/translation/patterns/known-failing-ledger.md` - new
- `agent-system/extensions/translation/context/project/translation/patterns/port-pipeline-stages.md` - new
- `agent-system/extensions/translation/context/project/translation/patterns/shared-registration-census.md` - new
- `agent-system/extensions/translation/context/project/translation/patterns/shell-native-seam.md` - new
- `agent-system/extensions/translation/context/project/translation/standards/module-map-schema.md` - new

**Verification**:
- All twelve files exist and are non-empty.
- `module-map-schema.md` states both halves of the import-direction invariant as a decidable
  predicate, with each half's rejection condition named.

---

### Phase 2: Root Files and the Core Registration [COMPLETED]

**Goal**: The five root files and the engine-written-state registration, with accurate line counts.

**Tasks**:
- [x] Re-read `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`
      immediately before editing (a sibling may have touched it this cycle), then add
      `"agent-system/extensions/translation/index-entries.json"` as a new literal member in
      alphabetical position, between the `solver` and `typescript` entries. This edit lands
      BEFORE `index-entries.json` is written, per the design record's ordering. *(completed:
      re-read confirmed unchanged since Phase 1's read)*
- [x] Measure `engine_written_state_paths() | length` at HEAD, then update every hardcoded count
      occurrence in `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh`
      (its case-(b) comment, its comparison, and both its pass/fail message strings) to the new
      value in this same phase. *(completed: measured 28 at HEAD, 29 after the edit; all four
      occurrences updated; source-store-mode suite run 14 passed, 0 failed)*
- [x] Write `manifest.json` per the design record's complete declaration, with `provides.agents`
      naming the two port agents, `provides.scripts` naming `translation-verify.sh`,
      `provides.context` naming `project/translation`, `provides.skills` and `provides.commands`
      empty, and `provides.rules` / `provides.hooks` empty by design (the latter distinct from the
      top-level `hooks` block). Verify it parses. *(completed: jq empty passes; deviation:
      altered -- first written with the design record's full eventual provides declaration (2
      skills, 6 scripts, 2 context dirs), corrected in Phase 3 once check-extension-docs.sh
      surfaced 11 FAILs instead of this task's own named 3; final provides matches this bullet's
      narrower instruction exactly)*
- [x] Write `README.md`: what the add-on adds, what it reuses from `typescript`, the per-asset
      table, and the KNOWN LIMITATION section. State that limitation against the live mechanism:
      `detect_task_type()` evaluates meta strong anchors before the `keyword_overrides` scan, and
      the meta anchor set is the literal list in `scripts/lib/task-type-detect.sh`'s
      `_dtd_strong_anchor_meta` (`.claude/`, `agent-system`, `agent system`, `skill.md`,
      `claude.md`, `manifest.json`, `state.json`, `slash command`, `subagent`, `task_type`,
      `keyword_overrides`) plus the `skill-<word>` / `<word>-agent` compound and the leading-slash
      command token. Read that list at HEAD and name what is actually there -- `specs/` is not a
      member of it, so do not claim it is. *(completed)*
- [x] Write `EXTENSION.md` as the `claudemd` merge source: routing row, skill-agent mapping,
      the one-line note that the `verification` hook wraps `typescript-verify.sh`, and
      read-on-demand context pointers. Keep it at or under 60 lines. *(completed: 40 lines)*
- [x] Write `index-entries.json` with exactly twelve entries, one per Phase 1 file, each carrying
      `path` relative to the context root, `domain: "project"`, `subdomain: "translation"`,
      `summary`, `keywords`, `line_count`, and `load_when.task_types: ["typescript:port"]`. Set
      `load_when.agents` to the two port agents only. Derive every `line_count` by running
      `agent-system/extensions/core/scripts/generate-context-line-counts.sh --write` rather than
      hand-counting. *(completed: ran via the deployed .claude/scripts/ copy with --only scoped to
      this task's twelve context paths; all 12 line_count values written, 0 mismatch after)*
- [x] Write `opencode-agents.json` mirroring the typescript extension's shape for the two agents. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: `engine-written-state-paths-lib.sh` is the cross-cutting surface -- sourced
by three independent commit-path consumers (`git-commit-scoped.sh`,
`orchestrate-cycle-postflight.sh`, `git-commit-phase.sh`) -- and one `suite_selection_select` call
over this phase's whole declared path set resolves to the broad classified-fallback set (~69
suites), so no cheaper tier's narrowed `run-all.sh --only` list covers it.

**Scope Hypothesis**: `engine_written_state_paths()` measures 28 members at this task's starting
commit -- four engine-written-state paths plus one per existing extension -- so the post-edit count
is 29, not the 28 the task description states. Confirm with
`source agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh && engine_written_state_paths | jq 'length'`
at HEAD before editing, and treat the measured value, not the description's, as the baseline.

**Files to modify**:
- `agent-system/extensions/translation/manifest.json` - new: the full declaration
- `agent-system/extensions/translation/README.md` - new: extension index and the known limitation
- `agent-system/extensions/translation/EXTENSION.md` - new: claudemd merge source, <= 60 lines
- `agent-system/extensions/translation/index-entries.json` - new: twelve context-index entries
- `agent-system/extensions/translation/opencode-agents.json` - new: two agent definitions
- `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` - add the
  translation `index-entries.json` literal
- `agent-system/extensions/core/scripts/tests/test-engine-written-state-paths-lib.sh` - update the
  hardcoded member count the library edit moves

**Verification**:
- `jq empty` passes on all three JSON files; `manifest.json` carries every key the Goals name.
- `engine_written_state_paths()` returns the measured count and includes the translation entry.
- `bash .claude/scripts/tests/run-all.sh --only test-engine-written-state-paths-lib.sh,test-index-entries-schema.sh`
  exits 0 -- the two directly-paired suites, run as an early signal, not as this phase's whole bar.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh --task-dir <task_dir>` over this phase's touched paths),
  with the full battery this tier names deferred to the orchestration close.
- `wc -l EXTENSION.md` is at most 60.
- Each of the twelve `index-entries.json` entries' `line_count` equals `wc -l` of its own file.

---

### Phase 3: The Routing Probe and the Extension-Docs Gate [COMPLETED]

**Goal**: Resolve all five routing rungs for `typescript:port` through the live ladder, record each
result verbatim, adopt a type form, and run the gate.

**Tasks**:
- [x] Stage a probe root under this session's scratch directory: `extensions/translation/manifest.json`
      copied verbatim from the committed source manifest, plus a copy or symlink of every
      `.claude/extensions/*/manifest.json` so core is present for the ladder's steps 3 and 4.
      *(completed)*
- [x] Source `.claude/scripts/lib/manifest-routing-lib.sh` with `ROUTE_MANIFEST_ROOT` set to that
      root and call `routing_lookup routing_agents <op> typescript:port` directly (never under
      command substitution) for each of `research`, `plan`, `implement`. Record
      `$_ROUTE_LAST_VALUE` and `$_ROUTE_LAST_VIA` verbatim for each. *(completed: all three
      noncore-exact to the declared target)*
- [x] Call `routing_lookup_flat hard_contracts typescript:port` the same way and record both
      globals verbatim -- the fallback decision moves this block's key, so its rung is measured too.
      *(completed: noncore-exact to ["port-equivalence-case-list.md"])*
- [x] Probe the lifecycle-hook rung: from a staged working directory holding a synthetic
      `.claude-extensions.json` marking `translation` active and
      `.claude/extensions/translation/manifest.json` copied from the committed source manifest,
      source `.claude/scripts/skill-base.sh` and call
      `skill_run_extension_hook verification 888 typescript:port <dir> <sid> plan`. Record
      `SKILL_HOOK_LAST_STATUS` and `SKILL_HOOK_LAST_PATH` verbatim. Note that
      `skill_get_extension_dir` matches `manifest.task_type` EXACTLY with no compound-base
      fallback, so this rung confirms the exact-match path and the `hooks.verification` read; a
      `skipped_not_executable` status naming `.claude/scripts/translation-verify.sh` is the
      expected and honest result while that script is a later record's deliverable, not a failure.
      *(completed: SKILL_HOOK_LAST_STATUS=skipped_not_executable, SKILL_HOOK_LAST_PATH=.claude/scripts/translation-verify.sh, matching expectation exactly)*
- [x] Run the live control the task description did not anticipate: resolve `lean4:lake` through
      the UNMODIFIED live ladder (no `ROUTE_MANIFEST_ROOT` override). The lean extension is loaded
      and declares compound `lean4:lake` / `lean4:version` keys in all three phases, so this
      confirms step 1's compound-exact handling against a real loaded manifest. Record the result
      and note that the description's premise -- that no compound-type extension is loaded -- is
      false at HEAD. *(completed: all three phases resolve noncore-exact against lean's own
      manifest; the description's premise is confirmed false)*
- [x] Decide the adopted type form. Keep `typescript:port` if every agent rung resolves
      `noncore-exact` to its declared target and the hook rung resolves to the expected path. Only
      if an agent rung or the hook rung fails, adopt the pre-authorized fallback: rename to the
      bare type `port`, moving `keyword_overrides` and `hard_contracts` to the bare key. No third
      form -- do not invent one. *(completed: typescript:port adopted; no fallback taken)*
- [x] Write every rung's verbatim result and the adopted form to
      `specs/888_translation_extension_skeleton_and_routing/records/routing-probe.json`, and carry
      them into the task summary. *(completed)*
- [x] Run `bash .claude/scripts/check-extension-docs.sh` and read the `translation` block.
      *(completed: surfaced that manifest.json's provides block was over-wide relative to Phase
      2's own task-list instruction, corrected in that phase's progress record; after correction,
      exactly the 3 named FAIL lines remain)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: full

**Scope Hypothesis**: Five rungs (three agent phases, `hard_contracts`, the lifecycle hook) plus
one live control. The expected adopted form is `typescript:port`, so
`agent-system/extensions/translation/manifest.json` is listed below as a contingency path that is
edited only if a rung fails and the bare-`port` fallback is taken; if no rung fails, that file is
not touched in this phase.

**Files to modify**:
- `specs/888_translation_extension_skeleton_and_routing/records/routing-probe.json` - new: the
  verbatim per-rung results and the adopted type form
- `agent-system/extensions/translation/manifest.json` - contingency only: rewritten to the bare
  type `port`, with `keyword_overrides` and `hard_contracts` rekeyed, if and only if an agent rung
  or the hook rung fails

**Verification**:
- `records/routing-probe.json` names all five rungs plus the control, each with its verbatim
  `_ROUTE_LAST_VALUE` / `_ROUTE_LAST_VIA` (or `SKILL_HOOK_LAST_*`) value, and states the adopted
  type form.
- `check-extension-docs.sh` reports no `FAIL:` line under the `translation` block other than
  exactly these three, each naming a file whose owning record is already ordered after this one:
  `manifest agent entry missing on disk: agents/port-research-agent.md`,
  `manifest agent entry missing on disk: agents/port-implementation-agent.md`, and
  `manifest script entry missing on disk: scripts/translation-verify.sh`. Any fourth `FAIL:` line
  under that block, or a `FAIL:` from Rule B, Rule W, Rule T, Rule U or Rule R, is this phase's own
  regression and must be fixed before the phase closes.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  over the paths Phases 1-3 actually touched (`bash .claude/scripts/verify-touched.sh --task-dir
  <task_dir>` over that set), with the complete gate set explicitly deferred to the orchestration
  close, which owns it once per invocation. A standalone, non-orchestrated run of this phase runs
  the complete set directly instead.

## Testing & Validation

- [ ] All twelve context files exist and are non-empty; each `index-entries.json` `line_count`
      matches its own file.
- [ ] `manifest.json`, `index-entries.json` and `opencode-agents.json` each parse.
- [ ] `engine_written_state_paths()` includes the translation entry at the measured member count,
      and `test-engine-written-state-paths-lib.sh` passes against that count.
- [ ] `EXTENSION.md` is at most 60 lines.
- [ ] `check-extension-docs.sh` shows no `translation` FAIL beyond the three named forward
      references.
- [ ] `module-map-schema.md` states the import-direction invariant as a decidable predicate.
- [ ] The probe's five rung results, the control, and the adopted type form are recorded verbatim
      and carried into the summary.

## Artifacts & Outputs

Seventeen new files under `agent-system/extensions/translation/`; two edits under
`agent-system/extensions/core/scripts/` (the library and its suite);
`specs/888_translation_extension_skeleton_and_routing/records/routing-probe.json`.

## Rollback/Contingency

Every file this plan creates is new, and the two core edits are a single array member and a numeric
literal in its suite. Reverting is deleting `agent-system/extensions/translation/` and reversing
those two edits; nothing is loaded or deployed, so no consuming repository sees any of it until a
later record loads the extension. If the probe fails a rung, take the pre-authorized bare-`port`
fallback rather than inventing a third form, and record the failing rung's verbatim output as the
reason.
