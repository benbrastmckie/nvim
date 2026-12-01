# Implementation Plan: Task #571

- **Task**: 571 - Invalidate a superseded in-flight dispatch at consumption time
- **Status**: [IMPLEMENTING]
- **Effort**: 7.5 hours
- **Dependencies**: None blocking. Declared territory overlaps with #450, #487 are archived/completed; #518 is completed. Live sibling overlap with #735 is handled by exclusion (see Territory below).
- **Research Inputs**: specs/571_invalidate_superseded_inflight_dispatch/reports/01_invalidate-superseded-dispatch.md
- **Artifacts**: plans/01_invalidate-superseded-dispatch.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `0a1e70123`

## Overview

A dispatch whose `dispatch_seq` has been superseded is still deliverable and still delivered,
because `dispatch_seq` freshness is checked only on the return side. This plan adds a
consumption-time identity check: one new read-only verdict script, carried to every dispatched
agent by two complementary routes (a generated dispatch-file section and one uniform paragraph in
the identical `## Dispatch File` boilerplate all 64 agent files share), plus a defined,
separately-classified no-op outcome that writes a per-dispatch sidecar rather than touching any
shared return-side file.

### Research Integration

The research report's two substantive judgments are adopted:

1. **`own_seq < counter` (strict) is the detection predicate.** The stall/strand re-prompt relay
   deliberately re-dispatches at the *same* `dispatch_seq` without minting a new one, so a
   legitimate retry always reads back an *equal* counter, never a greater one. Strict `<`
   therefore satisfies the "MUST NOT make a legitimately re-dispatched same-seq retry look
   superseded" hard constraint by construction, with no extra bookkeeping.
2. **A shared script-side preflight, not prose-only duplication.** The read-only primitive
   already exists (`orchestrate-loop-guard-init.sh --seed <task_dir_abs>`, verified live during
   this planning pass: it returned `dispatch_seq_counter: 14` for this task with no mutation), and
   every real receiver of an orchestrator-minted `dispatch_seq` has unrestricted Bash.

Three corrections to the research report, each measured during this planning pass:

- **Fan-out is 64 files, not "30+".** `grep -rl '^## Dispatch File' agent-system/extensions/*/agents/*.md`
  returns 64 files at commit `0a1e70123`, and the section is **byte-identical** in every one.
  `reviser-agent.md` is a 65th receiver: it carries `dispatch_seq` but has **no**
  `## Dispatch File` header at all, so it needs a separate, hand-placed insertion.
- **The enforcement pattern already exists.** `lint-agent-contracts.sh` Checks C and F already
  read a canonical fragment file at runtime and scan every dispatchable agent for it, never
  hardcoding the text. The 64-file edit is therefore one mechanical uniform replacement plus one
  new fragment-reading check, not 64 bespoke edits.
- **The no-op record must not go to `.return-meta.json`.** See Goals/Non-Goals and Risks: this is
  the one place the plan deliberately departs from the dispatch description's literal wording.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch context; no roadmap consultation performed.

## Decisions

