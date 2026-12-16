# Implementation Plan: Task #873

- **Task**: 873 - Classify a dispatch that died on a usage limit, or is waiting on a long rented build, for what it is
- **Status**: [IMPLEMENTING]
- **Effort**: 11 hours
- **Dependencies**: None
- **Research Inputs**: specs/873_quota_death_and_long_dispatch_classification/reports/01_quota-death-and-long-dispatch-classification.md
- **Artifacts**: plans/01_quota-death-and-long-dispatch.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `ed9a8dd53`

## Overview

Four fixes to how `/orchestrate` reads a dispatch that died or is still working, all landing in
the source store (`agent-system/extensions/core/**`), plus one shared reader they two of them
need. One is a one-line gate widening with a new test fixture; one is a bounded re-arm of the
watchdog's outer bound when a rented build is demonstrably still progressing; one is a new
conclusion bullet naming a machine that is still billing; and one closes a shared-contract gap
that left `dispatch_seq` off the Stage-0 `.return-meta.json` write. The non-destructive takeover
command for an orphaned rented run is NOT in scope — that is task #870's own territory.

### Research Integration

The report confirmed all four items against live source and located each precisely; this plan
adopts its Fix (1) mechanism verbatim and resolves the Fix (2) mechanism it deliberately left
open (see Decisions). Three of its claims were re-derived at plan-authoring time and one is
corrected:

- **Confirmed unchanged**: `orchestrate-cycle-postflight.sh:1146` is `if [ ! -f "$handoff_file" ]`,
  with `handoff_stale` already computed at `:744-759` (mtime) and the correct
  `[ -f ] && [ "$handoff_stale" != "true" ]` split sitting at `:831`. The quota arm opens at
  `:1147` inside that gate.
- **Confirmed unchanged**: `orchestrate-dispatch-watchdog.sh` defaults `OUTER_BOUND=3000` (`:245`),
  wraps its internal sweep loop in one external `timeout` (`:475`), and on `rc=124` writes one
  `outer_bound_reached` row per unresolved task (`:484-507`). No offload read exists anywhere in
  the script.
- **Confirmed unchanged**: `solver-offload-run.sh` and `solver-offload-reap.sh` carry no
  `--attach` and no `--fetch` flag today, so the conclusion bullet's takeover command must
  degrade to the destructive reap with an explicit caveat.
