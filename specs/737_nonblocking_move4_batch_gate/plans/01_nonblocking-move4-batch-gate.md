# Implementation Plan: Task #737

- **Task**: 737 - Make Move 4's batch gate stage non-blocking
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: None declared. Sequencing constraint: must land before the open
  `bounded_waiter_load_sizing_and_output_capture` record resumes work against
  `context/contracts/batch-gate-stage.md` / `index-entries.json` (shared declared territory).
- **Research Inputs**: `specs/737_nonblocking_move4_batch_gate/reports/01_nonblocking-move4-batch-gate.md`
- **Artifacts**: plans/01_nonblocking-move4-batch-gate.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false

## Overview

Move 4 already launches `orchestrate-batch-gate.sh` detached (`nohup ... &`); what blocks the
consolidated report is the bounded `kill -0` wait loop immediately following that launch, re-issued
across however many 540s-bounded Bash-tool calls the battery outruns. This plan removes that wait
and makes the detached gate self-sufficient for everything the removed wait used to guarantee: it
invokes `orchestrate-close-status-bind.sh` from its own tail, serializes its own battery against a
sibling session's via the existing `specs/.gate-lock` mutex, and warns loudly if its write target
vanished. The consolidated-output renderer gains a three-way discriminator so "`batch_gate`
absent" no longer conflates "trigger never fired" with "battery still running". Done when a
report lands while the battery is demonstrably still in flight, and the detached gate is shown to
still discharge the pending marker, the owed-sweep rows, and the status binding afterwards.

### Research Integration

Every phase below maps onto a named research finding:

- The change is a wait excision, not a detachment rewrite — the launch form is already correct and
  empirically confirmed survives-session-end (`nohup ... & ` from a plain foreground Bash call is
  reparented to a subreaper within ~1s; `Bash(run_in_background: true)` + `TaskStop` kills the
  whole tracked tree and must never be used). Phase 3.
- Points (2) and (2b) — owed-sweep discharge and open-close-obligations discharge — are already
  self-contained inside `orchestrate-batch-gate.sh`'s own body and survive detachment with **no
  code change**. They are verified, not modified, in Phase 6.
- Point (3) is the one dependent that genuinely breaks: `orchestrate-close-status-bind.sh` is a
  separate Move 4 step that reads `batch_gate.close_red_roster` immediately after the gate call,
  so under detachment it reads an absent key, logs its no-op, and **never runs again** — the
  completed-to-partial demotion silently retires. Phase 1 relocates the call into the detached
  script's own tail.
- Point (1) needs a three-way discriminator (no-marker / marker-live / `batch_gate`-present), keyed
  on the batch-gate-pending marker, not on `batch_gate`'s mere presence. Phase 4.
- Point (4) is settled as absent-with-a-pending-marker, never backfilled:
  `.return-meta-multi-<session>.json` is write-once with no second writer anywhere in the codebase.
  Phase 5 records the decision.
- `close_battery_obligations` is written by `orchestrate-cycle-plan.sh` on every invocation and
  **read by nothing** — the "Open close obligations" sub-result the template renders today is driven
  entirely by `batch_gate.close_obligations_*`, computed fresh inside Move 4. Phase 4 finishes
  wiring the dead field; Phase 5 corrects the contract prose that wrongly claims the renderer
  already reads it.
- Research named one hazard the dispatch did not: removing Move 4's block removes the natural
  throttle that kept two unnarrowed batteries from overlapping. Phase 2 resolves it; see
  `## Decisions` for why this plan chose serialization over research's skip-and-defer.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context; no roadmap consultation
performed and no roadmap phases added.

### Premise re-validation (carried figures)

Required by the dispatch's own Premise Re-Validation section. Each extracted line checked against
the research report and live state:

1. **"SOURCE STORE IS THE EDIT TARGET: agent-system/extensions/core/\*\*"** — CONFIRMED UNCHANGED.
   `jq -r '.extensions.core.source_dir' .claude-extensions.json` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`; every file this plan names exists
   there (line counts recorded per phase).
2. **"Move 4 runs `orchestrate-batch-gate.sh` and BLOCKS on it with the bounded-waiter idiom before
   the consolidated output is rendered and emitted"** — CONFIRMED UNCHANGED, live.
   `skills/skill-orchestrate/SKILL.md`'s Move 4 batch-gate paragraph reads "Same
   nohup/pid-capture/bounded-kill-0/`timeout 600000` idiom as Move 3's dispatch-plan wait above",
   and the consolidated-output render is the next instruction ("Then: render the consolidated
   output ... and hold it"). The "TWICE" claim is also confirmed: `context/contracts/batch-gate-stage.md`'s
   Evidence Base section specifies a Capture snapshot and a second fresh Confirm snapshot, the
   second intersected with the first so a non-reproducing finding is dropped as flaky.
3. **"Gate 8's own battery in that run selected roughly 210 suite files"** — RE-DERIVED, consistent.
   `find .claude/scripts/tests -maxdepth 1 -name "test-*.sh" | wc -l` returns **212** in the
   deployed mirror; the source-store core extension alone holds **184**. Independently re-derived
   here, matching the research report's own re-derivation exactly.
4. **"the Move 4 gate was still running past 28 minutes" / "implementation dispatch took about 10
   minutes"** — CARRIED-UNVERIFIED, source: this task's own dispatch description. A specific
   historical incident that cannot be replayed; retained as a motivating measurement, never relied
   on as a figure any phase's work depends on.
5. **Gate numbering for the doc/task-reference subset** — RE-DERIVED live rather than carried, as
   the dispatch's VERIFY BY section demands: `scripts/verify-deploy.sh` defines `gate3_run()` as
   doc-lint and `gate4_run()` as "Task-reference lint (check-task-references.sh --quiet)". The
   subset is therefore `--only-gate 3,4`, and gate 8 remains the `run-all.sh` battery.

## Goals & Non-Goals

**Goals**:

- The consolidated report lands as soon as the per-task work is done, with the complete gate set
  still running in full, exactly once per invocation, detached.
- Every obligation the removed blocking wait used to guarantee is discharged by the detached gate
  itself: the pending marker, the owed-sweep rows, the open-close-obligations roster, and the
  completed-to-partial status binding.
- The red-close/status-binding question is answered explicitly in the contract, not left to fall
  out of the implementation (see `## Decisions`).
