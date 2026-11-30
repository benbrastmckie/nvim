# Implementation Plan: Task #740

- **Task**: 740 - file_scope widening without status transition
- **Status**: [IMPLEMENTING]
- **Effort**: 6.5 hours
- **Dependencies**: None
- **Research Inputs**: specs/740_file_scope_widening_without_status_transition/reports/01_file_scope_widening_without_status.md
- **Artifacts**: plans/01_file-scope-widening-without-status.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Starting commit**: `1d0b67800`

## Overview

Two independent mechanisms land in `agent-system/extensions/core/scripts/update-task-status.sh`.
First, a scope-widening invocation that performs no status transition: `--file-scope-add` becomes
valid on `preflight <N> implement`, which on a task already at `implementing` resolves to the
script's existing `state_is_noop` branch and performs only the `file_scope` union-merge. Second, a
lead-call gate on the finalizing `postflight <N> implement` write, so a dispatched implementer's
own direct invocation is refused with a distinct exit code and a recorded defect rather than
silently completing a task mid-flight. The gate's cooperative signal is exported first, at every
legitimate call site, so the refusal never lands on a red tree. Agent and standards contracts are
then updated to name the scope-widening call as the sanctioned mid-dispatch remedy and to state
the postflight prohibition explicitly.

### Research Integration

The research report's mechanical trace is confirmed against live source at starting commit
`1d0b67800` and is the foundation of Phase 1: the `--file-scope-add` allow-list at
`scripts/update-task-status.sh:394` is the sole blocker; `map_status()` resolves
`preflight:implement` to `implementing` (line 519) and `postflight:implement` unconditionally to
`completed` (line 522); `state_is_noop` (line 693) plus the no-op branch's own `FILE_SCOPE_ADD`
arm (lines 1186-1203) already perform the union-merge with no status, plan-file, or gate side
effects; and the real (non-no-op) write branch (lines 1309-1317) merges `file_scope` inside the
same single `state-write.sh` invocation. The PHASE 0.5 deploy gate (exit 6) and PHASE 0.6 landing
gate (exit 7) are both scoped to `operation==postflight && target_status==implement`, so a
`preflight:implement` widening call reaches neither.

One research claim is corrected here. The report states that `skill-base.sh`'s
`skill_postflight_update()` is the sole issuer of the finalizing `postflight ... implement` write.
A fresh grep at plan time found three further direct issuers that bypass that function entirely:
`scripts/reconcile-task-status.sh:685` and `:745`, `scripts/command-gate-out.sh:203` (when
`status_token` is `implement`), and `scripts/orchestrator-postflight.sh:339` (whose own Stage 7
header records that the script has no current caller). The lead-call signal must therefore be
exported at four sites, not one; wiring only `skill-base.sh` would make reconciliation self-heal
refuse. This correction is what makes Phase 2 a separate, ordered phase rather than a line inside
Phase 3.

Research Recommendation 2 (have `git-commit-phase.sh` invoke the new call itself at
containment-drop time) is **rejected** — see Decisions below.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

`roadmap_flag` is not set on this dispatch; no roadmap phases are added. `specs/ROADMAP.md` was
not consulted or modified.

### Premise Re-Validation

The dispatch's `## Premise Re-Validation` section flagged the whole task description as one
trigger-class line. Result, stated explicitly:

- **Confirmed unchanged against live source.** `--file-scope-add` is accepted only on
  `operation==postflight` with `target_status` in `{research, plan, implement}`
  (`scripts/update-task-status.sh:394`), and `postflight:implement` resolves unconditionally to
  `STATE_STATUS="completed"` (line 522). No accepted pair widens `file_scope` on an
  implement-phase task without also completing it. The mechanism the description names is real.
- **Confirmed and sharpened.** The description's "so `git-commit-scoped.sh`'s containment check
  will stage it" is the live gap: `git-commit-scoped.sh`'s V10 containment guard is `--task <N>`
  opt-in and reads the still-unwidened `file_scope` (that script's header, V10 note, and lines
  559-597), so the scoped-follow-up-commit remedy
  `agents/general-implementation-agent.md` currently prescribes is itself vetoed at site 3 unless
  the caller drops `--task`, which also disables the V5/V9/V10 ledgers. Phase 4 repairs that
  instruction.