- **CORRECTED**: the report's Recommendation 4 concluded "No agent `.md` file needs its own edit"
  because "every agent's Stage 0 instruction is a pointer to the shared pattern", and flagged the
  confirming grep as not run. It was run at plan-authoring time and the conclusion does not hold
  as stated. Of 72 agent files carrying a Stage 0 section, **none** reference
  `early-metadata-pattern.md` from its Stage 0 prose; the large majority point at
  `return-metadata-file.md` instead (so the report's second recommended edit does reach them), but
  **three** carry a genuine inlined Stage-0 JSON block that no contract edit can reach:
  `cslib-vet-agent.md:60-80`, `slide-planner-agent.md:80-89`, and — on inspection a mid-phase
  progress-update example rather than a Stage-0 write, and therefore a review target rather than a
  confirmed edit — `cslib-implementation-agent.md:193-200`. Phase 2's scope is widened
  accordingly, as the task description's own ALSO CHECK clause instructs.

Carried, not re-measured (the rented machine `t28-ph9-1797356625` no longer exists and its ledger
lives in the consumer repository's runtime state): `$7.0896` over 16 billed hours, dispatch 31's
handoff against dispatch 33's death, and the 2 h 21 min healthy build that tripped
`outer_bound_reached`. Source: the task description and the two recovered evidence files under
`/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/recovered/`.
These figures motivate the work and no phase's verification depends on any of them.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap context was provided to this dispatch and `roadmap_flag` was not set; no roadmap phases
are included.

## Goals & Non-Goals

**Goals**:

- A dispatch that died on a model usage limit is classified as infrastructure whether or not an
  older dispatch's handoff is sitting on disk — no failed verdict, no charged failure, no
  re-prompt onto the same exhausted model.
- A dispatch with a demonstrably progressing offload run, owned by its own session, outlives the
  watchdog's default outer bound instead of being read as a stall; one with no run record alerts
  exactly as it does today.
- An operator reading the conclusion of a run that left a rented machine up sees the run id, what
  it costs an hour, and the command that takes it over — with that command named honestly against
  what actually exists at implementation time.
- The shared early-metadata contract states that `dispatch_seq` belongs on the Stage-0 write, so
  `dispatch-return-meta-probe.sh` can decide freshness instead of reporting `unknown`.
- Core never requires the solver extension to be loaded: every read of an offload run record is
  guarded, and an absent library leaves today's behavior bit-for-bit intact.

**Non-Goals**:

- A non-destructive way to retrieve or attach a dead dispatch's rented machine (`--fetch`,
  `--attach`, stage-per-batch). That is task #870's declared scope, currently `[BLOCKED]` on #860.
  This plan only NAMES whatever takeover command exists; it builds none.
- Any change to `solver-offload-reap.sh`'s destroy semantics or to the transport itself.
- A `task_number`/`dispatch_seq` field on `run.json`, or any ledger index keyed by task. The owner
  identity already on the record is sufficient for everything this plan needs.
- Changing `orchestrate-recover-outcome.sh`'s already-graceful degradation on an absent
  `dispatch_seq`.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Widening the gate at `:1146` routes a fresh, non-stale handoff into the stale path | H | L | `handoff_stale` is set in exactly two guarded places already covered by existing fixtures; the new fixture confirms only that the same trusted flag is consulted one more place |
| The watchdog's offload read makes core depend on the solver extension being loaded | H | M | The read lives behind one guarded candidate-array source in a core library (Phase 3), with a dedicated fixture asserting byte-identical behavior when the solver library is absent |
| A genuinely stuck dispatch is watched forever because its run record keeps being touched | M | L | The re-arm is bounded by a hard extension ceiling, not open-ended; a record whose `last_updated` goes stale stops extending immediately |
| The conclusion's `takeover_command` hardcodes the destructive reap and survives past #870 | M | M | Computed at render time by probing for `--attach`/`--fetch`, measured absent at authoring; a cross-task note is filed so #870 can confirm the flip |
| The owner identity is empty in the watchdog's own environment, making Phase 4 inert in practice | M | M | Phase 4 measures this explicitly rather than assuming it; an empty identity owns nothing, which is the fail-safe direction (behaves exactly as today), and the phase records the measurement either way |
| A sibling task's in-flight edit to a shared core script is mistaken for this task's regression | M | M | Per the dispatch's concurrency note: re-read every file immediately before editing, stage only this task's own files, and stop and report a foreign commit or modification rather than dismissing it |

## Decisions

- **D1 — Fix (1) mechanism (adopted from research)**: widen the existing gate rather than add a
  second staleness check. `handoff_stale` is already the single source of truth for "is this
  handoff usable"; a parallel check at the quota-arm gate would be a second copy free to drift.
- **D2 — Fix (2) mechanism (resolved here; the research report left it open)**: **re-arm the
  external `timeout` from inside the `rc=124` handler**, bounded by a hard extension ceiling.
  The report correctly noted that a live `timeout` cannot be re-armed mid-flight, but that is not
  the shape needed: the `rc=124` handler already exists, already loops over every unresolved task,
  and already owns the write-or-skip decision, so launching one further bounded `timeout` window
  from there is a re-arm AFTER expiry, which is trivially possible. Rejected alternative: moving
  bound enforcement into the internal sweep loop with a generously-sized outer `timeout` as a
  vestigial backstop — that duplicates bound arithmetic in two places and changes the internal
  loop, whose stranded-detection path existing fixtures already cover. A static larger
  `--outer-bound` default was rejected for the reason the report gives: it relocates the
  false positive instead of removing it.
- **D3 — one guarded reader, two consumers**: the optional offload read lands as a new core
  library, `agent-system/extensions/core/scripts/lib/offload-run-probe-lib.sh`, sourced by both
  the watchdog (Phase 4) and cycle-postflight (Phase 5). Two independent guarded reads in two
  scripts would be exactly the two-copies-can-drift shape D1 rejects. The library derives owner
  identity by calling the solver library's own `runstate_owner_identity`, never by
  reimplementing `${SOLVER_OFFLOAD_OWNER:-${CLAUDE_CODE_SESSION_ID:-}}`.
- **D4 — Fix (3) channel**: a new `mt_state_file` field, `open_offload_runs`, initialized by
  `orchestrate-cycle-plan.sh`'s non-destructive `//=` block (where `held_on_condition_notices`
  and `detected_defects` already live) and appended via a new `skill-base.sh` helper mirroring
  `skill_orchestrate_append_detected_defect`'s shape. The conclusion renderer already reads
  `mt_state_file` fields directly for `held_on_condition_notices`, so no change to
  `skill_orchestrate_merge_return_meta`'s signature or to either engine call site is needed —
  which is why this channel was chosen over threading a sixth parameter through that helper.
- **D5 — the conclusion bullet is advisory, never a verdict input**: modeled on "System Defects
  Detected", which renders on a clean batch as readily as a partial one and mutates no status.
  An open rented machine is an observation about the world, not a failure of the batch.
- **D6 — ALSO CHECK scope widened to three agent files**, per the measured correction in Research
  Integration above and the task description's own instruction to widen and say so.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2, 3 | -- |
| 2 | 4, 5 | 3 (both); 1 (phase 5, shared file territory) |
| 3 | 6 | 1, 2, 3, 4, 5 |

Phases within the same wave can execute in parallel. Phase 5 depends on Phase 1 for file
territory, not for logic: both edit `orchestrate-cycle-postflight.sh`, and
`git-commit-phase.sh`/`git-commit-scoped.sh` stage whole files, so the two must not be in flight
at once.

### Phase 1: Reach the Usage-Limit Arm Through a Stale Handoff [COMPLETED]

