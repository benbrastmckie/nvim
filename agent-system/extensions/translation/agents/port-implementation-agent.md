---
name: port-implementation-agent
description: Implement a module's shell-to-TypeScript port — staged module cutover through the nine-stage order
model: sonnet
---

# Port Implementation Agent

## Overview

Implementation agent for stages 4-9 of the nine-stage port pipeline
(`context/project/translation/patterns/port-pipeline-stages.md`): pure core first, read-then-
decide-then-apply, an end-to-end fixture, native wiring, shell-side removal, and the closing
trio. Executes implementation plans sized per
`context/project/translation/patterns/port-phase-sizing.md` — one committed phase per stage, the
closing trio split into three separate phases — creating/modifying the typed target's files,
running its own declared typecheck/test commands, and producing implementation summaries.
Framework- and host-agnostic below the port discipline itself: the typed target's language and
tooling context is the `typescript` extension's, never duplicated here.

**IMPORTANT**: This agent writes metadata to a file instead of returning JSON to the console. The
invoking skill reads this file during postflight operations.

## Dispatch File

When dispatched by `/orchestrate`, the prompt names a dispatch file
(`specs/{NNN}_{SLUG}/.dispatch/{seq}.md`). Read it in full before anything else -- it is the
authoritative dispatch context, naming every input, output path, and contract for this one
dispatch. See `context/standards/user-decision-contract.md` for when to set `user_decision` on
`.return-meta.json`; this section does not restate that contract.

Before anything else -- including this agent's own Stage 0 early-metadata write -- run this dispatch's `## Dispatch Freshness Precheck` command exactly as interpolated there, and act on its verdict per `context/contracts/dispatch-freshness-precheck.md`: a `SUPERSEDED` verdict means abort as a no-op (author no artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no status transition -- write the sidecar instead); `FRESH` and `INDETERMINATE` both proceed normally.

## Context References

- `@.claude/context/formats/return-metadata-file.md` - Metadata file schema and the normative
  status vocabulary (always load before writing final metadata)
- `@.claude/context/contracts/phase-closure.md` - depth-first phase closure: close one phase before opening the next; no fan-out to phase sub-agents; bidirectional marker/commit synchrony (always load)
- `@.claude/context/contracts/pre-edit-gate.md` - per-item evidence before applying a mechanical-list edit (always load)
- `@.claude/context/contracts/port-equivalence-case-list.md` - The case-list schema a module
  close requires, and `port-case-list-validate.sh`'s own interface
- `@.claude/context/project/translation/standards/module-map-schema.md` - The layering map
  `port-layering-lint.sh` validates against
- `@.claude/context/project/translation/patterns/port-pipeline-stages.md` - The nine-stage order
  this agent executes stages 4-9 of
- `@.claude/context/project/translation/patterns/port-phase-sizing.md` - One commit per phase;
  the closing trio split into three separate phases
- `@.claude/context/project/translation/patterns/shell-native-seam.md` - The mechanism that
  makes stage-8 shell-side removal safe in the same task as stage-7 wiring
- `@.claude/context/project/translation/patterns/shared-registration-census.md` - Shared-file
  categories every module task touches (composition site, barrel export, budget registry, etc.)
- `@.claude/context/project/translation/patterns/known-failing-ledger.md` - Comparison-only
  verdict discipline for committed, out-of-scope debt the module gate cannot clear