- **Not re-verified, and not re-verifiable from this repository.** The two consumer-repo
  observations ("4 of 20 phases open"; "a later implementer ... ran the same call") are carried
  from an external repository's run, recorded 2026-11-28. No artifact available here can confirm
  them. Nothing in this plan depends on either figure being exact: Phase 3's gate closes the gap
  for any direct caller of the finalizing write, whatever its provenance.

## Goals & Non-Goals

**Goals**:
- A `file_scope` widening invocation callable while an implement task is in flight that performs
  no status transition.
- The finalizing `postflight <N> implement` write refuses, with a distinct exit code and a
  recorded defect, when it does not come from a known lead-side call site.
- Every legitimate lead-side issuer of that write continues to work unchanged.
- An operator/test escape hatch for a deliberate manual invocation, loud rather than silent.
- `agents/general-implementation-agent.md` and the standards files that carry the containment
  narrative name the new call as the sanctioned mid-dispatch remedy.

**Non-Goals**:
- Auto-widening `file_scope` from inside `git-commit-phase.sh` at containment-drop time
  (rejected — see Decisions).
- A new `system-defect-record.sh` defect class, which would require editing
  `context/patterns/system-defect-discrimination.md`, a concurrent sibling task's declared
  territory.
- Any change to `git-commit-scoped.sh`'s own V10 containment semantics.
- Updating the fourteen extension implementation agents individually (see Phase 4's Scope
  Hypothesis).
- Any change to `map_status()`, `state_is_noop`, or the no-op write branch's logic.

## Decisions

1. **`preflight:implement --file-scope-add` is allowed unrestricted, not restricted to a status
   no-op.** The alternative — mirroring `--depends-on-add`'s own "must resolve to a status no-op"
   restriction (line 706) — would guarantee the no-transition property absolutely, at the cost of
   refusing the genuinely useful atomic case (set `file_scope` in the same write as a real
   `planned -> implementing` transition), which the real write branch already supports correctly.
   Chosen instead: allow the pair, and emit a loud stderr NOTICE whenever such a call is NOT a
   status no-op, so a transition that rides along is never silent. The agent-facing contract
   (Phase 4) documents only the in-flight no-op use.
2. **Reject research Recommendation 2 (auto-widen from `git-commit-phase.sh`).** Widening
   `file_scope` automatically at the moment the Containment Self-Check drops a path would make
   containment self-defeating: any path an agent touched would be admitted on the next attempt,
   which is precisely the guard the check exists to provide. It also buys nothing for the commit
   that just ran — that commit has already been made without the path. Keeping the call
   agent-initiated preserves the judgment step while still closing the gap.
3. **Reuse the existing `STATE_SYNC_DIVERGENCE` defect class rather than minting a new one.** The
   `--defect-class` enum in `scripts/system-defect-record.sh:191-202` is closed at seventeen
   values and its narrative lives in `context/patterns/system-defect-discrimination.md`, which is
   in concurrent sibling task 570's declared `file_scope`. A state write that diverges from the
   lifecycle's own truth is squarely within `STATE_SYNC_DIVERGENCE`; minting a value would both
   collide on territory and widen scope for no mechanical gain.
4. **Refuse by default, rather than proceed-with-a-recorded-defect.** The task description leaves
   this open. Refusal is chosen because it is the only arm that actually prevents the observed
   failure mode, and because the residual risk the research named (silently breaking a legitimate
   manual invocation) is removed by the explicit operator override in Phase 3 — the refusal fails
   loud and names its own remedy, so nothing degrades silently. The defect record fires on the
   refusal, so the refuse and record arms are combined rather than traded off.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Phase 3's refusal lands before Phase 2's exports, breaking reconciliation self-heal and gate-out repair | H | M | Phase 2 is ordered strictly before Phase 3 and is a pure additive export with no behavior change, so no intermediate commit is ever red. Phase 3's own task list re-greps for issuers before adding the refusal. |
