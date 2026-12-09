# Implementation Plan: Task #795

- **Task**: 795 - Trim skill-orchestrate SKILL.md with prose-only edits and fix its standards violations
- **Status**: [IMPLEMENTING]
- **Effort**: 2.75 hours
- **Dependencies**: None
- **Research Inputs**: specs/795_trim_skill_orchestrate_prose_and_standards_fixes/reports/01_trim-skill-orchestrate-research.md
- **Artifacts**: plans/01_trim-skill-orchestrate-plan.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

Trim `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` with prose-only edits until
Gate 20's per-file check is green with headroom and `ceiling_bytes` stays at 31,500 B, and fix the
record-versioning language, opaque labels, and orphaned sentence it carries. Three sequential edit
phases work one file region-by-region, a fourth refreshes the budget ledger, a fifth redeploys and
verifies. No script, test, or behavior change; every test-pinned string preserved verbatim.

### Research Integration

Taken as given (light tier). Load-bearing findings: Gate 20's corpus is `@extensions` only, so it
is NOT a drift gate and an absolute per-file PASS is assertable before redeploy;
`orchestrate-state-machine.md`'s "Unwinding an Unconsumed Dispatch" section already carries both
pieces scope item (4) asks to confirm; `.opencode/skills/skill-orchestrate/SKILL.md` needs no
mirrored change; `### Move 5: Conclusion` is a pinned heading the description omitted; and the
`def reprompted:` jq block is pinned by exact leading whitespace, not only by text.

### Prior Plan Reference

No prior plan. No roadmap context was provided to this dispatch.

## Goals & Non-Goals

**Goals**: Gate 20's per-file check PASSES with headroom at an unmoved 31,500 B ceiling; every
standards violation named in the description fixed; every executable instruction and pinned string
preserved.

**Non-Goals**: Gate 20's eager-load baseline failure (owned by the open record
`gate20_eager_load_budget_over_baseline`); any script extraction, test, or behavior change; any
`.opencode` mirror edit; raising `ceiling_bytes`; editing the budget file's `_comment`.

## Risks & Mitigations

- Reflowing the `def reprompted:` jq block breaks `test-stall-reprompt-wiring.sh`'s `sed`
  extraction (H/M). Phase 3 never edits its lines and re-runs that suite after each Move 3 edit.
- A pre-redeploy suite run reads the stale deployed mirror and passes vacuously (H/H). Phases 1-3
  run the SOURCE-STORE copies; the two deploy-tree-first suites are deferred to Phase 5.
- Deleting Move 4 rationale tails perturbs the pinned three-mention ordering (M/L). The flagged
  sentences sit strictly after all three; re-run `test-orchestrate-retract-blocked-phase.sh`.
- The ~26.5 KB aim may be unreachable by prose trimming (L/M). It is an aim, not a gate; Phase 5
  attempts one further pass and reports the landed figure plainly.

## Decisions

- **Strictly sequential phases.** All edit phases touch one file, so they chain rather than wave.
- **The Registration-description review obligation does not bind.** `SKILL.md` is a skill body, not
  a registered context note: no `index-entries.json` entry, and its only `README.md` mention is a
  directory-tree comment naming the skill's purpose, which a prose trim does not overturn.
  Confirmed at authoring time.
- **The budget ledger is declared in every quantity-moving phase, reconciled in Phase 4.** Its
  `measured_bytes` tracks the byte count Phases 1-3 move; its own `_comment` states these fields
  are informational snapshots refreshable freely, so no commit-blocking check detects the interim
  drift and deferred reconciliation is permitted.
- **Gate 3 (doc-lint) is never asserted before Phase 5.** Its corpus names both `@extensions` and
  `.claude`, making it a drift gate Phases 1-4 turn red by design.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |
| 5 | 5 | 4 |

### Phase 1: Collapse the Context References List and the Skill-to-Agent Mapping Table [COMPLETED]

**Goal**: Land the two largest structural collapses (description scope items 1 and 2).

