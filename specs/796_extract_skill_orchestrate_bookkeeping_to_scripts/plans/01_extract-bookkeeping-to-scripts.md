# Implementation Plan: Task #796

- **Task**: 796 - Move skill-orchestrate's inline loop bookkeeping into tested scripts
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None blocking. Four open same-territory records (see Risks & Mitigations) require a pre-phase status re-read, not an edge.
- **Research Inputs**: specs/796_extract_skill_orchestrate_bookkeeping_to_scripts/reports/01_extraction-homes-and-ordering.md
- **Artifacts**: plans/01_extract-bookkeeping-to-scripts.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/standards/artifact-management.md
  - .claude/context/formats/tasks.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/source-store-deploy-boundary.md
  - .claude/rules/no-task-references-in-deliverables.md
  - .claude/rules/no-record-versioning-in-deliverables.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `08c730f9f` (every baseline recorded below was measured against this commit)

## Overview

Three of the four extractions the task description names are executed, largest first, each in its
own phase with its own characterization test, followed by one closing phase that locks the saving
in. The edit target throughout is the source store (`agent-system/extensions/core/**`); the
deployed `.claude/**` tree is regenerated once, in the final phase, and is never hand-authored.
Definition of done: `skill-orchestrate/SKILL.md`'s Move 2/3/4 bash is replaced by script calls
that preserve every `mt_state_file` field, verdict route, commit/lock ordering, and grepped stderr
line; every moved block has a test that covers it in its new home; and `ceiling_bytes` is lowered
to the measured post-move size plus modest headroom so the saving cannot silently regrow.

### Research Integration

Every finding from `reports/01_extraction-homes-and-ordering.md` is adopted without amendment,
and each of its measurements re-derived at plan time against the starting commit with zero drift
(`SKILL.md` 28,716 B; `orchestrate-cycle-postflight.sh` 232,803 B; Move 3's region 8,822 B; all
four overlapping records still `not_started`/`partial`). Specifically adopted:

- Extraction (A)'s home is **inside `orchestrate-cycle-postflight.sh`**, not a sibling script — it
  already derives `mt_state_file` internally and already performs the identical
  `jq ... > tmp && mv` read-modify-write against `failed_tasks`/`completed_tasks`.
- Extraction (B)'s home is **new subcommands on `orchestrate-dispatch-watchdog.sh`**, not a new
  control script.
- Extraction (C)'s home is **a new third sibling script at the existing Move 4/5 boundary**,
  alongside `orchestrate-batch-gate.sh` and `orchestrate-conclusion-roadmap.sh`.
- Extraction (D) (Move 1 flag splicing) is **dropped** — see Reasoned Exclusions.
- The new-script registry is **`manifest.json`'s `provides.scripts`/`provides.tests`** via
  `sync-manifest-scripts.sh --write`, not `docs/reference/utility-scripts-inventory.md` and not
  `index-entries.json` — see Reasoned Exclusions.
- `.opencode/skills/skill-orchestrate/SKILL.md` receives **no mirrored change**, confirmed
  explicitly in the summary rather than silently skipped.
- Research additionally found a **second** hand-transcribed consumer the description does not
  name: `scripts/tests/test-orchestrate-dispatch-watchdog.sh` re-implements today's inline launch
  and reap snippets in its own body. It is re-pointed in extraction (B)'s own phase.

### Carried-Figure Corrections

Two figures carried in the task description are wrong at the starting commit and are corrected
here rather than acted on:

- **"SKILL.md is 31,917 B"** — measured 28,716 B at `08c730f9f`. The 3,201 B gap is fully
  explained by the prose-only trim this record was ordered after, which has already landed.
- **"landing near 18 KB"** — not reachable by this plan's own arithmetic, and not asserted
  anywhere below. The three extractable regions measure 4,397 B (Move 3 bookkeeping, lines
  265-325), 879 B plus roughly 800 B of Move 4 reap prose (extraction B), and 584 B plus 1,271 B
  of Move 4 finalization prose (extraction C) — about 7.9 KB gross, against roughly 1.5-2 KB of
  replacement call stubs and pointer prose. Expected landing zone: **22.0-23.5 KB**. The final
  phase sets `ceiling_bytes` from the real measured file, never from the 18 KB estimate.

### Prior Plan Reference

No prior plan. The archived precedent named in the task description
(`specs/archive/147_build_orchestrate_cycle_plan/`) is the method model — a mechanical collapse of
one half of the loop into a script — and its lesson is adopted structurally: one extraction per
phase, each with its own test, with reasoned exclusions recorded rather than silently dropped. The
two archived trim records (`316_...`, `289_...`) are the counter-lesson: relocating prose behind
pointers without lowering the ceiling let the file regrow past each ceiling, which is why the
ceiling-lowering step here is a required phase rather than an optional follow-up.

### Roadmap Alignment

No roadmap context was provided to this dispatch (`roadmap_path` absent, `roadmap_flag` not set),
so no roadmap-review or roadmap-regeneration phase is included and no roadmap item is claimed.

## Goals & Non-Goals

**Goals**:

- Replace Move 3's bookkeeping bash, Move 2/4's watchdog launch-and-reap bash, and Move 4's
  finalization bash with calls into tested scripts, strictly behavior-preserving.
- Give every moved block a test in its new home, and re-point both existing tests that
  hand-transcribe the old inline shapes so neither is left asserting an absence.
- Close the known fidelity hazard in Move 4's `exit_status` block, whose trailing comment makes
  the lead complete a three-branch precedence from prose.
- Lower `ceiling_bytes` to the measured post-move size plus modest headroom, with one dated
  derivation entry in the config file's own established house style.
- Keep the deployed tree coherent: one redeploy, with the deployed-vs-source drift gates verified
  green afterwards.

**Non-Goals**:

- Any behavior change. Same `mt_state_file` fields, same verdict handling, same commit and lock
  ordering, same stderr log lines any consumer greps. A behavior improvement noticed in passing is
  recorded, not taken.
- Extraction (D) (Move 1 flag splicing) — see Reasoned Exclusions.
- Any mirrored change to `.opencode/skills/skill-orchestrate/SKILL.md`.
- Repairing the three pre-existing suite failures or the pre-existing gate 20 eager-load-total
  failure recorded in Measured Baselines. None is caused by or fixable within this plan's scope.
