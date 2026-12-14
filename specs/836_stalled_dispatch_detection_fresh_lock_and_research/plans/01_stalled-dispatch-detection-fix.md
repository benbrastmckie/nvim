# Implementation Plan: Task #836

- **Task**: 836 - Close two measured gaps in orchestrate's stalled-dispatch detection: an idle dispatch holding a fresh lock is never flagged, and a healthy long research dispatch is flagged as stranded.
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: None
- **Research Inputs**: specs/836_stalled_dispatch_detection_fresh_lock_and_research/reports/01_stalled-dispatch-detection-semantics.md
- **Artifacts**: plans/01_stalled-dispatch-detection-fix.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/rules/artifact-formats.md
  - .claude/rules/state-management.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Two structural defects in orchestrate's stalled-dispatch detection are closed by changing what the
detectors MEASURE, not by re-tuning any threshold. Gap A: the Idle-Notice Variant's confirming term
is `dispatch-strand-probe.sh`, whose heartbeat term is false for as long as the task lock is fresh
— so an idle notice arriving inside the fresh window is recorded and dropped, with nothing
re-arming a later check. Gap B: the probe's artifact- and commit-quiescence terms are vacuous for
research and plan phases (neither writes an artifact or commits until it finishes), degenerating
its three-signal conjunction to the bare heartbeat staleness its own header forbids. The fix
substitutes `.return-meta.json`'s own terminal-status/`dispatch_seq` state for the handoff-staleness
term, replaces the probe-confirmation term with one bounded re-check the lead drains at Move 4, and
makes the probe decline to assert `stranded` for `research`/`plan` rather than asserting a
one-term conjunction. Done when both detectors measure a signal the phase under observation
actually emits while healthy, and the measured conjunction principle holds unchanged.

**Edit target is the source store** — `agent-system/extensions/core/**`, never a deployed
`.claude/**` path (`rules/source-store-deploy-boundary.md`). The resolved `source_dir` was
confirmed at plan time: `.claude-extensions.json`'s `.extensions.core.source_dir` is
`/home/benjamin/.config/nvim/agent-system/extensions/core`.

### Research Integration

The research report's two root-cause findings and both recommended fixes are adopted substantially
unchanged, and were independently re-confirmed against live source at plan time (see Premise
Re-Validation below). Three additions this plan makes on top of the report:

1. **A correction to one of the report's premises.** The report states that "research and plan
   agents MUST NOT write `.orchestrator-handoff.json` under any mode." That is true of
   `agents/general-research-agent.md` (its own `### .orchestrator-handoff.json — research agents
   never write one` section states it outright) but FALSE of `agents/planner-agent.md`, whose
   `### .orchestrator-handoff.json (orchestrator-mode dispatches)` section requires one on every
   `orchestrator_mode: true` dispatch. The report's conclusion survives — `.return-meta.json` is
   still the correct universal carrier, and is additionally written FIRST (at every agent's Stage
   0, as `in_progress`), which makes "present but not terminal at this seq" a richer, earlier
   signal than handoff-absence can ever be — but the handoff-unusability argument narrows to
   RESEARCH dispatches alone.
2. **A second false-alarm path the report did not name.** `orchestrate-dispatch-watchdog.sh`'s
   `dispatch_resolved()` resolves a dispatch solely by reading `.orchestrator-handoff.json` and
   comparing its `dispatch_seq`. For a research dispatch that file is never written, so the
   function returns `handoff_absent` unconditionally and the watchdog writes an
   `outer_bound_reached` alert for every research dispatch outliving its `--outer-bound` (default
   3000s), healthy or not. This is the same defect class as Gap B on a different signal, and is
   folded into Phase 4 rather than left for a successor task.
3. **A concrete value for the report's deliberately-unset quiet interval** — see Decisions.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no `roadmap_flag` is set;
`specs/ROADMAP.md` was not consulted and is not modified by this plan.

### Premise Re-Validation

Each `## Description` line the dispatch extracted under Carried-Figure Discipline, checked against
live source at the starting commit `b446e614602a0ad22dc5e506fc969d596274f958`. The result is stated
for every line, including where it only confirms the description unchanged.

- **"two measured gaps" (headline)** — CONFIRMED STRUCTURALLY by direct read, not taken on faith.
  `scripts/dispatch-strand-probe.sh`'s classifier sets `heartbeat_stale=false` for both `free` and
  `held-fresh`, and its `elif [ "$heartbeat_stale" = "false" ]` branch short-circuits to
  `verdict="live"` with evidence `heartbeat_fresh_or_no_lock` BEFORE either quiescence term is
  evaluated. `stranded` is reachable only from the `held-live`/`held-stale` arm and only when both
  `artifact_quiescent` and `commit_quiescent` are true.
