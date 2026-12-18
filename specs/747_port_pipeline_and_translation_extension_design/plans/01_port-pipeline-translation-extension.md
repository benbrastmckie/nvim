# Implementation Plan: Task #747

- **Task**: 747 - port_pipeline_and_translation_extension_design
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/747_port_pipeline_and_translation_extension_design/reports/01_port-pipeline-translation-extension.md
- **Artifacts**: plans/01_port-pipeline-translation-extension.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: 6b7b7a68d

## Overview

This plan does two separable things. First, it *is* the design: sections `## The Extension
Design` and `## The Emitted Batch` below specify the `translation` add-on extension concretely
enough that no design decision is left to an implementer — the manifest, a per-file inventory
with real source-store paths, the routing and merge-target entries, and the eleven task records
the build work decomposes into with their seven dependency edges. Second, its implementation
phases are the work the implement dispatch performs: re-derive the premise, author the proposal
packet, run the backlog-reconciliation audit, write a foreground-executable creation runbook,
perform the creation writes, and verify the result by reading `specs/state.json` back. This plan
writes no file under `agent-system/extensions/**`; the extension is designed here and built by
the emitted batch.

### Research Integration

Every design decision below traces to a finding in
`reports/01_port-pipeline-translation-extension.md`. The load-bearing ones:

- **The nine-stage pipeline** (Q1) is the stage order the port-implementation skill enforces;
  **phase sizing to survive a dropped dispatch** (Q1's final finding — seventeen phases, eleven
  dispatches, ten `partial` returns, nothing lost) is the single transferable rule and becomes a
  task-type-scoped plan-authoring context file rather than a skill.
- **The derived-type seam mechanism** (Q2) and the eight-kind dropped-reason taxonomy become the
  equivalence contract and its validator script.
- **Lifecycle-hook resolution is single-extension and exact-match** (Q4) forces the add-on to own
  a `verification` hook whose first action invokes `typescript-verify.sh` explicitly; dependency
  declaration alone never reaches it.
- **Admission is phase-blind** (Q5 item 3) is why the batch's shared-file contention is an
  explicit edge chain below rather than an expectation that admission will order around it.
- **Two of Q5's five failures are core-only and one is refuted** — recommendation 8 keeps those
  out of the extension's own build chain; they appear in the packet as independent records.

### Prior Plan Reference

No prior plan for this record. One closed record is used as the structural model for the
implement phase rather than as a template: `slice_build_task_set` produced a proposal packet,
pre-computed audit verdicts and a creation runbook for a set of successor records and their
edges, and recorded creation as owed by a foreground surface. Its calibration is carried: it
estimated 3.75 hours and spent 0.3, because the expensive part is the audit and the packet, not
the writes. Its measured surprises are carried as risks below (the audit returning 200-300
non-`scope-blind` verdicts per proposal; `--file-scope-add` being refused outside a postflight,
so `file_scope` must be written inside the creation write itself).

### Roadmap Alignment

`specs/ROADMAP.md` was not supplied as a `roadmap_path` in this dispatch and no `roadmap_flag`
was set, so no roadmap phases are added and no roadmap entry is authored. `ROADMAP.md` is still
declared as a coupled generated surface in Phase 5 — see that phase — because
`scripts/roadmap-integration.sh` reads `active_projects` directly (verified this round: it
selects non-terminal projects at two sites), so eleven new records move what the file renders.

## Premise Re-Validation

The dispatch's `Recorded Starting Position` block puts this record's description at 16 days old
and flags three lines matching the Carried-Figure Discipline's trigger shapes. Each was checked
against the research report and against live state; results stated whether or not they moved.

| Premise | Verdict at 6b7b7a68d |
|---|---|
| Source store is the edit target; `.claude/**` is a disposable deploy artifact | **Confirmed unchanged.** `.claude-extensions.json` carries a `source_dir` per loaded extension; the rule holds. This plan writes nothing under either tree. |
| sf1-engine is read-only evidence at `/home/benjamin/Projects/Sapience/sf1-engine` | **Confirmed by the research round**, which wrote nothing there. This plan reads it not at all; every figure it needs is already in the report. |
| 193 cases over seven suites, 126 carried, 67 dropped | **Confirmed by reconciliation, not restatement.** The research checked every per-suite subtotal and every parenthesised per-row count against `sf1-v2/kernel/src/outcome/README.md` and found no arithmetic discrepancy. Carried here from that reconciliation, not re-derived against the external checkout. |
| "It therefore collides in admission with the open records `migrate_mis_sited_agent_system_tasks`, `migrate_mis_sited_agent_system_task_delta` and `delete_memory_extension_and_repoint_refs`" | **MOVED. All three are closed.** Live `active_projects` contains none of them; all three sit under `specs/archive/` (`390_`, `481_`, `706_`). The named collision no longer exists and the do-not-batch instruction is moot for those three. The instruction's *reasoning* is preserved below for whatever records hold `specs/state.json` scope at implementation time. |
| The four live concurrent siblings (559, 878, 879, 884) | **Confirmed live this cycle**, all declaring paths under `agent-system/extensions/`. None overlaps this plan's `specs/**`-only footprint. Sibling 559 edits `audit-task-proposals.sh` and `multi-task-creation-standard.md`, which Phase 3 *calls*; see Risks. |
| The `typescript` extension's manifest shape (dependencies, task_type, provides, hooks, merge_targets, keyword_overrides) | **Confirmed unchanged** against `agent-system/extensions/typescript/manifest.json` and its 21-file tree this round. |
| The seam's four live sites | **Confirmed gone** by the research round (deleted at `c1af9dde`). The design below depends on the *mechanism*, recovered from `421dc9b3`'s diff, not on the sites. |

Two facts measured fresh this round, not carried from anywhere:

- `next_project_number` is **888**; `active_projects` holds **126** entries.
- `bash .claude/scripts/validate-state.sh --deep` at `6b7b7a68d`: **23 passed, 19 warnings, 0
  failed**. Not green. Every criterion below that names it is therefore phrased
  baseline-relative against this measurement.

## Goals & Non-Goals

**Goals**:

- Specify the `translation` add-on extension to a level where every emitted build task names real
  source-store paths and carries no open design question.