- Two unnarrowed batteries never run concurrently over one tree, resolved with existing rails.
- Every claim the contract makes about who reads which state field is true after this lands,
  including the currently-false claim about `close_battery_obligations`.

**Non-Goals**:

- Making the gate cheaper. No suite or gate is deleted, optimized, demoted, narrowed, or given a
  `--gate8-touched` narrowing. That is the standing suite/gate wall-clock-cost record's territory.
- Touching Mechanism A (`orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` directive).
  Confirmed by research as requiring no change; this plan does not open that file.
- Changing the gate's launch form. It is already correct (`nohup ... &` from a plain foreground
  call) and empirically confirmed; only the wait is removed.
- Backfilling `.return-meta-multi-<session>.json`. It stays write-once.
- Redesigning `GATE_MUTEX_ACQUIRE_BUDGET_MS` / `GATE_MUTEX_STALE_SEC` posture. Phase 2 reuses the
  inherited fail-open posture unchanged; the posture question belongs to a different record.
- Changing `orchestrate-close-status-bind.sh`'s own four-way gate condition. Only its call site and
  call count change.

**Authoring constraints binding every phase** (the dispatch states both; they are easy to breach
while editing contract prose): no task-number references and no record-versioning language in any
file landing under `agent-system/**`. Both are permitted in this plan file, which lives under
`specs/**`. When a phase's prose needs to explain a change, it states the current design only and
cites durable anchors (filenames, section headings), never "previously", "no longer", or a prior
draft.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| The relocated bind call exits nonzero and `set -euo pipefail` kills the gate script before marker removal, leaving a permanently undischarged marker | H | M | Phase 1 guards the invocation `\|\| true` and places it after the `batch_gate` write but before marker removal, so no failure path can strand the marker |
| A task is reported `[COMPLETED]` and demoted to `[PARTIAL]` after the report (and possibly after session end), with no notification from the emitting session | M | M | Accepted by design and stated explicitly (see `## Decisions`); the pending-render line declares the completion claims provisional and names where the real verdict appears |
| Two detached batteries overlap once the throttle is gone | M | M | Phase 2's `specs/.gate-lock` bracket via `task-lock.sh gate-acquire`/`gate-release`, with `GATE_MUTEX_HELD=1` exported so the nested gate brackets run as guests |
| A long-running detached gate outlives `reap-session-runtime-files.sh`'s 240-minute window and loses its `mt_state_file` write target | L | L | Phase 1's loud, named warning on an unexpectedly missing target file at the final write point; not a mechanism redesign. The motivating 28+ minute runtime sits well inside the margin |
| The gate's pid gets reaped by Move 4's dispatch-watchdog reap | H | L | Phase 3 states the boundary explicitly: the reap targets only `.watchdog-pid-<session>`, never `$bg_log.pid`, and the gate pidfile exists for operator diagnostics only |
| A crashed detached gate leaves a live marker, so the pending branch renders "running detached" for a battery that is dead | L | M | Named in Phase 4's render prose; the next invocation's stale-marker roster catches it once the marker crosses `BATCH_GATE_MARKER_STALE_SEC` |
| `verify-touched.sh` resolves `run-all.sh` from the deployed mirror in preference to the source store, so a pre-redeploy gate run silently tests stale code | H | H | Phase 6 redeploys before any verification run; every earlier phase's non-final tier check is run against source-store suite files directly |
| Concurrent territory collision with the open bounded-waiter guidance record over `batch-gate-stage.md` / `index-entries.json` | M | L | Sequencing already agreed: this record lands first; do not start that record's work while these phases are open |

## Decisions

Four decisions this plan settles, so the implementation does not have to.

**(1) Red close after the report: a task CAN be reported completed and then demoted.** This is the
dispatch's sharpest question and the answer is explicit rather than emergent. Status binding happens
inside the detached gate's own tail, immediately after it writes `close_red_roster` into
`mt_state_file` — at whatever wall-clock moment that is, which may be after the consolidated report
has been emitted and may be after the orchestrating session has ended. A task listed `[COMPLETED]`
in a consolidated output rendered under the pending branch is therefore **provisional**, and the
pending line says so in those words. The demotion itself is durable and evidenced: `specs/state.json`
plus `TODO.md` carry the `[PARTIAL]` status, and the implicated task's own
`records/close-battery-red.jsonl` row carries the finding evidence, so an operator's authoritative
source is state, never the already-emitted report. The alternative — holding the report until the
gate settles — is precisely the behavior this record removes, so it is not available. The bind call's
membership test against `mt_state_file`'s `completed_tasks` stays sound under detachment because
`completed_tasks` is stable once this session's Move loop ends; nothing mutates it afterward.

**(2) Concurrency: serialize, do not skip.** Research proposed skipping a second detached launch
when a non-stale foreign marker exists. Rejected: skipping forfeits the skipping session's own
attribution, its red-close records, and its owed-sweep discharge entirely — a coverage loss, which
this record's objective explicitly does not trade away. A marker-based *wait* was also rejected: two
sessions each hold their own live marker and each would see the other's as foreign and non-stale, so
each would wait on the other — a mutual deadlock requiring a `written_at` tie-break this record
should not carry. The chosen resolution reuses the existing rail built for exactly this job:
`task-lock.sh gate-acquire <session_id> [stale_sec]` / `gate-release <token>`, the repo-scoped
`specs/.gate-lock` mutex documented as "serializing a full, unfiltered gate-set battery ... across
concurrent sessions in one repository". Two detached gates queue instead of overlapping, nothing is
held while waiting (no hold-and-wait cycle, hence no deadlock), and `GATE_MUTEX_HELD=1` is the
already-wired reentrancy flag that makes `verify-deploy.sh`'s and `run-all.sh`'s own brackets run as
guests with no nested acquire — confirmed live in both scripts. Budget exhaustion fails open with a
loud warning naming the holder, the inherited posture, unchanged.