- Scripting the consolidated-output render (item 5 of the state-machine document's numbered
  sequence) or the batched `AskUserQuestion`/stall-reprompt relays. Those stay lead-side: a
  template render held for Move 5's sole emission site, and two tool-call surfaces no script can
  reach.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The stall/strand jq program is extracted byte-for-byte by `test-stall-reprompt-wiring.sh` via a `sed` range keyed to whitespace-sensitive anchors (`'def reprompted:` / `else .failed_tasks`); moving it changes its indentation and the test would pass vacuously by extracting nothing | H | H | Phase 1 re-points the extraction command and every Move-3-region assertion at the new home in the SAME commit as the move, and asserts a non-empty extraction before asserting its content. Verified by the suite's own assertion count: 24 at baseline, 24 or more afterwards, never fewer |
| `test-orchestrate-dispatch-watchdog.sh` hand-transcribes today's launch and reap snippets in its own body (its comments at lines 25-29 and 239-270 say so) and would keep testing the retired shape | H | H | Phase 2 re-points both re-implementations in the same commit as the move. Baseline 17 assertions, 0 failing; the orphan-detection cases must keep their assertions unchanged, only their invocation site changing |
| Watchdog reap race: moving the reap changes which file holds the pidfile read/write window; the never-awaited and non-blocking-reap guarantees could silently weaken | H | M | Keep the three-mechanism shape behaviorally identical (process-group signal on the recorded launch pid, unconditional signal on the recorded inner pid, plain kill as redundant fallback), one `kill -0` liveness check per pid and never a wait. The existing two-consecutive-launch orphan cases are the characterization test; they run before and after with unchanged assertions |
| `ceiling_bytes` lowered from an estimate rather than the real post-move size, locking in a ceiling the file cannot meet and re-triggering the revert-and-retry cycle this config's own `_comment` records happened once | H | M | Phase 4 measures the real file first, then lowers, using the field's own established rounding convention (round up to the next 500 B). The plan asserts no landing figure the ceiling step depends on |
| File-scope collision with four open records: `794` (SKILL.md + `orchestrate-cycle-plan.sh`), `655` (`orchestrate-cycle-postflight.sh` + commit-ordering rules), `769` (`orchestrator-context-budget.json` **and** `__WHOLE_TREE__` — a direct collision with Phase 4), `789` (`partial`; `orchestrate-state-machine.md`, `__WHOLE_TREE__`) | M | M | All four re-read at plan time: still `not_started`/`partial`, none dispatched. Each extraction phase re-reads the status of the records sharing its own files before editing, per the research report's Recommendation 6, and Phase 4 re-reads `769` specifically before touching the budget config. This plan's own `__WHOLE_TREE__` declaration makes the admission dimension serialize it against `769` and `789` rather than running concurrently |
| A new test suite silently violates one of the four new-suite authoring lints (gates 27, 29, 30, 33) or the unit/integration classification lint | M | M | All four gates measured green at baseline, so Phase 3 holds them absolutely. The classification lint is at 3 pre-existing violations; Phase 3 adds the required `suite-classification.data` row so no fourth is introduced |
| Gate 9 (postflight boundary lint) resolves its corpus from the DEPLOYED tree, so a pre-redeploy run reads the stale SKILL.md and says nothing about the edit just made | M | H | Phases 1-3 invoke `lint-postflight-boundary.sh` with the source-store SKILL.md path as an explicit argument — a true read of the edited copy, confirmed working at plan time (0 violations on the source-store path). The deployed-corpus form is asserted only at Phase 4, after the redeploy |

## Decisions

- **Extraction (C)'s scope is items 2, 3, 6, 7, 8 and 9** of
  `docs/architecture/orchestrate-state-machine.md`'s "Consolidated Output and Exit-Status
  Resolution" sequence, plus the `task-lock.sh queue-finish` archive call — exactly the set the
  task description enumerates. Items 1, 4 and 5 stay lead-side: item 5 is a template render whose
  output must be held for Move 5's sole emission site, and items 1/4 are the reporting narration
  that render feeds. The research report's phrase "implementing items 1-9" is narrowed here on the
  description's own enumeration, which is the tighter and executable reading.
- **The ceiling-lowering step does not try to fix gate 20's eager-load failure.** Gate 20 is a
  four-check aggregate; the failing check is the eager-load total (parent chain + CLAUDE.md +
  rules), a dimension `skill-orchestrate/SKILL.md` is not a member of, so no amount of shrinking
  this file moves it. That check is the separate eager-load-budget record's ground. Phase 4's
  criterion is therefore stated per-check, never as "gate 20 exits 0".
- **`verify-touched.sh` is not named as the covering check for any pre-redeploy phase.** It
  resolves its suites against the deployed `.claude/scripts/tests/run-all.sh` mirror first, so
  naming it for a source-store edit that has not yet been redeployed proves nothing about that
  edit. Phases 1-3 name a direct source-store `run-all.sh --only` run instead; Phase 4 may name
  either, since the redeploy has landed by then.

### Measured Baselines (plan time, against starting commit `08c730f9f`)

Recorded here so the implementer compares against numbers this plan committed to rather than
numbers discovered mid-phase.

| Measurement | Value at `08c730f9f` |
|---|---|
| `skills/skill-orchestrate/SKILL.md` | 28,716 B / 464 lines |
| Move 1 / Move 2 / Move 3 / Move 4 regions | 4,643 B / 5,157 B / 8,822 B / 5,489 B |
| Move 3 bookkeeping sub-block (lines 265-325) | 4,397 B |
| Move 2 reap-before-launch block (lines 181-198) | 879 B |
| Move 4 `exit_status` fence (lines 346-356) | 584 B |
| Move 4 reap + finalization prose (lines 395-427) | 2,168 B |
| `scripts/orchestrate-cycle-postflight.sh` | 232,803 B |
| `scripts/orchestrate-dispatch-watchdog.sh` | 17,348 B |
| Budget config: `measured_bytes` / `ceiling_bytes` | 28,716 / 31,500 |
| **Full source-store suite** (`run-all.sh --override-batch-gate-deferral`) | **251 passed, 4 failed (1 expected, 3 NEW), 1 skipped, 256 total** |
| &nbsp;&nbsp;failing: `test-gate-cache-equivalence.sh` | pre-registered in `known-failures.txt` (load-sensitive) |
| &nbsp;&nbsp;failing: `test-lint-unit-integration-boundary.sh` | 1 failing assertion — 3 live-corpus violations, all "discovered suite has no classification row" |
| &nbsp;&nbsp;failing: `test-run-all-selection.sh` | 4 failing assertions (sentinel/compositional-union cases over `coupled-surface-lib.sh`) |
| &nbsp;&nbsp;failing: `test-verify-deploy-context-budget.sh` | 2 failing assertions, both downstream of the gate 20 eager-load failure below |
| `test-stall-reprompt-wiring.sh` | 24 passed, 0 failed |
| `test-orchestrate-dispatch-watchdog.sh` | 17 passed, 0 failed |
| `verify-deploy.sh --only-gate 20` | **1 of 4 checks FAIL** — eager-load total 75,642 B vs recorded baseline 75,600 B. The three per-file ceiling checks PASS |
| `verify-deploy.sh --only-gate 3,5,9,13` | PASS — 6 checks, 0 failures (all four drift/boundary gates green) |
| `verify-deploy.sh --only-gate 27,29,30,33` | PASS — 4 checks, 0 failures (all four new-suite authoring lints green) |