- Settle, on mechanical grounds, what the add-on reuses from the `typescript` extension and what
  it must add, including whether it declares `typescript` as a manifest dependency.
- Decompose the build work into task records whose `file_scope` is derived from this design, with
  every shared registration file named explicitly and shared-file contention expressed as
  dependency edges rather than left to admission.
- Emit the three core-only findings as their own records, not folded into the extension chain.
- Leave a durable, foreground-executable creation runbook on disk before any state write happens,
  so the batch survives an aborted or refused creation step.

**Non-Goals**:

- Writing any file under `agent-system/extensions/**`. The extension is designed here and built
  by the emitted batch.
- Writing or modifying anything in the sf1-engine checkout.
- Authoring roadmap entries. `ROADMAP.md` is regenerated, never hand-edited, and no milestone
  membership is proposed for the emitted records.
- Implementing any of the three core-only remedies. They are filed as records; their design is
  each record's own research phase.
- Porting any actual Bash script to TypeScript. The deliverable is the extension that would
  govern such a port, not a port.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The multi-task-creation standard's Foreground Requirement forbids an autonomous dispatch from filing records, while this record's description explicitly pre-authorizes filing and makes read-back of the edges a verification criterion. The standard states this exact collision is unsettled. | H | H | Phases 1-4 produce the packet, the verdicts and a complete foreground runbook *before* Phase 5 writes anything, so the work is recoverable under either reading. The route is surfaced as a non-blocking `user_decision`. |