| A fifth, unenumerated issuer of the finalizing write exists and starts refusing | H | L | Phase 3's first task is a fresh repo-wide re-grep for `update-task-status.sh postflight` (not a reuse of this plan's enumeration) plus a `skill_postflight_update` symbol grep, and wires any newly-found site before the gate goes in. The documented operator override is the fallback if one is still missed in a consumer repo. |
| The operator override becomes an agent's workaround for the refusal | M | M | The override is named as operator-only in the script header and explicitly prohibited to agents in the Phase 4 contract text, following the `GUARD_ALLOW_HISTORY_REWRITE=1` precedent's own framing in `rules/git-workflow.md`. |
| Concurrent sibling edits in the shared working tree produce a foreign failure attributed to this task | M | H | Four sibling plan dispatches are live this cycle. Every phase's verification is scoped via `verify-touched.sh` over that phase's own `Files to modify` paths, and the four suite baselines below are recorded at the starting commit so a foreign failure is distinguishable. Per the dispatch's territory note, an unexpected failure outside this task's `file_scope` is treated as possibly a sibling's in-flight edit. |
| `preflight:implement` called on a task not yet implementing silently transitions it | L | L | Decision 1's loud stderr NOTICE on the non-no-op path, pinned by a test in Phase 1. |

### Recorded plan-time baselines (starting commit `1d0b67800`)

Measured directly at plan time, not inherited:

| Suite | Result |
|-------|--------|
| `test-update-task-status.sh` | 85 passed, 0 failed |
| `test-skill-base-lifecycle.sh` | 72 passed, 0 failed |
| `test-reconcile-handoff-status.sh` | 20 passed, 0 failed |
| `test-gate-out-self-attribution.sh` | 11 passed, 0 failed |

All four are green at the starting commit, so every phase criterion below is phrased absolutely
rather than baseline-relative. Should any of these be non-green when the implementer measures at
its own dispatch start, the criterion for that suite becomes baseline-relative against the
implementer's own measurement, and the discrepancy is recorded via `issue-record.sh` rather than
absorbed.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 1, 3 |
| 4 | 5 | 1, 2, 3, 4 |

Phases within the same wave can execute in parallel.

---

### Phase 1: Scope-Widening Invocation (`preflight:implement --file-scope-add`) [COMPLETED]

**Goal**: `bash .claude/scripts/update-task-status.sh preflight <N> implement <session_id>
--file-scope-add='["path"]'` becomes a valid, accepted call that widens `file_scope` and, on a
task already at `implementing`, performs no status transition.

**Tasks**:
- [x] Re-read `scripts/update-task-status.sh` lines 383-397 immediately before editing (concurrent
      siblings share this tree), then widen the `--file-scope-add` allow-list condition so the
      pair `operation==preflight && target_status==implement` is also accepted alongside the three
      existing postflight pairs. Update the refusal message to name all four permitted
      combinations, not three. *(completed)*
- [x] Add the non-no-op NOTICE (Decision 1): when `operation==preflight &&
      target_status==implement && FILE_SCOPE_ADD_LEN -gt 0 && state_is_noop != true`, emit one
      stderr line naming the task, the status it transitioned from, and the status it transitioned
      to, so a widening call that also moved status is never silent. Place it alongside the
      existing `emit_file_scope_notice` convention; it must have no stdout output and no
      exit-code effect. *(completed)*