**(3) Return metadata: absent-with-a-pending-marker, never backfilled.**
`.return-meta-multi-<session>.json` is written exactly once, at the end of Move 4, and no second
writer against that filename pattern exists anywhere in the codebase. Backfilling would require
inventing one, for no benefit over leaving `batch_gate` simply absent when the detached run has not
written back by write time. The still-owed signal is carried by the marker roster instead, which
already models an obligation outliving its session.

**(4) What the NEXT invocation actually surfaces.** A cleanly-completed detached gate removes its own
marker, so it appears in no later roster — correct, because a clean close has nothing to report. The
roster surfaces the **still-owed** case only: a gate that crashed or is still running when its marker
crosses the staleness window. A completed gate's consequential output reaches the operator through
three durable channels instead: the implicated task's `records/close-battery-red.jsonl`, the
`[COMPLETED]`-to-`[PARTIAL]` demotion in `specs/state.json` / `TODO.md`, and the gate's own log at
`specs/.orchestration/.batch-gate-<session_id>.log`. This is a deliberate sizing decision: wiring
`close_battery_obligations` is right-sized precisely because the still-owed case is the only one
needing a new render path.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 3 |
| 5 | 5 | 3, 4 |
| 6 | 6 | 5 |

Phases within the same wave can execute in parallel. This plan is fully sequential: phases 1 and 2
edit the same script, and phase 3 must not remove Move 4's blocking wait until the detached gate it
launches is already self-sufficient on disk.

---

### Phase 1: Make the detached gate discharge status binding itself [COMPLETED]

**Goal**: `orchestrate-batch-gate.sh` becomes self-sufficient for the one dependent that genuinely
breaks under detachment — the completed-to-partial demotion — and warns loudly rather than failing
obscurely if its write target vanished under it.

**Tasks**:

- [x] Insert an `orchestrate-close-status-bind.sh` invocation into `orchestrate-batch-gate.sh`'s
      tail, **after** the `jq --argjson bg ... '.batch_gate = $bg'` write to `$state_file` and
      **before** the batch-gate-pending marker removal, passing `--session "$session_id"
      --state-file "$state_file"`. Resolve the sibling script via the existing `SCRIPT_DIR` the file
      already computes, matching how its sourced libraries are resolved.
- [x] Guard the invocation so no failure path can strand the marker: the script runs under
      `set -euo pipefail`, so an unguarded nonzero exit would abort before marker removal. Use a
      `|| true`-style guard plus one named warning line on failure, mirroring the marker-removal
      block's own stated failure tolerance.
- [x] Leave the `--dry-run` early-exit path untouched: it returns before the state-file write, so it
      must not reach the bind call either. Add a one-line comment recording that this is deliberate,
      since `orchestrate-close-status-bind.sh` has its own `--dry-run` flag that is intentionally
      not threaded here.
- [x] Add the reap-window guard: immediately before the final `jq ... > "${state_file}.tmp"` write,
      emit a loud, named warning if `$state_file` no longer exists, naming
      `reap-session-runtime-files.sh`'s `ORCHESTRATOR_SESSION_REAP_MIN` window as the probable cause,
      rather than letting a bare `jq`/`mv` failure surface. Keep the owed-sweep and
      open-close-obligations discharge blocks exactly as they are — research confirmed both are
      already detachment-safe by construction and need no change.
- [x] Extend `scripts/tests/test-orchestrate-batch-gate.sh` with coverage for: (a) the tail bind
      invocation firing on the non-dry-run path; (b) the marker still being removed when the bind
      call fails; (c) the bind call NOT firing on the `--dry-run` path; (d) the named warning on a
      missing state file.
- [x] Run the phase's covering check and commit each green sub-step. *(completed: 65/65 test cases green against the source store)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Two files, both confirmed present on disk at authoring time
(`scripts/orchestrate-batch-gate.sh` 441 lines, `scripts/tests/test-orchestrate-batch-gate.sh`
present in `scripts/tests/`), and no change to `orchestrate-close-status-bind.sh` itself (150 lines)
— its four-way gate condition is unchanged, only its call site and call count. Confirm at
implementation time by checking that the only non-test file edited in this phase is the gate script.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's own touched paths is the covering check — the edit is confined to one script's tail plus its
own suite, changing no externally visible signature and no other script's call contract.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - tail invocation of
  `orchestrate-close-status-bind.sh`, guarded; loud named warning on a missing `$state_file` at the
  final write point. Exists (441 lines), confirmed at authoring time; if the tail structure has
  moved by implementation time, anchor on the `.batch_gate = $bg` write and the marker-removal block
  rather than on a line number.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - four new cases
  covering the bind invocation, its failure tolerance, its dry-run absence, and the missing-target
  warning. Exists, confirmed at authoring time; if absent, create it following the fixture pattern
  `test-orchestrate-close-status-bind.sh` uses.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` green against the
  source store (run the suite file directly — the deployed mirror is stale until Phase 6).
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-close-status-bind.sh` green,
  confirming the invoked sibling's contract is unbroken.
- Read-through of the diff confirming the bind call sits between the `batch_gate` write and the
  marker removal, and that the `--dry-run` path cannot reach it.

---

### Phase 2: Serialize the detached battery against a sibling session's [COMPLETED]