| Sibling 559 is concurrently editing `audit-task-proposals.sh`, `backlog-reconciliation.md` and `multi-task-creation-standard.md` — the exact surfaces Phase 3 invokes and Phase 4 cites. | M | H | Phase 3 re-reads the script's usage header immediately before invoking it and records the invocation shape it actually used; Phase 1's baseline records the script's `git log -1` sha so a mid-run change is detectable rather than silent. |
| The audit returns 200-300 non-`scope-blind` verdicts per proposal (measured in the prior-art record), swamping a per-verdict disposition. | M | H | Phase 3 writes one disposition per *proposal*, not per verdict, with `scope-blind` entries collapsed to a count — the presentation posture `audit-task-proposals.sh`'s own header prescribes for a calling surface. |
| `update-task-status.sh --file-scope-add` is refused outside a research/plan/implement postflight, so the edge-only path cannot also set `file_scope`. | M | H | Each creation write carries its own `file_scope` inline (the prior-art record's own correction); `--depends-on-add` is used only for edges, with `preflight <N> edge_only` for a `not_started` target. |
| Eleven new `active_projects` entries change what `roadmap-integration.sh` renders and may add `validate-state.sh` warnings. | L | M | `ROADMAP.md` is declared in Phase 5 and regenerated there; the warning set is compared against the 19 measured at `6b7b7a68d` and every delta is named and attributed rather than absorbed. |
| The compound `task_type: "typescript:port"` is recommended on a read of two resolution functions, with no compound-type extension loaded anywhere to confirm end-to-end. | H | M | The first emitted build task's own closing criterion is a measured routing-resolution probe through both rungs plus the hook gate, before any later task depends on it; the fallback (bare `task_type: "port"` with all three `routing_agents` phases declared explicitly) is written into that task's description so it needs no new design round. |
| `detect_task_type`'s strong-anchor step precedes the `keyword_overrides` scan, so a port description naming `.claude/`, `specs/`, `manifest.json` or a `*-agent` token resolves to `meta` before the add-on's keywords are ever consulted. | M | H | Verified this round against `scripts/lib/task-type-detect.sh` (step 1 strong anchors, step 2 overrides). The design states the limitation rather than claiming keyword routing it does not have, and the build task's own criterion asserts override behaviour only for descriptions free of a meta anchor. |
| A gate run during this batch is a load detector rather than a correctness check — the research's strongest-evidenced finding, with four live siblings this cycle. | M | M | No phase here declares a full-battery invocation as its own criterion; the final phase defers the complete set to the orchestration close, and Phase 5's scoped check is named with its measured suite count so a load-induced red is distinguishable from a real one. |

## Decisions

**D1. The extension is named `translation` and declares `task_type: "typescript:port"`,
`dependencies: ["core", "typescript"]`.** Grounds: the research's Q4, verified independently
this round against `scripts/lib/manifest-routing-lib.sh`. Step 1 of the routing ladder matches a
non-core manifest on exact `task_type`; step 2 falls back to the part before the colon, so the
add-on declares only the phases whose agent differs from `typescript`'s and inherits the rest.
The dependency declaration is correct and necessary for the reused context and rule files to be
present, and is *not* sufficient for hooks — see D2.

**D2. The add-on owns a `verification` lifecycle hook whose first action invokes
`typescript-verify.sh` explicitly.** Grounds: `skill_get_extension_dir()` resolves exactly one
extension by exact `task_type` string equality and `skill_run_extension_hook()` runs exactly that
one manifest's script. Confirmed this round against
`docs/guides/creating-extensions.md`'s Lifecycle Hooks section, which states the gate verbatim as
`[ -n "$ext_task_type" ] && [ "$ext_task_type" = "$task_type" ]`. Hooks do not chain across a
dependency edge, so the base hook is otherwise unreachable. Hooks are non-blocking by design, so
wrapping loses nothing.

**D3. There is no `skill-port-planning` and no port planning agent. The planning obligation ships
as a task-type-scoped `plan-authoring` context file.** The research asks for "a port-planning
skill that sizes phases to survive a dropped dispatch"; this design satisfies the capability by a
different mechanism and records why. `planner-agent` already queries the deployed context index
for a `project/**` entry whose `load_when.task_types[]` contains the dispatch's own `task_type`
and whose `keywords[]` name `plan-authoring`, and reads every hit before decomposing phases. The
lean extension's `project/lean4/patterns/plan-authoring-gate-collisions.md` is the live precedent
(verified this round: `task_types: ["lean4"]`, `keywords` include `plan-authoring`,
`load_when.agents[]` naming only that domain's own agents). The rejected alternative — adding
`planner-agent` to a domain entry's `load_when.agents[]` — is the documented cross-domain-shared-agent
hazard: the adaptive query ORs its dimensions, so it would load port-planning content into every
other domain's plan dispatch. Reusing the shared planner keeps the plan phase's routing entry at
`planner-agent`, exactly as `typescript`'s does.

**D4. The add-on declares no rule file.** `typescript-rules.md` is reused unchanged via the
dependency. The port-specific obligations are not path-glob-scoped facts about a language; they
are phase-authoring and implementation-order obligations, which belong in the skills and the
contract. Declaring a second rule over the same `**/*.ts` glob would duplicate the base rule's
territory for no new path coverage.

**D5. The known-failing ledger ships as a pattern document, not as a script.** Recommendation 5
asks for "a known-failing ledger and a comparison-only verdict script". A ledger's corpus is the
*target* repository's own gate output and its verdict script must re-derive nothing of that
repository's semantics — both are target-specific by construction. Shipping a generic script
would either re-derive those semantics (the exact drift `gate-verdict.sh`'s header forbids) or be
an empty shell. The extension therefore ships the discipline — own the comparison, re-derive
nothing, fail on a stale entry and on any guard note, never let an entry legitimize the debt —
as `patterns/known-failing-ledger.md`, and the port-implementation skill requires the target repo
to realize it.

**D6. The three core-only findings are packet proposals with no edge onto the build chain.**
Recommendation 8 requires them as their own records; the description scopes the batch to "the
build work". Both are satisfied by filing them in the same packet with
`depends_on_slugs: []` and explicitly excluding them from the orchestrable unit. They are
additionally recorded as `issue-record.sh` entries carrying `suggested_channel: agent_system`,
which is the shape the multi-task-creation standard names for a candidate surfaced by an
autonomous dispatch.

**D7. Creation is performed, after the runbook exists.** The standard's Foreground Requirement
makes *confirmed* creation foreground-only and explicitly leaves the pre-authorized-`/orchestrate`
case unsettled; this record's description pre-authorizes it in terms that name the sanctioned
script and make read-back of the resulting edges a verification criterion. The plan treats that
description as the operator's prior confirmation, and orders the phases so the Foreground-
Requirement-compliant artifact (packet, verdicts, runbook) is complete and committed before any
write. A non-blocking `user_decision` surfaces the route.

## The Extension Design

### manifest.json

Source-store path `agent-system/extensions/translation/manifest.json`. The complete intended
content, modulo the `provides` arrays growing as each build task lands its own files:

```json
{
  "name": "translation",
  "version": "1.0.0",
  "description": "Bash-to-TypeScript port pipeline: staged port research, phase sizing that survives a dropped dispatch, equivalence case lists, and module-layering discipline, layered over the typescript extension",
  "task_type": "typescript:port",
  "dependencies": ["core", "typescript"],
  "provides": {
    "agents": ["port-research-agent.md", "port-implementation-agent.md"],
    "skills": ["skill-port-research", "skill-port-implementation"],
    "commands": [],
    "rules": [],
    "context": ["project/translation", "contracts"],
    "scripts": [
      "port-case-list-validate.sh",
      "port-layering-lint.sh",
      "translation-verify.sh",
      "tests/test-port-case-list-validate.sh",
      "tests/test-port-layering-lint.sh",
      "tests/test-translation-verify.sh"
    ],
    "hooks": []
  },
  "routing_agents": {
    "research": { "typescript:port": "port-research-agent" },
    "plan": { "typescript:port": "planner-agent" },
    "implement": { "typescript:port": "port-implementation-agent" }
  },
  "hard_contracts": {
    "typescript:port": ["port-equivalence-case-list.md"]
  },
  "merge_targets": {
    "claudemd": {
      "source": "EXTENSION.md",
      "target": ".claude/CLAUDE.md",
      "section_id": "extension_translation"
    },
    "index": { "source": "index-entries.json", "target": ".claude/context/index.json" },
    "opencode_json": { "source": "opencode-agents.json", "target": "opencode.json" }
  },
  "keyword_overrides": {
    "typescript:port": {
      "keywords": [
        "bash to typescript",
        "shell to typed",
        "port pipeline",
        "shell/native seam",
        "equivalence case list",
        "carried and dropped cases",
        "module layering map"
      ],
      "aliases": []
    }
  },
  "hooks": {
    "verification": "scripts/translation-verify.sh"
  }
}
```

Three notes an implementer would otherwise have to decide:

- `provides.rules` is deliberately `[]` (D4), and `provides.hooks` (the file-copy list) is
  deliberately `[]` and distinct from the top-level `hooks` block.
- `keyword_overrides` is declared on the full compound value `"typescript:port"`, because the
  scan echoes the manifest's own key verbatim as the resolved `task_type`. It carries no `meta`
  strong-anchor literal, and it is understood not to fire for a description containing one.
- `routing_agents.plan` names core's `planner-agent` (D3). Declaring all three phases explicitly,
  rather than relying on step 2's compound-base fallback onto `typescript`, is deliberate: the
  fallback is unproven end-to-end and the explicit declarations make the first build task's
  routing probe a check of this manifest rather than of the ladder.

### Per-file inventory

Every file, its one-line purpose, and its real source-store path. All paths are relative to the
repository root; `<ext>` abbreviates `agent-system/extensions/translation`.

**Root (5)**

| Path | Purpose |
|---|---|
| `<ext>/manifest.json` | The declaration above. |
| `<ext>/README.md` | Extension index: what the add-on adds, what it reuses from `typescript`, the per-asset table. |
| `<ext>/EXTENSION.md` | The `claudemd` merge source. Routing table, skill-agent mapping, context pointers. Hard ceiling 60 lines (`check-extension-docs.sh` Rule U). |
| `<ext>/index-entries.json` | Context-index entries for all 13 context files below. |
| `<ext>/opencode-agents.json` | OpenCode agent definitions for the two agents, mirroring `typescript`'s shape. |

**Agents (2)**

| Path | Purpose |
|---|---|
| `<ext>/agents/port-research-agent.md` | Reads the *reference revision* (`git show <rev>:<path>`), never the live tree, and emits the reference-case census as a first-class artifact section rather than prose. |
| `<ext>/agents/port-implementation-agent.md` | Executes the nine-stage order, one commit per phase, and refuses to close a module without its case list and without the shell-backed side removed in the same task. |

**Skills (2)**

| Path | Purpose |
|---|---|
| `<ext>/skills/skill-port-research/SKILL.md` | Research lifecycle wrapper: reference-revision resolution, shell-suite case census, layering-map read. |
| `<ext>/skills/skill-port-implementation/SKILL.md` | Implementation lifecycle wrapper: stage-order enforcement, per-phase commit discipline, the two lints as in-phase checks. |

**Contract (1)**

| Path | Purpose |
|---|---|
| `<ext>/context/contracts/port-equivalence-case-list.md` | The case-list schema: per suite a case count, carried count, dropped count and per-row parenthesised counts that must sum to the subtotal; a mandatory arithmetic self-check; a dropped reason from the eight-kind enum (argument grammar, exit codes, message strings, unused flags, layer reassignment, no owner in this module, suite self-properties, dependency removed); and for a carried case, the test that now states it *and which module it lives in*. |

**Context — `project/translation` (13)**

| Path | Purpose |
|---|---|
| `<ext>/context/project/translation/README.md` | Pointer index for the tree below; loading strategy; scope boundary against the base `typescript` tree. |
| `<ext>/context/project/translation/patterns/port-phase-sizing.md` | **The `plan-authoring` entry (D3).** One commit per phase; a green phase is committed before the next begins; no phase depends on an uncommitted predecessor; the closing trio (benchmark/registration, docs + case list, gate) placed as separate phases because they are the longest and the likeliest to be cut short. |
| `<ext>/context/project/translation/patterns/port-pipeline-stages.md` | The nine stages: governing record, machine-readable layering, reference-revision read, pure core, read/decide/apply, end-to-end on a generated real-size fixture, native wiring plus composition, seam removal, then benchmark/docs/gate. |
| `<ext>/context/project/translation/patterns/shell-native-seam.md` | The derived-type seam: an `as const` operation tuple from which the shell side's type is `Pick`-derived, last-part-wins composition, and the five-item checklist an entry must satisfy to leave the list. |
| `<ext>/context/project/translation/patterns/test-strategy-translation.md` | Behaviour through the module's `index.ts` only; a generated real-size fixture, never a copy; no write inside the checkout; table-driven fault and kill-point matrices; a negative control wherever a wrong check passes silently. |
| `<ext>/context/project/translation/patterns/known-failing-ledger.md` | The comparison-only verdict discipline (D5): own the comparison, re-derive nothing, fail on a stale entry and on any guard note, never let an entry legitimize the debt. |
| `<ext>/context/project/translation/patterns/shared-registration-census.md` | The categories of file every module task must edit — composition site, barrel export, budget registry, benchmark-registration module, package and diagnostics READMEs, and any tracked file the gate itself writes — with the instruction to resolve each against the target tree rather than carry a path. |
| `<ext>/context/project/translation/standards/module-map-schema.md` | The layering map's schema: ordered layer names, per-module `imports` and `import_layers`, and the invariant that a module may import any lower layer and a same-layer module only when its own imports list names it. |
| `<ext>/context/project/translation/domain/argument-parsing.md` | A script's `argv` grammar becomes a typed parameter; these cases are *expected* drops, so a research round does not try to carry them. |
| `<ext>/context/project/translation/domain/exit-code-conventions.md` | Exit statuses become a result union; a member of the union is an outcome the loop decides on, a rejected promise is a programming error. |
| `<ext>/context/project/translation/domain/jq-to-typed-data.md` | A `jq` pipeline's replacement is a module, not a library call: a schema layer, a model layer, and a store owning read-modify-write. |
| `<ext>/context/project/translation/domain/flock-to-typed-lock.md` | `flock` becomes a typed lock module at a low layer, with real-process concurrency tests and a negative control that fails with the lease removed. |
| `<ext>/context/project/translation/domain/subprocess-policy.md` | Which layer may start a process: a per-program, per-module table with conditions, enforced twice — by an import lint over the child-process module and by a process census at cutover. |

**Scripts (6, counting tests)**

| Path | Purpose |
|---|---|
| `<ext>/scripts/port-case-list-validate.sh` | Validates one case list against the contract: per-row counts sum to the subtotal, every dropped reason is in the enum, every carried row names a test and a module. |
| `<ext>/scripts/port-layering-lint.sh` | Import-direction check over a `module-map.json` conforming to `module-map-schema.md`. |
| `<ext>/scripts/translation-verify.sh` | The `verification` lifecycle hook (D2). First action: invoke the `typescript` extension's `typescript-verify.sh`. Then run both lints. Reports per sub-check, never a false pass when nothing is configured. |
| `<ext>/scripts/tests/test-port-case-list-validate.sh` | Suite for the case-list validator. |
| `<ext>/scripts/tests/test-port-layering-lint.sh` | Suite for the layering lint. |
| `<ext>/scripts/tests/test-translation-verify.sh` | Suite for the hook, including the delegation to `typescript-verify.sh`. |

**Total: 28 files** under `agent-system/extensions/translation/`, plus the two core registration
edits below.

### Routing-table and merge-target entries

- **`EXTENSION.md`** (merged into `.claude/CLAUDE.md` under `section_id: extension_translation`):
  a language-routing row for `typescript:port`, a skill-agent mapping table naming
  `skill-port-research`/`port-research-agent`, core's `planner-agent` for the plan phase and
  `skill-port-implementation`/`port-implementation-agent`, a one-line note that the `verification`
  hook wraps `typescript-verify.sh`, and read-on-demand context pointers. Must stay within 60
  lines.
- **`index-entries.json`** (merged into `.claude/context/index.json`): one entry per context file
  in the table above, each with `path` relative to the context root
  (`project/translation/...`, `contracts/port-equivalence-case-list.md`), an accurate `line_count`,
  `domain` from the enum (`project` or `core`), `subdomain: "translation"`, a `summary`, and
  `keywords`. `load_when.task_types` is `["typescript:port"]` on every entry;
  `load_when.agents` names only `port-research-agent` and `port-implementation-agent` — never
  `planner-agent` (D3). `patterns/port-phase-sizing.md` additionally carries `plan-authoring` in
  its `keywords`, which is the token `planner-agent`'s own query matches on.
- **`opencode-agents.json`** (merged into `opencode.json`): `agent.port-research` and
  `agent.port-implementation` keys with `mode: "subagent"`, a `prompt` of
  `{file:.claude/agents/<agent>.md}`, and tool grants mirroring `typescript`'s two entries.

### The two core registration edits

Both are outside `agent-system/extensions/translation/` and both are shared registration files in
exactly the sense the research established. They are named explicitly here so no emitted task
discovers them at admission time.

| Path | Edit |
|---|---|
| `agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh` | Add `agent-system/extensions/translation/index-entries.json` as a new literal member of `engine_written_state_paths()`'s array. Owed once, per `creating-extensions.md`'s own instruction; until it lands, this extension's `index-entries.json` reproduces the pre-widening drop. |
| `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` | Apply each of the four curated-array classification rules to `translation/agents/port-implementation-agent.md` and record the ruling per array (`IN_SCOPE_RELATIVE_PATHS`, `OWNERSHIP_IN_SCOPE_RELATIVE_PATHS`, `BOUNDED_WAIT_IN_SCOPE_RELATIVE_PATHS`, `MODIFIED_FILES_IN_SCOPE_RELATIVE_PATHS`). The lint infers scope for none of them; a reasoned "out of scope" is as valid a result as an addition, but silence is not. |

## The Emitted Batch

Eleven proposals. T1-T8 are the extension build and form one orchestrable unit chained by seven
edges; C1-C3 are the core-only findings and carry no edge in either direction (D6). Every
`file_scope` below is derived from the inventory above, not guessed, and names shared registration
files explicitly. Task type `meta` throughout; topic `core-agent-system`.

| # | Slug | Scope | `file_scope` (shared files in bold) | Ordered after |
|---|---|---|---|---|
| T1 | `translation_extension_skeleton_and_routing` | The five root files with empty `provides` arrays and an empty `entries` array; the `engine-written-state-paths-lib.sh` registration; a measured routing-resolution probe for `typescript:port` through both ladder rungs and the hook gate, with the bare-`port` fallback written into the description | `<ext>/manifest.json`, `<ext>/README.md`, `<ext>/EXTENSION.md`, `<ext>/index-entries.json`, `<ext>/opencode-agents.json`, **`agent-system/extensions/core/scripts/lib/engine-written-state-paths-lib.sh`** | — |
| T2 | `translation_idiom_mapping_context` | `project/translation/README.md` plus the five `domain/` idiom files and `patterns/test-strategy-translation.md`; their index entries | the 7 context files, **`<ext>/index-entries.json`**, **`<ext>/manifest.json`**, **`<ext>/README.md`** | T1 |
| T3 | `translation_pipeline_and_seam_context` | `patterns/port-pipeline-stages.md`, `patterns/shell-native-seam.md`, `patterns/known-failing-ledger.md`, `patterns/shared-registration-census.md`, `standards/module-map-schema.md`; their index entries | the 5 context files, **`<ext>/index-entries.json`**, **`<ext>/manifest.json`**, **`<ext>/README.md`** | T2 |
| T4 | `translation_equivalence_contract_and_validator` | The case-list contract, its validator and suite; the `hard_contracts` entry | `<ext>/context/contracts/port-equivalence-case-list.md`, `<ext>/scripts/port-case-list-validate.sh`, `<ext>/scripts/tests/test-port-case-list-validate.sh`, **`<ext>/index-entries.json`**, **`<ext>/manifest.json`**, **`<ext>/README.md`** | T3 |
| T5 | `translation_module_layering_lint` | The layering lint and its suite, against the schema T3 landed | `<ext>/scripts/port-layering-lint.sh`, `<ext>/scripts/tests/test-port-layering-lint.sh`, **`<ext>/manifest.json`**, **`<ext>/README.md`** | T4 |
| T6 | `translation_port_agents_and_skills` | The two agents, the two skills, their `routing_agents` and `opencode-agents.json` entries, and the four `lint-agent-contracts.sh` classification rulings | `<ext>/agents/port-research-agent.md`, `<ext>/agents/port-implementation-agent.md`, `<ext>/skills/skill-port-research/SKILL.md`, `<ext>/skills/skill-port-implementation/SKILL.md`, **`<ext>/opencode-agents.json`**, **`<ext>/manifest.json`**, **`<ext>/README.md`**, **`<ext>/EXTENSION.md`**, **`agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh`** | T5 |
| T7 | `translation_phase_sizing_and_verification_hook` | `patterns/port-phase-sizing.md` with its `plan-authoring` keyword and `task_types` scoping; the `verification` hook wrapping `typescript-verify.sh`, its suite, and the `hooks` manifest entry | `<ext>/context/project/translation/patterns/port-phase-sizing.md`, `<ext>/scripts/translation-verify.sh`, `<ext>/scripts/tests/test-translation-verify.sh`, **`<ext>/index-entries.json`**, **`<ext>/manifest.json`**, **`<ext>/README.md`** | T6 |
| T8 | `translation_extension_load_and_verify` | Load the extension (auto-loading `typescript`), redeploy, and verify end to end: `check-extension-docs.sh` clean for `translation`, the `EXTENSION.md` ceiling, index line counts, and a live routing/hook resolution against a probe task | **`` `__WHOLE_TREE__` ``**, **`.claude-extensions.json`** | T7 |
| C1 | `reviewed_subtractive_file_scope_correction` | A *reviewed* subtractive path for a wrong declared `file_scope` entry, preserving the additive-only design's no-false-negative constraint rather than reversing it | `agent-system/extensions/core/scripts/update-task-status.sh` | — |
| C2 | `phase_aware_batch_collision_admission` | Pass the dispatch phase into admission so a plan-phase dispatch, which writes only under `specs/`, is not deferred behind a sibling implementation | `agent-system/extensions/core/scripts/lib/batch-admission-lib.sh`, `agent-system/extensions/core/scripts/orchestrate-batch-admit.sh` | — |
| C3 | `load_aware_gate_verdicts` | Give a gate the load it is running under, or decline to charge a load-induced red, so a fixed spawn bound and a fixed benchmark band stop acting as load detectors | `agent-system/extensions/core/scripts/verify-deploy.sh`, `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` | — |

**Why the chain is a chain.** T2 through T7 each edit `<ext>/manifest.json`, `<ext>/README.md`
and (all but T5, T6) `<ext>/index-entries.json`. Those three files are the batch's shared
registration surface, and admission is phase-blind, so the contention is declared as six
sequential edges rather than left to produce six admission deferrals. T8's edges follow from
every file existing before the load. T1's `engine-written-state-paths-lib.sh` edit must precede
every `index-entries.json` write, which is why it sits in T1 rather than in T8.

**C1-C3 carry no edges and are not batched with T1-T8.** They touch core surfaces the add-on's
own boundary forbids it to reach; folding them into the chain would make an extension task edit
core.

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

Phases within the same wave can execute in parallel. This plan is fully sequential: each phase
consumes the artifact the previous one wrote.

---

### Phase 1: Re-derive the Design Baseline [COMPLETED]

**Goal**: Freeze, as data, every measured fact the packet's content and the edge graph depend on,
so a later phase never guesses and a mid-run change by a sibling is detectable.

**Tasks**:
- [x] Record `git rev-parse HEAD`, `next_project_number`, and `active_projects | length`. *(completed)*
- [x] Enumerate `agent-system/extensions/typescript/` and record the file count and the manifest's
      `provides`, `routing_agents`, `merge_targets`, `keyword_overrides` and `hooks` blocks, so the
      reuse/add split in `## The Extension Design` is checked against the tree rather than against
      the report.
- [x] Record the current member list of `engine_written_state_paths()` and confirm
      `agent-system/extensions/translation/index-entries.json` is absent from it.
- [x] Record the four curated array names in `lint-agent-contracts.sh` and their current member
      counts.
- [x] Record `git log -1 --format=%h` for `audit-task-proposals.sh`,
      `multi-task-creation-standard.md` and `backlog-reconciliation.md` (sibling 559's territory).
- [x] Re-confirm that `migrate_mis_sited_agent_system_tasks`,
      `migrate_mis_sited_agent_system_task_delta` and `delete_memory_extension_and_repoint_refs`
      are absent from `active_projects`, and list every open record whose `file_scope` names
      `specs/state.json` or `specs/TODO.md`, since that is the live collision set the description's
      do-not-batch instruction was reasoning about.
- [x] Write all of the above to `records/01_design-baseline.json` and commit. *(completed)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts the `typescript` extension is 21 files and that
`active_projects` holds 126 entries with `next_project_number` 888 — figures measured at
`6b7b7a68d` during plan authoring and carried here from that measurement. Confirm by re-running
`find agent-system/extensions/typescript -type f | wc -l` and the two `jq` reads at HEAD and
recording the observed values; a delta is data for the packet, not an error.

**Tier Justification**: the only output is one JSON file under `specs/`, for which
`suite_selection_select` returns `__FULL_SWEEP__` alone (measured at plan time over this phase's
whole declared path set) — no suite covers it; `jq empty` over the written file is the covering
check, run together with the diff read-through the tier's row prescribes.

**Files to modify**:
- `specs/747_port_pipeline_and_translation_extension_design/records/01_design-baseline.json` - created; the frozen measurement set

**Verification**:
- `jq empty` over the written file exits 0 and every key above is present and non-null.
- Each recorded figure is the observed value at HEAD, with any delta from this plan's premise
  table named explicitly in the file.

---

### Phase 2: Author the Proposal Packet [COMPLETED]

**Goal**: Turn `## The Emitted Batch` into a machine-readable packet with a full description per
proposal, so the creation write and the runbook both read from one source.

**Tasks**:
- [x] For each of the eleven slugs, write `title`, the full `description`, `task_type`, `topic`,
      `file_scope` (copied from the table above, with every path re-checked against the baseline
      and the inventory), and `depends_on_slugs`.
- [x] Give each description the source-store/deploy-boundary paragraph, the redeploy instruction
      with the bounded-wait idiom, and the no-task-number / no-record-versioning constraint, since
      every T-record's deliverable lands under `agent-system/**`.
- [x] Write T1's description to carry the routing-probe criterion and the bare-`port` fallback in
      full, so no later record needs a new design round if the compound type does not resolve.
- [x] Write C1-C3's descriptions to state the finding, its grounds, and the named core surface,
      and to state explicitly that a core-only ruling is a finding and not a deferral.
- [x] Record the intended creation order and the seven edges as explicit `(from_slug, to_slug)`
      pairs.
- [x] Write `records/01_task-set-packet.json` and commit. *(completed)*

**Timing**: 1.25 hours

**Depends on**: 1

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts eleven proposals and seven edges. Confirm with
`jq '.proposals | length'` and `jq '.edges | length'` over the written packet and by checking that
every `depends_on_slugs` member resolves to a `proposals[].slug` in the same file.

**Tier Justification**: the only output is one JSON file under `specs/`, for which
`suite_selection_select` returns `__FULL_SWEEP__` alone (measured at plan time over this phase's
whole declared path set) — no suite covers it; `jq empty` plus the slug-resolution check above is
the covering check, run with the tier's own diff read-through.

**Files to modify**:
- `specs/747_port_pipeline_and_translation_extension_design/records/01_task-set-packet.json` - created; eleven proposals, creation order, seven edges

**Verification**:
- `jq empty` exits 0; `.proposals | length` is 11; `.edges | length` is 7.
- Every `depends_on_slugs` member and every edge endpoint resolves to a slug in the same file.
- No proposal's `file_scope` is empty, and no entry names a path under `.claude/`.
- The dependency graph over `edges` is acyclic (verified by a topological walk, not asserted).

---

### Phase 3: Run the Backlog-Reconciliation Audit [COMPLETED]

**Goal**: Produce the audit evidence the creation write's gate requires, plus one reasoned
disposition per proposal.

**Tasks**:
- [x] Re-read `audit-task-proposals.sh`'s usage header immediately before invoking it, and compare
      its `git log -1` sha against the one Phase 1 recorded; if it moved, record the change and use
      the current header's invocation shape.
- [x] Run the audit over the whole set via the proposal-time call shape
      (`--proposals-file`), with each proposal's `id` set to the exact slug the creation write will
      use, so `state-write.sh --audit-verdict` finds a covering entry per new entry.
- [x] Write the raw verdicts to `records/01_audit-verdicts.ndjson`. *(completed: 11 lines, 1,133 verdicts)*
- [x] Write one disposition per *proposal* to `records/01_audit-dispositions.md`, with
      `scope-blind` verdicts collapsed to a count rather than expanded per record, and with any
      `duplicate-of-open` / `subset-of-open` / `overlaps-open` verdict against a shared-path
      artifact named as such with its semantic score.
- [x] Commit both files. *(completed)*

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Scope Hypothesis**: the prior-art record measured 200-300 non-`scope-blind` verdicts per
proposal from this same script (carried from `specs/archive/698_slice_build_task_set`'s summary,
Plan Deviations, task 2.2). Confirm by counting the emitted verdicts per proposal and recording
the observed figure; the disposition granularity is one per proposal regardless of the count.

**Tier Justification**: both outputs are files under `specs/`, for which
`suite_selection_select` returns `__FULL_SWEEP__` alone (measured at plan time over this phase's
whole declared path set) — no suite covers them; per-line `jq empty` over the NDJSON plus the
id-coverage check below is the covering check, run with the tier's own diff read-through.

**Files to modify**:
- `specs/747_port_pipeline_and_translation_extension_design/records/01_audit-verdicts.ndjson` - created; raw audit output, one verdict per line
- `specs/747_port_pipeline_and_translation_extension_design/records/01_audit-dispositions.md` - created; one reasoned disposition per proposal

**Verification**:
- Every line of the NDJSON parses under `jq empty`.
- Every one of the eleven slugs appears as a `.proposal.id` at least once, so no new entry will
  trip `state-write.sh`'s exit-5 audit-evidence gate.
- The dispositions file carries exactly eleven proposal headings and names a ruling for each.

---

### Phase 4: Write the Creation Runbook [COMPLETED]

**Goal**: Leave a complete, foreground-executable runbook on disk and committed *before* anything
is written to `specs/state.json`, so the batch is recoverable whichever way the creation route is
decided.

**Tasks**:
- [x] Write the exact `state-write.sh` invocation per proposal, with `--allocate-into`, the
      `file_scope` set inline in the same write (never a follow-on `--file-scope-add`, which is
      refused outside a postflight), `--audit-verdict records/01_audit-verdicts.ndjson`, the
      session id, and `--regen-todo`.
- [x] Write the exact `update-task-status.sh --depends-on-add` invocation per edge, using
      `preflight <N> edge_only` for a `not_started` target as the no-op replay the flag requires.
- [x] Write the read-back verification commands and the `validate-state.sh --deep` baseline
      comparison against 23/19/0 at `6b7b7a68d`.
- [x] Write the abort and rollback procedure, including what to do if a write partially lands. *(completed)*
- [x] Run every creation and edge command under `--dry-run` and record each exit status in the
      runbook. No real write happens in this phase. *(deviation: altered -- the 11 creation dry-runs all returned 0 pre-write; the 7 edge dry-runs are structurally impossible pre-creation, since --depends-on-add refuses a nonexistent predecessor by number (measured, exit 1), and were relocated into the creation sequence immediately before each real call)*
- [x] Write `records/01_creation-runbook.md` and commit. *(completed)*

**Timing**: 0.75 hours

**Depends on**: 3

**Verification Tier**: local

**Scope Hypothesis**: this phase asserts that eleven creation commands and seven edge commands
each return 0 under `--dry-run`. Confirm by running each and recording its exit status in the
runbook; a non-zero status is a finding that sends the phase back to the packet, not something to
note and pass.

**Tier Justification**: the only output is one markdown file under `specs/`, for which
`suite_selection_select` returns `__FULL_SWEEP__` alone (measured at plan time over this phase's
whole declared path set) — no suite covers it; the eighteen `--dry-run` invocations recorded above
are the covering check, run with the tier's own diff read-through.

**Files to modify**:
- `specs/747_port_pipeline_and_translation_extension_design/records/01_creation-runbook.md` - created; one command per proposal and per edge, dry-run verified, plus abort and rollback

**Verification**:
- Every one of the eighteen commands is present verbatim and carries a recorded `--dry-run` exit
  status of 0.
- The runbook names the audit-verdict file, the session id, and the read-back commands, and is
  executable by a foreground operator with no further composition.

---

### Phase 5: Create the Records and the Edges [COMPLETED]

**Goal**: Perform the creation writes and the edge writes, and confirm the result by reading
`specs/state.json` back rather than by trusting an exit code.

**Tasks**:
- [x] Re-read `specs/state.json` immediately before the first write — four siblings share this
      tree this cycle — and re-confirm `next_project_number` against Phase 1's baseline.
- [x] Take a durable, non-reverting checkpoint before the first write
      (`bash .claude/scripts/git-snapshot.sh 747 --no-revert`).
- [x] Run the eleven creation commands from the runbook in the recorded order. *(completed: allocated 888-898, every call exit 0)*
- [x] Run the seven edge commands. *(completed: each dry-run 0 then real 0)*
- [x] Read `specs/state.json` back: every slug present with a non-null title, a non-empty
      `file_scope`, an `audit_verdict` field, and the expected `dependencies` array.
- [x] Regenerate `specs/TODO.md` and `specs/ROADMAP.md`, and state the conclusion for
      `ROADMAP.md` explicitly: no milestone membership is proposed for any new record, so the
      regeneration is expected to add rows and nothing else.
- [x] Commit the state, TODO and roadmap changes as this phase's single commit. *(deviation: altered — specs/state.json and specs/TODO.md were already swept into a concurrent sibling's commit f7d421eb0 before this phase's own commit fired; this phase's commit therefore carries specs/ROADMAP.md and this task's own directory)*

**Timing**: 0.75 hours

**Depends on**: 4

**Verification Tier**: local

**Commit Mode**: atomic-batch

**Scope Hypothesis**: this phase asserts the new records occupy numbers 888-898, derived from
`next_project_number` 888 measured at `6b7b7a68d`. Confirm against the value re-read immediately
before the first write; a sibling that allocated in the meantime shifts the range, which is data
for the summary rather than an error.

**Tier Justification**: `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md
specs/ROADMAP.md` — 107 suites selected, measured at plan time by running
`suite_selection_select` once over this phase's whole declared path set; no script's code changes
in this phase, so that selection plus `validate-state.sh --deep` covers the edit's whole known
blast radius without a full-battery sweep.

**Files to modify**:
- `specs/state.json` - eleven new `active_projects` entries with inline `file_scope` and `audit_verdict`, and seven `dependencies` edges
- `specs/TODO.md` - regenerated
- `specs/ROADMAP.md` - regenerated; coupled generated surface, since `roadmap-integration.sh` reads `active_projects` directly

**Verification**:
- `specs/state.json` read back shows all eleven slugs, each with a non-null title, a non-empty
  `file_scope` matching the packet, and an `audit_verdict` field.
- The seven edges are present in the target records' `dependencies` arrays, read from the file —
  not inferred from a write's exit code.
- The dependency graph over the eleven new records is acyclic, and C1-C3 carry no edges in either
  direction.
- `bash .claude/scripts/validate-state.sh --deep`: 0 failed, and the warning count compared
  against the 19 measured at `6b7b7a68d`, with every delta named and attributed to this task's own
  writes or to a sibling's.
- `bash .claude/scripts/verify-touched.sh specs/state.json specs/TODO.md specs/ROADMAP.md` exits
  0, or any failure is attributed by name — a red at the same paths at `6b7b7a68d` is a
  pre-existing or load-induced condition, not this phase's regression.

---

### Phase 6: Close the Record [COMPLETED]

**Goal**: Write the summary, record the issue-log entries the standard requires for the three
core-only candidates, and discharge this task's closing verification.

**Tasks**:
- [x] Write the implementation summary: what was created, the eleven numbers actually allocated,
      the seven edges, every premise that moved, and the audit's own verdict counts.
- [x] Record one `issue-record.sh` entry per core-only finding with
      `suggested_channel: agent_system`, and one per build-chain candidate with
      `suggested_channel: follow_up_task` where the record was not created, so the evidence chain
      the multi-task-creation standard names is complete either way.
- [x] Record the dispatch's own issue-log entries for anything that arose during the run, or
      attest explicitly in the summary that nothing did.
- [x] Run the scoped touched-path check over this task's own paths and record the result. *(completed: 1 suite selected, 1 passed, 0 owed, exit 0)*

**Timing**: 0.5 hours

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `specs/747_port_pipeline_and_translation_extension_design/summaries/01_port-pipeline-translation-extension-summary.md` - created; the completion summary
- `specs/state.json` - summary artifact link at postflight
- `specs/TODO.md` - regenerated

**Verification**:
- `bash .claude/scripts/validate-artifact.sh specs/747_port_pipeline_and_translation_extension_design/summaries/01_port-pipeline-translation-extension-summary.md summary`
  exits 0.
- `bash .claude/scripts/verify-touched.sh` over this phase's own declared paths exits 0, or any
  failure is attributed by name against the `6b7b7a68d` baseline.
- The complete gate set is **deferred to the orchestration close** (the once-per-invocation batch
  gate stage), not independently invoked by this dispatch. Under a standalone, non-orchestrated
  run with no such close to defer to, `bash .claude/scripts/verify-deploy.sh` runs here directly
  instead.

---

## Testing & Validation

- [ ] `records/01_design-baseline.json`, `records/01_task-set-packet.json` and every line of
      `records/01_audit-verdicts.ndjson` parse under `jq empty`.
- [ ] The packet holds eleven proposals and seven edges; every `depends_on_slugs` member and every
      edge endpoint resolves to a slug in the same file; the graph is acyclic.
- [ ] No proposal's `file_scope` is empty and no entry names a path under `.claude/`.
- [ ] Every one of the eleven slugs appears as an audit `.proposal.id`, so no creation write trips
      the exit-5 audit-evidence gate.
- [ ] All eighteen runbook commands return 0 under `--dry-run` before any real write.
- [ ] `specs/state.json`, read back after the writes, carries all eleven records with non-null
      titles, non-empty `file_scope` and the seven edges.
- [ ] `bash .claude/scripts/validate-state.sh --deep`: 0 failed; warnings compared against 19 at
      `6b7b7a68d` with every delta named.
- [ ] `bash .claude/scripts/validate-artifact.sh <plan> plan` and `<summary> summary` both exit 0.
- [ ] The complete gate set is discharged once by the orchestration close.

## Artifacts & Outputs

- `specs/747_port_pipeline_and_translation_extension_design/plans/01_port-pipeline-translation-extension.md` — this plan, carrying the extension design.
- `specs/747_port_pipeline_and_translation_extension_design/records/01_design-baseline.json` — the frozen measurement set.
- `specs/747_port_pipeline_and_translation_extension_design/records/01_task-set-packet.json` — eleven proposals, creation order, seven edges.
- `specs/747_port_pipeline_and_translation_extension_design/records/01_audit-verdicts.ndjson` — raw backlog-reconciliation verdicts.
- `specs/747_port_pipeline_and_translation_extension_design/records/01_audit-dispositions.md` — one reasoned disposition per proposal.
- `specs/747_port_pipeline_and_translation_extension_design/records/01_creation-runbook.md` — the foreground-executable runbook.
- `specs/747_port_pipeline_and_translation_extension_design/summaries/01_port-pipeline-translation-extension-summary.md` — the completion summary.
- Eleven new `active_projects` entries and seven dependency edges in `specs/state.json`, with
  `specs/TODO.md` and `specs/ROADMAP.md` regenerated.

## Rollback/Contingency

Phases 1-4 write only new files under this task's own directory; reverting them is deleting those
files and the commits that added them, with nothing else affected.

Phase 5 is the only phase that mutates shared machine state. It takes a durable, non-reverting
checkpoint first (`bash .claude/scripts/git-snapshot.sh 747 --no-revert`) rather than the default
reverting form, which is reserved for a genuine rollback. If a creation write lands partially —
some records created, some not — the runbook's abort section governs: do not retry the whole
sequence, which would double-allocate; re-read `specs/state.json`, identify which slugs landed,
and resume from the first missing one. If a rollback of the landed records is genuinely needed,
that is a snapshot-then-rollback procedure per `context/contracts/recovery.md`'s rollback rung,
and the snapshot taken at the head of the phase is the restore point.

Because Phases 1-4 complete and commit the packet, the verdicts and the runbook before Phase 5
writes anything, abandoning the record after Phase 4 still leaves a complete, executable path to
the same batch: a foreground operator runs the runbook. Nothing in Phases 1-4 is wasted by a
decision not to let an autonomous dispatch perform the creation.