**Tasks**:
- [x] Record the pre-edit `wc -c` of `SKILL.md` and the pre-edit `--only-gate 20` eager-load
      figure, as the baseline for Phase 5's eager-load criterion. *(completed: 31,917 B; eager
      load 75,642 B / baseline 75,600 B, 42 B over, out of scope)*
- [x] Collapse `## Context References` to 1-2 sentences pointing at
      `docs/architecture/orchestrate-state-machine.md` and noting each script is introduced at its
      own Move. Confirm by grep that every script named in the list is still named inline at its
      own Move before removing its line. *(completed: 31,917 -> 31,047 B; all 7 scripts confirmed
      still inline)*
- [x] Collapse `## Skill-to-Agent Mapping` to ~2 sentences: a `dispatch[]` row's agent comes
      verbatim from that row, and the aux-row fixed-agent mapping is already stated in Move 2's own
      `MUST NOT` text. Drop `DRIFT_REVISION_THRESHOLD` outright rather than relocating it (it names
      nothing real; the live threshold is a hardcoded literal in `orchestrate-cycle-plan.sh`).
      *(completed: 31,047 -> 30,465 B)*
- [x] `wc -c` after each edit; record before/after figures for the No-Content-Lost Audit.
      *(completed: Phase 1 total 31,917 -> 30,465 B, 1,452 B recovered)*

**Timing**: 0.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` covers this edit (its selector,
run once at plan time over this phase's whole declared path set, resolves to 30 suites); because
this is a source-store edit awaiting redeploy, the pre-redeploy evidence is the direct source-store
form `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <those suites>`.

**Scope Hypothesis**: `SKILL.md` is 31,917 B at starting commit `a374e468d` and this phase recovers
roughly 1.5 KB (~840 B list, ~700 B table). These are the research report's estimates for the
replacement text, not measurements — confirm with `wc -c` rather than asserting them.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - collapse two sections
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - declared
  because this phase moves the byte count its `measured_bytes` tracks; reconciled in Phase 4

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-routing-resolution.sh,test-orchestrate-context-growth.sh`
  PASSES (source-store copies, so they read the edited source-store file).
- `grep -c` confirms the four Move headings and `## MUST NOT (Postflight Boundary)` still present.
- Diff read-through confirms every removed script name is still named inline at its own Move.

---

### Phase 2: Trim Move 1 and Repair Its Interrupted focus_prompt Paragraph [COMPLETED]

**Goal**: Close description scope items 3a, 3b, 4, 5a, 5b, and 7d — all inside Move 1.

**Tasks**:
- [x] Shrink Move 1's `orchestrate-cycle-plan.sh` inventory to what the lead acts on: one call
      producing `plan_json`, contract pointer retained.
- [x] Merge the sub-case-3b/timeout paragraph into the `focus_prompt` paragraph so the single
      trailing colon actually precedes the `focus_args=()` code block. *(completed: verified the
      colon now immediately precedes the code block)*