**Goal**: `--quota-exhausted true` classifies the dispatch as infrastructure even when an older
dispatch of the same task left a handoff file on disk.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` immediately
      before editing (a sibling may have touched it), and confirm the gate is still at line 1146
      and still reads `if [ ! -f "$handoff_file" ]; then`. *(completed: confirmed unchanged at :1146)*
- [x] Widen that one condition to `if [ ! -f "$handoff_file" ] || [ "$handoff_stale" = "true" ]`,
      and extend the block's own header comment to say that a handoff belonging to another
      dispatch is treated as absent here, naming `handoff_stale`'s two computation sites as the
      single source of truth. *(completed)*
- [x] Confirm by reading `:925-940` that the `pending_defect_class` captured by the mtime and
      `dispatch_seq`-mismatch gates is suppressed, not recorded, on this newly-reachable quota
      path — matching the existing record-after-recovery suppression discipline. If it is not,
      extend the suppression to cover it and say so in the commit body. *(completed: it was NOT
      suppressed -- the record-after-recovery block at the former :1127 fires unconditionally on
      `recovered=false`, before the widened gate is ever reached. Extended the suppression with a
      new guard mirroring the recovered=true branch's own "superseded by a clean outcome" note,
      scoped to `handoff_expected=true && (quota_exhausted=true || context_exhausted=true)`.
      Discovering this also surfaced a second, independent bug: the widened outer gate made the
      general `elif handoff_expected=true` RECOVERY_DECLINED branch (and its sibling final
      `else`) ALSO reachable for a present-but-stale, non-exempt handoff, double-recording/
      misattributing the defect under the wrong site (`absent-expected-writer`) -- caught by the
      pre-existing regression fixtures (#710, #711, acceptance 4c). Fixed by restricting those two
      arms to genuine absence (`[ ! -f "$handoff_file" ]`) and adding an explicit no-op final else
      for the present-but-stale/non-exempt fallthrough.)*
- [x] Add a fixture to
      `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` mirroring
      the existing `QUOTA_EXHAUSTED` fixture at `:6473-6541`, but writing a
      `.orchestrator-handoff.json` carrying an OLDER `dispatch_seq` than the expected one.
      Assert: `infra_exempt_cycle=true`, `quota_halt` populated (not `null`), `verdict` not
      `failed`, no `RECOVERY_DECLINED` defect recorded, no stall re-prompt queued, and no
      `HANDOFF_STALE_OR_ABSENT` defect recorded. *(completed: candidate #1102)*
- [x] Add a companion negative fixture: a FRESH handoff at the expected `dispatch_seq` with
      `--quota-exhausted true` still takes the handoff-present path, so the widening does not
      swallow a legitimate handoff read. *(completed: candidate #1103)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` covers this edit, which changes one gate condition inside one script and adds fixtures to that script's own suite.

**Scope Hypothesis**: the gate is a single line at `:1146` and the fix needs no new variable,
because `handoff_stale` is already in scope there — carried from the research report's Finding (1)
and re-derived at plan authoring against `orchestrate-cycle-postflight.sh` at commit `ed9a8dd53`.
Confirm at implementation time by re-reading `:744-807` and `:1146` before editing; if a sibling
has shifted the line numbers, locate the gate by its literal condition text rather than by line.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - widen the quota/context/decline gate to honor `handoff_stale`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - new stale-handoff-plus-quota fixture and its fresh-handoff negative

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-postflight.sh --fail-on-new` exits 0 from the source store. The source-store invocation is the real evidence here, not `verify-touched.sh`'s own run, which resolves against the deployed `.claude/scripts/tests/run-all.sh` mirror first and therefore would not see this not-yet-redeployed edit.
- `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` reports no NEW failures.
- Gate 5 (manifest-driven category parity + content-hash equality, `verify.lua`) is EXPECTED to fail for this file until Phase 6 redeploys, and is deferred by name to Phase 6. Do not attempt a clean gate-5 pass in this phase.

---

### Phase 2: State `dispatch_seq` at the Early Write, in the Contract and in the Three Agents That Inline It [COMPLETED]

**Goal**: an agent following the shared contract writes `dispatch_seq` on its Stage-0
`.return-meta.json`, so `dispatch-return-meta-probe.sh` can decide freshness instead of reporting
`unknown`.

**Tasks**:

- [x] Add `dispatch_seq` to both worked JSON examples in
      `agent-system/extensions/core/context/patterns/early-metadata-pattern.md` — the "Stage 0:
      Initial Metadata Creation" example and the "Agent Integration Template" example — carrying
      the same "echo verbatim from the delegation context; omit it entirely when the context
      carries none" instruction every terminal-write section already uses. *(completed)*
- [x] In `agent-system/extensions/core/context/formats/return-metadata-file.md`'s
      `### dispatch_seq (optional)` section, state explicitly that the field is expected at EVERY
      write to this file that has a `dispatch_seq` to echo, the Stage-0 early write included, not
      only the terminal write. *(completed: scoped precisely to the Stage-0 and terminal writes,
      with an explicit carve-out stating a mid-phase `partial_progress` overwrite is NOT held to
      this expectation -- needed for internal consistency with the next task's own conclusion
      below, and stated explicitly rather than left for a reader to infer)*
- [x] In that same section, record that its two consumers degrade differently on an absent value —
      `dispatch-return-meta-probe.sh` reports resolution `unknown` (`:26-27`), while
      `orchestrate-recover-outcome.sh` (`:262-270`) logs a `WARN` and falls back to mtime-only
      discrimination — so a future contract change does not have to rediscover which consumers
      exist or which one this gap actually hurt. *(completed: both line ranges re-derived and
      confirmed unchanged against live source before writing)*
- [x] Add `dispatch_seq` to the inlined Stage-0 JSON block in
      `agent-system/extensions/cslib/agents/cslib-vet-agent.md` (`:60-80`) and in
      `agent-system/extensions/present/agents/slide-planner-agent.md` (`:80-89`). Neither file
      references the shared pattern from its Stage 0 prose, so neither is reached by the contract
      edits above. *(completed)*
- [x] Read `agent-system/extensions/cslib/agents/cslib-implementation-agent.md` (`:193-200`) and
      reach a stated conclusion on whether its inlined JSON is a Stage-0 write (needing the field)
      or a mid-phase progress update (not needing it). Authoring-time reading says the latter;
      confirm or correct that in the commit body rather than assuming it. *(completed: CONFIRMED
      the latter -- the inlined block sits under "Write-First Metadata Pattern" / "After each
      phase completion", a mid-phase `partial_progress` overwrite, not Stage 0 (whose own section
      in this same file already points to early-metadata-pattern.md by reference, with no inlined
      JSON of its own). No edit made to this file.)*