**Goal**: Two detached, unnarrowed batteries queue instead of overlapping, using the existing
`specs/.gate-lock` mutex rather than a new lock or a deadlocking marker wait.

**Tasks**:

- [x] Bracket `orchestrate-batch-gate.sh`'s battery — from before the Capture snapshot through after
      the Confirm snapshot — with `bash .claude/scripts/task-lock.sh gate-acquire "$session_id"
      [stale_sec]` and a matching `gate-release "$token"`, resolving the script via the existing
      `SCRIPT_DIR`. Size `stale_sec` for a complete battery rather than accepting a short default,
      and record the chosen value's reason in a comment.
- [x] Export `GATE_MUTEX_HELD=1` for the bracketed region so `verify-deploy.sh`'s and `run-all.sh`'s
      own brackets run as guests with no nested acquire. Both are already wired for this
      (`verify-deploy.sh` and `tests/run-all.sh` each check `GATE_MUTEX_HELD` and print the
      "running as guest, no nested acquire" note), so this is a reuse, not new wiring. Unset it after
      release.
- [x] Preserve the inherited fail-open posture verbatim: on acquire-budget exhaustion, proceed
      unserialized with a loud warning naming the holder, never refuse the battery. Do not introduce
      a new constant or alter `GATE_MUTEX_ACQUIRE_BUDGET_MS` / `GATE_MUTEX_STALE_SEC`.
- [x] Make release unconditional on every exit path out of the bracketed region, including the
      `--dry-run` early exit, so a dry run can never leave the mutex held.
- [x] Add coverage to `scripts/tests/test-orchestrate-batch-gate.sh`: the mutex is acquired and
      released around the battery; `GATE_MUTEX_HELD` is exported inside and cleared after; the
      fail-open branch proceeds with a warning rather than aborting.
- [x] Run the phase's covering check and commit each green sub-step. *(completed: 65/65 test cases green against the source store, including Cases 26-28)*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Same two files as Phase 1, no third file. The reentrancy wiring this phase
depends on is asserted as already present, re-derived at authoring time by grepping
`GATE_MUTEX_HELD` in `scripts/verify-deploy.sh` and `scripts/tests/run-all.sh` (both carry the guest
branch and the `export GATE_MUTEX_HELD=1` acquire branch). Confirm at implementation time by
re-running that grep before writing the bracket; if either guest branch is absent, stop and record
the deviation rather than adding one.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's own touched paths is the covering check — the bracket is confined to the same one script,
and the mutex and reentrancy-flag machinery it reuses is already wired and unmodified here.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` - `gate-acquire`/`gate-release`
  bracket around the Capture/Confirm battery, `GATE_MUTEX_HELD` export, unconditional release.
  Exists, edited by Phase 1 already.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` - three new cases for
  acquire/release, the exported reentrancy flag, and the fail-open branch. Exists, edited by Phase 1
  already.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` green against the
  source store.
- A direct two-process demonstration: start the gate script against a fixture state file, confirm a
  second concurrent invocation queues rather than running its battery simultaneously, and confirm the
  mutex is released afterward (`specs/.gate-lock` absent).
- Read-through confirming no exit path out of the bracketed region skips the release.

---

### Phase 3: Remove Move 4's blocking wait [COMPLETED]

**Goal**: Move 4 returns control immediately after launching the detached gate, so the consolidated
report is no longer gated on two full batteries finishing.

**Tasks**:

- [x] In `skills/skill-orchestrate/SKILL.md`'s Move 4 batch-gate paragraph, replace the "Same
      nohup/pid-capture/bounded-kill-0/`timeout 600000` idiom as Move 3's dispatch-plan wait above"
      sentence with the fire-and-forget launch contract: the same `nohup bash
      .claude/scripts/orchestrate-batch-gate.sh --session "$session_id" --state-file
      "$mt_state_file" >"$bg_log" &` launch with `bg_log` and a pid capture for operator
      diagnostics, and **no** `kill -0` wait of any kind. Model the wording on the same file's
      dispatch-watchdog launch, which already carries the "**Never awaited**" marker — that is the
      in-file precedent for this shape.
- [x] Leave Move 3's own dispatch-plan bounded waiter completely untouched. It waits on
      `orchestrate-cycle-plan.sh`, whose output Move 3 must read; only the gate's wait is removed.
- [x] State the detachment requirement explicitly in the prose rather than leaving it implicit in a
      shell idiom: the launch MUST be a plain foreground Bash call's `nohup ... &`, never
      `Bash(run_in_background: true)` — a harness-tracked background task's whole process tree is
      killed on `TaskStop`, while a plain backgrounded child is reparented away from the harness's
      tree within about a second and survives the orchestrating session's own exit.
- [x] State the reap boundary: Move 4's dispatch-watchdog reap targets only
      `specs/.orchestration/.watchdog-pid-<session_id>` and MUST NOT kill the gate pid recorded
      alongside `$bg_log`. The gate pidfile exists for operator diagnostics, never as a reap target.
- [x] Remove the now-redundant separate close-status-bind step from Move 4's instructions if one is
      carried there, and point instead at the detached gate's own tail call (Phase 1). Keep Move 4's
      remaining stages — roadmap-update, watchdog reap, residue check, registry release,
      `.return-meta-multi` write — in place and in order. *(completed: confirmed by grep that
      SKILL.md itself never named `orchestrate-close-status-bind.sh` directly — the actual call
      site lives in `context/contracts/batch-gate-stage.md`'s Executable Stage Body step 3b,
      which Phase 5 folds into the detached script's own tail; nothing to remove here, and the
      new paragraph above already points at the tail call instead)*
- [x] Run the phase's covering check and commit each green sub-step. *(completed: test-orchestrate-cycle-plan.sh 472/472, test-lint-postflight-boundary.sh 6/6, both green against the source store)* *(deviation: altered — Phase 6's redeploy found SKILL.md over its 27500B orchestrator context budget ceiling with the original inline explanation; the plain-nohup requirement, the `Bash(run_in_background: true)` prohibition, and the watchdog-reap boundary were relocated to `context/contracts/batch-gate-stage.md`'s Detachment Mechanics subsection (Phase 5) and SKILL.md's own paragraph trimmed to a pointer plus the launch snippet — see Phase 6's progress file for the measured sizes)*

**Timing**: 1 hour

**Depends on**: 1, 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: One file, `skills/skill-orchestrate/SKILL.md` (439 lines at authoring time),
with the batch-gate paragraph confirmed present and carrying the bounded-waiter sentence verbatim.
The enumerated one-hop dependents whose prose must agree with this edit are
`context/contracts/batch-gate-stage.md`'s Executable Stage Body and
`context/patterns/orchestrate-batch-results-template.md`'s Batch Gate Stage Result section — both
updated in Phases 4 and 5, deliberately NOT in this phase. Confirm at implementation time that the
paragraph still reads as quoted; if the wording has moved, anchor on the heading
`**Batch gate stage**` rather than on surrounding text.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's own touched path is the covering check, and the two enumerated direct dependents named in
the Scope Hypothesis above are reconciled in Phases 4 and 5 rather than left unexamined.

**Files to modify**:

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 4's batch-gate paragraph
  becomes a never-awaited launch with the detachment requirement and the reap boundary stated;
  Move 3's waiter untouched. Exists (439 lines), confirmed at authoring time; if the Move 4 section
  has been restructured, anchor on the `**Batch gate stage**` label.

**Verification**:

- `grep -n "kill -0" agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` shows only
  Move 3's dispatch-plan wait, with no occurrence inside the batch-gate paragraph.
- `bash agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` and
  `test-lint-postflight-boundary.sh` green against the source store.
- Read-through confirming the paragraph states the plain-`nohup` requirement, the
  `Bash(run_in_background: true)` prohibition, and the watchdog-reap boundary.

---

### Phase 4: Three-way render discriminator and the next-invocation roster [COMPLETED]

**Goal**: The consolidated output can tell "trigger never fired" from "battery still running
detached", and a still-owed obligation from a prior session is actually rendered rather than written
to a field nothing reads.

**Tasks**:

- [x] Replace the Batch Gate Stage Result section's binary gating condition ("Rendered only when
      `batch_gate` is present on `mt_state_file`") with the three-way read, in this precedence
      order: (a) `batch_gate` present on `mt_state_file` -> render exactly as the section already
      specifies, byte-identical, covering a fast-finishing detached run or a later invocation
      reading a finished prior one; (b) `batch_gate` absent AND this session's own marker
      (`specs/.orchestration/batch-gate-pending-<session_id>.json`) still exists -> render the
      pending line; (c) neither -> omit the whole section, byte-identical to the no-implement-dispatch
      case. Justify the discriminator in place: `orchestrate-cycle-plan.sh` writes the marker under
      the exact same `.implement_agents`-non-empty trigger `orchestrate-batch-gate.sh`'s own no-op
      check reads, and the marker is removed only at the gate's own discharge point after
      `batch_gate` is written, so the two can never both be absent while the battery is live.
- [x] Author the pending line so it names where the result will actually appear, with all four
      channels, not a vague promise: the gate's own log at
      `specs/.orchestration/.batch-gate-<session_id>.log`; the implicated task's
      `records/close-battery-red.jsonl` on a red close; the `[COMPLETED]`-to-`[PARTIAL]` demotion in
      `specs/state.json` / `TODO.md`; and the next invocation's open-close-obligations roster if the
      battery never finishes.
- [x] State, in the pending branch's own prose, that every `[COMPLETED]` verdict in a report rendered
      under that branch is **provisional** pending the detached battery's close, and that
      `specs/state.json` is the authoritative source afterwards, not the emitted report. This is the
      visibility half of `## Decisions` item (1) and must be in the renderer's text, not only in the
      contract.