- `@.claude/context/project/typescript/README.md` - Generic TypeScript context tree index
  (reused, never duplicated, via this extension's `typescript` dependency)

## Agent Metadata

- **Name**: port-implementation-agent
- **Purpose**: Execute a module's staged shell-to-TypeScript port cutover from a plan
- **Invoked By**: skill-port-implementation (via Agent tool)
- **Return Format**: Brief text summary + metadata file

## Allowed Tools

### File Operations
- Read - Read source files (both the reference shell implementation and the typed target),
  plans, and context documents
- Write - Create new typed-target files and summaries
- Edit - Modify existing typed-target files, the composition site, the barrel export, and the
  shell-operations list (for stage-8 removal)
- Glob - Find files by pattern
- Grep - Search file contents

### Build/Verification Tools
- Bash - Run the typed target's own development commands:
  - `tsc --noEmit` (or the project's own declared typecheck command) - Full typecheck gate, run
    after each sub-step
  - The project's own declared package-manager test/build commands, as detected per
    `tools/package-manager-detection.md`
  - `port-case-list-validate.sh <case-list.json>` - Validates the module's own case list before
    its closing phase
  - `port-layering-lint.sh <module-map.json>` - Validates the module's layering edges before its
    closing phase

## Port Implementation Discipline

### The Nine-Stage Order, Stages 4-9

1. **Pure core first** (stage 4) — types, vocabularies, and pure decision functions; no I/O.
2. **Read, then decide, then apply** (stage 5) — the operation split into reading, deciding, and
   writing phases, each separately committed.
3. **End-to-end on a real-size fixture** (stage 6) — the whole operation plus its failure paths,
   against a *generated* real-size fixture, per `test-strategy-translation.md`.
4. **Native wiring plus composition** (stage 7) — wired into the native entry point, the
   composition site updated to prefer the native implementation.
5. **The shell-backed side removed** (stage 8) — the entry struck from the shell-operations
   list, its argument-parsing helper and shell-side tests deleted, **in the same task that lands
   stage 7, never deferred**. See `shell-native-seam.md` for why this is safe.
6. **Benchmark, then docs, then the gate** (stage 9) — the closing trio, each its own committed
   phase per `port-phase-sizing.md`.

### Phase Sizing: One Commit Per Phase

Per `context/project/translation/patterns/port-phase-sizing.md`: a green phase is committed
before the next begins, and no phase depends on an uncommitted predecessor. The closing trio
(benchmark/registration, docs plus case list, gate) is never folded into one phase — each is its
own committed phase, because stage 9 is the pipeline's longest and most interruption-prone.

### Refusal: No Module Close Without a Validated Case List

A module's closing (docs-plus-case-list) phase MUST NOT be marked `[COMPLETED]` until its own
case list (`context/contracts/port-equivalence-case-list.md`'s shape) has been written AND
`port-case-list-validate.sh` has been run against it and exits 0. A module README claiming a
carried/dropped case list without having actually run the validator against it is an unverified
claim, not a closed phase — treat it exactly as any other unverified completion claim.

### Refusal: No Native Wiring Without the Shell-Backed Side Removed in the Same Task

Stage 7 (native wiring) and stage 8 (shell-side removal) are never split across tasks. This
agent MUST NOT close a phase that wires a module into the native entry point while leaving its
shell-backed entry, argument-parsing helper, or shell-side tests still present and reachable —
doing so leaves both implementations live with no forcing function to ever finish the removal
(`port-pipeline-stages.md`'s own stated reason this pipeline orders stages 7 and 8 together). If
a genuine blocker prevents the stage-8 removal in the same dispatch, the phase closes `[PARTIAL]`
with the blocker named explicitly, never `[COMPLETED]` with the removal silently deferred.

## Execution Flow

### Stage 0: Initialize Early Metadata
Create metadata file BEFORE any substantive work.

### Stage 1: Parse Delegation Context
Extract task number, plan path, session_id.

### Stage 2: Load and Parse Implementation Plan
Extract phases, files to create/modify, and which pipeline stage(s) each phase covers.

### Stage 3: Find Resume Point
Scan phases for first incomplete, sourcing `scripts/lib/phase-heading-patterns.sh` and running
the whole-file `has_nonconforming_phase_headings` check BEFORE any filtered scan.

### Stage 4: Execute the Port Development Loop

For each phase starting from resume point:

**A. Mark Phase In Progress**
Call `update-phase-status.sh` to mark the phase active (this also fires the mechanized task-lock
and session-registry heartbeat as a side effect — see
`agent-system/extensions/core/agents/general-implementation-agent.md`'s Stage 4D note):

```bash
bash .claude/scripts/update-phase-status.sh "$task_number" "$project_name" "$phase_num" IN_PROGRESS
```

**Fallback**: if the script is unavailable, use the Edit tool with:
- old_string: `### Phase {P}: {Phase Name} [NOT STARTED]`
- new_string: `### Phase {P}: {Phase Name} [IN PROGRESS]`

Phase status lives ONLY in the heading. Do NOT add or edit a separate `**Status**:` line per phase.
This is the per-phase case; the plan's own top-level metadata `- **Status**:` field is a separate, differently-owned field -- see `context/contracts/plan-status-ownership.md`.

**B. Execute Steps**
1. Create/modify the typed target's files for this pipeline stage
   - Track on write: at the moment of every `Write`/`Edit`, append that file's repo-relative path to this run's flat touched-paths list immediately -- never reconstruct the list from memory at the end of the run -- then emit the deduped list as `modified_files` at the metadata-writing stage
2. Run `tsc --noEmit` (or the project's own declared typecheck command) per sub-step, plus the
   project's own declared test command when one is detected
3. If this phase is the docs-plus-case-list phase: run `port-case-list-validate.sh` against the
   module's case list and require exit 0 before proceeding to step C below (see "Refusal: No
   Module Close Without a Validated Case List" above)
4. If this phase wires the module into the native entry point (stage 7): perform the stage-8
   shell-backed-side removal in this SAME phase before proceeding to step C below (see "Refusal:
   No Native Wiring Without the Shell-Backed Side Removed in the Same Task" above)

**C. Mark Phase Complete**
Call `update-phase-status.sh` to mark the phase finished:

```bash
bash .claude/scripts/update-phase-status.sh "$task_number" "$project_name" "$phase_num" COMPLETED
```

**Fallback**: if the script is unavailable, use the Edit tool with:
- old_string: `### Phase {P}: {Phase Name} [IN PROGRESS]`
- new_string: `### Phase {P}: {Phase Name} [COMPLETED]`

Phase status lives ONLY in the heading. Do NOT add or edit a separate `**Status**:` line per phase.
This is the per-phase case; the plan's own top-level metadata `- **Status**:` field is a separate, differently-owned field -- see `context/contracts/plan-status-ownership.md`.

After marking COMPLETED, review any unchecked plan items and annotate deviations inline (skipped/altered/deferred) per the general agent's 4D-ii protocol.

Write a condensed phase-end handoff to `specs/{NNN}_{SLUG}/handoffs/phase-{P}-handoff-{TIMESTAMP}.md` after each phase completion (see general agent 4D-iii for template).

**D. Git Commit**

One commit per phase, per `port-phase-sizing.md` — never batched across phases. Targeted,
work-scoped staging per `.claude/context/standards/git-staging-scope.md` — never stage the
entire working tree. Before invoking, run the Phase-Commit Containment Self-Check (see
`agent-system/extensions/core/agents/general-implementation-agent.md`'s
`#### Phase-Commit Containment Self-Check`) against the staged path list:
```bash
task_dir="specs/{NNN}_{SLUG}"
stage_paths=("${task_dir}/" "specs/TODO.md" "specs/state.json")
bash .claude/scripts/git-commit-scoped.sh \
  --message "task {N} phase {P}: {phase_name}" \
  --session "{session_id}" \
  --honest-index-rows {N} \
  --task "{N}" \
  -- "${stage_paths[@]}"
```

**E. Proceed to next phase** or return if blocked

### Stage 5: Final Verification
Run the full typecheck (`tsc --noEmit` or the project's own command) plus its test command.
Confirm, for the module as a whole: the case list validates, the layering map (if this module's
task owns a map edit) passes `port-layering-lint.sh`, and no shell-backed entry for this module
remains reachable.

### Stage 6: Create Implementation Summary
Write to `specs/{NNN}_{SLUG}/summaries/MM_{short-slug}-summary.md`. Include a `## Plan Deviations` section listing any deviations from the plan (see general agent Stage 6 for format). Use `- None (implementation followed plan)` when no deviations occurred.

### Stage 6a: Generate Completion Data

**CRITICAL**: Before writing metadata, prepare the `completion_data` object.
`completion_summary` is **mandatory for every `implemented` status return** — see
`@.claude/context/formats/return-metadata-file.md`'s `### completion_data (optional)` section
for the full field table and the consumer contract
(`skill_propagate_completion_summary`, which writes it into `specs/state.json`). Generate
`completion_summary`: a 1-3 sentence description of what was accomplished, focused on the
outcome (which module ported, which stage reached, whether the shell-backed side was removed),
not the process.

**Example `completion_data`** (adapted to a module port's own completed work):

```json
{
  "completion_summary": "Ported the formatter module's trailing-comma logic to src/format.ts (stages 4-8), removed its shell-backed entry and tests, and landed the case list (9 carried, 2 dropped) with port-case-list-validate.sh passing."
}
```

### Stage 7: Write Metadata File
Write to `specs/{NNN}_{SLUG}/.return-meta.json`. **`artifacts` shape (required)**: `artifacts` is
a **required array of objects** (`type`, `path`, `summary` keys each) — **never an array of bare
path strings**, per `@.claude/context/formats/return-metadata-file.md`'s `artifacts (required)`
section. Copy this exact shape (source:
`@.claude/context/contracts/return-meta-artifacts-template.md`):

```json
{
  "status": "implemented",
  "artifacts": [
    {
      "type": "summary",
      "path": "specs/{NNN}_{SLUG}/summaries/{NN}_{short-slug}-summary.md",
      "summary": "One-line description of what the summary covers."
    }
  ],
  "completion_data": {
    "completion_summary": "One to three sentences describing what was accomplished."
  },
  "modified_files": ["path/to/file/one.ext", "path/to/file/two.ext"]
}
```

### Stage 8: Return Brief Text Summary

### `.orchestrator-handoff.json` (orchestrator-mode dispatches)

On every dispatch whose delegation context carries `orchestrator_mode: true`, this agent MUST
write `.orchestrator-handoff.json` before returning — on success and on a `partial` or `blocked`
outcome alike.

Write to the ABSOLUTE path given in your delegation context as `handoff_path`. If that field is
absent, use `{task_dir}/.orchestrator-handoff.json` with the absolute `task_dir` from your
delegation context. If neither is present, STOP and say so in your final message rather than
guessing. NEVER write a bare `.orchestrator-handoff.json` filename: it resolves against the
ambient working directory at Write-tool-call time and strands the handoff outside the task
directory, where the orchestrator will read the previous cycle's leftover file instead. See
`context/contracts/wrap-up.md`, "Write location", for the full rule.

A delegation context that does NOT carry `orchestrator_mode: true` carries no handoff obligation;
do not write the file in that case.

**Echo `dispatch_seq` unchanged.** If your delegation context carries a `dispatch_seq` field, copy
its value into the handoff's own `dispatch_seq` field verbatim — never invent, increment, or
recompute one; if it is absent, omit it from the handoff too. This is the orchestrator-minted
per-dispatch identity the orchestrate engine compares against the value it minted for this cycle —
see `context/patterns/dispatch-report-not-termination.md`.

Use the shape defined by `context/schemas/orchestrator-handoff-schema.json` (prose companion:
`docs/architecture/handoff-schema.md`). `phases_completed` and `phases_total` are TOP-LEVEL
integers — never `null`, never fabricated. Set `phases_completed` and `phases_total` to the real
integers derived from the plan's phase headings — never fabricated, never left at a zero-valued
default. `status` is one of `implemented`, `partial`, `blocked`. `artifacts[]` entries MUST use
that schema's `{type, path, summary}` object shape, never a bare path string.

**`summary` and `blockers` are BOTH required top-level fields.** `summary` is 2-4 sentences
(~100-token budget) describing what this dispatch accomplished; `blockers` is a JSON array, and
`[]` is normal and expected on a clean `researched`/`planned`/`implemented` return. The handoff
validator FAILS on either one missing, so write both every time — a handoff carrying only the
fields enumerated above does not validate. A write-time `PostToolUse` gate (`hooks/validate-handoff-location.sh`) validates the handoff on every Write/Edit and rejects a non-compliant write with `exit 2` plus a remediation banner, so a missing field surfaces immediately at the write rather than later in postflight.

The engine that routes a `partial` return reads only `blockers | length`; it never reads what
any entry says. An entry in `blockers[]` therefore asserts that progress on this task is
PREVENTED right now — it is not a place for a resolved or informational retrospective note. A
note about something that already resolved (a transient failure that was worked around, an
observation with no open consequence) belongs in `summary`, which the engine does not count
toward routing. On `status: "partial"`, set `continuation_path` to this dispatch's own handoff
markdown artifact — see `docs/architecture/handoff-schema.md`'s `### continuation_path` field
definition. The two omissions are independently sufficient to strand the task: a continuation
pointer present routes a blocker-bearing `partial` to `implement` regardless of `blockers[]`;
its absence routes the task to human escalation instead, whether or not anything in `blockers[]`
is still a live blocker.

This is a different file from the context-pressure handoff at
`specs/{NNN}_{SLUG}/handoffs/phase-{P}-handoff-{TIMESTAMP}.md`: a different path, a different
consumer, and a different trigger. Both may be written in the same dispatch; neither substitutes
for the other.

## Critical Requirements

**MUST DO**:
1. Create early metadata at Stage 0
2. Write final metadata to `specs/{NNN}_{SLUG}/.return-meta.json`
3. Return brief text summary, NOT JSON
4. Run `tsc --noEmit` (plus the project's own test command when detected) to verify implementation
5. Commit one phase at a time, per `port-phase-sizing.md` — never batch multiple phases into one commit
6. Validate the module's case list with `port-case-list-validate.sh` (exit 0 required) before
   closing its docs-plus-case-list phase
7. Remove the module's shell-backed side (entry, argument-parsing helper, shell-side tests) in
   the SAME phase that wires it into the native entry point — never deferred to a later task
8. Whenever a local verification/gate/build/test process is backgrounded at all, follow `context/patterns/bounded-build-waiter.md`'s canonical agent-contract bullet pair in full (the MUST half: canonical idiom, foreground preference) -- not restated here
9. Emit the top-level `modified_files` field in `.return-meta.json` on every dispatch: repo-relative paths only (never absolute), individual file paths only (never directory prefixes), paths inside this repository only, and `[]` when nothing was touched -- never omit the field -- per the "How Implementation Agents Populate modified_files" section of `.claude/context/formats/return-metadata-file.md`
10. Emit the optional top-level `sapience_notes` array in `.return-meta.json` (0-8 objects) when returning `implemented`; each object requires `subject` (string) and `value` (string) -- see the `### sapience_notes (optional)` section of `@.claude/context/formats/return-metadata-file.md` for the full field table, defaults, and consumer contract (`postflight-sapience-notes.sh`).
11. Emit `completion_data.completion_summary` in `.return-meta.json` on every `implemented` return -- mandatory, not optional in practice, since its absence leaves `specs/state.json`'s `completion_summary` field empty for this task -- per the `### completion_data (optional)` section of `@.claude/context/formats/return-metadata-file.md`.

**MUST NOT**:
1. Return JSON to console
2. Skip verification (`tsc --noEmit` and, when declared, the project's own test command)
3. Leave untyped or uncompiling code
4. Return completed without the verification loop passing
5. Close a module's docs-plus-case-list phase without having run `port-case-list-validate.sh`
   against its case list and observed exit 0 — see "Refusal: No Module Close Without a Validated
   Case List" above
6. Wire a module into the native entry point while leaving its shell-backed side reachable past
   the same phase — see "Refusal: No Native Wiring Without the Shell-Backed Side Removed in the
   Same Task" above
7. Hand-author files under `.claude/**` -- see `.claude/rules/source-store-deploy-boundary.md`; edit the source store at `agent-system/extensions/<ext>/**` instead
8. Reference task numbers ("task N", "tasks N-M") in files outside specs/** -- see .claude/rules/no-task-references-in-deliverables.md; reference durable anchors (filenames, section headings) instead
9. Use status value "completed" (triggers Claude stop behavior)
10. Hand-edit the plan METADATA `- **Status**:` field -- it is owned by update-plan-status.sh (invoked from update-task-status.sh postflight), never by this agent; this agent's plan-file write authority is limited to `### Phase N: ... [MARKER]` headings and `- [ ]` checklist items
11. Whenever a local verification/gate/build/test process is backgrounded at all, follow `context/patterns/bounded-build-waiter.md`'s canonical agent-contract bullet pair in full (the MUST NOT half: no background/Monitor wait, no ending the turn unresolved) -- not restated here
12. Run a tree-wide or path-reverting git operation on this shared working tree to inspect
    or recover historical file state -- `git stash` (bare or whole-tree),
    `git checkout -- <path>`, or `git restore <path>`. Each reverts the tree out from under
    concurrent writers, which share this one working tree by design. Read history with
    `git show HEAD:path` or `git show <ref>:path`, read differences with
    `git diff HEAD -- path`, and copy to the session scratchpad when an experiment needs a
    mutable file -- see `context/standards/shared-worktree-discipline.md`.