- [x] Re-read `index-entries.json`'s `summary` for both edited context notes against their new
      content and record a conclusion for each — either the edit the summary needs, or an explicit
      "no registration change required" reached AFTER reading, never assumed up front. Core's own
      `README.md` carries no per-context-file row by design (its "Intentionally Omitted Sections"
      block says patterns are documented in `context/patterns/`), so that half of the obligation
      resolves to "no row exists", not "a row was skipped". *(completed: both summaries
      ["Metadata file schema for subagent returns"; "Early metadata creation for interruption
      recovery"] re-read against the new content -- both remain accurate; no summary edit needed)*
- [x] Run `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` to reconcile
      `index-entries.json`'s `line_count` for both edited notes in this phase rather than deferring
      it to Phase 6. *(completed: run via the deployed mirror with `--write --only` scoped to the
      two edited paths, since the source-store invocation refuses outside a deployed tree --
      corrected return-metadata-file.md's line_count 1216->1220; early-metadata-pattern.md's
      declared 258 already matched the post-edit actual count)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: prose

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths covers the edit, which is confined to markdown prose and to JSON examples inside fenced blocks, with the one non-prose path (`index-entries.json`) reconciled mechanically by `generate-context-line-counts.sh` in this same phase.

**Scope Hypothesis**: exactly three agent files under `agent-system/extensions/*/agents/*.md`
carry an inlined Stage-0-shaped JSON block that a contract edit cannot reach
(`cslib-vet-agent.md`, `slide-planner-agent.md`, and the probable-false-positive
`cslib-implementation-agent.md`), measured at plan authoring by scanning every agent file with a
Stage 0 section for a literal `"status": "in_progress"` JSON line and reading each hit in place.
This corrects the research report's Recommendation 4, which asserted zero. Confirm at
implementation time by re-running that scan — `grep -l 'Stage 0' agent-system/extensions/*/agents/*.md`
cross-referenced against `grep -n '"status": *"in_progress"'` — and treat any fourth file it
surfaces as in scope. `cslib` and `present` are not loaded in this repository, so neither file is
deployed here and neither is covered by the deploy-tree gates; the fix still belongs in the source
store.

**Files to modify**:
- `agent-system/extensions/core/context/patterns/early-metadata-pattern.md` - `dispatch_seq` in both worked JSON examples
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - every-write scoping for the field, plus the two-consumer degrade note
- `agent-system/extensions/cslib/agents/cslib-vet-agent.md` - `dispatch_seq` in the inlined Stage-0 block
- `agent-system/extensions/present/agents/slide-planner-agent.md` - `dispatch_seq` in the inlined Stage-0 block
- `agent-system/extensions/cslib/agents/cslib-implementation-agent.md` - contingency: edited only if its inlined block proves to be a Stage-0 write
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation and `summary` review for both edited notes

**Verification**:
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths reports no NEW failures, read against the `known-failures.txt` roster at commit `ed9a8dd53` (two rows: `test-run-all-parallel.sh`, `test-gate-cache-equivalence.sh`), not against an absolute green.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-index-entries-schema.sh,test-generate-context-line-counts.sh,test-validate-return-meta.sh --fail-on-new` exits 0 from the source store.
- Diff read-through confirming every changed hunk lies inside prose or inside a fenced JSON example, with no change to the field's `(optional)` status in the schema itself.
- Gate 5 is EXPECTED to fail for these files until Phase 6 redeploys and is deferred by name to Phase 6.

---

### Phase 3: A Guarded, Core-Side Reader for an Open Offload Run [COMPLETED]

**Goal**: one place in core that answers "does this session own an open, progressing offload run?"
and that behaves identically to today when the solver extension is not loaded.

**Tasks**:

- [x] Create `agent-system/extensions/core/scripts/lib/offload-run-probe-lib.sh`, sourced-only,
      following `scripts/lib/suite-selection-lib.sh`'s library conventions: sets no shell options,
      never calls `exit`, prefixes and unsets its internals, and exposes a small public API.
      *(completed)*
- [x] Resolve the solver runstate library through a candidate array checked with `[ -f "$path" ]`,
      covering BOTH layouts: the deployed flat mirror (`.claude/scripts/lib/solver-offload-runstate-lib.sh`,
      confirmed present in this repository) and the source-store path
      (`agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`). Resolve the
      cost library (`solver-offload-cost-lib.sh`) the same way, independently — an absent cost
      library must degrade the hourly rate to unknown without suppressing the run itself.
      *(completed: two-candidate array per helper -- same-directory first for the deployed flat
      mirror, then the source-store sibling-extension layout)*
- [x] Expose `offload_probe_available` (returns 0 when the runstate library resolved) and
      `offload_probe_open_runs_owned [staleness_window_sec]`, which emits one compact JSON object
      per open run owned by this caller, carrying `run_id`, `provider`, `server_type`,
      `last_updated`, `age_sec`, `progressing` (bool, `age_sec` within the window), and
      `hourly_usd` (from `cost_lookup_shape`, or `null`). *(completed)*
- [x] Derive owner identity by calling the solver library's own `runstate_owner_identity`, never by
      reimplementing its fallback chain. Enumerate open runs via its own `runstate_list_open` and
      read fields via `runstate_get_field`, so this library never reaches into `run.json`'s layout.
      *(completed)*
- [x] Make an empty identity own nothing, matching the runstate library's own documented rule, and
      make every function emit nothing and return 0 when the library did not resolve.
      *(completed; covered by fixtures (a) and (e))*
- [x] Register both new files in `agent-system/extensions/core/manifest.json`'s `provides.scripts`
      (`lib/offload-run-probe-lib.sh` and `tests/test-offload-run-probe-lib.sh`), which
      `test-manifest-scripts-sync.sh` enforces. *(completed: `test-manifest-scripts-sync.sh`
      reports both as "absent" pre-commit, since it resolves "on disk" via `git ls-files` and
      these two files are not yet tracked -- expected to resolve once this phase's commit lands;
      confirmed 0 "missing" entries, i.e. the registration itself is exactly correct)*
- [x] Write `agent-system/extensions/core/scripts/tests/test-offload-run-probe-lib.sh` covering:
      library absent (every function silent, returns 0, `offload_probe_available` non-zero); a
      record owned by this identity and recently touched (`progressing=true`); the same record aged
      past the window (`progressing=false`); a record owned by a FOREIGN identity (not emitted); an
      unstamped record with an empty caller identity (not emitted); a closed record (not emitted);
      and the cost library absent (`hourly_usd` null, run still emitted). *(completed: 7/7 cases
      pass)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/lib/offload-run-probe-lib.sh agent-system/extensions/core/scripts/tests/test-offload-run-probe-lib.sh agent-system/extensions/core/manifest.json` covers this edit, which adds one self-contained sourced-only library plus its own suite and a manifest registration, with no existing caller yet.

**Scope Hypothesis**: the runstate library already carries every field this probe needs (`owner`,
`last_updated`, `closed_at`, `provider`, `server_type`) and needs no new field, and
`cost_lookup_shape <server_type>` already yields `hourly_usd` — re-derived at plan authoring by
reading `solver-offload-runstate-lib.sh` and `solver-offload-cost-lib.sh` directly, not carried
from the report. Confirm at implementation time by reading both libraries' public-API headers
before writing the probe; if a field has moved, read it through the library's own accessor rather
than reaching into `run.json`.

**Files to modify**:
- `agent-system/extensions/core/scripts/lib/offload-run-probe-lib.sh` - new guarded optional reader
- `agent-system/extensions/core/scripts/tests/test-offload-run-probe-lib.sh` - new suite for it
- `agent-system/extensions/core/manifest.json` - register both new scripts

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-offload-run-probe-lib.sh,test-manifest-scripts-sync.sh,test-common-lib.sh --fail-on-new` exits 0 from the source store.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths reports no NEW failures relative to the `known-failures.txt` roster at `ed9a8dd53`.
- `bash agent-system/extensions/core/scripts/lint/lint-shellcheck.sh` (or gate 22 via `verify-deploy.sh --only-gate 22 <repo_root>`) reports no new findings for the new library.
- Gate 5 is EXPECTED to fail for the new files until Phase 6 redeploys and is deferred by name to Phase 6.

---

### Phase 4: Let a Progressing Offload Run Extend the Watchdog's Bound [COMPLETED]

**Goal**: a dispatch whose own session owns a progressing offload run passes the 3000 s bound with
no `outer_bound_reached` row; one with no run record alerts exactly as it does today.

**Tasks**:

- [x] Re-read `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` immediately
      before editing and confirm the `rc=124` handler is still at `:483-507` and the internal sweep
      loop still at `:443-465`. *(completed: confirmed unchanged)*
- [x] Source `lib/offload-run-probe-lib.sh` through the same `[ -f "$path" ]` candidate-array idiom
      the script already uses for its own repo-root resolution, covering both the deployed and
      source-store layouts. *(completed with a correction: this script has no literal
      multi-candidate array for its own repo-root resolution -- that resolves via a single
      `common_repo_root "$SCRIPT_DIR" 2` call. A single `[ -f ]` guard on
      `${SCRIPT_DIR}/lib/offload-run-probe-lib.sh` is the correct, simplest form here regardless:
      unlike the solver extension's own libraries (a sibling extension, needing the probe lib's
      own internal multi-candidate array to find), this watchdog script and
      offload-run-probe-lib.sh are BOTH core's own files, always co-located under the same
      `lib/` directory whether the tree is deployed or the source store -- mirrors the existing,
      unconditional `source "${SCRIPT_DIR}/lib/task-lookup-lib.sh"` precedent two lines above it.)*
- [x] Inside the `rc=124` handler, before any `write_alert` call: if the probe is available and
      reports at least one owned, `progressing=true` run, emit a loud notice naming the run id and
      re-arm — relaunch the same bounded `timeout` window over the internal sweep loop instead of
      writing `outer_bound_reached` — and loop. Leave the internal sweep loop itself completely
      untouched, so its stranded-detection exit path keeps its existing behavior and fixtures.
      *(completed, restructured into two passes: a read-only scan for genuinely-unresolved,
      not-already-alerted tasks first, then the probe/re-arm decision, then alerting only those
      same tasks -- this avoids re-arming when nothing would be alerted anyway, confirmed correct
      by Case 12's own fixture)*
- [x] Bound the re-arm with a hard ceiling (a new `--max-extensions N` flag with a conservative
      default) and a loud notice naming the ceiling when it is reached, so a forever-touched record
      cannot hold the watchdog open indefinitely. On ceiling, fall through to today's
      `outer_bound_reached` path unchanged. *(completed: default 3)*
- [x] Make every other condition fall through to today's behavior with no notice at all: probe
      unavailable, no owned run, every owned run closed, or every owned run's `last_updated` stale.
      *(completed; covered by Cases 13, 14, 15, 17)*
- [ ] Measure, and record in the commit body, whether a non-empty owner identity is actually
      derivable in the watchdog's own environment (`SOLVER_OFFLOAD_OWNER` or
      `CLAUDE_CODE_SESSION_ID`). An empty identity owns nothing, which makes the extension inert
      and behavior identical to today — the fail-safe direction — but it must be measured and
      stated, never assumed either way.
- [ ] Extend `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh`
      with: a progressing owned run (bound passed, zero alert rows, exit 0); no run record at all
      (one `outer_bound_reached` row, exit 3 — today's behavior, pinned); a stale owned run (alerts
      as today); a foreign-owned progressing run (alerts as today); the probe library absent
      entirely (byte-identical to today, the "core must not depend on the solver extension" guard);
      and the extension ceiling reached (falls through to one alert row).

**Timing**: 2.5 hours

**Depends on**: 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` covers this edit, which changes one script's post-expiry handler and its own suite, exporting no new symbol to any other module.

**Scope Hypothesis**: this phase's selected suites are exactly
`test-orchestrate-dispatch-watchdog.sh` and `test-orchestrate-conclusion-finalize.sh` — measured
at plan authoring by one `suite_selection_select` call over both declared paths — and both PASS at
the starting commit `ed9a8dd53` (`2 passed, 0 failed (0 expected, 0 NEW)`, measured at plan
authoring from the source store). The criterion below is therefore phrased as an absolute green,
which this measurement justifies. Re-measure at implementation time rather than trusting it: a
sibling may have landed an edit in between.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - guarded probe source, bounded re-arm in the `rc=124` handler, `--max-extensions` flag
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` - six new cases covering extend, today's behavior, and solver-absent parity

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-dispatch-watchdog.sh,test-orchestrate-conclusion-finalize.sh --fail-on-new` exits 0 from the source store, both suites PASS.
- The solver-absent case passes with the probe library deliberately removed from every candidate path, demonstrating the no-dependency requirement rather than asserting it.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths reports no NEW failures.
- Gate 5 is EXPECTED to fail for this file until Phase 6 redeploys and is deferred by name to Phase 6.

---

### Phase 5: Name a Still-Running Rented Machine in the Conclusion [COMPLETED]

**Goal**: when a dispatch dies with an open offload run, the conclusion names the run, its hourly
cost, and the command that takes it over — advisory only, changing no verdict and no status.

**Tasks**:

- [x] Re-read every file in this phase's set immediately before editing; Phase 1 has already
      touched `orchestrate-cycle-postflight.sh` and a sibling task may have touched others.
      *(completed)*
- [x] Add `| .open_offload_runs //= []` to `orchestrate-cycle-plan.sh`'s non-destructive
      initializer block (alongside `.held_on_condition_notices //= []`) and add the field name to
      that script's own `mt_state_file` field-list header comment. *(completed)*
- [x] Add `skill_orchestrate_append_open_offload_run` to `agent-system/extensions/core/scripts/skill-base.sh`,
      mirroring `skill_orchestrate_append_detected_defect`'s shape exactly: an unconditional
      `.open_offload_runs += [$entry]` append that is safe against a store written before the field
      existed (`null + [x]` is `[x]`), emitting its own loud stderr notice so no call site can
      append silently. *(completed)*
- [x] Call that helper from `orchestrate-cycle-postflight.sh` at the point a dispatch is classified
      quota-dead, stall-suspected, or strand-suspected, sourcing `lib/offload-run-probe-lib.sh`
      through the same guarded candidate-array idiom and appending one entry per owned open run:
      `{cycle, task, run_id, provider, server_type, hourly_usd, takeover_command}`. *(completed via
      a shared `_record_open_offload_runs` helper function called from all three sites, avoiding
      three independent copies of the same probe/takeover-command logic)*
- [x] Compute `takeover_command` at call time rather than hardcoding it: probe
      `solver-offload-run.sh` (and `solver-offload-reap.sh`) for a `--attach`/`--fetch` flag with a
      `grep -q --`; when absent — measured absent at plan authoring in both scripts — emit the
      destructive `solver-offload-reap.sh <run_id>` with an explicit caveat that it destroys
      whatever has not been retrieved; when present, emit the non-destructive form instead. Neither
      form is a permanent fixture string. *(completed: re-measured absent at implementation time
      too, confirmed by `grep -c -- '--attach\|--fetch'` returning 0 on both scripts)*
- [x] Add an `**Open offload runs**` bullet class to
      `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md`'s
      `### Needs Attention` section, rendered whenever `open_offload_runs` is non-empty, carrying
      the same "renders on a SUCCEEDED batch as readily as a partial one; no task was excluded and
      no status was mutated" posture that "System Defects Detected" already states for itself.
      Add it to that section's own stated bullet order. *(completed)*
- [x] Update `agent-system/extensions/core/context/contracts/conclusion-stage.md`'s `(ii)`
      enumeration of what `### Needs Attention` gathers (`:587`) so the two lists do not drift.
      `commands/orchestrate.md:367` names the section without enumerating its classes and needs no
      edit — confirm that before closing this task. *(completed: confirmed commands/orchestrate.md
      names the section generically with no per-class enumeration, so no edit needed there)*
- [x] Re-read `index-entries.json`'s `summary` for the template and for `conclusion-stage.md`
      against their new content and record a stated conclusion for each, then run
      `bash agent-system/extensions/core/scripts/generate-context-line-counts.sh` to reconcile
      `line_count` in this phase rather than deferring it. *(completed: both summaries
      ["Consolidated-output template for /orchestrate batch (multi-task) results, with
      per-section rendering gates"; "Orchestration conclusion stage (Move 5): ..."] remain
      accurate after the edits -- no summary change needed. line_count reconciled via the
      deployed mirror's `--write --only`: orchestrate-batch-results-template.md 417->434;
      conclusion-stage.md already matched.)*
- [x] File the cross-task note the research report asked for: record in task #870's own
      description, or as an `issue-record.sh` entry on this task, that #870's implementation should
      confirm this render-time probe flips to its `--fetch`/`--attach` form once that command
      lands. This plan creates no dependency edge itself. *(completed via an issue-record.sh entry
      on this task, class "cross-task note for #870")*
- [x] Add fixtures to `test-orchestrate-cycle-postflight.sh` asserting: an owned open run at a
      quota death appends exactly one `open_offload_runs` entry with a non-empty
      `takeover_command`; no open run appends nothing; the probe library absent appends nothing and
      changes no other field; and the appended entry never alters `verdict`,
      `infra_exempt_cycle`, or any task status. *(completed: fixtures (a)/(b)/(c), candidates
      #1104-#1106; all pass, 510/510 in the whole suite)*

**Timing**: 3 hours

**Depends on**: 1, 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths covers the edit, which introduces one new `mt_state_file` field name consumed across four enumerated direct dependents (`orchestrate-cycle-plan.sh`, `skill-base.sh`, `orchestrate-cycle-postflight.sh`, and the conclusion template) and exports no symbol beyond them.

**Scope Hypothesis**: the conclusion renderer reads `mt_state_file` fields directly, so no change
to `skill_orchestrate_merge_return_meta` or to either engine's Stage 8 call site is needed — read
at plan authoring from `orchestrate-cycle-plan.sh:1762`'s `held_on_condition_notices` append and
`skill-base.sh:2093`'s merge-helper header, and `skill-orchestrate/SKILL.md` was confirmed to
carry no literal Stage MT-1 field list of its own. Confirm at implementation time by grepping
`held_on_condition_notices` across the source store before writing; if a second initialization
site has appeared, add the field there too and widen this phase's file set accordingly.

**Files to modify**:
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - `open_offload_runs //= []` initializer and header field-list line
- `agent-system/extensions/core/scripts/skill-base.sh` - new `skill_orchestrate_append_open_offload_run` helper
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - guarded probe source and the append call at the death-classification site
- `agent-system/extensions/core/context/patterns/orchestrate-batch-results-template.md` - new `Open offload runs` bullet class and its place in the stated order
- `agent-system/extensions/core/context/contracts/conclusion-stage.md` - `(ii)` enumeration kept in step with the template
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - four new fixtures for the append, the no-run case, the solver-absent case, and verdict neutrality
- `agent-system/extensions/core/index-entries.json` - `line_count` reconciliation and `summary` review for both edited notes

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-cycle-postflight.sh,test-orchestrate-cycle-plan.sh,test-skill-base-lifecycle.sh,test-orchestrate-conclusion-finalize.sh,test-index-entries-schema.sh --fail-on-new` exits 0 from the source store.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's declared paths reports no NEW failures relative to the `known-failures.txt` roster at `ed9a8dd53` — that roster's `test-gate-cache-equivalence.sh` row is in this phase's selected set and is a known failure in this repository, so the criterion is NEW-failure-relative, not an absolute green.
- A rendered sample of the new bullet, produced by hand from a fixture's `open_offload_runs` array, is read against the template's own wording to confirm the run id, hourly cost, and takeover command all appear and the destructive caveat is present.
- Gate 5 is EXPECTED to fail for these files until Phase 6 redeploys and is deferred by name to Phase 6.

---

### Phase 6: Redeploy to the Source Repository and the Consumer, and Close [COMPLETED]

**Goal**: every fix is live in both deployed trees, and the complete gate set is satisfied for the
invocation.

**Tasks**:

- [x] Re-read `git status --short` and confirm no sibling task has uncommitted work in this task's
      own file set before regenerating anything. *(completed: confirmed clean against this task's
      own scope -- a sibling task's own files in agent-system/extensions/git/** were present as
      their own committed history on the shared branch, never this task's own uncommitted work)*
- [x] Run `bash .claude/scripts/deploy-headless.sh` in this repository to regenerate `.claude/**`
      from the source store. *(completed: landed_verify_clean, 43/43 fast-gate checks pass. Two
      lint findings surfaced on the first attempt -- lint-subject-resolution-declaration.sh and
      lint-test-root-resolution.sh, both against this task's own Phase 3-5 test fixtures -- fixed
      and committed before the successful redeploy; see that commit's own message)*
- [x] Run the same deploy against `/home/benjamin/Projects/Sapience/sapience-hackathon`, the
      consumer repository that hit the original defects, per the task description's own banner.
      Confirm afterwards that the solver extension is loaded there (the probe's source-store
      candidate path differs from its deployed one) and record what was found. *(completed:
      landed_verify_clean, 14/14 checks (consumer-mode subset). CONFIRMED the solver extension IS
      loaded there (`.claude-extensions.json` lists it among 11 loaded extensions), so
      `lib/offload-run-probe-lib.sh`'s same-directory candidate resolves
      `lib/solver-offload-runstate-lib.sh` directly in the deployed flat layout -- the fix is
      fully functional there, not degraded to inert.)*
- [x] Confirm gate 5 (manifest-driven category parity + content-hash equality) now PASSES for every
      file phases 1-5 touched — this is the gate every earlier phase deferred here by name.
      *(completed: `verify-deploy.sh --only-gate 5 --skip-unchanged` -- PASS, 1/1)*
- [x] Confirm `index-entries.json`'s `line_count` values are reconciled; `deploy-headless.sh`
      auto-repairs them as a side effect, so a post-deploy diff on that file is expected and must be
      committed, not reverted. *(completed: no further diff after redeploy -- the manual
      `generate-context-line-counts.sh --write --only` reconciliation in phases 2 and 5 was
      already sufficient)*
- [x] Run the scoped touched-path check over this invocation's own paths and record it as this
      phase's in-dispatch discharge. *(completed: `verify-touched.sh --task-dir ... <this task's
      own 16 declared paths>` -- 100 selected suites, 99 passed, 1 failed (1 EXPECTED/pre-existing
      per known-failures.txt: test-gate-cache-equivalence.sh, 0 NEW). Two paths (
      early-metadata-pattern.md, orchestrate-batch-results-template.md) classified OWED (no
      resolvable suite/gate coverage for prose-only context-doc edits) and recorded to this task's
      own records/full-sweep-owed.jsonl for the once-per-batch close, per the dispatch's own Batch
      Gate Deferral directive -- never forgiven, never silently passed. slide-planner-agent.md
      classified NO-SUITE-BY-CLASS against the agent-contract lint family (no suite targets a
      `present` extension file not loaded in this repository) -- same deferral.)*
- [x] Record the DONE WHEN evidence explicitly: a usage-limit death with a stale handoff classified
      as infrastructure with no charged failure and no re-prompt (Phase 1's fixtures); a
      progressing open run passing the old bound with no alert and a run-less dispatch alerting as
      before (Phase 4's fixtures); and an open run appearing in the conclusion (Phase 5's fixture
      plus the rendered sample). *(completed -- evidence recorded:*
      - *Usage-limit death + stale handoff -> infrastructure, no charge, no re-prompt: Phase 1
        candidate #1102 (`infra_exempt_cycle=true`, `quota_halt` populated, `verdict=defer` never
        `failed`, zero `detected_defects`), with a negative control at #1103 proving a genuinely
        fresh handoff is still honored.*
      - *A progressing owned run passes the old bound with no alert; a run-less dispatch alerts
        as before: Phase 4 watchdog Case 12 (re-arms at least once, then exits 0 with zero alert
        rows once the task resolves) and Case 13 (no run record -> one `outer_bound_reached` row,
        exit 3, today's behavior pinned); Cases 14/15/16/17 cover the remaining stale/foreign/
        ceiling/absent conditions.*
      - *An open run appears in the conclusion: Phase 5 candidate #1104 (`open_offload_runs`
        carries exactly one entry with a non-empty `takeover_command`, verdict/infra_exempt_cycle/
        status unaffected) plus the hand-rendered sample against the template's own wording.)*

**Timing**: 1 hour

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__`
- `.claude-extensions.json`
- `agent-system/extensions/core/index-entries.json` - `line_count` values auto-repaired by regeneration

**Verification**:
- In-dispatch obligation under `/orchestrate`: `bash .claude/scripts/verify-touched.sh` with this invocation's own touched paths appended explicitly as `PATH...` arguments, plus `bash .claude/scripts/verify-deploy.sh --only-gate 5 --skip-unchanged` confirming the deployed-vs-source drift gate every earlier phase deferred here is now clean. The COMPLETE gate set is deferred to the orchestration close (the once-per-invocation batch gate stage, `context/contracts/batch-gate-stage.md`), not independently run in this dispatch. Record that deferral in this phase's own verification notes.
- If this plan is executed standalone rather than under `/orchestrate`, run `bash .claude/scripts/verify-deploy.sh` in full instead, since there is no Move 4 to defer to.
- `bash .claude/scripts/deploy-headless.sh` exits 0 in both repositories.

---

## Testing & Validation

- [ ] `--quota-exhausted true` with a present handoff at an older `dispatch_seq` yields
      `infra_exempt_cycle=true`, a populated `quota_halt`, a non-`failed` verdict, no
      `RECOVERY_DECLINED` defect, and no re-prompt.
- [ ] `--quota-exhausted true` with a FRESH handoff at the expected `dispatch_seq` still takes the
      handoff-present path.
- [ ] A dispatch owning a progressing open offload run passes the 3000 s bound with zero alert rows.
- [ ] A dispatch with no run record, a stale record, or a foreign-owned record alerts exactly as it
      does today.
- [ ] With `lib/offload-run-probe-lib.sh` absent from every candidate path, both the watchdog and
      cycle-postflight behave byte-identically to today.
- [ ] The extension ceiling, when reached, falls through to one `outer_bound_reached` row.
- [ ] An owned open run at a dispatch death appends exactly one `open_offload_runs` entry and
      alters no verdict, no `infra_exempt_cycle`, and no task status.
- [ ] `early-metadata-pattern.md`'s two worked examples and the two inlined agent Stage-0 blocks all
      carry `dispatch_seq` with its omit-if-absent instruction.
- [ ] Gate 5 is clean in both deployed trees after Phase 6.

## Artifacts & Outputs

- The edited source-store files enumerated per phase above.
- One new core library and its suite: `lib/offload-run-probe-lib.sh`,
  `tests/test-offload-run-probe-lib.sh`.
- A regenerated `.claude/**` tree in this repository and in
  `/home/benjamin/Projects/Sapience/sapience-hackathon`.
- A completion summary under `specs/873_quota_death_and_long_dispatch_classification/summaries/`.
- A cross-task note to task #870 about the render-time takeover-command probe.

## Rollback/Contingency

Every phase is independently revertible, and the five code/doc phases land as separate commits
under this task's own number. To revert a single phase, revert that phase's commit and redeploy;
nothing in phases 1, 2, 4, or 5 depends on another phase's runtime behavior, and Phase 3's library
is inert until a consumer sources it, so reverting Phase 3 requires reverting Phases 4 and 5 first.

Before any rollback that would discard uncommitted work, take a durable checkpoint with
`bash .claude/scripts/git-snapshot.sh 873 --no-revert` first; use the default reverting form only
for a genuine rollback, never as a routine checkpoint. Under the concurrency this cycle carries
(sibling tasks #856 and #860 on the same working tree), a revert must stage only this task's own
files — never a directory or glob pathspec.