- [x] Note the crashed-gate case honestly: a marker left live by a dead gate renders as "running
      detached" until it crosses `BATCH_GATE_MARKER_STALE_SEC`, at which point the next invocation's
      roster reports it as still owed.
- [x] Add a new sub-result rendering `mt_state_file`'s `close_battery_obligations` — the roster
      `orchestrate-cycle-plan.sh` already writes at every invocation's start from
      `batch_gate_marker_roster`, filtered to `stale == true`. Keep it explicitly distinct from the
      existing `batch_gate.close_obligations_*` sub-result: the new one is the **startup scan**
      (what was already owed before this invocation's own gate ran, including a prior session's
      detached gate that never finished), the existing one is **this invocation's own fresh
      computation and discharge**. Render columns matching the roster's actual shape
      (`session_id`, `age_sec`, `task_numbers`), and state that the field is read-only at that
      siting — recording never removes or mutates a marker.
- [x] Declare `index-entries.json` for this phase's line-count movement (see Files to modify) and
      leave its regeneration to Phase 6 — `check-extension-docs.sh` Rule R is not commit-blocking in
      this repository (no `pre-commit` hook is installed, confirmed at authoring time), so deferred
      reconciliation is sanctioned while the declaration is still owed here.
- [x] Run the phase's covering check and commit each green sub-step. *(completed: test-index-entries-schema.sh 9/9, test-context-reachability.sh 15/15, both green against the source store; fresh grep confirms the template is now a close_battery_obligations reader alongside its existing writer and contract prose)*

**Timing**: 1.5 hours

**Depends on**: 3

**Verification Tier**: local

**Commit Mode**: per-substep