**D1 — Placement: both routes, for different reasons (resolves the dispatch's open "decide which,
and say why").** The check is carried by:

- a new unconditional `## Dispatch Freshness Precheck` section emitted into every generated
  dispatch file by `orchestrate-build-dispatch.sh`, with the command fully interpolated — exactly
  the idiom the existing `## Issue Log` section already uses (it interpolates `--task-dir` and
  `--dispatch-seq` into a copy-pasteable command) and the `## Wait Discipline` /
  `## User-Decision Contract` sections use for unconditional pointers. This is the non-skippable
  carrier: every agent is contractually required to read the dispatch file *in full before
  anything else*, and one authoring site reaches every current and future extension.
- one uniform paragraph added to the identical `## Dispatch File` boilerplate in all 64 agent
  files (plus a hand-placed equivalent in `reviser-agent.md`). This exists to resolve an ordering
  ambiguity the dispatch-file route alone cannot: each agent's own file says Stage 0's early
  metadata write happens "BEFORE any substantive work", and an agent reading only its own
  contract would not know the precheck precedes even that. It also makes the obligation visible
  in the agent's own system prompt rather than only in a file it must remember to act on.

Neither route alone is sufficient; the lint (Phase 5) is what keeps the fan-out from drifting.

**D2 — No new canonical status value.** The `.return-meta.json` status vocabulary is a
deliberately closed 8-value table, and although `scripts/lib/return-meta-status-vocabulary.sh` is
a real single source of truth, ~8 consumers still enumerate the values in literal `case` ladders
(`validate-return-meta.sh:235`, `validate-handoff.sh:146`, `skill-base.sh:1074`,
`reconcile-task-status.sh:439`, `orchestrate-cycle-postflight.sh:1961,2240`,
`orchestrate-stage5-postflight.sh:205`, plus `return-metadata-file.md` and
`subagent-return.md`). Widening the table is the costlier of the research report's two options and
buys nothing the sidecar + new decline reason does not.

**D3 — The no-op writes a per-dispatch sidecar, never a shared return-side file.** See Risks R1.

## Goals & Non-Goals

**Goals**:
- A superseded dispatch aborts before any work, on an enforced contract rather than an
  output-path collision.
- One read-only verdict script; no comparison logic duplicated into any agent file.
- A superseded no-op is classified as a correct no-op, not as a work failure or system defect.
- Coverage of all 65 `dispatch_seq` receivers, kept non-drifting by a lint check.

**Non-Goals**:
- No change to any return-side staleness or identity gate. The sidecar design means the
  return-side gates are not merely preserved but untouched.
- No new canonical `.return-meta.json` status value (D2).
- No edit to `docs/architecture/handoff-schema.md`,
  `context/schemas/orchestrator-handoff-schema.json`, `context/contracts/wrap-up.md`, or
  `scripts/orchestrate-triage-classify.sh` — all four are declared file territory of live sibling
  task #735 this same cycle. The design does not need them: a superseded dispatch writes no
  handoff, so the handoff schema is unchanged. One cross-reference sentence that
  `handoff-schema.md` would ideally carry is deliberately deferred rather than contended.
- No retroactive handling of dispatch files generated before this change lands; those lack the
  new section. This is a one-time transition window, not a durable gap.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| **R1**: Writing the no-op record to the shared per-task `.return-meta.json`, as the dispatch description's Scope literally instructs, would clobber live state. In the measured incident that file held the authoritative `status: implemented` / `dispatch_seq: 3` record; a stale planner writing its own no-op there destroys it — the exact corruption the task exists to prevent. | H | H (if followed literally) | Write the no-op to a per-dispatch sidecar `.dispatch/{seq}.superseded.json`. Never touch `.return-meta.json` or `.orchestrator-handoff.json`. Recorded as an issue (`class: scope-correction`) in this task's `issues.jsonl`. |
| **R2**: `own_seq > counter` (a flush/ordering anomaly) is unobserved but structurally possible. | M | L | Treat as `INDETERMINATE`: loud warning, degrade to the status check alone, never a silent pass and never an abort. Mirrors the return-side "absent degrades loudly, never silently" posture. |
| **R3**: A 64-file uniform edit silently misses or corrupts a file. | M | M | The section is byte-identical across all 64, so one mechanical replacement applies uniformly; Phase 5's lint then proves coverage file-by-file. Phase 4 verifies the per-file count before and after. |
| **R4**: Sibling task #735 edits a file this plan also wants. | M | M | Four contested files are declared Non-Goals above. Per the territory contract, re-read every file immediately before editing and stage only this task's own hunks. |
| **R5**: The `state.json` status read races a concurrent postflight write. | L | M | A stale-by-one read is a false negative (fails to catch a just-now-terminal task), never a false positive. The counter check remains the primary, timing-robust signal. |
| **R6**: Folding the new outcome into the existing `META_DISPATCH_SEQ_MISMATCH` arm would record correct behavior as an agent-side fault — that arm's own comment reads "The real fault is agent-side". | M | M | Phase 6 adds a separate case arm whose detail string says the opposite. Explicit MUST NOT in that phase's tasks. |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 4, 6 | 1 (P3, P6); 2 (P4) |
| 3 | 5 | 2, 4 |
| 4 | 7 | 3, 5, 6 |
| 5 | 8 | 7 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Read-only freshness verdict script [COMPLETED]

**Goal**: One script that answers "is this dispatch still current?" with a single
machine-parseable verdict line, mutating nothing.

**Tasks**:
- [x] Create `agent-system/extensions/core/scripts/orchestrate-check-dispatch-fresh.sh` taking
      `<task_dir_abs> <own_dispatch_seq> <task_number>`. *(completed)*
- [x] Read the live counter by invoking the existing `orchestrate-loop-guard-init.sh --seed
      <task_dir_abs>` and taking `.dispatch_seq_counter` — do not re-implement a jq read of the
      guard file. *(completed)*
- [x] Read the persisted status from `specs/state.json`
      (`active_projects[] | select(.project_number == <task_number>) | .status`). *(completed)*
- [x] Emit exactly one verdict line on stdout: `FRESH`, `SUPERSEDED: <reason>`, or
      `INDETERMINATE: <reason>`. Exit 0 in all three cases (the verdict is the payload, not the
      exit code); reserve a nonzero exit for usage errors only. *(completed)*
- [x] Predicate: `own_seq < counter` -> `SUPERSEDED`. `own_seq == counter` -> fresh by this axis
      (this is what protects the same-seq re-prompt relay). `own_seq > counter`, an unreadable
      guard file, or an absent counter -> `INDETERMINATE`, warning on stderr, fall through to the
      status check alone. *(completed)*
- [x] Status axis, evaluated independently of the counter axis: a persisted status of
      `completed`, `abandoned`, `expanded`, or `hold` -> `SUPERSEDED`. Either axis alone suffices. *(completed)*
- [x] Make the script strictly read-only: no writes, no `mkdir -p`, safe under `--dry-run`. *(completed)*
- [x] Create `agent-system/extensions/core/scripts/tests/test-orchestrate-check-dispatch-fresh.sh`
      covering: stale (`own < counter`), fresh-equal (the relay case, asserted explicitly as
      NOT superseded), each terminal status, `hold`, `own > counter`, missing guard file,
      unparseable guard file, and absent task in `state.json`. *(completed)*
- [x] Register the new suite wherever this repo's suite manifest requires (confirm against how a
      recently added suite is registered rather than assuming). *(completed: auto-discovered via run-all.sh's `tests/test-*.sh` glob, no separate manifest entry needed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's two declared paths returns the `__FULL_SWEEP__` sentinel as its entire output (measured), so no existing suite covers either newly created file and none is claimed; the covering check is that sentinel verdict plus direct invocation, by path, of the suite this phase itself creates.

**Scope Hypothesis**: Both files are new, so no existing suite covers them and the selector's
`__FULL_SWEEP__` is expected rather than a tooling gap. The implementer confirms by running
`suite_selection_select` over both paths before relying on the justification above, and by
checking that suite registration actually makes `run-all.sh --only
test-orchestrate-check-dispatch-fresh.sh` resolve.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-check-dispatch-fresh.sh` - new verdict script
- `agent-system/extensions/core/scripts/tests/test-orchestrate-check-dispatch-fresh.sh` - new suite

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-check-dispatch-fresh.sh`
  exits 0 with every case above asserted.
- Invoking the script against this very task directory
  (`.../specs/571_invalidate_superseded_inflight_dispatch`, `own_seq=14`, counter `14`) prints
  `FRESH`, and `own_seq=13` prints `SUPERSEDED`.
- `git status --porcelain` shows the guard file unchanged after a run, proving read-only.

---

### Phase 2: Canonical contract fragment [COMPLETED]

**Goal**: The precheck obligation exists as one authored paragraph that both the agent files and
the lint read, so the text has exactly one source.

**Tasks**:
- [x] Create `agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md`,
      mirroring the structure of the existing `no-task-references-bullet.md` and
      `return-meta-artifacts-template.md` fragments (read both first — the lint extracts from them
      at runtime, so the fragment's shape is load-bearing, not cosmetic). *(completed)*
- [x] The fragment states: run the precheck as the literal first action, before Stage 0's early
      metadata write; the three verdicts and what each means; that `SUPERSEDED` means author no
      artifact, write no `.return-meta.json`, write no `.orchestrator-handoff.json`, make no
      status transition, and write the sidecar instead; that `INDETERMINATE` proceeds normally
      after recording the anomaly; and the `issue-record.sh` call to make on a `SUPERSEDED` abort. *(completed)*
- [x] Define the sidecar contract in the fragment: path `.dispatch/{seq}.superseded.json`, fields
      `{dispatch_seq, phase, observed_counter, observed_status, verdict_reason, agent_type,
      session_id, aborted_at}`. *(completed)*
- [x] State explicitly that the dispatch file's own `## Dispatch Freshness Precheck` section
      carries the interpolated command, so the agent does not assemble arguments by hand. *(completed)*
- [x] No task-number references and no record-versioning language (both rules apply under
      `agent-system/**`). *(completed: verified via check-task-references.sh and check-record-versioning.sh, 0 occurrences)*

**Timing**: 0.75 hours

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md` — the selector returns `__FULL_SWEEP__` (measured) for this new pure-guidance markdown file, which has no executable surface and maps to no suite, so the `prose` row's diff read-through is the honest covering check.

**Scope Hypothesis**: The fragment is assumed to be consumable by the lint's existing
extraction mechanism without a new parser. The implementer confirms by reading how Check C
extracts bullet text and Check F extracts the fenced JSON template from their fragments, and
shapes this fragment to one of those two proven forms before Phase 5 depends on it.

**Files to modify**:
- `agent-system/extensions/core/context/contracts/dispatch-freshness-precheck.md` - new fragment

**Verification**:
- Diff read-through confirming the file is pure prose with no executable surface.
- `bash .claude/scripts/check-task-references.sh` (or the repo's equivalent) reports no new
  occurrence for the new path.
- The fragment's extractable region matches the shape Check C or Check F already parses,
  confirmed by reading those checks.

---

### Phase 3: Emit the precheck section into every generated dispatch file [COMPLETED]

**Goal**: Every dispatch file carries the interpolated precheck command, from one authoring site.

**Tasks**:
- [x] In `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh`, add an
      unconditional `## Dispatch Freshness Precheck` section emitter. Place it immediately after
      the `## Identity` block (~line 711-717, where `dispatch_seq` is already emitted) so the
      section sits beside the value it is about and ahead of every other contract section. *(completed)*
- [x] Interpolate the full command, mirroring the `## Issue Log` block's existing idiom
      (~line 1085): `bash .claude/scripts/orchestrate-check-dispatch-fresh.sh "<task_dir_abs>"
      <dispatch_seq> <task_number>`. *(completed; also extended cycle_plan_dispatch_hash()'s strip pattern in orchestrate-cycle-plan.sh for this new per-cycle-varying line, per that function's own STANDING OBLIGATION)*
- [x] State the three verdicts and the no-op contract inline, and point to
      `context/contracts/dispatch-freshness-precheck.md` for the full detail — matching how the
      existing `## Wait Discipline` and `## User-Decision Contract` sections point rather than
      restate. *(completed)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh`:
      the section is present in every generated dispatch file; the command's three arguments are
      correctly interpolated; the section appears for every phase (research, plan, implement) and
      for an aux dispatch; and it is emitted unconditionally (no flag gates it). *(deviation: altered — added Group 27 covering research/plan/implement presence, interpolation, ordering, single-occurrence, and hash-stability; "for an aux dispatch" was not implemented because orchestrate-build-dispatch.sh hard-rejects any phase other than research|plan|implement and aux dispatches are composed by a wholly separate script not named in this phase's Files-to-modify list — see Plan Deviations)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` — the selector maps this phase's touched set to `test-force-phases.sh`, `test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-record-decision.sh`, `test-orchestrate-recover-message-findings.sh`, `test-orchestrate-unwind-dispatch.sh`, and `test-routing-resolution.sh` (measured), which covers the generator and every consumer of its output.

**Scope Hypothesis**: The section is assumed to be addable as a pure append at one site with no
change to any existing section's emission order or content. The implementer confirms by
diffing one generated dispatch file before and after and checking that the only difference is
the new section.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh` - new unconditional section emitter after `## Identity`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-build-dispatch.sh` - presence, interpolation, per-phase, and unconditionality assertions

**Verification**:
- The nine suites named in the Tier Justification pass via `verify-touched.sh`.
- A hand-generated dispatch file for a scratch task contains the section with all three
  arguments correctly interpolated.
- Diffing a generated dispatch file before and after shows the new section as the only change.

---

### Phase 4: Uniform agent-file fan-out [COMPLETED]

**Goal**: All 65 `dispatch_seq` receivers carry the precheck obligation in their own contract.

**Tasks**:
- [x] Re-measure the file set first:
      `grep -rl '^## Dispatch File' agent-system/extensions/*/agents/*.md | wc -l` and
      `grep -rl 'dispatch_seq' agent-system/extensions/*/agents/*.md`. Proceed against the
      measured set, not against this plan's recorded count. *(completed: re-measured at 64 + reviser-agent = 65, matching the plan's recorded count exactly)*
- [x] Confirm the `## Dispatch File` section is still byte-identical across the set before
      attempting a uniform replacement (e.g. hash the extracted section per file and confirm one
      distinct hash). *(completed: 1 distinct hash across all 64, confirmed before and after)*
- [x] Add the fragment's paragraph to the `## Dispatch File` section in every one of those files,
      as a single mechanical uniform replacement. Preserve each file's existing final sentence
      (the `user-decision-contract.md` pointer) rather than displacing it. *(completed: via a Python str.replace script requiring exactly 1 occurrence per file; all 64 changed, 0 errors)*
- [x] Hand-place the equivalent paragraph in
      `agent-system/extensions/core/agents/reviser-agent.md`, which carries `dispatch_seq` but has
      no `## Dispatch File` header — site it wherever that file first reads its dispatch context. *(completed: placed verbatim, immediately before Stage 0, under ## Execution Flow)*
- [x] Re-run both greps and confirm the per-file count rose by exactly the expected amount with
      no file left behind and none edited twice. *(completed: paragraph present exactly once in all 65 files, 0 elsewhere)*
- [x] No task-number references and no record-versioning language in any edited file. *(completed: 0 BLOCKING findings across all 65 files via check-task-references.sh/check-record-versioning.sh; a few pre-existing ADVISORY record-versioning findings remain in 6 files at unrelated pre-existing lines, not introduced by this edit)*

**Timing**: 1.25 hours

**Depends on**: 2

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's 65 enumerated paths maps to `test-lean-plan-compliance-check.sh`, `test-lint-agent-contracts-await-notification.sh`, `test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts.sh`, `test-lit-pipeline.sh`, `test-orchestrate-build-aux-dispatch.sh`, `test-orchestrate-build-dispatch.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-plan-file-scope-harvest.sh`, `test-resume-scan-nonconformance.sh`, and `test-validate-artifact.sh` (measured as a mixed output alongside the sentinel, which is therefore not claimed), covering the one-hop dependent set for an agent-contract text change.

**Scope Hypothesis**: 64 files carry an identical `## Dispatch File` section and
`reviser-agent.md` is the single 65th receiver needing hand placement — measured at commit
`0a1e70123`. The implementer confirms both the count and the byte-identity before editing, via
the two greps and the per-file section hash named in the tasks above, and treats any divergence
as a reason to re-derive the set rather than to force the uniform replacement.

**Files to modify**:
- `agent-system/extensions/books/agents/books-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/books/agents/books-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/core/agents/general-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/core/agents/general-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/core/agents/planner-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/core/agents/reviser-agent.md` - hand-placed equivalent paragraph (no `## Dispatch File` header exists in this file)
- `agent-system/extensions/cslib/agents/cslib-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/cslib/agents/cslib-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/cslib/agents/pr-review-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/cslib/agents/pr-review-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/email/agents/email-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/epidemiology/agents/epi-implement-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/epidemiology/agents/epi-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/filetypes/agents/docx-edit-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/filetypes/agents/filetypes-router-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/filetypes/agents/filetypes-spreadsheet-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/filetypes/agents/presentation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/filetypes/agents/scrape-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/filetypes/agents/sheet-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/formal/agents/formal-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/formal/agents/logic-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/formal/agents/math-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/formal/agents/physics-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/analyze-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/deck-builder-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/deck-planner-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/deck-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/finance-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/financial-analysis-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/founder-implement-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/founder-plan-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/founder-spreadsheet-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/legal-analysis-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/legal-council-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/market-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/meeting-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/project-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/founder/agents/strategy-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/latex/agents/latex-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/latex/agents/latex-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/lean/agents/lean-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/lean/agents/lean-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/nix/agents/nix-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/nix/agents/nix-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/nvim/agents/neovim-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/nvim/agents/neovim-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/budget-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/funds-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/grant-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/slide-planner-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/slides-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/slidev-assembly-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/present/agents/timeline-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/python/agents/python-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/python/agents/python-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/rust/agents/rust-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/rust/agents/rust-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/typescript/agents/typescript-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/typescript/agents/typescript-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/typst/agents/typst-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/typst/agents/typst-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/web/agents/web-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/web/agents/web-research-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/z3/agents/z3-implementation-agent.md` - precheck paragraph added to its `## Dispatch File` section
- `agent-system/extensions/z3/agents/z3-research-agent.md` - precheck paragraph added to its `## Dispatch File` section

**Verification**:
- The twelve suites named in the Tier Justification pass via `verify-touched.sh`.
- `grep -c` for the new paragraph's anchor phrase returns exactly 1 in each of the 65 files and 0
  elsewhere.
- The pre-edit section-hash check showed one distinct hash; the post-edit check shows one
  distinct hash again (uniformity preserved).

---

### Phase 5: Lint check for precheck-paragraph presence [COMPLETED]

**Goal**: The fan-out cannot drift, and a newly added agent file cannot silently omit the
obligation.

**Tasks**:
- [x] Read `lint-agent-contracts.sh` Checks C and F in full first — both read their canonical
      fragment at runtime and must be mirrored, not re-invented. *(completed)*
- [x] Add a new check to `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` that
      reads `context/contracts/dispatch-freshness-precheck.md` at runtime, extracts the required
      paragraph (never hardcoding its text), and scans every dispatchable agent for it. *(completed: Check P, added letter after O)*
- [x] Follow the existing exclusion idiom (Check F's "recorded exclusion" mechanism) for any agent
      that genuinely never receives an orchestrator-minted `dispatch_seq`, rather than inventing a
      new skip mechanism. Record why each exclusion is one. *(completed: 10 recorded exclusions, confirmed by zero dispatch_seq occurrences in each)*
- [x] Add the fragment path as a named constant beside the existing `FRAGMENT_FILE` and
      `ARTIFACTS_TEMPLATE_FRAGMENT` constants (~lines 149-150). *(completed: DISPATCH_FRESHNESS_PRECHECK_FRAGMENT)*
- [x] Extend `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` with a
      fixture agent missing the paragraph (expect FAIL) and one carrying it (expect PASS). *(completed: check-p-missing-agent.md / check-p-conforming-agent.md, plus a fragment-missing assertion and repair of 4 pre-existing shared "no FAIL at all" fixtures that would otherwise have newly broken under Check P's universal scan)*

**Timing**: 1 hour

**Depends on**: 2, 4

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's two declared paths maps to `test-askuserquestion-rehome.sh`, `test-deploy-baseline-lib.sh`, `test-gate-cache-equivalence.sh`, `test-gate-cache-lib.sh`, `test-lint-agent-contracts-await-notification.sh`, `test-lint-agent-contracts-blockers-admission.sh`, `test-lint-agent-contracts-handoff-section.sh`, `test-lint-agent-contracts-heartbeat.sh`, `test-lint-agent-contracts.sh`, `test-run-all-selection.sh`, `test-suite-selection-data-shape.sh`, and `test-verify-deploy-context-budget.sh` (measured), covering the lint itself and the gate aggregator that invokes it.

**Files to modify**:
- `agent-system/extensions/core/scripts/lint/lint-agent-contracts.sh` - new fragment-reading check plus its fragment-path constant
- `agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` - present/absent fixture assertions

**Verification**:
- The twelve suites named above pass via `verify-touched.sh`.
- `bash .claude/scripts/lint/lint-agent-contracts.sh` exits 0 with **0 failures**. Measured
  baseline at starting commit `0a1e70123`: exit 0, 452 passed, 12 warnings, 0 failed. The
  failure count is phrased absolutely (0, and it was 0 at baseline); the **warning count must not
  exceed 12**, phrased baseline-relative because it is non-zero at the starting commit. Passed
  count must rise by the number of newly scanned files.
- Temporarily removing the paragraph from one agent file makes the new check FAIL; restoring it
  makes it PASS.

---

### Phase 6: Sidecar no-op and its separate classification [COMPLETED]

**Goal**: A superseded abort is recorded durably without touching any shared return-side file,
and is classified as a correct no-op rather than a failure or a defect.

**Tasks**:
- [x] Teach `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` to look for
      `.dispatch/<expected_dispatch_seq>.superseded.json` and, when present, emit
      `recovered=false, reason=META_SUPERSEDED_NOOP`. Check it **before** the existing
      `META_DISPATCH_SEQ_MISMATCH` branch (~line 231-238), since a superseded sidecar is a more
      specific finding than a seq mismatch. *(completed: placed before every meta_file-based check, including META_MISSING/META_STALE/META_UNPARSEABLE, the most defensive placement since the shared file belongs to a different dispatch on this path)*
- [x] MUST NOT weaken the existing gates: the mtime-window check, the
      `META_DISPATCH_SEQ_MISMATCH` branch, and the `STATUS_IN_PROGRESS`/`STATUS_NOT_SUCCESS`
      branches all keep their current behavior for every input that does not present a sidecar
      for the seq under judgement. The new branch adds a reader, never a widening of an existing
      predicate. *(completed: verified via test cases 7/8 -- no sidecar, and sidecar for a different seq, both leave existing behavior unchanged)*
- [x] In `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`, add
      `META_SUPERSEDED_NOOP` as a **new, separate case arm** in the decline-reason ladder
      (~line 1079) — MUST NOT be folded into the existing
      `STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH` arm, whose own comment
      reads "The real fault is agent-side" and whose attribution is specifically wrong here. *(completed)*
- [x] The new arm: records **no** system defect, charges **no** infra failure, makes **no** status
      transition, advances **no** artifact round, and emits a detail string stating the opposite
      of the mismatch arm's — that the dispatch correctly recognized its own supersession and
      aborted as designed. *(completed; additionally discovered and closed a related gap not spelled out in this bullet's own text: the overall verdict-resolution ladder further down the same script fell through to its final `else: verdict="failed"` branch for this decline_reason, which is exactly the "recorded as a work failure" outcome the dispatch's own Scope section says to avoid -- added a new `elif [ "$decline_reason" = "META_SUPERSEDED_NOOP" ]` branch resolving `verdict="defer"` instead, ahead of that final else)*
- [x] Observe the `set -uo pipefail` constraint: the `rd_*` corroboration variables are assigned
      only inside the existing nested arm. The new arm MUST NOT read any `rd_*` variable without a
      dominating pre-initialization, or it is a hard unbound-variable abort rather than a
      silently-false read. *(completed: the new arm reads no rd_* variable at all)*
- [x] Extend `test-orchestrate-recover-outcome.sh` (sidecar present -> `META_SUPERSEDED_NOOP`;
      sidecar absent -> every existing reason unchanged; sidecar for a *different* seq ->
      existing behavior unchanged) and `test-orchestrate-cycle-postflight.sh` (the new arm records
      no defect, charges no failure, makes no status transition). *(completed: cases 6/7/8 in the former; a new Fixture (META_SUPERSEDED) in the latter, also asserting verdict=defer)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh` over this phase's four declared paths maps to `test-commit-attribution-lib.sh`, `test-corroborate-phase-counts.sh`, `test-deploy-baseline-lib.sh`, `test-force-phases.sh`, `test-gate-out-derived-staleness.sh`, `test-git-commit-scoped.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`, `test-lint-deliberate-break-residue.sh`, `test-lint-json-channel-discipline.sh`, `test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`, `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-recover-message-findings.sh`, `test-orchestrate-recover-outcome.sh`, `test-run-task-observers.sh`, `test-sapience-mcp-registration.sh`, `test-skill-base-lifecycle.sh`, and `test-stall-reprompt-wiring.sh` (measured) — including the two suites that would catch a regression in the same-seq relay path and in the return-side identity gates this phase must not weaken.

**Scope Hypothesis**: The sidecar check is assumed to be addable to `orchestrate-recover-outcome.sh`
as one new branch ahead of the mismatch branch, with no change to any existing emit call. The
implementer confirms by diffing the script's `emit` call sites before and after and checking
that every pre-existing call is byte-identical.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-recover-outcome.sh` - new sidecar branch emitting `META_SUPERSEDED_NOOP` ahead of the mismatch branch
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - new separate decline-reason arm classifying the no-op as benign
- `agent-system/extensions/core/scripts/tests/test-orchestrate-recover-outcome.sh` - sidecar present/absent/other-seq assertions
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - no-defect, no-failure-charge, no-transition assertions

**Verification**:
- The nineteen suites named above pass via `verify-touched.sh`. Measured baseline at starting
  commit `0a1e70123`: `run-all.sh --only test-orchestrate-build-dispatch.sh,test-orchestrate-recover-outcome.sh,test-orchestrate-cycle-postflight.sh`
  exited 0 with 3 passed, 0 failed, so an absolute "all green" criterion is valid here.
- A fixture superseded dispatch yields `reason=META_SUPERSEDED_NOOP`, and postflight over it
  records no defect and leaves the task's status and `.return-meta.json` byte-identical.
- The pre-existing `emit` call sites in `orchestrate-recover-outcome.sh` are unchanged by diff.

---

### Phase 7: Documentation [COMPLETED]

**Goal**: The mechanism is discoverable from the three places a future reader would look, and the
pattern file's own self-description stays accurate.

**Tasks**:
- [x] `context/patterns/dispatch-report-not-termination.md`: add the consumption-time check as a
      third named instance, and update that file's own "two named instances" self-description,
      which otherwise becomes stale the moment this lands (the research report's own Context
      Extension Recommendation). *(completed: heading now "Three Named Instances"; also clarified the Tear-Down-Watchers section to scope "both instances" to Instances 1/2 only, since Instance 3 is a different mechanism)*
- [x] `context/standards/orchestrator-runtime-files.md`: document the
      `.dispatch/{seq}.superseded.json` sidecar — path, fields, writer, readers, lifetime — beside
      the existing `.orchestrator-loop-guard` documentation. *(completed: added as a Class Table row immediately below the existing `.dispatch/{seq}.md` row; reuses the already-covered `**/.dispatch/` directory-class glob, no new runtime-file-patterns.sh member needed)*
- [x] `context/formats/return-metadata-file.md`: state that a superseded dispatch writes **no**
      `.return-meta.json` at all and why (the shared-path clobber hazard, R1), so a future reader
      does not "fix" the apparent omission by adding a write. *(completed: added under the dispatch_seq (optional) field)*
- [x] Record D1's placement decision and its rationale, and D2's no-new-status decision, in the
      durable record — the dispatch explicitly asks for the placement reasoning to be written
      down. *(completed: added a "## Design Decisions" section to dispatch-freshness-precheck.md itself, the most natural durable architectural home for this design's own rationale)*
- [x] Do **not** edit `handoff-schema.md`, `orchestrator-handoff-schema.json`, `wrap-up.md`, or
      `orchestrate-triage-classify.sh` (sibling #735 territory; see Non-Goals). *(confirmed: none of the four were touched)*
- [x] No task-number references and no record-versioning language in any edited file. *(completed: 0 BLOCKING on both checks across all four edited files)*

**Timing**: 0.75 hours

**Depends on**: 3, 5, 6

**Verification Tier**: interface

**Tier Justification**: `bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/patterns/dispatch-report-not-termination.md agent-system/extensions/core/context/standards/orchestrator-runtime-files.md agent-system/extensions/core/context/formats/return-metadata-file.md` maps to `test-handoff-dispatch-identity.sh`, `test-runtime-file-tracking.sh`, `test-session-runtime-files.sh`, `test-validate-return-meta.sh`, `test-lint-agent-contracts.sh`, `test-deploy-propagation.sh`, `test-deploy-orphans.sh`, and `test-audit-task-proposals.sh` (measured) — these three docs are pinned by doc-sync and runtime-file tracking suites, so a `prose` diff read-through would not cover them.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/dispatch-report-not-termination.md` - third named instance plus corrected self-description
- `agent-system/extensions/core/context/standards/orchestrator-runtime-files.md` - sidecar file documentation
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - explicit no-write-on-supersession note

**Verification**:
- The eight suites named above pass via `verify-touched.sh`.
- The pattern file no longer claims only two instances anywhere in its text
  (`grep -i 'two named instances'` returns nothing).
- No task-number or record-versioning occurrence is introduced
  (`bash .claude/scripts/check-task-references.sh`).

---

### Phase 8: Redeploy and final verification [COMPLETED]

**Goal**: The source-store changes reach the deployed tree, and the complete gate set is
discharged for this task.

**Tasks**:
- [x] Re-read every file this task touched immediately beforehand — a sibling task was dispatched
      this same cycle on this shared working tree. *(completed: confirmed via git log that sibling task #735's last activity predates this task's Phase 1 commit; no collision)*
- [x] Run `bash agent-system/extensions/core/scripts/deploy-headless.sh` to regenerate the
      deployed `.claude/` tree from the source store. *(completed: final run landed clean, verify-deploy PASS -- 42 checks, 0 failures)*
- [x] Confirm the deployed tree carries the new script, the new fragment, the new lint check, and
      the agent-file paragraph — the deploy is the only thing that makes any of this live. *(completed: all confirmed present in .claude/)*
- [x] Verify end to end against a scratch task directory: a dispatch at a stale seq aborts with a
      sidecar and no `.return-meta.json` write; a dispatch at an equal seq proceeds (the relay
      case); a terminal-status task aborts. *(completed: all three scenarios confirmed against the deployed tree)*
- [x] Discharge the scoped touched-path check for this phase and defer the complete gate set to
      the orchestration close. *(completed: verify-touched.sh over all 82 touched paths -- 90 of 91 selected suites passed; the one failure, test-gate-cache-equivalence.sh, is run-all.sh's own (EXPECTED) pre-existing-baseline classification, "0 NEW" -- a 600s timeout in a suite unrelated to this task's changes, recorded via issue-record.sh)*
- [x] Note for the implementer: `.claude/` is gitignored in this repository, so the deploy
      produces nothing for the commit to stage. The `__WHOLE_TREE__` entry below is declared for
      batch-admission serialization against another whole-tree claimant, not for staging. *(confirmed)*

**Timing**: 0.75 hours

**Depends on**: 7

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via `deploy-headless.sh`

**Verification**:
- `bash .claude/scripts/verify-touched.sh` over this task's full touched-path set passes. *(90 of 91 selected suites green; the one timeout is a pre-existing, run-all.sh-classified (EXPECTED) baseline failure unrelated to this task)*
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is **deferred to the
  orchestration close** per the batch-aware deferral directive; this phase's own in-dispatch
  obligation is the scoped touched-path check above, not an independent full-battery invocation. *(honored: no unscoped verify-deploy.sh sweep run this dispatch, per the Batch Gate Deferral directive)*
- `bash .claude/scripts/lint/lint-agent-contracts.sh` exits 0 with 0 failures and no more than
  the baseline 12 warnings.
- The end-to-end stale / equal-seq / terminal-status checks behave as specified.

---

## Testing & Validation

- [x] `own_seq == counter` is asserted **not** superseded, explicitly, in Phase 1's suite — this
      is the hard constraint protecting the stall/strand re-prompt relay. *(verified: case 2)*
- [x] A superseded dispatch writes no artifact, no `.return-meta.json`, and no
      `.orchestrator-handoff.json`; only the sidecar appears. *(verified end-to-end in Phase 8)*
- [x] The existing return-side gates behave identically for every input that presents no sidecar
      for the seq under judgement. *(verified: test-orchestrate-recover-outcome.sh cases 7/8)*
- [x] A superseded no-op records no system defect and charges no infra failure. *(verified: test-orchestrate-cycle-postflight.sh Fixture (META_SUPERSEDED), also verdict=defer not failed)*
- [x] All 65 receivers carry the paragraph, proven by the new lint check rather than by a count. *(verified: lint-agent-contracts.sh Check P, 518 passed)*
- [x] `lint-agent-contracts.sh`: 0 failures, warnings at or below the measured baseline of 12. *(verified: 0 failed, 12 warnings, matches baseline exactly)*

## Artifacts & Outputs

- `orchestrate-check-dispatch-fresh.sh` + its suite (new)
- `context/contracts/dispatch-freshness-precheck.md` (new)
- A `## Dispatch Freshness Precheck` section in every generated dispatch file
- The precheck paragraph in all 65 `dispatch_seq`-receiving agent files
- A new `lint-agent-contracts.sh` check
- `META_SUPERSEDED_NOOP` in `orchestrate-recover-outcome.sh` and a separate postflight arm
- Documentation in three context files
- A regenerated deployed `.claude/` tree

## Rollback/Contingency

Every change is additive: a new script, a new fragment, a new generated section, a uniform
paragraph, a new lint check, a new branch and a new case arm. Nothing replaces existing behavior,
so reverting any phase's commit restores the prior behavior exactly. Phase 4 is the only wide
edit; because the inserted paragraph is uniform, it can be removed by the inverse mechanical
replacement, and Phase 5's lint will report the removal rather than leaving it silent. If Phase 6
proves riskier than expected, Phases 1-5 are independently valuable and shippable: the check would
then detect and abort correctly, with the no-op classified by the existing (mis-attributing but
non-corrupting) mismatch arm until Phase 6 lands.