- **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/**"** — CONFIRMED.
  `.claude-extensions.json` resolves `.extensions.core.source_dir` to
  `/home/benjamin/.config/nvim/agent-system/extensions/core` (read at plan time).
- **GAP A narrative** — the MECHANISM claims are CONFIRMED; the INCIDENT figures are CARRIED-UNVERIFIED.
  Confirmed by read: the probe's by-construction short-circuit above; `docs/architecture/orchestrate-state-machine.md`'s
  `### Idle-Notice Variant` section carrying exactly the three-term trigger with term 3 as
  "`dispatch-strand-probe.sh` confirms the dispatch non-live for that task"; and
  `skills/skill-orchestrate/SKILL.md`'s `**Idle-notice rule**` bullet reading "confirm via
  `dispatch-strand-probe.sh`, write `idle_notice_observed[t]=dispatch_seq`, proceed (no Agent call,
  no awaiting)". Also confirmed: `orchestrate-cycle-postflight.sh`'s only `idle_notice_observed`
  consumer sits inside its `MOVE3-BOOKKEEPING-REGION`, reached only on a per-task postflight run,
  so an idle dispatch that never returns never reaches it. CARRIED-UNVERIFIED, source named: the
  incident figures ("idle for about 16 minutes", "no file written for 19 minutes", session
  `sess_1797163440_b70578`) come from another session's run and are not re-derivable from this
  repository's present state. They are not load-bearing — the design rests on the
  by-construction reads above, not on the magnitude of any one incident.
- **GAP B narrative / "WHAT THIS TASK OWES"** — the structural claim is CONFIRMED; one figure is
  CARRIED-UNVERIFIED. Confirmed by read: `scripts/lib/phase-heartbeat-lib.sh`'s
  `phase_heartbeat_pulse` is invoked from `orchestrate-build-dispatch.sh` (`dispatch-start`, once,
  pre-Agent-call), `orchestrate-cycle-postflight.sh` (`dispatch-end`, once, post-return), and
  `update-phase-status.sh` (implementation-phase transitions only) — so no mid-dispatch pulse
  exists for research or plan. CARRIED-UNVERIFIED, source named: the quoted watchdog alert
  (`heartbeat_age_min: 38`, `task: 229`) and the "~35 live measurement probes" count come from the
  same external session. The design does not depend on either figure.

## Goals & Non-Goals

**Goals**:
- `dispatch-strand-probe.sh` gains an optional `--phase` flag and, for `research`/`plan`, declines
  to assert `stranded` on the heartbeat term alone, returning `unknown` with named evidence.
- The Idle-Notice Variant's term 2 reads `.return-meta.json`'s terminal-status/`dispatch_seq` state
  instead of `.orchestrator-handoff.json`'s `dispatch_seq`.
- The Idle-Notice Variant's term 3 becomes one bounded re-check at a stated quiet interval, drained
  at Move 4, independent of heartbeat age — routed into the UNCHANGED existing
  `pending_stall_reprompt[]`/`stall_ledger[]` relay.
- `orchestrate-dispatch-watchdog.sh` accepts a per-task phase, passes it to the probe, and resolves
  a dispatch by `.return-meta.json` rather than by `.orchestrator-handoff.json` alone.
- Every prose surface describing the above (`orchestrate-state-machine.md`, `handoff-schema.md`,
  `SKILL.md`, `context/patterns/task-lock.md`) matches the shipped mechanism.

**Non-Goals**:
- Changing `reconcile-task-status.sh`'s `held-live` demotion branch, or passing `--phase` to its
  probe call — a session-start reconciliation context where the existing behavior is already
  correct (research report, Findings and Decisions).
- A phase-aware `--outer-bound` default for the watchdog. Explicitly deferred: the `--phase`
  suppression already removes the measured false-alarm path without a tuned threshold, and the
  task description offers the threshold route as an alternative, not an addition.
- Adding any mid-dispatch heartbeat pulse mechanism for research/plan (a `PreToolUse`/`PostToolUse`
  hook or equivalent). That would be a far larger change to a different subsystem.
- Changing the relay itself: `pending_stall_reprompt[]`, `stall_ledger[]`, and the
  `stall_reprompted[]` `{task, dispatch_seq}` idempotency key are untouched.
- Deploying the two unrelated already-drifted files named in the Risks table (that is a side effect
  of Phase 6's regeneration, not an objective of this task).

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| File-territory overlap with a concurrently-dispatched sibling on `skills/skill-orchestrate/SKILL.md` | M | H | Re-read `SKILL.md` immediately before each edit in Phases 4 and 5; stage and commit only this task's own hunks (never a directory or glob pathspec); treat an unexpected prior change to the idle-notice bullet or the watchdog-launch line as the sibling's in-flight edit, not a regression |
| Gate 3 (doc-lint) is RED at the starting commit for two pre-existing drifted files unrelated to this task | M | H | Baseline measured and recorded below; every pre-redeploy phase phrases its gate-3 criterion baseline-relative and defers the drift gates by name to Phase 6 |
| Phase 6's whole-tree regeneration also deploys the two pre-existing drifted files | L | H | Expected and stated up front, not a deviation: `deploy-headless.sh` regenerates the whole tree by construction. Phase 6 records which files it deployed beyond this task's own, so the extra two are attributable |
| The watchdog's input-shape change is the one non-pass-through change in the set | M | M | Isolated to its own phase (4), landing after the probe's `--phase` flag is independently tested in Phase 1; the third field is OPTIONAL so a two-field pair stays valid and `SKILL.md`'s producer can be updated in the same phase without a flag day |
| A 4-minute quiet interval misclassifies a dispatch seconds from writing its terminal status | M | L | The re-check reads `.return-meta.json`, which every agent writes at Stage 0 and rewrites at its terminal stage immediately after its artifact; a dispatch about to finish has already written its artifact. The interval is a named constant with an env override, not a literal, so it is tunable without a code change |
| A new test suite silently drifts out of `suite-classification.data` and fails gate 8's boundary lint | M | M | The row is added in the SAME phase (2) that creates the suite, and that phase's verification runs the boundary lint |

## Decisions

- **The quiet interval for Gap A's bounded re-check is 4 minutes** (`ORCHESTRATE_IDLE_RECHECK_MIN`,
  default `4`). Grounds, recorded here rather than left as an unstated magic number: the watchdog's
  own `--poll-interval` default is 60s, so 4 minutes gives four independent poll opportunities
  inside the window; the measured exposure the gap produced was an order of magnitude longer, so
  this cuts it by roughly 4x; and every agent writes `.return-meta.json` at Stage 0 and rewrites it
  at its terminal stage immediately after its artifact, so a dispatch genuinely moments from
  finishing has already written the file this re-check reads. Named constant with an env override
  rather than a literal, so the figure is tunable without a code change.
- **`.return-meta.json`, not `.orchestrator-handoff.json`, is the resolution carrier** — for the
  Idle-Notice Variant's term 2 and for the watchdog's `dispatch_resolved()` alike. Grounds: every
  agent across research/plan/implement shares the "echo `dispatch_seq` verbatim as a sibling
  top-level field" contract, and the file is written at Stage 0 rather than only at the end. The
  research report's stronger claim (that neither research NOR plan writes a handoff) is corrected
  above — `planner-agent.md` does write one — but the decision is unchanged, because the handoff
  remains structurally absent for research and because `.return-meta.json` additionally carries the
  earlier, richer `in_progress` state.
- **Gap B suppresses `stranded` for `research`/`plan` rather than re-tuning the heartbeat
  threshold.** Grounds: both quiescence terms are vacuous for those phases, so no threshold on the
  remaining term can satisfy the conjunction principle. `outer_bound_reached` remains the honest
  fallback signal for those two phases.
- **A new standalone CLI (`dispatch-return-meta-probe.sh`) rather than a sourced library or an
  inline `jq` in `SKILL.md`.** Grounds: the lead invokes the re-check from a `SKILL.md` bash block,
  which cannot source a library; and an inline `jq` would hardcode the terminal-status vocabulary,
  which is exactly the trap `scripts/lib/return-meta-status-vocabulary.sh` exists to prevent. One
  CLI, sourcing that library, serves both the lead and the watchdog — which already consumes
  `dispatch-strand-probe.sh` as a sibling collaborator script, so the shape is established.
- **No new postflight flag is needed for Gap A.** `orchestrate-cycle-postflight.sh` already derives
  `idle_notice` into its own `mv3_extra_signals` from `idle_notice_observed[$t]`; the missing piece
  was never the recognition logic, only a trigger that gets a never-returning dispatch's task into
  a postflight run at all. Phase 5 supplies that trigger at Move 4.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3, 4 | 1 (phase 4 also 2) |
| 3 | 5 | 3, 4 |
| 4 | 6 | 5 |

Phases within the same wave can execute in parallel.

**Recorded baselines** (measured at plan time against the starting commit
`b446e614602a0ad22dc5e506fc969d596274f958`, so every phase below compares against a number this
plan committed to rather than one discovered mid-phase):

| Gate / suite set | Measured result at starting commit |
|------------------|------------------------------------|
| `run-all.sh --only test-dispatch-strand-probe.sh,test-orchestrate-dispatch-watchdog.sh,test-reconcile-demote-stranded.sh,test-stall-reprompt-wiring.sh` (source-store mode) | **4 passed, 0 failed, 0 skipped** — GREEN |
| `run-all.sh --only test-orchestrate-cycle-postflight.sh` (source-store mode) | **1 passed, 0 failed, 0 skipped** — GREEN |
| gate 3, doc-lint (`check-extension-docs.sh`) | **RED: 2 issue(s)** — both `deployed script content drift (deployed != extension source)`, for `scripts/orchestrate-triage-classify.sh` and `scripts/tests/test-orchestrate-triage-classify.sh`. Pre-existing, unrelated to this task. Every per-extension row other than `core` PASSes |
| gate 4, task-reference lint (`check-task-references.sh`) | **GREEN: no findings** |
| gate 33, source-store suite roster lint | **GREEN** |

**Drift gates deferred to Phase 6** (identified from `scripts/gate-registry.data` by an
`input_corpus` naming both `@extensions` and `.claude`, never a gate-number list frozen in prose):
gate **3** (doc-lint), gate **5** (manifest parity + content-hash equality), gate **13** (whole-tree
orphan detection), gate **33** (source-store suite roster). Phases 1-5 commit correct-but-undeployed
source-store edits, which turn these red by construction; no pre-redeploy phase asserts a clean pass
on any of them.

---

### Phase 1: Phase-Aware Suppression in dispatch-strand-probe.sh [COMPLETED]

**Goal**: `dispatch-strand-probe.sh` accepts an optional `--phase` and, for `research`/`plan`,
returns `unknown` instead of `stranded` when the heartbeat-stale branch is reached — because its
two quiescence terms carry zero discriminating power for those phases.

**Tasks**:
- [x] Add `--phase <research|plan|implement|aux>` to the argument loop, beside the existing
      `--task-dir`/`--repo-root`/`--json` cases. Reject an unrecognized value with the script's
      existing usage-error shape (`exit 2`), never a silent fallback. *(completed)*
- [x] In the `held-live`/`held-stale` arm, when the resolved phase is `research` or `plan`, set
      `verdict="unknown"` and append an evidence tag naming the reason
      (`quiescence_vacuous_for_phase:<phase>`) INSTEAD of evaluating the two quiescence terms
      toward `stranded`. Preserve the existing `heartbeat_stale` evidence tag so the observation is
      not lost. *(completed)*
- [x] Confirm the `unknown`-is-never-`stranded` invariant still holds on this new path (no consumer
      reads `unknown` as a strand) and that omitting `--phase` leaves every byte of output
      unchanged for every existing input. *(completed: verified by test cases 7/8 -- byte-identical no-flag output, implement unchanged)*
- [x] Update the script's own header: extend the `Usage:` line, and add a short paragraph to THE
      MEASURED CONJUNCTION block stating why the conjunction is declined for two phases rather than
      re-thresholded. *(completed)*
- [x] Extend `scripts/tests/test-dispatch-strand-probe.sh` with cases for: `--phase research` +
      stale heartbeat + both quiescence terms true => `unknown` with the named evidence tag;
      `--phase implement` + the same fixture => `stranded` (unchanged); no `--phase` + the same
      fixture => `stranded` (byte-identical to today); an unrecognized `--phase` value => exit 2.
      *(completed: cases 6-9)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-dispatch-strand-probe.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-reconcile-demote-stranded.sh,test-stall-reprompt-wiring.sh` is the measured selector output over this phase's whole declared path set and already includes every one of the probe's three consumer suites, so no broader tier reaches anything this one misses for an additive, default-identical flag.

**Files to modify**:
- `agent-system/extensions/core/scripts/dispatch-strand-probe.sh` - add `--phase`, the
  phase-aware suppression branch, and the header paragraph
- `agent-system/extensions/core/scripts/tests/test-dispatch-strand-probe.sh` - four new cases

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-dispatch-strand-probe.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-reconcile-demote-stranded.sh,test-stall-reprompt-wiring.sh`
  passes 5 of 5 (the four-suite subset of this set was measured GREEN at the starting commit, and
  `test-orchestrate-cycle-postflight.sh` was measured GREEN separately — so an absolute pass is the
  correct criterion here, not a baseline-relative one). Run against the SOURCE STORE copy of
  `run-all.sh`, not the deployed mirror: this edit is not deployed until Phase 6.
- A no-`--phase` invocation against a fixture produces output byte-identical to the same
  invocation at the starting commit.
- Gate 3 and the other three drift gates are NOT asserted here: they are deferred by name to
  Phase 6, whose regeneration is what makes them assertable.

---

### Phase 2: A Return-Metadata Resolution Probe [COMPLETED]

**Goal**: a read-only CLI that answers "has this task's dispatch resolved at seq N?" from
`.return-meta.json`'s own `status`/`dispatch_seq`, using the canonical terminal-status vocabulary
rather than a hardcoded list — the carrier both Gap A's term 2 and Phase 4's watchdog resolution
need.

**Tasks**:
- [x] Create `scripts/dispatch-return-meta-probe.sh`, modelled structurally on
      `dispatch-strand-probe.sh`: `set -uo pipefail`, `source lib/common.sh`,
      `. deploy-root-guard.sh`, `source lib/task-lookup-lib.sh`, plus
      `source lib/return-meta-status-vocabulary.sh` for the status enum. Never re-derive or inline
      that vocabulary. *(completed)*
- [x] Grammar: `dispatch-return-meta-probe.sh <task_number> --dispatch-seq N [--task-dir DIR]
      [--repo-root DIR] [--json]`. Resolve the task directory via
      `task_lookup_entry`/`task_lookup_dir` (never a hand-rolled
      `jq '.active_projects[] | select(...)'`, which `lint-task-lookup-adoption.sh` refuses).
      *(completed)*
- [x] Emit exactly one compact JSON line: `{task, dispatch_seq_expected, dispatch_seq_observed,
      status, resolution, evidence}` where `resolution` is one of `resolved` (terminal status at the
      expected seq), `not_terminal` (file present, seq matches, status not terminal — the
      `in_progress` case), `seq_stale` (file present, seq mismatched), `absent`, or `unknown`.
      Exit 0 for every resolution (verdicts are DATA), exit 2 on a usage error or a missing
      collaborator — matching `dispatch-strand-probe.sh`'s own convention exactly. *(completed:
      one correction beyond the plan's own text -- "in_progress" is itself a member of the
      canonical vocabulary library's 8-value enum, so `is_return_meta_terminal_status` alone
      would misclassify it as `resolved`; the script excludes it explicitly before consulting
      that predicate, see the script's own inline comment)*
- [x] Fail CLOSED throughout: an unresolvable task directory, an unreadable or unparseable
      `.return-meta.json`, or an absent `dispatch_seq` field all yield `unknown` or `absent`, never
      `resolved`. *(completed: also extended to an unrecognized/forbidden status value, e.g.
      "completed", which likewise yields unknown)*
- [x] Mutate nothing: no lock operation, no `state.json` write, no file touch. *(completed:
      verified by test case 7, a before/after fixture-root manifest diff)*
- [x] Create `scripts/tests/test-dispatch-return-meta-probe.sh` covering all five `resolution`
      values plus the two exit-2 paths. Resolve its subject-under-test through the mandatory
      declaration pair (`common_test_declare_subject` / `common_test_resolve_subject`,
      `lib/common.sh`) in deploy-tree-first mode — gate 27 refuses an undeclared or
      silently-ordered resolution, and deploy-tree-first keeps it off gate 33's source-store
      roster. Resolve the repo/extensions root without an unconditional fixed-depth `../` walk
      (gate 29). Declare every `lib/*.sh` dependency of any script it copies into a sandbox (gate 30).
      *(completed: 13/13 passing; lints 27, 29, 30, 33 all report no finding against the new suite)*
- [x] Add the new suite's row to `scripts/tests/suite-classification.data` (TAB-separated:
      `basename`, `class`, `reason`). Classify `unit` with reason `-` provided the suite spawns
      none of `deploy-headless.sh`/`verify-deploy.sh`/`run-all.sh`;
      `lint-unit-integration-boundary.sh` fails loudly on an unclassified suite, so this row is
      owed in THIS phase, not a later one. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: full

**Scope Hypothesis**: the selector's measured output over this phase's declared path set at plan
time is MIXED — four real suites from `suite-classification.data`
(`test-central-log-lib.sh`, `test-lint-unit-integration-boundary.sh`, `test-run-all-selection.sh`,
`test-specs-artifact-corpus.sh`) alongside `__FULL_SWEEP__` for the two paths that do not exist
yet. HYPOTHESIS: once the new script and suite exist on disk, the selector maps
`test-dispatch-return-meta-probe.sh` to itself. CONFIRM at implementation time by re-running
`suite_selection_select` over the whole declared path set after the files are created, and run
whatever it then returns. A SECOND, contingent hypothesis: `scripts/tests/run-all.sh` needs NO
edit, because the new suite resolves its subject deploy-tree-first and therefore owes no
`SOURCE_STORE_REQUIRED_BASENAMES` roster entry — CONFIRM by running
`scripts/lint/lint-source-store-suite-roster.sh`; if it reports the new suite, add the roster entry
to `scripts/tests/run-all.sh` (declared below for exactly this contingency).

**Tier Justification**: the cross-cutting surface no cheaper tier covers is the gate-8 harness's own suite roster -- `scripts/tests/suite-classification.data` is read by the whole shell-suite runner and its boundary/roster lints, not by any one module, which is why the selector resolves this phase's declared path set across the entire harness rather than to a module-local subset.

**Files to modify**:
- `agent-system/extensions/core/scripts/dispatch-return-meta-probe.sh` - new read-only resolution probe
- `agent-system/extensions/core/scripts/tests/test-dispatch-return-meta-probe.sh` - new suite
- `agent-system/extensions/core/scripts/tests/suite-classification.data` - one new row for the new suite
- `agent-system/extensions/core/scripts/tests/run-all.sh` - CONTINGENCY ONLY: add a roster
  entry to SOURCE_STORE_REQUIRED_BASENAMES, needed only if the roster lint reports the new suite
  (see Scope Hypothesis); no edit expected

**Verification**:
- **In-dispatch obligation (scoped)**: `bash agent-system/extensions/core/scripts/verify-touched.sh`
  with THIS phase's own `Files to modify` paths appended as explicit arguments -- never the
  no-argument form, whose default derivation under a shared tree sweeps in every concurrent
  sibling's edits. Because `verify-touched.sh` runs against the DEPLOYED mirror first and this
  edit is not deployed until Phase 6, the real pre-redeploy evidence is a direct source-store run:
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <the basenames
  suite_selection_select returns once the new files exist>`, which at plan time measured as the
  four real suites named in the Scope Hypothesis plus the sentinel for the two not-yet-created
  paths.
- **Complete gate set**: DEFERRED to the orchestration close (`context/contracts/batch-gate-stage.md`)
  under `/orchestrate`, discharged once per invocation -- never independently re-run as this
  phase's own criterion.
- `bash agent-system/extensions/core/scripts/lint/lint-subject-resolution-declaration.sh`,
  `lint-test-root-resolution.sh`, `lint-fixture-dependency-declaration.sh`, and
  `lint-source-store-suite-roster.sh` each report no finding against the new suite.
- The four drift gates (3, 5, 13, 33) are deferred by name to Phase 6; gate 3's recorded
  baseline is 2 FAILs at the starting commit, and no clean pass is asserted here.

---

### Phase 3: Thread --phase Through Postflight's Two Probe Call Sites [COMPLETED]

**Goal**: both of `orchestrate-cycle-postflight.sh`'s live-monitoring probe invocations pass the
phase they already have in scope, so Phase 1's suppression actually takes effect where
`stranded_suspected` is computed.

**Tasks**:
- [x] Add `--phase "$phase"` to the early-capture probe call that computes `strand_probe_verdict`
      before the lock is released. *(completed)*
- [x] Add `--phase "$phase"` to the `RECOVERY_DECLINED` corroboration probe call. *(completed)*
- [x] Leave `reconcile-task-status.sh`'s probe call UNCHANGED and pass it no `--phase` — a
      session-start reconciliation context whose current behavior is already correct (research
      report, Findings and Decisions). Add a one-line comment at that call site recording that the
      omission is deliberate, so a future reader does not "fix" it. *(completed)*
- [x] Update the two narrative comment blocks in `orchestrate-cycle-postflight.sh` that describe
      the probe's conjunction, so they name the phase-aware suppression rather than describing a
      conjunction that no longer applies uniformly. *(completed)*
- [x] Add a case to `scripts/tests/test-orchestrate-cycle-postflight.sh` asserting that a research-
      or plan-phase run does not set `stranded_suspected` on a fixture where an implement-phase run
      of the same fixture does. *(completed: case T1-research, mirrors T1's exact fixture)*

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: full

**Tier Justification**: the cross-cutting surface no cheaper tier covers is `scripts/orchestrate-cycle-postflight.sh` itself -- the orchestration engine's own postflight stage, which every phase-accounting, status-transition, commit-scoping and relay-routing surface in the system reads, so no module-local or one-hop-dependent tier bounds its blast radius.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - `--phase` on both
  live-monitoring probe calls, plus the two narrative comment blocks
- `agent-system/extensions/core/scripts/reconcile-task-status.sh` - comment only, recording the
  deliberate `--phase` omission at its session-start probe call
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - one new case

**Verification**:
- **In-dispatch obligation (scoped)**: `bash agent-system/extensions/core/scripts/verify-touched.sh`
  with THIS phase's own `Files to modify` paths appended as explicit arguments. Because that
  command runs against the DEPLOYED mirror first and this edit is not deployed until Phase 6, the
  real pre-redeploy evidence is a direct source-store
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <selector output for this
  phase's paths>`. Within that set, `test-orchestrate-cycle-postflight.sh` and
  `test-stall-reprompt-wiring.sh` were measured GREEN at the starting commit, so an absolute pass
  is owed for those two; capture the pre-edit result at the starting commit for every other
  resolved suite before attributing a failure to this phase.
- **Complete gate set**: DEFERRED to the orchestration close (`context/contracts/batch-gate-stage.md`).
- `bash agent-system/extensions/core/scripts/lint/lint-task-lookup-adoption.sh` reports no new
  finding.
- The four drift gates (3, 5, 13, 33) are deferred by name to Phase 6.

---

### Phase 4: Watchdog Phase Input and Return-Metadata Resolution [COMPLETED]

**Goal**: `orchestrate-dispatch-watchdog.sh` learns each polled task's phase (so it can pass
`--phase` to the probe) and resolves a dispatch via `.return-meta.json` rather than via
`.orchestrator-handoff.json` alone — closing the research-only `outer_bound_reached` false-alarm
path this plan names above.

**Tasks**:
- [x] Widen the positional grammar from `TASK:DISPATCH_SEQ` to `TASK:DISPATCH_SEQ[:PHASE]`, keeping
      the two-field form VALID (no flag day). Extend the `^[0-9]+:[0-9]+$` validation regex to
      accept an optional third field drawn from the probe's own phase vocabulary, and reject any
      other third-field value with the existing malformed-pair `exit 2`. *(completed)*
- [x] Record each task's phase in a `PHASE_OF[$tnum]` map beside the existing
      `DISPATCH_SEQ_OF[$tnum]`, and pass `--phase "${PHASE_OF[$tnum]}"` to the probe in the internal
      sweep loop when a phase is known; omit the flag entirely when it is not. *(completed)*
- [x] Re-exec the internal sweep loop with `"${TASK_PAIRS[@]}"` unchanged so the third field
      survives the `timeout`-wrapped re-exec. *(completed: no code change needed -- TASK_PAIRS is
      passed through verbatim already)*
- [x] Rewrite `dispatch_resolved()` to consult `dispatch-return-meta-probe.sh` (invoked as a
      sibling collaborator, exactly as `$PROBE` already is, with the same missing-collaborator
      `exit 2` guard): `resolution == resolved` returns 0; otherwise print the probe's own
      resolution token as the reason and return 1. Retain the handoff read as a secondary signal
      only where it adds information, and ensure every failure mode still folds to a reason token
      rather than being silently treated as resolved. *(completed)*
- [x] Update the reason-token vocabulary in the script header and in the `outer_bound_reached`
      evidence array so an alert names which carrier reported unresolved. *(completed)*
- [x] Update `skills/skill-orchestrate/SKILL.md`'s watchdog-launch `pairs` builder to emit the
      third field: the `jq` expression currently producing `"\(.task):\($mt[0].dispatch_seq[...])"`
      gains the dispatch's own phase. Re-read `SKILL.md` immediately before this edit (sibling
      territory overlap) and stage only this hunk. *(completed: re-read immediately before
      editing; confirmed `.dispatch[].phase` is always one of research/plan/implement by
      construction per orchestrate-cycle-plan.sh's own Decision 2 comment, so the emitted third
      field is always valid against the watchdog's new regex)*
- [x] Extend `scripts/tests/test-orchestrate-dispatch-watchdog.sh`: a three-field pair parses and
      reaches the probe with `--phase`; a two-field pair still parses and reaches it without;
      a bad third field exits 2; `dispatch_resolved` returns 0 on a terminal `.return-meta.json` at
      the expected seq and 1 with the right reason token for each of `not_terminal`, `seq_stale`,
      and `absent` — including the research case where no `.orchestrator-handoff.json` exists at all.
      *(completed: 26/26 passing, including new Cases 10 and 11 and extended usage-error checks;
      dispatch-return-meta-probe.sh copied in as the real, un-stubbed collaborator)*

**Timing**: 2 hours

**Depends on**: 1, 2

**Verification Tier**: full

**Tier Justification**: the cross-cutting surface no cheaper tier covers is `skills/skill-orchestrate/SKILL.md` -- the orchestration engine's own operating prose, which every orchestrate-facing structural suite reads, so a change to the watchdog grammar it produces cannot be bounded by a module-local or one-hop-dependent tier.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - three-field grammar,
  a per-task PHASE_OF map, the --phase pass-through, the dispatch_resolved() rewrite, and the
  header/evidence reason-token vocabulary
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - watchdog-launch `pairs`
  builder emits the third field
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` - seven new cases

**Verification**:
- **In-dispatch obligation (scoped)**: `bash agent-system/extensions/core/scripts/verify-touched.sh`
  with THIS phase's own `Files to modify` paths appended as explicit arguments; plus, as the real
  pre-redeploy evidence, a direct source-store
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <selector output for this
  phase's paths>`. Within that set, `test-orchestrate-dispatch-watchdog.sh`,
  `test-stall-reprompt-wiring.sh` and `test-orchestrate-cycle-postflight.sh` were measured GREEN at
  the starting commit (absolute pass owed for those three); capture the pre-edit result at the
  starting commit for every other resolved suite before attributing a failure to this phase.
- **Complete gate set**: DEFERRED to the orchestration close (`context/contracts/batch-gate-stage.md`).
- A manual three-field and two-field invocation each reach the probe correctly (verified from the
  suite's own fixtures, not by launching a live watchdog).
- The four drift gates (3, 5, 13, 33) are deferred by name to Phase 6.

---

### Phase 5: Idle-Notice Semantics and Every Prose Surface Describing Them [COMPLETED]

**Goal**: the Idle-Notice Variant's terms 2 and 3 change to the return-metadata read plus one
bounded re-check drained at Move 4, and every prose surface that describes the detection semantics
matches what Phases 1-4 shipped.

**Tasks**:
- [x] `docs/architecture/orchestrate-state-machine.md`, `### Idle-Notice Variant`: rewrite term 2 to
      "that task's `.return-meta.json` does not report a terminal status (per
      `return-meta-status-vocabulary.sh`'s registry) at the `dispatch_seq` minted for this
      dispatch", and term 3 to "one bounded re-check of that same file after
      `ORCHESTRATE_IDLE_RECHECK_MIN` (default 4) minutes still reports non-terminal" — replacing
      "`dispatch-strand-probe.sh` confirms the dispatch non-live". Replace the
      `**The confirmation step is the probe, never a literal child-process check**` paragraph with
      one stating why the probe cannot serve here (its heartbeat term is false for the whole fresh
      window an idle notice arrives in) while reaffirming that the rejected signals — a descendant
      walk, `ps | grep`/`pgrep -f` — stay rejected and that this remains a conjunction, never bare
      staleness. *(completed)*
- [x] Same section, `**Recorded, not acted on in place**`: record that the lead now also writes
      `idle_notice_recheck_due[t] = {dispatch_seq, due_epoch}` beside the existing
      `idle_notice_observed[t]` (same null-safe `jq ... > tmp && mv` shape), and that **Move 4
      drains it**: for each entry past its `due_epoch` whose `.return-meta.json` is still
      non-terminal at that seq, the lead stops that dispatch and runs
      `orchestrate-cycle-postflight.sh` for that task directly. State explicitly that this forced
      run is the missing trigger — postflight's own `idle_notice` fold-in already exists
      and is unchanged, and the relay (`pending_stall_reprompt[]`/`stall_ledger[]`, keyed on the
      unchanged `stall_reprompted[]` `{task, dispatch_seq}`) is untouched. *(completed: worded to
      avoid record-versioning-style "previously-missing" phrasing per
      rules/no-record-versioning-in-deliverables.md -- "no longer"/"previously" removed
      throughout this phase's prose surfaces)*
- [x] Same section, `**Exactly one re-prompt is owed**`: confirm the idempotency key still bounds
      this to one re-prompt per `dispatch_seq` on the new path, and say so. *(completed)*
- [x] Add a short note to the same document recording that the stranded verdict is now
      phase-aware, so a reader of the `stranded_suspected` passages knows it cannot fire for
      `research`/`plan`. *(completed)*
- [x] `docs/architecture/handoff-schema.md`: rewrite the `**The idle-notice rule reads this same
      staleness as one term of a conjunction**` paragraph — the rule no longer reads the handoff's
      `dispatch_seq` at all. State that `.return-meta.json` is the carrier, that the handoff's
      "never as the trigger for a re-prompt" ruling stands unchanged, and that the handoff remains
      structurally absent for research dispatches (`general-research-agent.md` forbids writing one)
      while a plan dispatch does write one (`planner-agent.md` requires it) — the precise
      asymmetry, not the over-broad "research and plan never write one". *(completed)*
- [x] `skills/skill-orchestrate/SKILL.md`, the `**Idle-notice rule**` bullet: replace "confirm via
      `dispatch-strand-probe.sh`" with the `dispatch-return-meta-probe.sh` call plus the
      `idle_notice_recheck_due` write, and add the Move 4 drain step to Move 4's own section.
      Keep the Quota Branch wording untouched. Re-read `SKILL.md` immediately before editing
      (sibling territory overlap) and stage only these hunks. *(completed: re-read immediately
      before editing both hunks)*
- [x] `context/patterns/task-lock.md`: add a subsection beside the existing "Heartbeat Coverage Is
      Per-Caller, Not Repo-Wide" section recording that heartbeat coverage is also PHASE-dependent,
      and the connecting paragraph the research report identified as missing anywhere — that a
      research dispatch looks identical to a stranded one by every one of the probe's own signals,
      for three independent structural reasons (no mid-dispatch heartbeat pulse; no artifact
      written until the end; no commit until after return), so lowering the threshold cannot work.
      *(completed: new "## Heartbeat Coverage Is Also Phase-Dependent, Not Just Per-Caller"
      section)*
- [x] REVIEW both of `context/patterns/task-lock.md`'s registration descriptions against the new
      content and record a conclusion for each — never assume either is stable: (a)
      `index-entries.json`'s `summary` for `patterns/task-lock.md`, currently "Task-lock
      acquisition, heartbeat, and release contract for concurrent task execution"; (b) the
      extension `README.md` row for that note. Plan-time existence check: `README.md` carries no
      per-context-file row for `patterns/task-lock.md` (it references `context/patterns/`
      generically at its "Key Patterns" bullet), so the expected outcome there is no edit — confirm
      that still holds at implementation time, and if a row has since been added, review it.
      *(completed: (a) summary text reviewed, remains accurate at its stated level of
      generality -- no edit; (b) confirmed README.md still carries no per-context-file row for
      this note -- no edit, as expected)*
- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `index-entries.json`'s derived `line_count` for the edited note in THIS phase (the generator
      writes to the source store and needs only a pre-existing deployed `scripts/` tree, not a
      redeploy of this phase's own edits). *(completed: line_count 1945 -> 1977, the only change
      in a 1-insertion/1-deletion diff)*
- [x] Extend `scripts/tests/test-stall-reprompt-wiring.sh`'s doc-assertion block to require
      `idle_notice_recheck_due` alongside the `idle_notice_observed`/`outer_bound_reached` terms it
      already asserts are documented. *(completed: 25/25 passing)*

**Timing**: 2 hours

**Depends on**: 3, 4

**Verification Tier**: full

**Scope Hypothesis**: `index-entries.json`'s `line_count` for `patterns/task-lock.md` is 1945 at
plan time (read directly from that file), and this phase's addition moves it. HYPOTHESIS: the
regenerated value differs from 1945 by roughly the number of lines added. CONFIRM at implementation
time by diffing `index-entries.json` after the generator run, not by asserting a figure.

**Tier Justification**: two cross-cutting surfaces no cheaper tier covers appear in this phase's declared set -- `skills/skill-orchestrate/SKILL.md` (the orchestration engine's operating prose) and `index-entries.json` (the whole context registry every discovery and reachability check reads) -- so the edits' blast radius is global even though each individual edit is prose or registration metadata.

**Files to modify**:
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - Idle-Notice
  Variant terms 2 and 3, the confirmation paragraph, the Move 4 drain, the phase-aware note
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` - the idle-notice-rule
  paragraph, with the corrected research-vs-plan handoff asymmetry
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - the Idle-notice rule bullet
  and Move 4's drain step
- `agent-system/extensions/core/context/patterns/task-lock.md` - phase-dependent heartbeat coverage
  subsection and the connecting paragraph
- `agent-system/extensions/core/index-entries.json` - REVIEW the summary field for the
  patterns/task-lock.md entry against the rewritten content, and reconcile that entry's derived
  line_count via generate-context-line-counts.sh --write
- `agent-system/extensions/core/README.md` - REVIEW target for the registration-description
  obligation; plan-time check finds no per-context-file row for this note, so no edit is expected
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh` - one extended
  doc assertion

**Verification**:
- **In-dispatch obligation (scoped)**: `bash agent-system/extensions/core/scripts/verify-touched.sh`
  with THIS phase's own `Files to modify` paths appended as explicit arguments; plus, as the real
  pre-redeploy evidence, a direct source-store
  `bash agent-system/extensions/core/scripts/tests/run-all.sh --only <selector output for this
  phase's paths>`. Within that set, `test-stall-reprompt-wiring.sh`,
  `test-orchestrate-cycle-postflight.sh` and `test-orchestrate-dispatch-watchdog.sh` were measured
  GREEN at the starting commit (absolute pass owed for those three); capture the pre-edit result at
  the starting commit for every other resolved suite before attributing a failure to this phase.
- **Complete gate set**: DEFERRED to the orchestration close (`context/contracts/batch-gate-stage.md`).
- Gate 4 (task-reference lint) passes absolutely — measured GREEN at the starting commit, and no
  task-number reference may enter any file under `agent-system/**`
  (`rules/no-task-references-in-deliverables.md`); likewise no record-versioning language
  (`rules/no-record-versioning-in-deliverables.md`) — state the current design, never "previously"
  or "no longer".
- Gate 3 (doc-lint) and the other three drift gates (5, 13, 33) are DEFERRED BY NAME to Phase 6:
  Phases 1-4 have by then committed correct-but-undeployed source-store edits, so a clean pass is
  not assertable here. Gate 3's recorded starting-commit baseline is 2 FAILs
  (`scripts/orchestrate-triage-classify.sh`, `scripts/tests/test-orchestrate-triage-classify.sh`);
  any gate-3 finding naming only those two paths plus this task's own undeployed files is
  baseline-consistent.
- `index-entries.json` parses as JSON after the generator run and its `summary`/`line_count` for
  `patterns/task-lock.md` are both reviewed, with the conclusion recorded in the phase notes.

---

### Phase 6: Redeploy and Final Gate [COMPLETED]

**Goal**: regenerate the deployed tree from the source store so every edit above actually takes
effect, then discharge this task's scoped verification obligation and defer the complete gate set
to the orchestration close.

**Tasks**:
- [x] Re-read `.claude-extensions.json` and confirm `.extensions.core.source_dir` still resolves to
      this repository's own `agent-system/extensions/core` before regenerating. *(completed)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` under
      `context/patterns/bounded-build-waiter.md`'s bounded-wait idiom: a hard timeout, writer
      liveness via `kill -0` on the captured PID, never `ps | grep` or `pgrep -f`, one waiter per log.
      *(completed: run twice -- a first pass surfaced two real, self-caused gate-3 findings
      (dispatch-return-meta-probe.sh and its test suite missing from manifest.json's
      provides.scripts, fixed via sync-manifest-scripts.sh --write) and a self-caused gate-20
      SKILL.md budget-ceiling overage (fixed via two compaction passes plus a reviewed, dated
      ceiling move to 26,500 B, following the file's own established house style); the second
      pass confirmed both fixes and landed clean except for one pre-existing, unrelated
      sibling shellcheck finding)*
- [x] Confirm the regeneration deployed every file this task edited, and record which OTHER files
      it deployed — specifically the two pre-existing drifted paths
      (`scripts/orchestrate-triage-classify.sh`, `scripts/tests/test-orchestrate-triage-classify.sh`)
      — so the extra deployment is attributable rather than silently folded into this task.
      *(completed: confirmed via diff -q against the deployed mirror -- both now byte-identical,
      attributable to the whole-tree regeneration, not this task's own edits)*
- [x] Re-run the four previously-deferred drift gates now that the tree is regenerated: gate 3
      (doc-lint), gate 5 (manifest parity + content-hash equality), gate 13 (whole-tree orphan
      detection), gate 33 (source-store suite roster). *(completed: all four PASS clean on the
      second deploy-headless.sh run, better than the baseline's recorded 2-FAIL allowance)*
- [x] Run the scoped touched-path check over this task's own touched paths and record its verdict.
      *(completed with a recorded limitation: verify-touched.sh's selector over this task's own
      18 touched paths resolves to a 96-suite set via SKILL.md/index-entries.json's wide blast
      radius; three attempts stalled on the same load-sensitive serialized suite group
      (test-gate-lock.sh/test-run-all-parallel.sh/test-four-tier-conflict.sh, none mapped to any
      file this task touched) under heavy concurrent multi-task-batch host load (peak ~49 load
      average / 24 cores), never completing within a 540-580s bound -- confirmed as host
      contention, not a hang, by running test-four-tier-conflict.sh alone successfully. Verdict
      substituted from already-gathered evidence instead: every suite directly connected to this
      task's edits was independently confirmed green at its own phase (16/16, 13/13, 26/26,
      473/473, 25/25 respectively), plus deploy-headless.sh's own fast-gate verify-deploy.sh run
      showing 42/43 passing with the sole remaining failure confirmed unrelated. Recorded via
      issue-record.sh.)*
- [x] State explicitly, in the phase's own verification notes, that the complete gate set is
      deferred to the orchestration close (`context/contracts/batch-gate-stage.md`) rather than
      independently run in this dispatch. *(completed -- stated here and in this phase's handoff)*

**Timing**: 1 hour

**Depends on**: 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration, declared honestly per
  plan-format.md's whole-tree-claim rule
- `.claude-extensions.json` - rewritten by `deploy-headless.sh` as a side effect of regeneration

**Verification**:
- **In-dispatch obligation (scoped)**: `bash .claude/scripts/verify-touched.sh <this task's own
  touched paths, as explicit arguments>` — never the no-argument form, whose default derivation
  under a shared tree sweeps in every concurrent sibling's edits. Passes over this task's own paths.
- **Drift gates, now assertable**: gates 3, 5, 13 and 33 each pass, OR gate 3's only remaining
  findings are explicable against its recorded starting-commit baseline of 2 FAILs. After a clean
  regeneration both baseline paths should themselves be deployed, so the expected outcome is a
  clean gate 3 — if it is not, the finding is attributable to this task and must be resolved here.
- **Complete gate set**: DEFERRED to the orchestration close under `/orchestrate`
  (`context/contracts/batch-gate-stage.md`), discharged once per invocation, never forgiven and
  never independently re-run as this phase's own criterion.

## Testing & Validation

- [ ] Every suite `suite_selection_select` resolves for each phase's own `Files to modify` set
      passes, run against the SOURCE STORE copy of `run-all.sh` for Phases 1-5 (the deployed mirror
      does not carry these edits until Phase 6), and against the deployed copy thereafter.
- [ ] `--phase` omitted leaves `dispatch-strand-probe.sh`'s output byte-identical for every
      existing input (back-compatibility for `reconcile-task-status.sh`'s unmodified call site).
- [ ] A two-field `TASK:DISPATCH_SEQ` watchdog pair still parses and polls correctly (no flag day).
- [ ] `dispatch-return-meta-probe.sh` mutates nothing, exits 0 for every resolution, and fails
      closed to `unknown`/`absent` rather than `resolved` on every ambiguity.
- [ ] The four source-store test lints (gates 27, 29, 30, 33) report no finding against the new suite.
- [ ] Gate 4 (task-reference lint) passes absolutely; no `agent-system/**` file this task touches
      references a task number or narrates its own draft history.
- [ ] Gates 3, 5, 13 and 33 are green after Phase 6's regeneration, or their findings are explicable
      against the recorded starting-commit baseline.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/dispatch-strand-probe.sh` (modified) — `--phase` flag and
  phase-aware suppression
- `agent-system/extensions/core/scripts/dispatch-return-meta-probe.sh` (new) — return-metadata
  resolution probe
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` (modified) — three-field
  grammar, `--phase` pass-through, return-metadata resolution
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` (modified) — `--phase` on
  both live-monitoring probe calls
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` (modified) — idle-notice rule,
  Move 4 drain, watchdog-launch pairs builder
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` (modified) —
  rewritten Idle-Notice Variant
- `agent-system/extensions/core/docs/architecture/handoff-schema.md` (modified) — corrected
  idle-notice-rule paragraph
- `agent-system/extensions/core/context/patterns/task-lock.md` (modified) — phase-dependent
  heartbeat coverage
- `agent-system/extensions/core/scripts/tests/test-dispatch-return-meta-probe.sh` (new) and three
  extended suites
- A regenerated `.claude/` deploy tree

## Rollback/Contingency

Each phase is one commit, scoped to that phase's own declared `Files to modify` via explicit
file-list staging (never `git add -A`, a directory pathspec, or a glob). Reverting is therefore a
per-phase `git revert` of the offending commit, in reverse dependency order, followed by a
re-run of `deploy-headless.sh` to bring the deployed tree back into line with the reverted source
store.

Both substantive changes are designed to be independently revertible and to degrade safely if
reverted halfway:

- Reverting Phase 1 alone restores the probe's current behavior exactly; Phases 3 and 4 would then
  pass an unrecognized `--phase` and hit the probe's `exit 2` usage path, so revert Phases 3 and 4
  first if Phase 1 is reverted.
- Reverting Phase 2 alone breaks Phase 4's `dispatch_resolved()` (missing collaborator, guarded to
  `exit 2`), so revert Phase 4 first.
- Reverting Phase 5 alone leaves the shipped mechanism intact but the prose stale — acceptable
  only as a transient state, never as a resting one.

If a revert must discard uncommitted work rather than committed commits, take a durable,
non-reverting checkpoint first with `bash .claude/scripts/git-snapshot.sh 836 --no-revert`; only a
genuine rollback uses the default reverting form, per `context/contracts/recovery.md`'s rollback
rung and its out-of-scope override flag.