A note on `test-run-all-selection.sh`'s 4 failing assertions: they concern a different path
(`coupled-surface-lib.sh`) than any this plan touches, and the suite's own passing cases cover the
many-to-one and classification behavior this plan's selector measurements rely on. The selection
table below is therefore recorded as the selector's actual live output at plan time, cited as
such — not as a claim that the selector is itself defect-free.

### Measured Suite Selection (plan time, one `suite_selection_select` call per phase over that phase's whole declared path set)

**Phase 1 — 41 suites, no sentinel**:
`test-approve-structural.sh`, `test-askuserquestion-rehome.sh`, `test-commit-attribution-lib.sh`,
`test-conflict-predicate.sh`, `test-containment-predicate-lib.sh`,
`test-corroborate-phase-counts.sh`, `test-deploy-baseline-lib.sh`, `test-deploy-propagation.sh`,
`test-double-loading-check.sh`, `test-force-phases.sh`, `test-four-tier-conflict.sh`,
`test-gate-cache-lib.sh`, `test-gate-out-derived-staleness.sh`, `test-git-commit-scoped.sh`,
`test-guard-git-push.sh`, `test-handoff-dispatch-identity.sh`, `test-handoff-reader-parity.sh`,
`test-install-uninstall-extension.sh`, `test-lint-branch-gated-sections.sh`,
`test-lint-deliberate-break-residue.sh`, `test-lint-json-channel-discipline.sh`,
`test-lint-postflight-boundary.sh`, `test-lint-task-lookup-adoption.sh`, `test-lit-pipeline.sh`,
`test-orchestrate-build-dispatch.sh`, `test-orchestrate-conclusion-roadmap.sh`,
`test-orchestrate-context-growth.sh`, `test-orchestrate-cycle-plan.sh`,
`test-orchestrate-cycle-postflight.sh`, `test-orchestrate-dispatch-watchdog.sh`,
`test-orchestrate-recover-message-findings.sh`, `test-orchestrate-retract-blocked-phase.sh`,
`test-resume-scan-nonconformance.sh`, `test-roadmap-command-registration.sh`,
`test-routing-resolution.sh`, `test-run-task-observers.sh`, `test-sapience-mcp-registration.sh`,
`test-session-runtime-files.sh`, `test-skill-base-lifecycle.sh`, `test-stall-reprompt-wiring.sh`,
`test-verify-deploy-context-budget.sh`.

**Phase 2 — 30 suites, no sentinel**: the Phase 1 list minus
`test-commit-attribution-lib.sh`, `test-containment-predicate-lib.sh`,
`test-corroborate-phase-counts.sh`, `test-deploy-baseline-lib.sh`, `test-force-phases.sh`,
`test-gate-out-derived-staleness.sh`, `test-git-commit-scoped.sh`,
`test-lint-deliberate-break-residue.sh`, `test-lint-json-channel-discipline.sh`,
`test-run-task-observers.sh`, `test-sapience-mcp-registration.sh`.

**Phase 3 — mixed output**: 74 real suites plus `__FULL_SWEEP__` (contributed by the two
not-yet-existing new files). Per the mixed-output rule the sentinel is not a claimable suite name
and is excluded from the claim; the 74 real suites span essentially the whole lint/deploy/gate
corpus, because `manifest.json` is a member of the set. Phase 3 therefore declares `full` rather
than enumerating a near-corpus subset.

**Phase 4 — 2 suites**: `test-lean-mcp-preflight-check.sh`,
`test-verify-deploy-context-budget.sh`.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. Every wave here holds exactly one phase:
all three extraction phases edit `skills/skill-orchestrate/SKILL.md`, so none of them can run
concurrently with another, and Phase 4 must measure a file all three have already finished
editing.

---

### Phase 1: Extraction A -- Move 3 bookkeeping into orchestrate-cycle-postflight.sh [COMPLETED]

**Goal**: The watchdog-alert/idle-notice fold-in, the `pending_ask_user` accumulation, the
infra-failure charge against `MAX_INFRA_FAILURES`, and the stall/strand routing jq all execute
inside `orchestrate-cycle-postflight.sh`. Move 3's lead-side bash keeps only its judgment inputs
and the message-findings recovery branch.

**Tasks**:

- [x] Re-read `specs/state.json` for records `655` and `794` (the two sharing this phase's files). *(completed: both still not_started at dispatch time; no overlap)*
      If either has moved to `researching`/`planning`/`implementing` since this plan was written,
      re-derive the overlap before editing rather than trusting the recorded snapshot.
- [x] Write the characterization assertions FIRST, against the current inline behavior, extending
      `scripts/tests/test-orchestrate-cycle-postflight.sh`: for each of the four blocks, drive a
      fixture `mt_state_file` and assert the exact post-state. Minimum coverage, one case each:
      an `ask_user` verdict appends `{task, decision}` to `pending_ask_user`; a `defer` verdict
      with `infra_exempt_cycle=true` at or above the threshold appends to `failed_tasks` and below
      it does not; a `failed` verdict with a fresh stall/strand signal appends to BOTH
      `pending_stall_reprompt` and `stall_ledger` with the `+`-joined `signal` label and does NOT
      charge `failed_tasks`; the same signal at an already-spent `{task, dispatch_seq}` charges
      `failed_tasks` instead; a `stranded` alert row sets `stranded_suspected`; an
      `outer_bound_reached` alert row feeds `extra_signals`; an `idle_notice_observed[t]` match
      appends `idle_notice` to `extra_signals`. Run them and confirm they pass against today's
      code before any move.
- [x] Add `--alert-file PATH` (optional; legitimately absent when `.dispatch[]` was empty this
      cycle) and `--max-infra-failures N` (optional, default 3, mirroring the inherited
      `MAX_INFRA_FAILURES` env default) to the script's argument parsing and usage string.
- [x] Move the four blocks into the script, writing them through the script's own existing
      `mt_state_file` read-modify-write site rather than opening a second pass over the same file.
      Reuse the `user_decision` value the script already computes internally instead of reading it
      back out of its own stdout. Keep the `| not` jq pattern; never `!=`.
- [x] Preserve verbatim every stderr line a consumer may grep, including
      `[orchestrate] #${t} STALL SUSPECTED (dispatch_seq=...)`,
      `[orchestrate] #${t} STRAND SUSPECTED (dispatch_seq=...)`, and the OFF-SCHEMA halt line.
      Where a line moves from the lead into the script, it must still appear on stderr with
      identical text.
- [x] Update the script's forward-pointer header comments that currently name SKILL.md's Move 3 as
      the consumer of a mechanism the script now owns itself (the `stall_suspected` comment is one;
      sweep for others by grepping the script for `SKILL.md`).
- [x] Shrink Move 3's fenced bash in `SKILL.md` to: the per-row field reads, the
      `task_transport_error`/quota judgment inputs, the `orchestrate-cycle-postflight.sh` call now
      carrying `--alert-file`/`--max-infra-failures`, the diagnostic log lines, and the
      `report_missing=true` message-findings recovery branch (which needs the Agent tool's own
      return text and so cannot move). Keep the `### Move 3: Postflight` heading exactly.
- [x] Re-point `scripts/tests/test-stall-reprompt-wiring.sh`: change its `sed`-range extraction of
      the jq program to the new home and new anchors, and re-scope every Move-3-region assertion
      that reads SKILL.md for a block that no longer lives there. Add a guard that FAILS when the
      extraction comes back empty, so the suite can never again pass by extracting nothing.
- [x] Update `docs/architecture/orchestrate-cycle-postflight.md`'s "What The Script Owns vs. What
      The Callers Own" section to move these four responsibilities from the caller column to the
      script column, and to describe the two new flags.
- [x] Update `docs/architecture/orchestrate-state-machine.md` wherever it names Move 3's inline
      bash as the owner of these blocks.
- [x] Confirm no file landing under `agent-system/**` gained a task-number reference or any
      record-versioning phrasing ("previously", "no longer", "v2", "supersedes").

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase removes about 4,397 B from `SKILL.md` (the measured lines 265-325
block) and adds back roughly 400-700 B of replacement call stub, for a net reduction near
3,700-4,000 B. The characterization assertions are expected to extend the existing
`scripts/tests/test-orchestrate-cycle-postflight.sh` suite rather than needing a new suite; the
contingency, if that suite proves structurally unable to drive a fixture `mt_state_file`, is a new
`scripts/tests/test-orchestrate-move3-bookkeeping.sh` suite plus its mandatory
`suite-classification.data` row (both declared below). Confirm by `wc -c` on `SKILL.md` before and
after, and by reading the existing suite's fixture harness before writing the first assertion.

**Tier Justification**: adding two flags to `orchestrate-cycle-postflight.sh` and relocating its
caller's bash is an arity change with call sites spanning this phase's enumerated files, covered by
the plan-time-measured 41-suite source-store subset recorded under "Measured Suite Selection" and
run as `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`;
`verify-touched.sh` is deliberately not named, because it resolves against the deployed mirror
before Phase 4's redeploy and so would prove nothing about this source-store edit.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - two new flags; the four moved bookkeeping blocks folded into its own `mt_state_file` write; stale forward-pointer comments corrected
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 3's bash shrinks to judgment inputs, the script call, the diagnostic log lines, and the message-findings branch
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` - re-point the jq extraction and the Move-3-region assertions at the new home; add an empty-extraction guard
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - the characterization assertions for the four moved blocks
- `agent-system/extensions/core/scripts/tests/test-orchestrate-move3-bookkeeping.sh` - CONTINGENCY ONLY, created only if the existing suite cannot drive a fixture `mt_state_file`; it exists today, so if it is taken this is a create, not a correction
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - CONTINGENCY ONLY, the mandatory `basename<TAB>unit|integration<TAB>reason` row for the contingency suite above; file exists today (235 rows)
- `agent-system/extensions/core/docs/architecture/orchestrate-cycle-postflight.md` - exists today; the "What The Script Owns vs. What The Callers Own" section moves four responsibilities across the boundary and documents the two new flags
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - exists today; corrected wherever it names Move 3's inline bash as these blocks' owner

**Verification**:

- The characterization assertions added at the top of this phase pass UNCHANGED after the move —
  same assertions, same expected post-states, only the code under them relocated.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 41-suite Phase 1 list>`:
  every suite PASSES except `test-verify-deploy-context-budget.sh`, which is held
  baseline-unchanged at 2 failing assertions (both downstream of the pre-existing gate 20
  eager-load failure recorded in Measured Baselines).
- `bash agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh`: 24 or more
  passed, 0 failed — never fewer than 24, which would mean an assertion was deleted rather than
  re-pointed.
- `bash .claude/scripts/lint/lint-postflight-boundary.sh agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  reports 0 violations and finds the `## MUST NOT (Postflight Boundary)` section present. The
  explicit source-store path argument is the declared true-read mechanism: gate 9's own corpus is
  the deployed tree, which still holds the pre-edit SKILL.md until Phase 4.
- `grep -c '^### Move 3: Postflight' SKILL.md` is 1, and the
  `orchestrate-record-decision.sh` -> `orchestrate-retract-blocked-phase.sh` -> "Clear" ordering in
  Move 4 is textually unchanged.
- Deployed-vs-source drift gates (3, 5, 13 — identified from `scripts/gate-registry.data` by an
  `input_corpus` naming both `@extensions` and `.claude`) are DEFERRED BY NAME to Phase 4, the
  redeploy phase. They are green at the starting commit and this phase's committed, undeployed
  source edit is expected to turn them red; an absolute pass on them is not asserted here.

---

### Phase 2: Extraction B -- watchdog launch and reap as watchdog subcommands [COMPLETED]

**Goal**: The reap-before-launch block in Move 2 and the inner-pid/group-signal reap prose in
Move 4 become subcommands of `scripts/orchestrate-dispatch-watchdog.sh`, with the never-awaited
and non-blocking-reap guarantees intact.

**Tasks**:

- [x] Re-read `specs/state.json` for record `794` (shares `SKILL.md`). Re-derive the overlap if it
      has been dispatched since this plan was written.
- [x] Run `scripts/tests/test-orchestrate-dispatch-watchdog.sh` FIRST and record its 17/0 result as
      this phase's own characterization baseline. Its existing two-consecutive-launch orphan cases
      ARE the characterization test for this move; they must pass afterwards with their assertions
      unchanged and only their invocation site changed.
- [x] Add a subcommand layer to `orchestrate-dispatch-watchdog.sh` that preserves its current
      positional grammar (`--session`, `--alert-file`, `TASK:DISPATCH_SEQ...`) as the default
      no-subcommand path, so no existing caller breaks. Model it on `task-lock.sh`'s own `reap`
      subcommand, the in-repo precedent.
- [x] Implement `reap-before-launch`: read the pidfile at
      `specs/.orchestration/.watchdog-pid-${session_id}`, group-signal a still-live pid
      (`kill -- "-$pid"`), remove it; then signal the recorded inner pid at
      `.watchdog-inner-pid-${session_id}` if present and remove it. One `kill -0` liveness check
      per pid, never a wait.
- [x] Implement `reap`: unconditionally signal the recorded inner pid if present; separately, and
      without being gated on that, group-signal the pidfile's pid if it names a still-live process;
      then remove both files. The group-signal stays best-effort and MUST NOT gate the inner-pid
      signal — that ordering guarantee is the whole point of the Move 4 prose being extracted.
- [x] Replace Move 2's reap-before-launch block in `SKILL.md` with the `reap-before-launch`
      subcommand call, keeping the `nohup setsid ... &` launch itself and the
      `echo "$watchdog_pid" > "$watchdog_pidfile"` record lead-side (the lead owns `$!`). Keep
      "**Never awaited**" as stated.
- [x] Replace Move 4's reap prose with the `reap` subcommand call. Keep the `### Move 2: Dispatch`
      and `### Move 4: Branch` headings exactly.
- [x] Re-point `scripts/tests/test-orchestrate-dispatch-watchdog.sh`'s two hand-transcribed
      re-implementations — the launch snippet its comment at line 25 names, and the reap shape its
      comments at lines 239-270 name — at the new subcommands, leaving every assertion's expected
      outcome untouched. Correct those comments so they no longer claim to mirror SKILL.md bash
      that has moved.
- [x] Update `docs/architecture/orchestrate-state-machine.md` to name the two subcommands as the
      launch/reap mechanism's executable home.
- [x] Confirm no task-number reference and no record-versioning phrasing entered any
      `agent-system/**` file.

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase removes about 879 B (the measured Move 2 reap-before-launch block,
lines 181-198) plus roughly 800 B of Move 4 reap prose from `SKILL.md`, and adds back roughly
250-400 B of subcommand call lines, for a net reduction near 1,300-1,450 B. Confirm by `wc -c` on
`SKILL.md` before and after, and by re-measuring the Move 4 prose region, whose line numbers will
have shifted after Phase 1.

**Tier Justification**: adding a subcommand layer changes `orchestrate-dispatch-watchdog.sh`'s CLI
grammar with call sites in `SKILL.md` and one test suite, covered by the plan-time-measured
30-suite source-store subset recorded under "Measured Suite Selection" and run as
`bash agent-system/extensions/core/scripts/tests/run-all.sh --only <that list>`;
`verify-touched.sh` is deliberately not named, for the same deployed-mirror reason as Phase 1.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - new `reap-before-launch` and `reap` subcommands; existing positional grammar preserved as the default path
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 2's reap block and Move 4's reap prose become subcommand calls
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` - re-point both hand-transcribed launch/reap re-implementations; correct their comments
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - exists today; names the two subcommands as the launch/reap home

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh`: 17 or
  more passed, 0 failed. The two-consecutive-launch orphan cases pass with assertions unchanged,
  proving a prior cycle's watchdog is reaped and none is orphaned.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the 30-suite Phase 2 list>`:
  every suite PASSES except `test-verify-deploy-context-budget.sh`, held baseline-unchanged at 2
  failing assertions.
- `bash .claude/scripts/lint/lint-postflight-boundary.sh agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  reports 0 violations (explicit source-store path argument as the true-read mechanism, same as
  Phase 1).
- `grep -c '^### Move 2: Dispatch' SKILL.md` and `grep -c '^### Move 4: Branch' SKILL.md` are each
  1, and `SKILL.md` still contains the literal "Never awaited" guarantee.
- Deployed-vs-source drift gates 3, 5 and 13 are DEFERRED BY NAME to Phase 4, the redeploy phase,
  for the same reason stated in Phase 1.

---

### Phase 3: Extraction C -- Move 4 finalization as a third sibling script [COMPLETED]

**Goal**: One new script implements the Move 4 finalization sequence — `forward_progress_violated`,
the full three-branch `exit_status` precedence, the `.return-meta-multi` write, the `specs/` residue
check, session-release, queue-finish, and the `completed_tasks`-only `.dispatch/` removal — and is
registered and tested. The `exit_status` fidelity hazard closes: the script implements the complete
precedence the state-machine document specifies, instead of leaving the lead to finish it from
prose.

**Tasks**:

- [x] Re-read `specs/state.json` for records `789` and `794` (both share `orchestrate-state-machine.md`
      or `SKILL.md`). Re-derive the overlap if either has been dispatched since this plan was written.
- [x] Write `scripts/tests/test-orchestrate-conclusion-finalize.sh` FIRST, against fixture
      `mt_state_file` states, covering each `exit_status` branch independently before the script
      exists: `forward_progress_violated == true` yields `partial` and takes precedence over the
      `implemented` branch; `failed_count == 0` AND every `deferred_self_modifying` member terminal
      AND `deferred_deploy_checkpoint` empty yields `implemented`; `failed_count > 0` OR any
      `deferred_self_modifying` member still non-terminal OR `deferred_deploy_checkpoint` non-empty
      yields `partial`; a non-empty `deferred_deploy_checkpoint` ALONE still yields `partial`; and
      `verify_deploy_baseline_notices`/`detected_defects` are never consulted by branch selection.
      Classify the suite `integration` if it invokes `run-all.sh` or a real `verify-deploy.sh`,
      `unit` otherwise.
- [x] Add the suite's mandatory row to `scripts/tests/suite-classification.data`
      (`basename<TAB>unit|integration<TAB>reason`). Without it the unit/integration boundary lint
      gains a fourth live-corpus violation on top of its 3 pre-existing ones.
- [x] Write `scripts/orchestrate-conclusion-finalize.sh`, unconditional like the roadmap stage
      (`exit_status` resolution runs on every exit path), taking `--session` and `--state-file`,
      mirroring the two existing sibling scripts' flag shape. Implement items 2, 3, 6, 7, 8 and 9
      of the state-machine document's "Consolidated Output and Exit-Status Resolution" sequence plus
      the `task-lock.sh queue-finish` archive call. Create `specs/.orchestration/` with `mkdir -p`
      before the `.return-meta-multi` write. `queue-finish` ARCHIVES the queue record into
      `specs/.orchestration/archive/` — never `rm -f`. The `.dispatch/` removal covers
      `completed_tasks` only, never `failed_tasks` and never a still-non-terminal task. The residue
      check warns and never commits. Session-release is unconditional, best-effort, non-blocking.
- [x] Emit `exit_status` on stdout for the lead to consume; keep every stderr line a consumer may
      grep identical to today's text.
- [x] Replace Move 4's `exit_status` fenced bash and the finalization prose in `SKILL.md` with the
      one script call, and DELETE the trailing `# ... plus the deferred_self_modifying/
      deferred_deploy_checkpoint non-terminal-residue checks` comment, whose whole purpose was to
      hand the lead an unfinished precedence. Leave lead-side: the batched `AskUserQuestion` relay,
      the batched stall re-prompt relay, the batch-gate launch, the roadmap-stage call, and the
      consolidated-output render-and-hold (Move 5 Step 6 is its sole emission site). Keep the
      `### Move 4: Branch` heading and the
      `orchestrate-record-decision.sh` -> `orchestrate-retract-blocked-phase.sh` -> "Clear" ordering
      exactly.
- [x] Register the new script and its new suite by running
      `bash .claude/scripts/sync-manifest-scripts.sh --write`, then confirm both appear in
      `manifest.json`'s `provides.scripts`/`provides.tests`. Never hand-edit those arrays.
- [x] If the new suite resolves its subject in literal `source-store` mode, add its basename to
      `scripts/tests/run-all.sh`'s `SOURCE_STORE_REQUIRED_BASENAMES` roster (23 entries today);
      gate 33 fails otherwise. *(deviation: skipped — gate 33 (lint-source-store-suite-roster.sh)
      passed clean without a roster entry; the new suite does not resolve its subject in literal
      source-store mode, so the contingency does not apply)*
- [x] Update `docs/architecture/orchestrate-state-machine.md`'s "Consolidated Output and Exit-Status
      Resolution" section to name the new script as the executable source of truth for items 2, 3, 6,
      7, 8 and 9, mirroring how the Batch Gate Stage and Roadmap-Update Stage subsections already
      point at their own scripts, and to state explicitly that items 1, 4 and 5 remain lead-side.
- [x] Confirm no task-number reference and no record-versioning phrasing entered any
      `agent-system/**` file.

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase removes about 584 B of `exit_status` fence plus roughly 1,271 B of
finalization prose from `SKILL.md` and adds back roughly 300-500 B of script-call lines, for a net
reduction near 1,350-1,550 B; the new script is expected to land near 8-12 KB and its suite near
6-10 KB. The roster entry is a contingency, taken only if the new suite resolves its subject in
literal `source-store` mode. Confirm by `wc -c` on all three files after writing, by re-measuring
the Move 4 region (whose line numbers will have shifted after Phases 1-2), and by reading the new
suite's own resolution mode before deciding the roster question.

**Tier Justification**: the phase regenerates `manifest.json`'s `provides` arrays — the extension
registry every gate, lint and suite resolves its corpus against — and adds a new unconditional
lifecycle script at the Move 4/5 boundary, a global-config surface no single-module build or
one-hop-dependent set covers; the plan-time selector run over this phase's whole declared path set
corroborates it, returning 74 real suites spanning essentially the entire lint/deploy/gate corpus.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-conclusion-finalize.sh` - NEW; items 2, 3, 6, 7, 8, 9 plus `queue-finish`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-finalize.sh` - NEW; one case per `exit_status` branch plus the finalization side effects
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - exists today (235 rows); gains the new suite's mandatory classification row
- `agent-system/extensions/core/scripts/tests/run-all.sh` - CONTINGENCY ONLY; exists today, gains a `SOURCE_STORE_REQUIRED_BASENAMES` entry if the new suite resolves in literal source-store mode
- `agent-system/extensions/core/manifest.json` - exists today; `provides.scripts`/`provides.tests` regenerated by `sync-manifest-scripts.sh --write`, never hand-edited
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 4's `exit_status` fence and finalization prose become one script call; the unfinished-precedence comment is deleted
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - exists today; the "Consolidated Output and Exit-Status Resolution" section names the new script for items 2, 3, 6, 7, 8, 9 and states items 1, 4, 5 stay lead-side

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-finalize.sh`: all
  cases pass, with at least one independently failing case per `exit_status` branch confirmed by
  temporarily inverting that branch's fixture before finalizing.
- `bash .claude/scripts/verify-deploy.sh --only-gate 27,29,30,33 "$(pwd)"`: PASS, 0 failures —
  absolute, because all four new-suite authoring lints are green at the starting commit.
- `bash .claude/scripts/verify-deploy.sh --only-gate 8 "$(pwd)"` is NOT the evidence here (it runs
  the deployed mirror). The source-store run is: the full
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --override-batch-gate-deferral`
  reports no NEW failures relative to the recorded baseline of 251 passed / 4 failed (1 expected,
  3 NEW) / 1 skipped / 256 total, exit status checked, with the suite count rising by 1 for the new
  suite.
- `test-lint-unit-integration-boundary.sh` is held baseline-unchanged at 3 live-corpus violations —
  a fourth would mean the classification row was not added.
- `bash .claude/scripts/sync-manifest-scripts.sh --check` reports no missing entry.
- `bash .claude/scripts/lint/lint-postflight-boundary.sh agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
  reports 0 violations (explicit source-store path as the true-read mechanism).
- `SKILL.md` no longer contains the `plus the deferred_self_modifying/deferred_deploy_checkpoint`
  comment, and still contains the `orchestrate-record-decision.sh` ->
  `orchestrate-retract-blocked-phase.sh` -> "Clear" ordering and the
  `## MUST NOT (Postflight Boundary)` and `## MUST NOT (Context Flatness Constraint)` headings.
- Deployed-vs-source drift gates 3, 5 and 13 are DEFERRED BY NAME to Phase 4, the redeploy phase.
  This phase's new script does not exist in the deployed tree until that redeploy, so gate 13's
  orphan detection and gate 5's content-hash equality are expected red here; an absolute pass is not
  asserted.

---

### Phase 4: Lock the saving -- redeploy, lowered ceiling, and closing verification [COMPLETED]

**Goal**: The deployed tree is regenerated from the source store, `ceiling_bytes` is lowered to the
real measured post-move size plus modest headroom with one dated derivation entry, and the closing
verification confirms nothing regressed.

**Tasks**:

- [x] Re-read `specs/state.json` for record `769` specifically — it declares
      `context/config/orchestrator-context-budget.json` AND `__WHOLE_TREE__`, a direct collision
      with this phase. If it has been dispatched since this plan was written, re-derive before
      editing the budget config. *(completed: 769 is `not_started` -- no active concurrent
      dispatch; no collision)*
- [x] Regenerate the deployed tree: `bash agent-system/extensions/core/scripts/deploy-headless.sh`.
- [x] Measure the real post-move file: `wc -c agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`.
      Use this number, never any estimate in this plan or in the task description.
      *(completed: measured 25,172 B)*
- [x] Set `files["skills/skill-orchestrate/SKILL.md"].measured_bytes` to the measured value and
      `measured_at` to today's date. Set `ceiling_bytes` to the measured value rounded UP to the
      next 500 B — the rounding convention this field's own derivation history already establishes.
      *(completed: measured_bytes 25172, measured_at 2026-12-09, ceiling_bytes 25500)*
- [x] APPEND one dated derivation entry in the file's own established house style: a date plus a
      short descriptive decision name, the reclaimed byte count, the landing figure, and the new
      ceiling with its rounding shown. Never rewrite an existing entry; the column is append-only.
      Per the config's own `_comment`, cite the causing record by date and descriptive name, never
      by task number, and avoid any "previously"/"no longer"/"supersedes" phrasing.
- [x] Leave `eager_load.baseline_bytes` UNMOVED. It is a fixed historical regression ceiling, and
      the eager-load dimension is not one `skill-orchestrate/SKILL.md` is a member of.
      *(completed: left at 75600, unmoved)*
- [x] Run the orchestrate dry-run smoke test against the regenerated tree:
      `bash .claude/scripts/orchestrate-cycle-plan.sh --dry-run --session "" <a non-terminal task number>`
      and confirm it produces its admission report and mutates nothing.
      *(completed: ran against task 794 with a scratch --state-file; produced its admission
      report; git status --porcelain file count unchanged before/after)*
- [x] Confirm `.opencode/skills/skill-orchestrate/SKILL.md` needs no mirrored change, and record
      that conclusion with its grounds (a structurally diverged Stage-based design that never
      received the Four-Move Loop, `pending_stall_reprompt`, the watchdog, or `stall_ledger`) in
      the summary — the task description asks the question explicitly, so it is answered rather
      than silently skipped. *(completed: confirmed via grep -- Stage 0-8/MT-1..MT-5 design, no
      Move N headings, no pending_stall_reprompt/stall_ledger/watchdog references anywhere in the
      file; recorded in the summary)*
- [x] Write the summary's No-Content-Lost Audit table: one row per moved block, naming its new home
      and the test that covers it. Cover, at minimum: the watchdog-alert fold-in, the idle-notice
      fold-in, the `pending_ask_user` accumulation, the infra-failure charge, the stall/strand jq,
      the reap-before-launch block, the Move 4 reap, `forward_progress_violated`, the three-branch
      `exit_status` precedence, the `.return-meta-multi` write, the residue check, session-release,
      queue-finish, and the `completed_tasks`-only `.dispatch/` removal.

**Timing**: 1 hour

**Depends on**: 3

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: `SKILL.md` is expected to land in the 22.0-23.5 KB range (28,716 B less about
6.4-7.0 KB net across Phases 1-3), yielding a new `ceiling_bytes` near 22,500-24,000 B after the
round-up. This is a prediction, not an input: the task reads the real `wc -c` output and derives
the ceiling from that. If the measured file lands outside this range, the measured value still
governs and the derivation entry records the actual figure.

**Files to modify**:

- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - exists today (`measured_bytes` 28716, `ceiling_bytes` 31500); `measured_bytes`/`measured_at` refreshed, `ceiling_bytes` lowered to the measured size rounded up to the next 500 B, one dated derivation entry appended
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`

**Verification**:

- `bash .claude/scripts/verify-deploy.sh --only-gate 20 "$(pwd)"`, read PER-CHECK rather than by
  exit code: the `skills/skill-orchestrate/SKILL.md` per-file ceiling check PASSES at the lowered
  ceiling, the `commands/orchestrate.md` per-file check PASSES, and the eager-load-total check is
  BASELINE-UNCHANGED at 75,642 B against the recorded 75,600 B baseline. That one check is not
  green at the starting commit and is not this plan's to fix — an absolute "gate 20 exits 0" is not
  asserted.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,9,13 "$(pwd)"`: PASS, 6 checks, 0 failures
  — ABSOLUTE, because all four were green at the starting commit and the redeploy has now landed.
  This is the discharge point for the drift-gate deferrals Phases 1-3 stated.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --override-batch-gate-deferral`,
  exit status checked: no NEW failures relative to the recorded baseline of 251 passed / 4 failed
  (1 expected, 3 NEW) / 1 skipped / 256 total. The three named NEW baseline failures
  (`test-lint-unit-integration-boundary.sh`, `test-run-all-selection.sh`,
  `test-verify-deploy-context-budget.sh`) stay at their recorded failing-assertion counts (1, 4 and
  2 respectively); a fourth NEW failing suite, or a higher count in any of the three, is this
  plan's regression.
- `bash .claude/scripts/orchestrate-cycle-plan.sh --dry-run` completes and `git status --porcelain`
  shows no mutation attributable to it.
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check
  (`bash .claude/scripts/verify-touched.sh agent-system/extensions/core/context/config/orchestrator-context-budget.json`,
  legitimate here because the redeploy has landed, so the deployed mirror it resolves against is
  current) plus the gate selections above; the COMPLETE gate set is explicitly DEFERRED to the
  orchestration close (the once-per-invocation batch-gate stage), never forgiven. Under a
  standalone, non-orchestrated run with no Move 4 to defer to, run
  `bash .claude/scripts/verify-deploy.sh "$(pwd)"` directly instead.

---

## Reasoned Exclusions

- **Extraction (D), Move 1 flag splicing, is not done.** The block (lines 69-96, 1,577 B; the
  per-flag `$( [ -n ... ] && echo --flag ... )` idiom is roughly 0.7-0.9 KB of that) is the only
  site of its own idiom in the file, so collapsing it into a flags file removes no duplication — it
  relocates roughly 0.7 KB of prose while adding a `--flags-file` parameter to
  `orchestrate-cycle-plan.sh` (310,398 B, the busiest script in the extension), its own
  argument-parsing branch, its own usage-string update, and its own fixture coverage. The task
  description's own phrasing ("research decides whether ... drop this part if it is not [worth
  it]") anticipates this outcome.
- **`docs/reference/utility-scripts-inventory.md` is not edited.** That document's scope, fixed by
  its own definition in the agent-system configuration, is scripts invoked OUTSIDE the normal
  research/plan/implement/postflight lifecycle. `orchestrate-conclusion-finalize.sh` is a lifecycle
  script, so the convention routes it to `manifest.json`'s `provides.scripts` instead, which Phase 3
  does. The task description asks for registration "as the conventions require"; this is what they
  require.
- **`index-entries.json` is not edited.** It carries no entry for any `docs/**` file, for
  `context/config/**`, or for any skill body, and a grep across the live file found zero script
  entries — it does not catalog scripts at all. None of this plan's files has an entry there, so no
  `line_count` coupling exists to reconcile.
- **`.opencode/skills/skill-orchestrate/SKILL.md` receives no mirrored change.** It is a
  structurally diverged 10-state Stage-based design with no Four-Move Loop and no
  `pending_stall_reprompt`/watchdog/`stall_ledger` mechanism at all; mirroring an extraction into a
  file that never received the mechanism being extracted would be meaningless. Phase 4 records the
  conclusion explicitly rather than leaving it unanswered.
- **One real single-task `/orchestrate` run through Move 5 is deferred to the operator.** The task
  description asks for it, and it is the right final check — but an implementation agent dispatched
  BY `/orchestrate` cannot invoke `/orchestrate`: a nested invocation would mint a second session
  against the same `specs/state.json` and the same in-flight session registry this dispatch already
  holds. Phase 4 performs every check an agent CAN run (the read-only dry-run against the
  regenerated tree, the drift gates, the full source-store suite, gate 20's per-file checks). The
  live end-to-end run is named in Testing & Validation as an operator-run post-landing step and
  reported as such in the summary, not silently dropped.

## Testing & Validation

- [ ] Each extraction's characterization assertions were written and observed passing BEFORE its
      move, and pass unchanged after it.
- [ ] `test-stall-reprompt-wiring.sh` at 24 or more passed / 0 failed, with its jq extraction
      re-pointed and an empty-extraction guard added.
- [ ] `test-orchestrate-dispatch-watchdog.sh` at 17 or more passed / 0 failed, both hand-transcribed
      shapes re-pointed, orphan-detection assertions unchanged.
- [ ] `test-orchestrate-conclusion-finalize.sh` green, with each `exit_status` branch independently
      exercised.
- [ ] Full source-store suite: no NEW failures against the recorded baseline (251 passed / 4 failed
      (1 expected, 3 NEW) / 1 skipped / 256 total at `08c730f9f`), exit status checked.
- [ ] Gates 3, 5, 9, 13 absolute PASS after the redeploy; gates 27, 29, 30, 33 absolute PASS.
- [ ] Gate 20 read per-check: both per-file ceilings PASS at the lowered ceiling; the eager-load
      total held baseline-unchanged at 75,642 / 75,600.
- [ ] `sync-manifest-scripts.sh --check` clean.
- [ ] `lint-postflight-boundary.sh` clean on the source-store SKILL.md at every pre-redeploy phase,
      and on the deployed corpus at Phase 4.
- [ ] `orchestrate-cycle-plan.sh --dry-run` completes against the regenerated tree and mutates
      nothing.
- [ ] No file under `agent-system/**` carries a task-number reference or record-versioning phrasing.
- [ ] **Operator-run, post-landing**: one real single-task `/orchestrate N` completes through
      Move 5. See Reasoned Exclusions for why an agent cannot discharge this one.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-conclusion-finalize.sh` (new)
- `agent-system/extensions/core/scripts/tests/test-orchestrate-conclusion-finalize.sh` (new)
- Modified: `scripts/orchestrate-cycle-postflight.sh`, `scripts/orchestrate-dispatch-watchdog.sh`,
  `skills/skill-orchestrate/SKILL.md`, `scripts/tests/test-stall-reprompt-wiring.sh`,
  `scripts/tests/test-orchestrate-cycle-postflight.sh`,
  `scripts/tests/test-orchestrate-dispatch-watchdog.sh`,
  `scripts/tests/suite-classification.data`, `manifest.json`,
  `docs/architecture/orchestrate-state-machine.md`,
  `docs/architecture/orchestrate-cycle-postflight.md`,
  `context/config/orchestrator-context-budget.json` (all under
  `agent-system/extensions/core/`)
- A regenerated `.claude/**` deploy tree (disposable, gitignored, never hand-authored)
- `specs/796_extract_skill_orchestrate_bookkeeping_to_scripts/summaries/01_*-summary.md`, carrying
  the required No-Content-Lost Audit table (one row per moved block, with its new home and covering
  test), the `.opencode` conclusion, and the deferred operator-run check

## Rollback/Contingency

Each phase commits per green sub-step, so the unit of rollback is one commit and the preceding
commit is always green. If an extraction cannot be made behavior-preserving, revert that phase's
commits and leave the inline bash in place: a phase reverted this way costs the saving, not
correctness, and the later phases are independent of its byte reduction (Phase 4 measures whatever
file it finds). If uncommitted work must be discarded to reach a clean state, take a snapshot
first per `context/contracts/recovery.md`'s rollback rung — including its out-of-scope override
flag for the deliberate whole-tree case — and never a bare precautionary
`git-snapshot.sh` as a routine start-of-phase step.

Two specific contingencies:

- **Ceiling cannot be met.** If the measured post-move file does not come in under the ceiling the
  rounding convention yields, the escape valve is the convention itself: record the real measured
  size, set the ceiling to that value rounded up to the next 500 B, and say so in the derivation
  entry. Never assert a landing figure the measurement contradicts, and never lower the ceiling
  below the measured file.
- **Redeploy fails.** `.claude/**` is disposable and regenerable; re-run `deploy-headless.sh` after
  fixing the source-store cause. Never hand-author under `.claude/**` to make a gate pass.