**Scope Hypothesis**: Two declared files. The claim this phase rests on — that
`close_battery_obligations` is written but read by nothing — is carried from the research report
(`specs/737_nonblocking_move4_batch_gate/reports/01_nonblocking-move4-batch-gate.md`) and was
re-derived at authoring time: the field appears in `scripts/orchestrate-cycle-plan.sh`'s roster
write and in `context/contracts/batch-gate-stage.md`'s prose, and nowhere else in the source store.
Confirm at implementation time with a fresh repository-wide grep for `close_battery_obligations`
before adding the render; if a consumer now exists, extend it rather than adding a second one.
`patterns/orchestrate-batch-results-template.md` carries `line_count` 353 in `index-entries.json` at
authoring time.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's own touched paths is the covering check, run together with the diff read-through the `prose`
row prescribes for the template's own guidance text.

**Files to modify**:

- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - three-way
  gating condition, the pending-render line with its four result channels and the provisional-verdict
  statement, and the new `close_battery_obligations` startup-scan sub-result. Exists (353 lines),
  confirmed at authoring time; if the Batch Gate Stage Result heading has moved, anchor on the
  heading text `### Batch Gate Stage Result`.
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: this phase moves
  the template's own `line_count`. Declared here, reconciled in Phase 6. Exists (4150 lines),
  confirmed at authoring time.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-index-entries-schema.sh` and
  `test-context-reachability.sh` green against the source store.
- Fresh `grep -rn "close_battery_obligations" agent-system/extensions/core/` shows the template as a
  reader, alongside the existing writer and contract prose.
- Read-through confirming all three branches of the discriminator are stated with their precedence,
  that branches (a) and (c) are byte-identical to the existing render and omission respectively, and
  that the pending branch names all four result channels plus the provisional-verdict statement.

---

### Phase 5: Contract and format-record updates [COMPLETED]

**Goal**: Every contract statement about this stage is true after the change, including the
detachment mechanics, the four dependents' resolutions, and the `close_battery_obligations`
readership claim.

**Tasks**:

- [x] Rewrite `context/contracts/batch-gate-stage.md`'s "The Executable Stage Body" step 2 to state
      the fire-and-forget launch instead of the bounded-waiter invocation, and fold step 3b's
      separate close-status-bind call into the detached script's own tail, cross-referencing
      Phase 1's call site. Keep step 4's limits intact: the stage still never mutates `state.json`
      directly, and binding stays the sibling mechanism's job — only its invocation point moves.
- [x] Add a named subsection stating the detachment mechanics as contract rather than shell idiom:
      the plain-foreground `nohup ... &` requirement, the `Bash(run_in_background: true)`
      prohibition with the `TaskStop`-kills-the-tree reason, the reparenting behavior that makes the
      gate survive session end, and the watchdog-reap boundary that must never target the gate pid.
- [x] Extend the "Open Close Obligations" section with the concurrency resolution from
      `## Decisions` item (2): the `specs/.gate-lock` bracket, the `GATE_MUTEX_HELD` guest
      mechanism, the fail-open-on-budget-exhaustion posture, and the recorded reasons the
      skip-and-defer and marker-wait alternatives were rejected.
- [x] Correct the same section's readership claim so it names the field that is actually live: the
      existing "Open close obligations" sub-result is driven by `batch_gate.close_obligations_*`
      computed fresh inside this stage, and the startup-scan `close_battery_obligations` roster is
      rendered by the sub-result Phase 4 adds. This closes the research report's Context Extension
      Recommendation on exactly this point.
- [x] Add a short subsection recording `## Decisions` items (1), (3) and (4) as contract: the
      report's `[COMPLETED]` verdicts are provisional under the pending branch and
      `specs/state.json` is authoritative afterwards; `.return-meta-multi-<session>.json` stays
      write-once with `batch_gate` absent rather than backfilled; and a cleanly-completed detached
      gate appears in no later roster by design, with the three durable channels named.
- [x] In `context/formats/return-metadata-file.md`, record that `metadata.batch_gate` is legitimately
      absent when the trigger fired but the detached battery had not written back by the single
      write, and that the still-owed signal is the marker roster — not a defect, and never
      backfilled by a second writer.
- [x] In `context/patterns/bounded-build-waiter.md`, add the batch gate stage as a second conforming
      example alongside `lake-build-guard.sh`: a canonical-idiom launch whose wait is deliberately
      absent, distinguishing "no waiter by design" from "waiter missing by defect". Keep the
      existing `Bash(run_in_background: true)` prohibition bullet exactly as it stands; this task's
      measurement is confirmatory evidence for it, not a change to it.
- [x] Declare `index-entries.json` for this phase's line-count movement across three context files;
      reconcile in Phase 6 on the same not-commit-blocking grounds stated in Phase 4.
- [x] Run the phase's covering check and commit each green sub-step. *(completed: test-index-entries-schema.sh 9/9, test-context-reachability.sh 15/15, test-validate-return-meta.sh 21/21, all green; a residual stale "bounded-waiter invocation" cross-reference in The Executable Stage Body's intro line was caught and fixed during this phase's own grep check)*

**Timing**: 1.5 hours

**Depends on**: 3, 4

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: Four declared files, each confirmed present with its authoring-time line count
(`contracts/batch-gate-stage.md` 440, `formats/return-metadata-file.md` 964,
`patterns/bounded-build-waiter.md` 502, `index-entries.json` 4150), and the three context files'
`index-entries.json` `line_count` values confirmed to match those figures at authoring time. Confirm
at implementation time by re-reading each file's heading list before editing; anchor every edit on a
heading, never a line number.

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's own touched paths is the covering check — these three contract files are the enumerated
direct dependents of Phase 3's Move 4 change, and no fourth file cites the statements being revised.

**Files to modify**:

- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` - Executable Stage Body
  steps 2/3b, a new detachment-mechanics subsection, the Open Close Obligations concurrency
  resolution, the corrected readership claim, and the decisions subsection. Exists (440 lines),
  confirmed at authoring time; anchor on the `## The Executable Stage Body` and
  `## Open Close Obligations` headings.
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - the legitimately-absent
  `metadata.batch_gate` note. Exists (964 lines), confirmed at authoring time.
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` - the batch gate stage as
  a second conforming example, no-waiter-by-design. Exists (502 lines), confirmed at authoring time.
- `agent-system/extensions/core/index-entries.json` - coupled generated surface: this phase moves
  three context files' `line_count` values. Declared here, reconciled in Phase 6. Exists (4150
  lines), confirmed at authoring time.

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/test-index-entries-schema.sh`,
  `test-context-reachability.sh` and `test-validate-return-meta.sh` green against the source store.
- `grep -n "bounded-waiter\|kill -0" agent-system/extensions/core/context/contracts/batch-gate-stage.md`
  shows no residual claim that the stage's own invocation is awaited.
- Read-through confirming the four dependents' resolutions and the two rejected alternatives are each
  stated in the contract, and that no sentence under `agent-system/**` carries a task-number
  reference or record-versioning language.

---

### Phase 6: Reconcile, redeploy, and demonstrate [COMPLETED]

**Goal**: The coupled generated surface is reconciled, the deployed mirror matches the source store,
and the dispatch's VERIFY BY criteria are demonstrated rather than asserted.

**Tasks**:

- [x] *(completed: 4 stale entries corrected via `--write`, `--check` clean: 608/608 entries exact)* Reconcile the coupled generated surface declared in Phases 4 and 5: run
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` to update every
      moved `line_count` in `index-entries.json`, then `--check` to confirm clean.
- [x] *(completed: clean verify, 41 checks/0 failures, after trimming SKILL.md's batch-gate paragraph to fit the 27500B orchestrator context budget ceiling — see Phase 3's own deviation annotation)* Redeploy via `deploy-headless.sh` using the bounded-wait idiom the dispatch names — `timeout
      540` inside a single Bash tool call whose own `timeout` parameter is `600000`
      (`context/patterns/external-process-wait.md` Rule 1) — and confirm it reports a clean verify.
      Redeploy BEFORE any `verify-touched.sh` or deployed-tree gate run: `verify-touched.sh`
      resolves `run-all.sh` from the deployed mirror in preference to the source store, so a
      pre-redeploy run silently tests stale code.
- [x] *(completed: the launching Bash call returned within the same call, before the fixture's slow verify-deploy.sh stub's own sleep could have elapsed, with the marker still present and `batch_gate` still absent on the state file at that instant -- the pending-branch condition; the detached process continued running and completed autonomously after the launching shell's own process tree had already exited, confirming it survives that exit)* Demonstrate the detachment contract directly: launch `orchestrate-batch-gate.sh` detached
      against a fixture multi-task state file with a non-empty `.implement_agents`, confirm the
      launching call returns immediately with no wait, confirm the process is reparented away from
      the launching shell, and confirm a consolidated-output render at that instant takes Phase 4's
      pending branch (marker present, `batch_gate` absent).
- [x] *(completed: a fixture with a seeded `records/full-sweep-owed.jsonl` open row showed `owed sweep: discharged=1 still_open=0` and the row's `discharged_ts` stamped on a clean close, with the pending marker removed in the same run; a separate fixture fed `orchestrate-close-status-bind.sh --dry-run` a seeded `close_red_roster` entry plus matching `completed_tasks` membership and it correctly determined "attributed cause of a red close ... demoting completed -> partial" -- combined with Cases 22/23 in the test suite (the tail genuinely invokes this script with the right args and tolerates its failure), this is the demonstrated answer to the red-close/status-binding question)* Demonstrate the post-report discharge: after the detached gate completes, confirm the
      batch-gate-pending marker is gone, any seeded `records/full-sweep-owed.jsonl` open rows are
      stamped, and — with a seeded red close and a seeded `completed_tasks` membership — the
      status binding fired from the detached tail, demoting the implicated task. This is the
      demonstrated answer to the red-close question, not a restatement of it.
- [x] *(completed: no line inside either block was touched by Phases 1-2's edits -- confirmed by diff read-through -- and the pre-existing Cases 11, 12-19 in test-orchestrate-batch-gate.sh, none of which were modified, still pass unchanged (65/65 overall))* Confirm the owed-sweep and open-close-obligations discharge blocks are unchanged from their
      pre-change form (research established both are already detachment-safe); record that they were
      verified rather than modified.
- [x] *(completed: gate3_run()/gate4_run() confirmed doc-lint/task-reference lint respectively by grep before trusting the subset; `verify-deploy.sh --only-gate 3,4` reported PASS -- 3 checks, 0 failures)* Run the doc/task-reference gate subset clean, with the gate numbering re-derived live rather
      than carried: `bash <repo_root>/.claude/scripts/verify-deploy.sh --only-gate 3,4 <repo_root>`
      from the source-store repository's own root, which is simultaneously the deploy consumer and
      the source store. Confirm gate 3 is still doc-lint and gate 4 still the task-reference lint
      before trusting the subset.
- [x] *(completed: stated plainly below -- this dispatch's fixture demonstrations cover the mechanism; the end-to-end observation of a real single-task implement-only /orchestrate invocation emitting its report with the battery still in flight was NOT run in this dispatch and is left to the operator's next ordinary invocation)* Record the one residual verification the dispatch asks for that cannot be discharged from
      inside a dispatch: the end-to-end observation of a single-task implement-only `/orchestrate`
      invocation emitting its report with the battery still in flight. State plainly that the
      in-dispatch demonstration above covers the mechanism and the operator's next ordinary
      invocation covers the end-to-end observation; do not claim the latter was run if it was not.
- [x] *(completed: verify-touched.sh's first run exposed a real test-isolation bug (Cases 26-28 of test-orchestrate-batch-gate.sh inherited ambient GATE_MUTEX_HELD rather than stripping it) -- fixed via `env -u GATE_MUTEX_HELD` in run_sut(), confirmed by reproducing the failure under a deliberately contaminated environment and confirming the fix restores 65/65, then redeployed and re-ran. Second run: 97 passed, 1 failed -- test-lint-state-writer-boundary.sh, entirely unrelated to this task's touched files, confirmed standalone-reliable (28/28 x3) and therefore a pre-existing load-sensitive flake, not a regression; recorded in issues.jsonl. test-orchestrate-batch-gate.sh itself passed both times it ran under the duplicate-scheduling pattern this check exhibits)* Discharge the final phase's own in-dispatch obligation: the scoped touched-path check over
      this task's own touched paths, plus an explicit deferral of the complete gate set to the
      orchestration close (Move 4's batch gate stage), per `plan-format.md`'s Verification Tiers
      invariant. Do not invoke an independent full battery as this phase's own criterion.
- [x] Commit each green sub-step.

**Timing**: 1.5 hours

**Depends on**: 5

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: `index-entries.json` is the only file this phase edits directly; everything
else is a run, a regeneration, or a demonstration. The deployed mirror's own files change as a side
effect of redeployment, which is why the whole-tree sentinel is declared below rather than any
`.claude/**` path. The suite-count figures this phase's redeploy touches — 212 deployed suite files
and 184 in the core source store — were re-derived at authoring time and carried from this task's
dispatch description as "roughly 210"; confirm with `find .claude/scripts/tests -maxdepth 1 -name
"test-*.sh" | wc -l` after redeploy, and treat any large divergence as a signal to investigate
rather than a figure to copy forward.

**Files to modify**:

- `agent-system/extensions/core/index-entries.json` - regenerated `line_count` values for every
  context file Phases 4 and 5 moved. Exists (4150 lines), confirmed at authoring time.
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, which is
  an implicit scope claim over the entire deployed tree that no real declared path can express.

**Verification**:

- `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh --check` clean.
- `deploy-headless.sh` reports a clean verify, run under the bounded-wait idiom.
- `bash <repo_root>/.claude/scripts/verify-deploy.sh --only-gate 3,4 <repo_root>` clean, with the
  gate numbering confirmed live first.
- The detachment demonstration: launching call returns immediately; the gate process is reparented
  off the launching shell; the render at that instant takes the pending branch.
- The post-report discharge demonstration: marker removed, owed rows stamped, seeded red close bound
  to a status demotion from the detached tail.
- `bash .claude/scripts/verify-touched.sh` over this task's own touched paths, green, together with
  an explicit recorded statement that the complete gate set is deferred to this orchestration's
  close (Move 4's batch gate stage) rather than independently run here.

---

## Testing & Validation

- [ ] `test-orchestrate-batch-gate.sh` green, including the new tail-bind, dry-run-absence,
      failure-tolerance, missing-target-warning, and mutex-bracket cases.
- [ ] `test-orchestrate-close-status-bind.sh` green — the invoked sibling's four-way gate condition
      is unchanged.
- [ ] `test-batch-gate-pending-marker.sh` green — marker write/read/staleness behavior unchanged.
- [ ] `test-orchestrate-cycle-plan.sh` green — the marker and `close_battery_obligations` writers are
      untouched by this work.
- [ ] `test-index-entries-schema.sh`, `test-context-reachability.sh`, `test-deploy-orphans.sh` green.
- [ ] `test-validate-return-meta.sh` green after the return-metadata note.
- [ ] `generate-context-line-counts.sh --check` clean.
- [ ] `verify-deploy.sh --only-gate 3,4 <repo_root>` clean.
- [ ] `deploy-headless.sh` clean verify.
- [ ] No task-number reference and no record-versioning language in any file landing under
      `agent-system/**` (gate 4 covers the former mechanically; the latter is a read-through check).
- [ ] The complete gate set deferred to this orchestration's close, not run independently in the
      final phase.

## Artifacts & Outputs

- `agent-system/extensions/core/scripts/orchestrate-batch-gate.sh` — self-sufficient detached gate:
  tail status binding, gate-lock serialization, missing-target warning.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-batch-gate.sh` — extended coverage.
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — Move 4's never-awaited launch.
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` — three-way
  discriminator, pending-render line, startup-scan obligations sub-result.
- `agent-system/extensions/core/context/contracts/batch-gate-stage.md` — detachment mechanics, the
  four dependents' resolutions, the concurrency resolution, the corrected readership claim.
- `agent-system/extensions/core/context/formats/return-metadata-file.md` — legitimately-absent
  `metadata.batch_gate`.
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` — no-waiter-by-design
  conforming example.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count` values.
- A regenerated deployed `.claude/` tree (disposable deploy artifact, not a tracked deliverable).

## Rollback/Contingency

Phases 1-5 are additive edits to five source-store files plus one test suite, each committed per
green sub-step, so the cheapest contingency is always fix-forward on the specific file. Reverting is
a per-file `git revert` of the phase's own commit, which is safe because no phase's commit spans
more than its declared file set.

The one state-bearing hazard worth planning for is a half-applied Phase 1 or 2: a gate script whose
blocking wait has already been removed from Move 4 (Phase 3) but whose tail bind call or mutex
bracket is broken. The phase ordering exists to prevent this — Phase 3 must not land until 1 and 2
are green — so if Phase 3 has landed and a later defect is found in the gate script, fix forward
rather than reverting Phase 3 alone, which would restore a blocking wait against a script the
contract no longer describes.

If a genuine working-tree rollback becomes necessary before a phase's commit, take the snapshot
first per `context/contracts/recovery.md`'s rollback rung — including its out-of-scope override flag
for a deliberate whole-tree case — and never discard uncommitted work to reach a passing gate.

A redeploy that fails verify in Phase 6 is not rolled back: the deployed tree is a disposable
artifact regenerated from the source store, so the remedy is to fix the source-store file the
failing gate names and redeploy again.