- [x] Extend the `# Optional flag: --file-scope-add=<json-array>` header-comment block (lines
      66-102) with the fourth consumer point, stated as NO-STATUS-TRANSITION and additive-only,
      and naming explicitly that on a no-op replay it carries none of the real transition's
      status, `last_updated`/`session_id`, plan-file, or PHASE 0.5/0.6 gate side effects (the
      mitigation the research report's first risk asked for). *(completed)*
- [x] Add tests to `scripts/tests/test-update-task-status.sh`: (a) `preflight <N> implement` with
      `--file-scope-add` against an `implementing` task merges the paths and leaves `status`,
      `last_updated`, and `session_id` byte-identical; (b) the same call is idempotent on repeat;
      (c) the same call against a `planned` task performs the real transition, merges the paths in
      the same write, and emits the NOTICE; (d) a malformed value is still a hard exit 1; (e) the
      refusal message for a still-invalid pair (e.g. `preflight <N> research --file-scope-add`)
      names all four permitted combinations. *(completed: new Case 19 (a/b/c/d sub-cases) plus rewritten Case 11's 11f sub-case for the real-transition+NOTICE case)*
- [x] Run the suite and confirm it is green. *(completed: 94 passed, 0 failed)*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two declared paths is the covering check — it resolves them to their full mapped suite set
itself and runs that narrowed battery, and the edit changes no symbol or signature outside this one
script.

**Scope Hypothesis**: the change is hypothesized to be confined to the one allow-list condition at
line 394, its refusal message, one new NOTICE emission, and the header-comment block at lines
66-102 — no edit to `map_status()`, `state_is_noop`, or either write branch. Confirm at
implementation time by diffing the final hunks against that list; if any write-branch edit turns
out to be required, record it via `issue-record.sh` before proceeding.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - widen the `--file-scope-add`
  allow-list to accept `preflight:implement`; update the refusal message; add the non-no-op
  NOTICE; extend the flag's header-comment block
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - five new cases per
  the task list above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-update-task-status.sh` reports 0 failed
  and a passed count of at least 90 (baseline 85 plus the five new cases).
- A manual `--dry-run` probe of the new pair against a fixture task at `implementing` prints the
  no-op line and no transition.
- `bash agent-system/extensions/core/scripts/verify-touched.sh
  agent-system/extensions/core/scripts/update-task-status.sh
  agent-system/extensions/core/scripts/tests/test-update-task-status.sh` prints its narrowed
  verdict with no failures.

---

### Phase 2: Export the Lead-Call Signal at Every Legitimate Issuer [COMPLETED]

**Goal**: every lead-side call site that issues `update-task-status.sh postflight <N> implement`
exports `UPDATE_TASK_STATUS_LEAD_CALL=1` scoped to that one invocation. No behavior changes yet —
this phase is deliberately a pure additive export so the Phase 3 refusal never lands on a red
tree.

**Tasks**:
- [x] Re-read each target file immediately before editing it. *(completed)*
- [x] `scripts/skill-base.sh:1124` — set the variable on the invocation itself (prefix-assignment
      form, `UPDATE_TASK_STATUS_LEAD_CALL=1 bash .claude/scripts/update-task-status.sh ...`), never
      a bare `export` that would leak into every later child of the function. *(completed)*
- [x] `scripts/command-gate-out.sh:203` and `:305` — same prefix-assignment form on both
      invocations (`:203` passes `$status_token`, which can be `implement`; `:305` is the retry of
      the same write). *(completed)*
- [x] `scripts/reconcile-task-status.sh:685` and `:745` — same form on both `implement` arms. Also
      apply it to `:523`, `:612`, `:651`, `:791`, and `:825` so the signal is uniform across this
      script's issuers rather than selectively present, even though only the two `implement` arms
      are gate-relevant. *(completed: a fresh grep found 7 invocation lines here, not the
      hypothesized 6 -- all 7 wired; see issue log)*
- [x] `scripts/orchestrator-postflight.sh:339` — same form, applied defensively: this script's own
      Stage 7 header records that it has no current caller and that `implement` did its write
      inline, so the site is historical, but the export costs nothing and removes it as a future
      trap. *(completed)*
- [x] Confirm by grep that every `update-task-status.sh postflight` invocation in non-test
      source now carries the prefix assignment, and that no invocation acquired a bare `export`. *(completed)*
- [x] Run the three affected suites and confirm they are green (no behavior change is expected,
      so any failure here is a real regression in the edit). *(completed: 72/0, 20/0, 11/0 -- unchanged from baselines)*

**Timing**: 1 hour

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's four script paths is the covering check — it resolves all four to their full mapped suite
set itself and runs that narrowed battery, and a prefix-scoped environment assignment changes no
signature any other module reads.

**Scope Hypothesis**: ten invocation lines across four scripts are hypothesized to need the prefix
assignment (1 in `skill-base.sh`, 2 in `command-gate-out.sh`, 6 in `reconcile-task-status.sh`, 1 in
`orchestrator-postflight.sh`). Confirm at implementation time with a fresh `grep -rn
"update-task-status.sh postflight" --include=*.sh` over the source store excluding `tests/`, and
wire any site this list missed rather than treating the list as closed.

**Files to modify**:
- `agent-system/extensions/core/scripts/skill-base.sh` - prefix-assign the signal on the single
  invocation inside skill_postflight_update()
- `agent-system/extensions/core/scripts/command-gate-out.sh` - prefix-assign on both gate-out
  invocations
- `agent-system/extensions/core/scripts/reconcile-task-status.sh` - prefix-assign on all six
  invocations
- `agent-system/extensions/core/scripts/orchestrator-postflight.sh` - prefix-assign on the
  Stage 7 invocation

**Verification**:
- `grep -rn "update-task-status.sh postflight" --include=*.sh agent-system/extensions/core/scripts
  | grep -v "/tests/"` shows every matched invocation carrying `UPDATE_TASK_STATUS_LEAD_CALL=1`,
  and `grep -rn "export UPDATE_TASK_STATUS_LEAD_CALL"` returns nothing.
- `bash agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` reports 72
  passed, 0 failed; `test-reconcile-handoff-status.sh` reports 20 passed, 0 failed;
  `test-gate-out-self-attribution.sh` reports 11 passed, 0 failed (all unchanged from the recorded
  baselines, since this phase introduces no behavior change).
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four paths
  prints its narrowed verdict with no failures.

---

### Phase 3: Lead-Call Gate on the Finalizing `postflight:implement` Write [COMPLETED]

**Goal**: `update-task-status.sh postflight <N> implement` refuses with a new distinct exit code,
writes nothing, and records a `STATE_SYNC_DIVERGENCE` defect non-blockingly, unless
`UPDATE_TASK_STATUS_LEAD_CALL=1` or the operator override is present.

**Tasks**:
- [x] Fresh re-grep for issuers before touching the script: `grep -rn
      "update-task-status.sh postflight"` over the source store (excluding `tests/`) and `grep -rn
      "skill_postflight_update"` repo-wide. Wire the Phase 2 prefix assignment into any site this
      plan's enumeration missed, as part of this phase, before adding the refusal. *(completed: no new sites found)*
- [x] Re-read `scripts/update-task-status.sh` immediately before editing. *(completed)*
- [x] Add the gate, placed before any state write and before the PHASE 0.5 deploy gate so a
      refusal is strictly cheaper than the gates it precedes: when `operation==postflight &&
      target_status==implement` and neither `UPDATE_TASK_STATUS_LEAD_CALL=1` nor
      `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` is set, print a refusal naming (a) that the finalizing
      write is lead-owned, (b) the `preflight <N> implement --file-scope-add` call as the
      sanctioned in-flight alternative for a scope widening, and (c) the operator override by
      name, then exit with the new code. Write nothing: no `state-write.sh` call, no plan-file
      stamp. *(completed: PHASE 0.4 block)*
- [x] Choose the next free exit code (8 — codes 0-7 are taken per the header's exit-code block at
      lines 27-56; confirm by re-reading that block rather than trusting this number) and document
      it there in the same style as codes 6 and 7, stating that no state.json write and no
      plan-file status stamp occurred. *(completed)*
- [x] On refusal, call `scripts/system-defect-record.sh` non-blockingly with `--defect-class
      STATE_SYNC_DIVERGENCE`, `--detecting-site
      "update-task-status.sh:postflight-implement-lead-call-gate"`, `--task <N>`, `--session
      <session_id>`, and `--attributed-path-fallback` naming this script, so a refusal is durable
      on `specs/events.jsonl` even when the caller discards stderr. A defect-record failure must
      never change the refusal's own exit code. *(deviation: altered -- used --attributed-path
      instead of --attributed-path-fallback (the latter is never a valid sole Signal B source
      per the script's own contract) and added the required --message flag; see issue log)*
- [x] Document both environment variables in the script header: the signal as internal and
      lead-side-only, the override as operator-only and explicitly not for agents (the
      `GUARD_ALLOW_HISTORY_REWRITE=1` framing in `rules/git-workflow.md` is the model). *(completed)*
- [x] Add tests to `scripts/tests/test-update-task-status.sh`: (a) `postflight <N> implement` with
      no signal exits with the new code, writes nothing, and the state file is byte-identical
      afterward; (b) the refusal message names the `preflight ... --file-scope-add` alternative;
      (c) with `UPDATE_TASK_STATUS_LEAD_CALL=1` the write proceeds exactly as before; (d) with the
      operator override the write proceeds; (e) the gate does not fire on `postflight <N>
      research`, `postflight <N> plan`, `postflight <N> partial`, or the new
      `preflight <N> implement --file-scope-add` pair. *(completed: new Case 20, a/b/c/d/e)*
- [x] Run all four affected suites and confirm green. *(completed: 103/0 direct, 72/0, 20/0, 11/0; also repaired test-postflight-deploy-gate.sh's 10 pre-existing postflight/implement invocations with the LEAD_CALL prefix -- 29/0 -- see issue log)*

**Timing**: 2 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's two declared paths is the covering check — it resolves them to their full mapped suite set
itself and runs that narrowed battery; Phase 2 has already made every lead-side issuer pass the
signal, so the cross-script surface is covered by that phase's own verification rather than needing
a wider tier here.

**Scope Hypothesis**: the gate is hypothesized to be reachable at exactly one insertion point
(before the PHASE 0.5 block) and to require exactly one new exit code. Confirm at implementation
time by re-reading the exit-code header block and the PHASE 0.5/0.6 placement; if the gate turns
out to need a second insertion point (e.g. a separate `--dry-run` path), record the deviation via
`issue-record.sh`.

**Files to modify**:
- `agent-system/extensions/core/scripts/update-task-status.sh` - the lead-call gate, the new exit
  code, the non-blocking defect record, and the two environment-variable header sections
- `agent-system/extensions/core/scripts/tests/test-update-task-status.sh` - five new cases per the
  task list above

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-update-task-status.sh` reports 0 failed
  and a passed count of at least 95 (baseline 85 plus Phase 1's five plus this phase's five).
- `bash agent-system/extensions/core/scripts/tests/test-skill-base-lifecycle.sh` reports 72
  passed, 0 failed; `test-reconcile-handoff-status.sh` reports 20 passed, 0 failed;
  `test-gate-out-self-attribution.sh` reports 11 passed, 0 failed — i.e. Phase 2's exports keep
  every lead-side path working under the new gate.
- A manual unsignalled `postflight <N> implement` probe against a fixture exits with the new code,
  leaves the fixture state file unchanged, and appends one `system_defect` row.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two paths prints
  its narrowed verdict with no failures.

---

### Phase 4: Contract and Standards Updates [COMPLETED]

**Goal**: the implementation-agent contract and the standards files carrying the containment
narrative name the scope-widening call as the sanctioned mid-dispatch remedy and state the
postflight prohibition.

**Tasks**:
- [x] Re-read each target file immediately before editing it. *(completed)*
- [x] `agents/general-implementation-agent.md` — in the Containment Self-Check block (around lines
      428-500) and the "Mechanical follow-up-commit trigger" paragraph, repair the currently
      incomplete remedy: a scoped follow-up `git-commit-scoped.sh` call with `--task <N>` is itself
      vetoed by that script's own V10 guard against the still-unwidened `file_scope`. State the
      two-step remedy instead — first widen with `bash .claude/scripts/update-task-status.sh
      preflight <N> implement <session_id> --file-scope-add='["<path>"]'`, then issue the scoped
      follow-up commit — and name it as the sanctioned call the agent may make. *(completed: both
      occurrences repaired, per-objective and per-phase sites)*
- [x] Same file — add an explicit prohibition in the agent's MUST NOT list: never invoke
      `update-task-status.sh postflight <N> implement` (or any other postflight status write); that
      write is the lead's, it now refuses with a named exit code, and the refusal is recorded as a
      system defect. Name the scope-widening call as what the agent reaches for instead, and state
      that `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` is operator-only and must not be used by an agent. *(completed: new MUST NOT item 17)*
- [x] `context/standards/git-staging-scope.md` — in the site-2 / `proposed_file_scope` narrative,
      add the mid-dispatch consumer point alongside the existing end-of-task one, and record that
      the V10 veto is why the widening call precedes the follow-up commit rather than replacing it. *(completed)*
- [x] `context/formats/return-metadata-file.md` — update the `proposed_file_scope` field spec so
      its "No second state.json writer exists for either operation" statement is corrected to
      describe the new mid-dispatch, agent-initiated widening path, and state that the deposit
      channel and the widening call are complementary (the deposit remains the mechanical record;
      the call is what makes the next commit land).
- [x] `context/standards/postflight-tool-restrictions.md` — record that the finalizing
      `postflight:implement` write is now mechanically lead-only, naming the signal, the exit code,
      and the defect class, so the document's existing prose boundary has its enforcement point
      named. *(completed: new "Mechanical Enforcement" subsection)*
- [x] Check each edited file against `rules/no-task-references-in-deliverables.md` and
      `rules/no-record-versioning-in-deliverables.md`: these are source-store deliverables, so no
      task-number citations and no draft-history framing ("previously", "no longer", "supersedes"). *(completed: check-task-references.sh and check-record-versioning.sh both clean -- 0 new occurrences from this phase's edits)*

**Timing**: 1.5 hours

**Depends on**: 1, 3

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh` over this
phase's four markdown paths is the covering check — the selector's output for this set is MIXED
(real mapped suites alongside at least one unmapped path), and `verify-touched.sh` resolves that
full set itself, running the narrowed battery plus its own classification of the unmapped
remainder rather than relying on a hand-composed suite list.

**Scope Hypothesis**: only `agents/general-implementation-agent.md` needs an agent-file edit, not
all fifteen implementation agents across the extensions. Basis: `grep -ln "proposed_file_scope"`
over every `*/agents/*.md` and `*/skills/*/SKILL.md` in the source store matched exactly
`core/agents/general-implementation-agent.md` plus two `core/context/` files — the other fourteen
implementation agents carry no containment or `file_scope` narrative of their own and inherit it
through `context/standards/git-staging-scope.md`. Confirm at implementation time by re-running that
grep; if a second agent file does carry the narrative, add it to this phase rather than deferring.

**Files to modify**:
- `agent-system/extensions/core/agents/general-implementation-agent.md` - two-step remedy in the
  Containment Self-Check and follow-up-commit trigger; new MUST NOT entry for the postflight write
- `agent-system/extensions/core/context/standards/git-staging-scope.md` - mid-dispatch consumer
  point and the V10-veto rationale in the site-2 narrative
- `agent-system/extensions/core/context/formats/return-metadata-file.md` - correct the
  proposed_file_scope spec's single-writer statement and describe the complementary widening call
- `agent-system/extensions/core/context/standards/postflight-tool-restrictions.md` - name the
  mechanical lead-only enforcement point for the finalizing write

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/test-lint-agent-contracts.sh` and
  `test-lint-agent-contracts-heartbeat.sh` each report 0 failed.
- `bash .claude/scripts/check-task-references.sh agent-system/extensions/core` exits 0 for the
  four edited paths.
- `grep -n "preflight .* implement .*--file-scope-add"` finds the new call named in all four
  edited files, and `grep -n "postflight"` in `general-implementation-agent.md` shows the new
  prohibition entry.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four paths
  prints its narrowed verdict with no failures.

---

### Phase 5: Deploy, Scoped Landing Verification, and Orchestration-Close Deferral [COMPLETED]

**Goal**: the source-store changes are deployed into this repository's own `.claude/` tree, the
touched-path verification is green, and the complete gate set is explicitly deferred to the
orchestration close.

**Tasks**:
- [x] Redeploy so this repository's own `.claude/` tree carries the changes — the dispatch's
      deploy-freshness context already reports `core` STALE before this task's edits:
      `timeout 540 bash .claude/scripts/deploy-headless.sh`, invoked with the Bash tool's
      `timeout` parameter raised to 600000 per `context/patterns/external-process-wait.md` Rule 1.
      Never hand-patch any file under `.claude/**` as a substitute. *(completed: landed_verify_clean,
      42/0; redeployed a second time after the test-postflight-landing-gate.sh fix)*
- [x] Run the scoped touched-path check over the union of every phase's `Files to modify` paths:
      `bash agent-system/extensions/core/scripts/verify-touched.sh <all paths>`. *(completed: every
      substantive test case green; the only 2 suite-level failures were contamination-guard-only,
      confirmed caused by concurrent sibling tasks' own files, not this task's work -- see issue log.
      Also surfaced and fixed test-postflight-landing-gate.sh, an unplanned touch -- see issue log)*
- [x] Confirm end to end against a fixture task: the new `preflight <N> implement
      --file-scope-add` call widens `file_scope` with the task left at `implementing`, and a
      subsequent `git-commit-scoped.sh --task <N>` call for the newly-admitted path is no longer
      vetoed by V10. *(completed: confirmed against this task's own real task record -- not a
      separate fixture -- for both test-postflight-deploy-gate.sh and
      test-postflight-landing-gate.sh)*
- [x] Confirm the unsignalled `postflight <N> implement` refusal still fires after deploy (i.e.
      against the deployed `.claude/scripts/` copy, not only the source store). *(completed: exit 8,
      state.json byte-unchanged, one system_defect row appended to the real specs/events.jsonl)*
- [x] Record any deviation, gate collision, or win from this phase via `issue-record.sh`. *(completed)*
- [x] Defer the complete gate set to the orchestration close: state in the handoff that
      `verify-deploy.sh`'s full battery is owed once per `/orchestrate` invocation at the batch
      gate stage (`context/contracts/batch-gate-stage.md`), not re-run independently by this
      dispatch. *(completed: deferred -- see handoff)*

**Timing**: 0.5 hours

**Depends on**: 1, 2, 3, 4

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree from the
  source store

**Verification**:
- `bash .claude/scripts/deploy-headless.sh` completes within the bounded wait and reports no
  `core` staleness afterward.
- `bash agent-system/extensions/core/scripts/verify-touched.sh <union of all phases' paths>`
  prints its narrowed verdict with no failures.
- The deployed-copy probes above behave identically to the source-store probes from Phases 1
  and 3.
- The complete gate set (`bash .claude/scripts/verify-deploy.sh`) is explicitly DEFERRED to the
  orchestration close under `/orchestrate` and is named as such in the handoff — this phase runs
  the scoped touched-path check as its own in-dispatch obligation, never an independent
  full-battery invocation. A standalone, non-orchestrated run of this plan instead runs
  `bash .claude/scripts/verify-deploy.sh` directly here.

---

## Testing & Validation

- [ ] `test-update-task-status.sh` green with at least 10 new cases over the recorded 85-case
      baseline.
- [ ] `test-skill-base-lifecycle.sh`, `test-reconcile-handoff-status.sh`, and
      `test-gate-out-self-attribution.sh` each unchanged from their recorded baselines.
- [ ] `test-lint-agent-contracts.sh` and `test-lint-agent-contracts-heartbeat.sh` green after the
      contract edits.
- [ ] A fixture end-to-end run: widen in flight, then land the widened path with a `--task`-scoped
      scoped commit.
- [ ] An unsignalled finalizing `postflight:implement` call refuses, writes nothing, and appends
      one `system_defect` row.
- [ ] Every legitimate lead-side issuer still completes a task normally.

## Artifacts & Outputs

- Modified `scripts/update-task-status.sh` (new accepted pair, new gate, new exit code, header
  documentation for both).
- Modified `scripts/skill-base.sh`, `scripts/command-gate-out.sh`,
  `scripts/reconcile-task-status.sh`, `scripts/orchestrator-postflight.sh` (lead-call signal).
- Modified `scripts/tests/test-update-task-status.sh` (ten new cases).
- Modified `agents/general-implementation-agent.md`,
  `context/standards/git-staging-scope.md`, `context/formats/return-metadata-file.md`,
  `context/standards/postflight-tool-restrictions.md`.
- A regenerated deployed `.claude/` tree.
- `specs/740_file_scope_widening_without_status_transition/summaries/01_*-summary.md` at
  completion.

## Rollback/Contingency

- Phases 1 and 2 are independently revertible: each is additive (one accepted pair; ten prefix
  assignments) with no removal of existing behavior, so reverting either leaves the script in its
  pre-task state.
- Phase 3 is the only phase that can refuse a previously-working call. If an unenumerated
  legitimate issuer surfaces after it lands, the immediate remedy is the documented
  `UPDATE_TASK_STATUS_ALLOW_DIRECT=1` override at that site, followed by converting it to the
  proper `UPDATE_TASK_STATUS_LEAD_CALL=1` prefix assignment. Reverting Phase 3's gate hunk alone
  restores the prior behavior without disturbing Phases 1, 2, or 4.
- Before any rollback that would discard uncommitted work, take a snapshot first:
  `bash .claude/scripts/git-snapshot.sh 740`. For an ordinary defensive checkpoint before a risky
  edit, use `bash .claude/scripts/git-snapshot.sh 740 --no-revert`, which is durable without
  reverting the shared working tree — mandatory here, since four sibling tasks are live in this
  same tree this cycle and the reverting default would discard their in-flight edits.