- [x] Replace the "A prepared row that will never be issued" paragraph with a one-line pointer to
      `orchestrate-state-machine.md`'s "Unwinding an Unconsumed Dispatch" section. Re-grep that
      section for the `reconcile-task-status.sh` follow-up and the handoff-identity staleness
      caveat; if either is absent, add it there before removing the paragraph. *(completed: both
      pieces already present at that doc's lines ~509-591; no addition needed, per research)*
- [x] Merge the two `task-lock.sh session-register`/`queue-register` blocks into one sharing a
      `csv=$(IFS=,; echo "${task_numbers[*]}")` variable and two calls.
- [x] Trim the forced-round paragraph to its operative instruction (log and move on; never
      re-attempted this run).
- [x] Drop the "this corrects a stale listing here" clause, stating the fact plainly:
      `max_infra_failures` is never a `stop_reason`, only a per-task `blocked[]` reason.
- [x] `wc -c` after each edit. *(completed: Phase 2 total 30,465 -> 29,031 B, 1,434 B recovered)*

**Timing**: 0.75 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` covers this edit (selector run
once at plan time over this phase's whole declared path set: the same 30 suites), discharged
pre-redeploy by the direct source-store `run-all.sh --only` form.

**Scope Hypothesis**: these six sites sit at roughly lines 44-57, 71-91, 127, and 129-145 of the
pre-trim file and recover roughly 1.8 KB combined. Locate each by grepping its distinctive phrase,
never by line number — Phase 1's edits shift every number above.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - six Move 1 edit sites
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - read-only
  confirmation target; edited only on the contingency that its "Unwinding an Unconsumed Dispatch"
  section is missing one of the two required pieces (research found both present)
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - declared
  because this phase moves the byte count its `measured_bytes` tracks; reconciled in Phase 4

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-plan.sh,test-routing-resolution.sh,test-handoff-dispatch-identity.sh,test-lint-branch-gated-sections.sh`
  PASSES.
- Diff read-through confirms the merged paragraph's trailing colon is immediately followed by the
  `focus_args=()` code block, and that both `task-lock.sh` subcommands still appear.

---

### Phase 3: Remove Move 3/Move 4 Rationale Tails and Fix the Opaque Labels [COMPLETED]

**Goal**: Close description scope items 6a, 6b, 6c, 7a, 7b, 7c, and 7e.

**Tasks**:
- [x] Drop the bare `(D4)` / `per D4` labels in Move 3; the adjacent pointer to
      `## MUST NOT (Postflight Boundary)` already carries the anchor.
- [x] Anchor the Move 3 drain-loop paragraph's "V5 contention manifest" to
      `git-commit-scoped.sh`'s V5 contended-path manifest, and replace "Degrades to today's
      barrier" with a non-relative restatement of the fallback behavior.
- [x] Delete the Move 4 AskUserQuestion relay's two trailing design-history sentences, leaving the
      `orchestrate-record-decision.sh` -> `orchestrate-retract-blocked-phase.sh` -> "Clear"
      ordering untouched. *(completed: ordering verified unaffected by grep)*
- [x] Delete the Move 4 watchdog-reap paragraph's "typically forks internally ... frequently
      already dead" rationale clause, keeping the "MUST NOT gate the inner-pid signal" instruction
      and all mechanics.
- [x] Drop the batch-gate paragraph's "Mechanism B of the ..." label clause, keeping the
      "(after `exit_status` resolution, before consolidated-output emission below)" parenthetical.
- [x] Replace Move 2's `(Decision 2)` with a file anchor naming `orchestrate-cycle-plan.sh`'s
      header comment on `aux_dispatch[]` row composition.
- [x] Fold the orphaned "Move 3 only; Move 5's table is separate." sentence into the preceding
      `## MUST NOT (Postflight Boundary)` paragraph, anchored to
      `postflight-tool-restrictions.md`'s "Conclusion Stage (Move 5) Tool Restrictions" section.
- [x] `wc -c` after each edit; re-run `test-stall-reprompt-wiring.sh` after every Move 3 edit.
      *(completed: Phase 3 total 29,031 -> 28,787 B, 244 B recovered; test-stall-reprompt-wiring.sh
      PASS after each Move 3 edit)*

**Timing**: 0.75 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` covers this edit (selector run
once at plan time over this phase's whole declared path set: the same 30 suites), discharged
pre-redeploy by the direct source-store `run-all.sh --only` form.

**Scope Hypothesis**: these seven sites recover roughly 0.6 KB combined, and three of them (7b, 7c,
7e) are roughly byte-neutral correctness fixes rather than savings. Locate each by grepping its
distinctive phrase; the research report's line numbers are pre-Phase-1.

**Files to modify**:
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - seven edit sites in Moves 2,
  3, and 4
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - declared
  because this phase moves the byte count its `measured_bytes` tracks; reconciled in Phase 4

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-stall-reprompt-wiring.sh,test-orchestrate-retract-blocked-phase.sh,test-askuserquestion-rehome.sh`
  PASSES (source-store copies, which resolve `SKILL.md` relative to their own `CORE_DIR`).
- A targeted `diff` of the `def reprompted:` region shows its leading whitespace and its closing
  `else .failed_tasks ... end' \` shape byte-identical to pre-phase.
- `grep -n` confirms `orchestrate-record-decision.sh`,
  `orchestrate-retract-blocked-phase.sh`, and "Clear" each occur once, in that order, and that no
  `# Agent tool` comment exists inside Move 3.
- `test-lint-postflight-boundary.sh` and `test-orchestrate-conclusion-roadmap.sh` are deliberately
  NOT asserted here: both resolve `skill-orchestrate/SKILL.md` deploy-tree-first even from their
  source-store copies, so a pre-redeploy run reads the stale deployed mirror. Both are deferred by
  name to Phase 5.

---

### Phase 4: Refresh the Budget Ledger and Append Its Dated Derivation Entry [COMPLETED]

**Goal**: Reconcile the budget ledger to the post-trim measurement, `ceiling_bytes` unmoved.

**Tasks**:
- [x] Re-measure `wc -c` on the trimmed file; set `measured_bytes` and `measured_at` accordingly.
      *(completed: 28,787 B / 2026-12-09)*
- [x] Append one new dated entry to that file entry's `derivation` string via `Edit` against a
      unique substring at the string's current end — never a whole-string or whole-file rewrite,
      which both reflows the string and bypasses the write-time guard. Follow the file's house
      style: cite the causing decision by a short descriptive name, never a task number.
- [x] In that entry state the pre-edit measurement (31,917 B), attribute the 813 B of drift since
      the 2026-12-07 snapshot to the two `orchestrate conclusion: channel (a) direct fixes` commits
      rather than to this work, state the post-trim measurement, and state explicitly that
      `ceiling_bytes` is left unmoved at 31,500 B.
- [x] Leave `_comment` untouched (its stale "ROADMAP.md 'Budgets' target" reference is out of
      scope). *(completed: diff review confirms exactly 3 lines changed, `_comment` untouched)*
- [ ] `test-verify-deploy-context-budget.sh` PASSES. *(deviation: deferred to Phase 5 -- this
      suite symlinks the real deployed `.claude` tree while rsyncing the freshly-edited
      source-store, so it unconditionally fails pre-redeploy on a gate5 drift finding plus an
      eager-load-pad computation failure, the same deploy-tree-first class as the two suites
      already deferred from Phase 3; recorded via issue-record.sh)*

**Timing**: 0.25 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/config/orchestrator-context-budget.json` covers this edit —
the selector, run once at plan time over this phase's whole declared path set, resolves it to
exactly one suite, `test-verify-deploy-context-budget.sh`.

**Scope Hypothesis**: the post-trim figure lands at roughly 27.6-28.1 KB, short of the ~26.5 KB aim
by 1-1.5 KB. This is the research report's projection, not a measurement — write whatever `wc -c`
reports and do not pre-commit to the estimate in the derivation entry.

**Files to modify**:
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - refresh the
  measurement fields and append one dated derivation entry

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-verify-deploy-context-budget.sh`
  PASSES.
- `jq -e .` on the edited file parses, and `git diff` review shows no reflow of any unrelated
  record and no change to the 31,500 B ceiling.

---

### Phase 5: Redeploy, Verify, and Record the No-Content-Lost Audit [COMPLETED]

**Goal**: Land the deployed mirror, discharge the verification set, produce the required audit.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree.
      *(completed: RESULT=landed_verify_red -- the one FAIL is Gate 20's eager-load-total-over-
      baseline, pre-existing and out of scope; gate5 drift, gate3 doc-lint, and gate9 postflight
      boundary full-corpus all PASS)*
- [x] If the ~26.5 KB aim is pursued and the landed figure is above it, attempt ONE further
      compaction pass, then re-run Phase 4's measurement refresh and redeploy; otherwise report the
      landed figure plainly and state that 26.5 KB was an aim, not a gate. *(completed: one further
      pass -- collapsed the Context References pointer duplicating the opening paragraph, dropped
      a third bare "D4" label -- reclaimed 71 B, landing at 28,716 B; redeployed again. 2,180 B
      short of the ~26.5 KB aim; reported plainly, aim not a gate, ceiling green with 2,784 B
      headroom)*
- [x] Produce the No-Content-Lost Audit table for the summary: one row per removed or shrunk
      passage, naming where its content now lives (or why it was redundant) and that it was
      verified present there. *(completed: see summary)*
- [x] Record in the summary that `.opencode/skills/skill-orchestrate/SKILL.md` needs no mirrored
      change, and that the ceiling-raise count is six, not seven. *(completed)*

**Timing**: 0.5 hours

**Depends on**: 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - contingent further compaction
  pass only, if the ~26.5 KB aim is pursued
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - contingent
  re-measurement only, if that further compaction pass is taken

**Verification**:
- Gate 20 read PER CHECK, not by exit status, via
  `bash .claude/scripts/verify-deploy.sh --only-gate 20 /home/benjamin/.config/nvim`: the per-file
  check for `skills/skill-orchestrate/SKILL.md` PASSES with headroom under the unmoved 31,500 B
  ceiling, while the eager-load check is baseline-unchanged against the figure Phase 1 recorded at
  the starting commit (out of scope, owned by `gate20_eager_load_budget_over_baseline`).
- All six suites named in the task description PASS from the deployed tree now that redeploy has
  landed, plus `test-orchestrate-conclusion-roadmap.sh` deferred from Phase 3. *(6 of 7 PASS;
  `test-verify-deploy-context-budget.sh` deviation: still fails, but only on the same pre-existing,
  out-of-scope eager-load-over-baseline finding -- see progress/phase-5-progress.json)*
- Gate 3 (doc-lint), deferred by name from Phases 1-4 as a deployed-vs-source drift gate, PASSES
  now that redeploy has reconciled the two trees. *(confirmed PASS)*
- `bash .claude/scripts/check-task-references.sh` is clean. *(confirmed)*
- A full before/after `git diff` of `SKILL.md` confirms only rationale, inventory, and duplicated
  statement were removed — no executable instruction. *(confirmed against starting commit
  a374e468d)*
- The complete gate set is DEFERRED to the orchestration close (Move 4's once-per-invocation batch
  gate stage, `context/contracts/batch-gate-stage.md`); this phase's own in-dispatch obligation is
  the scoped checks above, not an independent full-battery invocation. *(discharged via this
  dispatch's Batch Gate Deferral directive: ran `verify-touched.sh` scoped to this phase's own
  two touched files, resolving to 30 suites; 2 of its 3 reported failures were parallel-pool
  contention/flakiness confirmed clean on standalone re-run, recorded via issue-record.sh)*

---

## Testing & Validation

- [ ] Phase 5's three criteria discharged: Gate 20's per-file check PASSES at an unmoved 31,500 B
      ceiling; the six suites named in the task description plus
      `test-orchestrate-conclusion-roadmap.sh` all PASS from the redeployed tree;
      `check-task-references.sh` clean.
- [ ] Every pinned string present verbatim: headings `### Move 2: Dispatch`,
      `### Move 3: Postflight`, `### Move 4: Branch`, `### Move 5: Conclusion`,
      `## MUST NOT (Postflight Boundary)`; `.agent` inside Move 2; `stall_suspected`,
      `stranded_suspected`, `stall_reprompted`, `pending_stall_reprompt`, `.verdict`, and the
      whitespace-exact `def reprompted:` jq program inside Move 3 with no `# Agent tool` comment
      there; the Move 4 `orchestrate-record-decision.sh` ->
      `orchestrate-retract-blocked-phase.sh` -> "Clear" ordering.
- [ ] Before/after diff review confirms no executable instruction was dropped.

## Artifacts & Outputs

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` (trimmed)
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` (refreshed
  measurement fields, one appended derivation entry)
- Regenerated deployed `.claude/**` tree
- The task's own summary artifact, carrying the No-Content-Lost Audit table

## Rollback/Contingency

Edits are confined to two source-store files and committed per green sub-step, so reverting is a
per-commit `git revert` in reverse order followed by one `bash .claude/scripts/deploy-headless.sh`
to restore the deployed mirror. If a revert must instead discard uncommitted working-tree edits,
follow `context/contracts/recovery.md`'s rollback rung for the exact snapshot-then-rollback
invocation shape, including its out-of-scope override flag — never a bare precautionary snapshot.
