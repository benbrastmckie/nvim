# Implementation Plan: Task #785

- **Task**: 785 - Loop robustness: quota failures and watchdog reaping
- **Status**: [IMPLEMENTING]
- **Effort**: 8 hours
- **Dependencies**: None
- **Research Inputs**: specs/785_orchestrate_loop_robustness_quota_watchdog/reports/01_quota-failure-watchdog-reaping.md
- **Artifacts**: plans/01_quota-failure-watchdog-reaping.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: `347ca5c91`

## Overview

Two independent orchestration-loop robustness defects. GOAL (a): a dispatch that dies to a model
usage-limit wall is currently classified as a `RECOVERY_DECLINED` system defect and leaves the
task at an in-progress status, because the existing infra signal
(`dispatch_was_transport_error`) is correctly `false` for it — the agent wrote Stage-0 early
metadata before the limit bit. The fix threads a new, orthogonal narrated signal
(`dispatch_quota_exhausted`) through the same call sites `--transport-error` already uses, adds a
postflight case arm sited like the existing `META_SUPERSEDED_NOOP` carve-out, restores the
pre-dispatch status from the `pending_dispatch.prior_status` triple the loop guard already
captures, and raises a new whole-run `stop.reason: "quota_exhausted"` carrying a resume line.
GOAL (b): the dispatch watchdog re-execs under a foreground `timeout`, so killing the pidfile pid
orphans the child; and each cycle overwrites the single pidfile without reaping the prior cycle's
watchdog. Both halves are fixed with the `setsid` + process-group-kill idiom this codebase
already documents, plus a reap-before-launch at the per-cycle launch site. Done when the new
fixtures pass, the quota class is documented, existing suites stay green, and the redeploy is
clean.

### Research Integration

Integrated from `reports/01_quota-failure-watchdog-reaping.md`:

- GOAL (a) is a **missing third signal**, not a bug in the existing two-signal conjunction
  (`dispatch_was_transport_error AND NOT meta_touched`). A quota death has subagent-authored
  evidence (Stage-0 `.return-meta.json`), so `transport_error=false` is correct and every
  existing exemption — including the `rd_transport_recoverable` narrow one — is gated behind that
  same `true`, which is why nothing catches it today.
- `META_SUPERSEDED_NOOP` (`orchestrate-cycle-postflight.sh:1084-1104`) is the exact structural
  precedent: a separate case arm, explicitly never folded into `RECOVERY_DECLINED`, skipping
  `system-defect-record.sh`, `issue-record.sh`, and every `rd_*` corroboration read.
- `orchestrate-unwind-dispatch.sh` is **not** the restore path: it is by-hand-only and its
  refusal gate #4 refuses the moment `.return-meta.json` is newer than the dispatch file, which
  is exactly the quota case. Reuse the `pending_dispatch.prior_status`/`prior_last_updated`/
  `prior_session_id` **data** plus the already-proven `IDENTICAL DISPATCH HALT` restore filter
  shape (`orchestrate-cycle-plan.sh:4252-4262`), never the script.
- The idle-notice relay must be **bypassed**, not extended: it feeds the one-re-prompt
  `pending_stall_reprompt[]` path, which GOAL (a) forbids for a quota death.
- `lake-build-guard.sh:125-132` documents the identical process-group failure shape and the
  `setsid` + group-signal remedy.

### Premise Re-Validation (dispatch-required, Carried-Figure Discipline)

The dispatch's extracted premise line and the research report's two flagged risks were checked
against live code at `347ca5c91`. Results stated explicitly, including where nothing changed:

1. **"SOURCE STORE IS THE EDIT TARGET: `agent-system/extensions/core/**`"** — CONFIRMED
   unchanged. `.claude-extensions.json`'s `.extensions.core.source_dir` resolves to
   `/home/benjamin/.config/nvim/agent-system/extensions/core`. Every `Files to modify` entry
   below is a source-store path; no `.claude/**` path is named as an edit target anywhere.
2. **Research risk: "`stop_json` construction was read only partially; `max_infra_failures` may
   not actually be a `stop.reason`"** — CONFIRMED as a real pre-existing inaccuracy, and the
   research's caution was warranted. `orchestrate-cycle-plan.sh` assigns `stop_reason` at exactly
   five sites: `BATCH_ADMISSION_REASON` (`:1026`), `all_terminal` (`:2199`), `max_cycles`
   (`:2323`), `no_eligible_stuck` (`:2326`), `convergence_guard` (`:3278`). `MAX_INFRA_FAILURES`
   appears only as a per-task `blocked[]` row (`:2261`), never as a stop reason — yet
   `skill-orchestrate/SKILL.md:125` lists it as a partial-exit stop reason. Phase 4 corrects that
   neighbour while adding `quota_exhausted` to the same list. Additionally confirmed: the stop
   vocabulary is **prose-only** — no enum validation, no schema, no script-side allow-list — so
   adding a value touches exactly the emit site plus two docs.
3. **Research risk: "`setsid` behaviour may vary; `lake-build-guard.sh`'s own call site uses no
   `setsid`"** — CONFIRMED. `lake-build-guard.sh` documents the idiom as a caller precondition
   rather than exercising it. Phase 1 therefore implements the recorded-inner-pid fallback the
   task description itself permits, so the fix does not rest solely on `setsid` behaving.
4. **New, not in the research report: the suite baseline is green, and one apparent red is a
   known flake.** See `## Recorded Baselines` below — material because a pre-existing red in a
   SKILL.md-covering suite would otherwise be misread as caused by this task's own edits.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no `roadmap_flag` is set; no roadmap
consultation performed and no roadmap phases added. This task is one of ten in the orchestration
route-policy series named in its own description.

## Recorded Baselines

Measured at plan time against starting commit `347ca5c91`, held fixed as the comparison point
for every criterion below. Two of the four gates measured are **not green** at that commit, so
the criteria that name them are phrased baseline-relative per plan-format.md's
`### Baseline-relative criteria for a gate that is not green at the starting commit`.

| Gate | Measured verdict at `347ca5c91` | Baseline detail |
|------|---------------------------------|-----------------|
| 3 — Doc-lint (`check-extension-docs.sh`) | **FAIL**, 2 findings | Both are `deployed script content drift (deployed != extension source)` in the `core` extension: `scripts/tests/suite-classification.data` and `scripts/tests/test-validate-handoff-location.sh`. All 23 other extensions PASS. |
| 4 — Task-reference lint | **PASS** (green) | No findings. Absolute criteria are correct for this gate. |
| 5 — Manifest parity + content-hash equality (`verify.lua`) | **FAIL**, 2 findings | The identical two paths as gate 3. |
| 13 — Whole-tree orphan detection | **PASS** (green) | No deployed-but-undeclared files, no ghost index rows. |

Aggregate of that measurement: `verify-deploy.sh --skip-slow --only-gate 3,4,5,13` reported
`FAIL -- 2 of 5 check(s) failed`.

**Both non-green gates are deployed-vs-source drift gates** — identified from
`scripts/gate-registry.data` by an `input_corpus` naming both `@extensions` and `.claude` (gates
3, 5, and 13 carry that corpus) — and both are red solely because this repo's deployed `.claude/`
tree is stale for the `core` extension, which the dispatch's own deploy-freshness context already
announced. Phase 5's redeploy is expected to clear both; no phase before Phase 5 may assert an
absolute pass on either.

**Suite baseline**: `run-all.sh --only` over the 9 suites that actually cover this task's edit
surface (`test-orchestrate-dispatch-watchdog.sh`, `test-orchestrate-cycle-postflight.sh`,
`test-orchestrate-cycle-plan.sh`, `test-stall-reprompt-wiring.sh`,
`test-handoff-dispatch-identity.sh`, `test-lint-postflight-boundary.sh`,
`test-orchestrate-context-growth.sh`, `test-lint-json-channel-discipline.sh`,
`test-force-phases.sh`) reported `8 passed, 1 failed`. The single failure was
`test-stall-reprompt-wiring.sh`, 1 of 24 assertions (`discrimination anchor: Move 3 region does
not appear to read .verdict`). A standalone re-run of that suite immediately afterward returned
**24 passed, 0 failed**. The batched failure is therefore a concurrency flake, not a real red —
the third suite in the already-known flaky family. **The suite baseline is green**, and criteria
below are phrased absolutely for suites, with the flake treated per the Risks table rather than
as a baseline.

## Goals & Non-Goals

**Goals**:

- A dispatch ending in a model usage-limit/quota failure is classified INFRASTRUCTURE: no stall
  re-prompt, no `RECOVERY_DECLINED` system defect, no `issue-record.sh` orchestration-defect
  entry.
- The task keeps its pre-dispatch status instead of being left at an in-progress status.
- The run stops cleanly via a new whole-run `stop.reason: "quota_exhausted"` whose message is a
  resume line naming the reset time and the model alternatives.
- Killing the watchdog's recorded pid kills the `timeout` child too; a prior cycle's watchdog is
  reaped before the next cycle's launch overwrites the pidfile.
- Fixtures cover both goals; `context/patterns/infra-failure-discrimination.md` documents the
  quota class; existing suites stay green; redeploy is clean.

**Non-Goals**:

- Relaxing or automating `orchestrate-unwind-dispatch.sh`'s refusal gates. Its by-hand-only,
  pre-agent-start-only contract is deliberate; this task reuses its data source, not the script.
- Widening the existing `dispatch_was_transport_error` / `meta_touched` conjunction, or folding
  the quota class into `MAX_INFRA_FAILURES`'s 3x per-occurrence cap.
- Parsing the harness's idle-notification `failureReason` with a bash regex. The quota
  determination stays a narrated LLM judgment, identical in kind to the existing
  `dispatch_was_transport_error` judgment.
- Touching `META_SUPERSEDED_NOOP`'s own detection path or any other `decline_reason` arm.
- Any edit under `.claude/**` as an authored target; that tree is regenerated in Phase 5.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `setsid` refuses or behaves differently when the calling shell is already a process-group leader (some implementations need `-f`) | H | M | Phase 1 implements BOTH mechanisms: `setsid` at the launch site AND the watchdog recording its own inner `timeout` child pid to a sibling file. The reap signals the group and, independently, the recorded inner pid, so the fix holds even where `setsid` does not. |
| `test-stall-reprompt-wiring.sh` extracts SKILL.md regions by `awk` boundaries (`### Move 3: Postflight` .. `### Move 4: Branch`) and greps inside them; Phases 1 and 4 both edit those exact regions | H | M | Every phase editing SKILL.md re-runs that suite standalone as part of its own verification, and must keep the two heading lines byte-identical. A batched FAIL in this suite is re-run standalone before being treated as real (measured flake, see Recorded Baselines). |
| A quota stop fires one extra `orchestrate-cycle-plan.sh` cycle before halting | L | H | Accepted deliberately. The check is sited in `cycle_plan_admission`, which runs BEFORE `orchestrate_cycle_plan_main` and therefore before the inter-cycle redeploy checkpoint, any lock acquisition, and any dispatch composition — so the extra cycle costs one composition call, not a deploy. This keeps `stop_json` the single source of truth for every halt reason. |
| The new postflight arm's status restore writes `specs/state.json` on a failure path, where a wrong filter could clobber more than status | H | L | The restore reuses the already-proven `IDENTICAL DISPATCH HALT` filter shape verbatim, scoped to `.status`/`.last_updated`/`.session_id` only, through `state-write.sh`. It never touches `dispatch_seq_counter`, the lock, or the dispatch file, because postflight still needs those for its own bookkeeping. |
| Narrated-judgment signals are easy to leave unwired at a dispatch site (the signal defaults false and nothing notices) | M | M | Follow the existing fail-safe convention exactly: `${dispatch_quota_exhausted:-false}`, so a forgotten site degrades to today's behaviour rather than to a silent exemption. Phase 2's fixtures assert the default-false path explicitly. |
| Both non-green gates (3, 5) stay red until Phase 5 redeploys, inviting a false "my change broke it" reading | M | H | Baselines recorded above with the exact two drifting paths; Phases 1-4 defer both gates by name to Phase 5 rather than asserting an absolute pass. |
| Concurrent sibling dispatches on one shared tree run the same narrowed suite batteries, inflating wall-clock past the harness call ceiling | M | M | Each phase's `verify-touched.sh` call is scoped to that phase's own declared paths (never the no-argument derivation, which would sweep siblings' edits), and a red suite is checked for any reference to this phase's own touched paths before being treated as this task's regression. |

## Decisions

- **A new narrated signal, not a widened existing one.** `dispatch_quota_exhausted` is orthogonal
  to `dispatch_was_transport_error`: a quota death legitimately has subagent-authored text, so
  overloading the transport signal would require breaking its documented definition and would
  widen every exemption gated behind it.
- **Gate the new postflight arm on the flag directly, structurally ahead of the
  `case "$decline_reason"` switch — not by inventing a new `decline_reason` value.**
  `decline_reason` is `orchestrate-recover-outcome.sh`'s own vocabulary describing what the
  return-meta recovery found; it is unrelated to what the orchestrator observed about the
  Agent-tool call. `transport_error` and `meta_touched` are already read as independent inputs
  rather than folded into `decline_reason`, and the new flag follows that same shape.
- **Reuse `pending_dispatch.prior_status` as data; never invoke or relax
  `orchestrate-unwind-dispatch.sh`.** Loosening its gate #4 would let an automated path unwind a
  dispatch an agent has already acted on, which is precisely what that gate exists to prevent.
- **A quota hit halts the whole run immediately rather than consuming the 3x
  `MAX_INFRA_FAILURES` budget.** A usage limit binds account-wide for the rest of the session
  regardless of which task hits it next, so spending two more cycles rediscovering it would
  contradict the task's own "stops cleanly" requirement. The `infra_failures` counter is still
  incremented for auditability, but the stop does not wait for the cap.
- **Site the stop in `cycle_plan_admission`, consumed from `mt_state_file`.** `mt_state_file` is
  minted fresh per `/orchestrate` invocation, which is exactly the right lifetime for a
  whole-run halt marker, and `cycle_plan_admission` is the earliest point a cycle can emit a
  `stop` — before the redeploy checkpoint, locks, and dispatch composition.
- **Implement both watchdog mechanisms rather than choosing between them.** The task description
  explicitly permits either; the research flagged `setsid`'s portability as unverified in this
  environment. Doing both costs a few lines and removes the dependency on an unverified
  assumption.
- **Correct `SKILL.md`'s `max_infra_failures` stop-reason claim in the same phase that adds
  `quota_exhausted` to that list.** Leaving a known-wrong neighbour in a list this task is
  editing would be a worse outcome than a two-line in-scope correction.

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 1, 4 |

Phases within the same wave can execute in parallel. Phase 5 is the final phase: it is the
highest-numbered phase, a terminal node of the graph, and depends transitively on every other
phase (1 and 4 directly; 2 and 3 through 4).

---

### Phase 1: Watchdog Process-Group Launch and Reap-Before-Launch [COMPLETED]

**Goal**: Killing the recorded watchdog pid terminates the `timeout` child too, and a prior
cycle's watchdog is reaped before the next cycle's launch overwrites the shared pidfile.

**Tasks**:

- [x] In `skills/skill-orchestrate/SKILL.md`'s Move 2 dispatch-watchdog launch block, change the
      launch to `nohup setsid bash .claude/scripts/orchestrate-dispatch-watchdog.sh ...` so the
      captured `$!` is simultaneously the process pid and its pgid. Keep the pidfile path
      (`specs/.orchestration/.watchdog-pid-${session_id}`) unchanged. *(completed)*
- [x] Insert a reap-if-live snippet immediately BEFORE that launch line, in the same block: read
      the existing pidfile, `kill -0` it, group-signal (`kill -- "-$old_pid"`) and also signal the
      recorded inner pid if its sibling file exists, then `rm -f` both files. This is the
      prior-cycle leak half of the goal — the launch site, not only the end-of-run site. *(completed)*
- [x] Change Move 4's reap to the same group-signal shape (`kill -- "-$pid"` plus the recorded
      inner pid), keeping it a single non-blocking liveness check with no wait. *(completed)*
- [x] In `scripts/orchestrate-dispatch-watchdog.sh`, before the `timeout "$OUTER_BOUND" bash
      "${BASH_SOURCE[0]}" ...` re-exec, launch it such that the inner child's pid is captured and
      written to a sibling file next to the pidfile (e.g. `.watchdog-inner-pid-${SESSION_ID}`),
      then wait on it and preserve the existing `rc` handling (including the `rc -eq 124`
      outer-bound-reached alert path) byte-for-byte. This is the `setsid`-independent fallback the
      task description permits. *(completed)*
- [x] Update the script's own header contract paragraph to state the process-group/inner-pid
      guarantee the launch and reap sites now rely on. *(completed)*
- [x] Add fixture to `scripts/tests/test-orchestrate-dispatch-watchdog.sh`: launch the real script
      under the fixed launch snippet, capture the pid AND the recorded inner pid, perform the fixed
      reap, and assert via `kill -0` on both **recorded** pids that nothing in the chain survives.
      Never `ps`/`pgrep -f` (forbidden by `bounded-build-waiter.md` Rule 2 and absent from this
      suite's existing style). *(completed)*
- [x] Add second fixture: two consecutive launches sharing one pidfile path, asserting the first
      launch's pid and inner pid are both dead after the second launch's reap-before-launch runs. *(completed)*
- [x] Verify the two SKILL.md heading lines `### Move 3: Postflight` and `### Move 4: Branch`
      remain byte-identical (the region-extraction boundary `test-stall-reprompt-wiring.sh`
      depends on). *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts exactly 3 files changed and 2 new fixtures added. The
implementer confirms at HEAD by re-reading the two SKILL.md watchdog sites (currently the launch
block around the `nohup bash ... orchestrate-dispatch-watchdog.sh` line and the "Dispatch
watchdog reap" paragraph in Move 4) and the script's single `timeout ... bash "${BASH_SOURCE[0]}"`
re-exec site; if either site has moved or multiplied, the file count is a hypothesis that failed
and the phase's scope is re-derived before editing. *(deviation: altered -- 4 files touched, not
3; SKILL.md's addition pushed it over its gate-20 budget ceiling after two compaction passes,
requiring a dated ceiling move in `context/config/orchestrator-context-budget.json` per that
file's own established house convention)*

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/skills/skill-orchestrate/SKILL.md
agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` covers this
phase's blast radius — one `suite_selection_select` call over that whole declared path set
returns exactly these 30 suites and no `__FULL_SWEEP__` sentinel: test-approve-structural.sh,
test-askuserquestion-rehome.sh, test-conflict-predicate.sh, test-deploy-propagation.sh,
test-double-loading-check.sh, test-four-tier-conflict.sh, test-gate-cache-lib.sh,
test-guard-git-push.sh, test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh,
test-install-uninstall-extension.sh, test-lint-branch-gated-sections.sh,
test-lint-postflight-boundary.sh, test-lint-task-lookup-adoption.sh, test-lit-pipeline.sh,
test-orchestrate-build-dispatch.sh, test-orchestrate-conclusion-roadmap.sh,
test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh,
test-orchestrate-cycle-postflight.sh, test-orchestrate-dispatch-watchdog.sh,
test-orchestrate-recover-message-findings.sh, test-orchestrate-retract-blocked-phase.sh,
test-resume-scan-nonconformance.sh, test-roadmap-command-registration.sh,
test-routing-resolution.sh, test-session-runtime-files.sh, test-skill-base-lifecycle.sh,
test-stall-reprompt-wiring.sh, test-verify-deploy-context-budget.sh.

**Files to modify**:

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 2 launch under `setsid`; reap-before-launch inserted ahead of it; Move 4 reap becomes a group signal. Confirmed present at `347ca5c91`; if the watchdog launch block or the Move 4 reap paragraph is absent, stop and re-derive the sites rather than inventing them.
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` - record the inner `timeout` child pid to a sibling file; header contract paragraph updated. Confirmed present at `347ca5c91`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` - two new fixtures (single-launch reap; two-cycle reap-before-launch). Confirmed present at `347ca5c91`.
- `agent-system/extensions/core/context/config/orchestrator-context-budget.json` - dated gate-20 ceiling move for `skills/skill-orchestrate/SKILL.md` (29500 B -> 30500 B) after this phase's addition landed 717 B over ceiling post-compaction. Not in the original Files to modify list; see this phase's Scope Hypothesis deviation note.

**Verification**:

- Both new fixtures pass, and the whole `test-orchestrate-dispatch-watchdog.sh` suite passes.
- `test-stall-reprompt-wiring.sh` passes standalone (24/24 at baseline). A batched FAIL is re-run
  standalone before being treated as real.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's three declared
  paths: no suite failure referencing any of them. A red suite whose corpus references none of
  them is checked against the recorded suite baseline before attribution. Observed: 29 of 30
  narrowed suites passed; `test-verify-deploy-context-budget.sh`'s own baseline-fixture-clean
  self-check failed with `rc=1` because its fixture real-copies the extension source tree while
  symlinking the CURRENT, already-stale `.claude/` deployed tree -- the same gate3/5
  deployed-vs-source drift already red pre-task (see `## Recorded Baselines`), deferred to
  Phase 5 like every other gate3/5 consumer. Gate 20's own finding count inside that run is 0,
  confirming the SKILL.md ceiling fix worked and this is not a new regression.
- Gates 3 and 5 (deployed-vs-source drift, red at `347ca5c91` with the 2 recorded findings) are
  NOT asserted here — deferred by name to Phase 5, the plan's redeploy phase. Gate 4 is green at
  baseline and may be asserted absolutely if named.

---

### Phase 2: Postflight Quota Classification Arm and Status Restore [COMPLETED]

**Goal**: `orchestrate-cycle-postflight.sh` accepts a quota signal, classifies it as
infrastructure without recording a `RECOVERY_DECLINED` defect, restores the task's pre-dispatch
status, and surfaces a `quota_halt` object to both its JSON output and `mt_state_file`.

**Tasks**:

- [x] Add `--quota-exhausted true|false` to the flag block (alongside `--transport-error`), with
      `quota_exhausted="false"` in the defaults list. Use the fail-safe default convention:
      unset means "not a quota failure", i.e. today's behaviour. *(completed)*
- [x] Add a new classification arm gated on `quota_exhausted=true`, sited structurally AHEAD of
      the `case "$decline_reason" in ... esac` switch so it is reached before any
      `RECOVERY_DECLINED` arm. Model it on `META_SUPERSEDED_NOOP`'s shape, including an explicit
      MUST-NOT comment: no `system-defect-record.sh`, no
      `skill_orchestrate_append_detected_defect`, no `issue-record.sh` orchestration-defect call,
      no artifact-round advancement, and no read or write of any `rd_*` stall/strand
      corroboration variable. *(completed)*
- [x] In that arm, restore the task's pre-dispatch status: read
      `pending_dispatch.prior_status`/`prior_last_updated`/`prior_session_id` from the task's own
      `.orchestrator-loop-guard`, then apply the `IDENTICAL DISPATCH HALT` restore filter shape
      through `state-write.sh` with `--regen-todo`, scoped to `.status`/`.last_updated`/
      `.session_id` only. Never touch `dispatch_seq_counter`, the task lock, or the dispatch file. *(completed)*
- [x] Guard the restore on `pending_dispatch` being present; when absent, emit a loud notice and
      leave the status untouched rather than guessing a prior value. *(completed)*
- [x] Increment the existing `infra_failures` counter on this path (both the per-task and
      single-task store shapes already present around the existing exemption) for auditability,
      and set `infra_exempt_cycle` so the cycle is not charged. *(completed)*
- [x] Write a `quota_halt` object to `mt_state_file` — `{reset_hint, model, alternatives}`, using
      the established `jq ... > tmp && mv` idiom — and add the field to the script's own
      documented `mt_state_file` field list. *(completed)*
- [x] Add `quota_halt` to BOTH branches of the final JSON emit (the `user_decision_json !=
      "null"` branch and the plain branch, which are byte-for-byte parallel except for that one
      key), so Move 3 can read it either way. *(completed)*
- [x] Respect `--dry-run` on every new write exactly as the neighbouring arms do. *(completed)*
- [x] Add fixtures to `scripts/tests/test-orchestrate-cycle-postflight.sh`: a quota-flagged
      invocation asserting (i) no `RECOVERY_DECLINED` record is written, (ii) `persisted_status`
      equals the pre-dispatch status fixture value, (iii) `quota_halt` is present in the emitted
      JSON and on `mt_state_file`, (iv) `infra_exempt_cycle` is true; plus a default-false
      invocation asserting today's `RECOVERY_DECLINED` behaviour is unchanged. *(completed)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts 2 files changed and that the `quota_halt` key must be
added at exactly 2 emit sites (the two parallel `jq -n -c` branches). The implementer confirms
both branch sites still exist and are still parallel at HEAD before editing; if a third emit
branch has appeared, the "2 sites" figure is a failed hypothesis and all branches get the key.
Both halves held: 2 files changed, 2 emit sites. *(deviation: altered -- the plan named no
mechanism for the caller to supply quota_halt's reset_hint/model/alternatives values; added
`--quota-reset-hint`/`--quota-model`/`--quota-alternatives` optional flags to
orchestrate-cycle-postflight.sh, the same file already in scope, so the 2-file count is
unaffected)*

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` covers this
phase's blast radius — one `suite_selection_select` call over that whole declared path set
returns exactly these 19 suites and no `__FULL_SWEEP__` sentinel:
test-commit-attribution-lib.sh, test-containment-predicate-lib.sh,
test-corroborate-phase-counts.sh, test-deploy-baseline-lib.sh, test-force-phases.sh,
test-gate-out-derived-staleness.sh, test-git-commit-scoped.sh,
test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh,
test-lint-deliberate-break-residue.sh, test-lint-json-channel-discipline.sh,
test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh,
test-orchestrate-cycle-postflight.sh, test-orchestrate-recover-message-findings.sh,
test-run-task-observers.sh, test-sapience-mcp-registration.sh, test-skill-base-lifecycle.sh,
test-stall-reprompt-wiring.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` - `--quota-exhausted` flag; new classification arm ahead of the `decline_reason` switch; prior-status restore; `infra_failures`/`infra_exempt_cycle` handling; `quota_halt` on `mt_state_file` and in both JSON emit branches; header field-list update. Confirmed present at `347ca5c91`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-postflight.sh` - quota-flagged and default-false fixtures. Confirmed present at `347ca5c91`.

**Verification**:

- New fixtures pass; the whole `test-orchestrate-cycle-postflight.sh` suite passes.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared
  paths: no suite failure referencing either of them.
- The default-false fixture confirms the unchanged `RECOVERY_DECLINED` path, so the new arm is
  additive rather than a widened trigger.
- Gates 3 and 5 are NOT asserted here — deferred by name to Phase 5.

---

### Phase 3: Whole-Run `quota_exhausted` Stop in the Cycle Planner [COMPLETED]

**Goal**: `orchestrate-cycle-plan.sh` consumes the `quota_halt` marker at the earliest point a
cycle can halt and emits `stop={reason: "quota_exhausted", message: <resume line>}` before any
redeploy checkpoint, lock acquisition, or dispatch composition.

**Tasks**:

- [x] Add a `quota_halt` check inside (or immediately beside) `cycle_plan_admission`, after the
      plan-cache replay and before `orchestrate_cycle_plan_main`. On a present marker, set
      `stop_reason="quota_exhausted"`, compose `stop_message` as the resume line, and call
      `emit_and_exit "$cycle_count"` — the same shape the existing admission refusal uses. *(completed)*
- [x] Compose the resume line from the marker's fields: the reset time/hint, the model that hit
      the limit, and the model alternatives, citing the documented flag set
      (`--haiku`/`--sonnet`/`--opus`/`--fable`) plus `--fast`. Degrade gracefully to a
      marker-less-field wording rather than printing an empty hint. *(completed)*
- [x] Add `quota_halt` to the script's own documented `mt_state_file` field list (read side). *(completed)*
- [x] Confirm by reading that this site builds no dispatch row, so `emit_and_exit` writes no
      `plan_cache` — a re-invocation must re-evaluate from fresh state rather than replay the stop. *(completed)*
- [x] Add fixtures to `scripts/tests/test-orchestrate-cycle-plan.sh`: a `quota_halt`-bearing
      `mt_state_file` yields `stop.reason == "quota_exhausted"` with a non-empty `message`, zero
      `dispatch[]` rows, and no `plan_cache` written; and a marker-absent run is byte-unchanged in
      its stop behaviour. *(completed)*

**Timing**: 1.5 hours

**Depends on**: 2

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts 2 files changed and that `cycle_plan_admission` remains
the earliest stop-emitting site (currently the only `stop_reason` assignment ahead of
`orchestrate_cycle_plan_main`). The implementer re-greps the `stop_reason=` assignment sites at
HEAD — five at `347ca5c91` — and confirms the ordering claim before siting the new check; if an
earlier site now exists, the siting is re-derived. Confirmed: still five `stop_reason=` sites at
HEAD, `cycle_plan_admission` still the earliest. 2 files touched, as asserted. *(deviation:
altered -- the new fixtures were initially authored as "Group 51" in the 9800+-line test file,
colliding with an unrelated pre-existing Group 51; renamed to Group 53 before landing)*

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh
agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` covers this phase's
blast radius — one `suite_selection_select` call over that whole declared path set returns
exactly these 28 suites and no `__FULL_SWEEP__` sentinel: test-batch-gate-pending-marker.sh,
test-deploy-baseline-lib.sh, test-deploy-ledger-lib.sh, test-force-phases.sh,
test-gate-out-self-attribution.sh, test-git-commit-scoped.sh,
test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh,
test-lint-deploy-caller-wrap.sh, test-lint-json-channel-discipline.sh,
test-mint-dispatch-seq.sh, test-orchestrate-batch-gate.sh, test-orchestrate-build-dispatch.sh,
test-orchestrate-churn.sh, test-orchestrate-context-growth.sh,
test-orchestrate-cycle-plan.sh, test-orchestrate-cycle-postflight.sh,
test-orchestrate-predispatch-review.sh, test-orchestrate-record-decision.sh,
test-orchestrate-retract-blocked-phase.sh, test-orchestrate-triage-classify.sh,
test-orchestrate-unwind-dispatch.sh, test-postflight-deploy-gate.sh,
test-redeploy-checkpoint-promotion.sh, test-resume-scan-nonconformance.sh,
test-routing-resolution.sh, test-session-registry.sh, test-session-runtime-files.sh.

**Files to modify**:

- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` - `quota_halt` consumption in `cycle_plan_admission`; new `stop_reason="quota_exhausted"` with resume-line `stop_message`; header field-list update. Confirmed present at `347ca5c91`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-cycle-plan.sh` - marker-present and marker-absent fixtures. Confirmed present at `347ca5c91`.

**Verification**:

- New fixtures pass; the whole `test-orchestrate-cycle-plan.sh` suite passes.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's two declared
  paths: no suite failure referencing either of them.
- A marker-bearing dry run emits the stop with a non-empty message and zero dispatch rows.
- Gates 3 and 5 are NOT asserted here — deferred by name to Phase 5.

---

### Phase 4: Prose Wiring and Quota-Class Documentation [COMPLETED]

**Goal**: The orchestrator's own instructions classify a quota idle notification, bypass the
idle-notice relay for it, pass the new flag to postflight, and document the quota class as a
third, independent signal.

**Tasks**:

- [x] In `skills/skill-orchestrate/SKILL.md`'s Move 2 Idle-Notice rule, add the quota branch: an
      idle notification whose `failureReason` names a usage/rate/quota limit must NOT write
      `idle_notice_observed`, must NOT reach `pending_stall_reprompt[]`, and does NOT wait for
      `dispatch-strand-probe.sh` confirmation — the three-term trigger exists to bound a
      *spurious* idle notice, which does not apply once the reason itself names the cause. Set
      `dispatch_quota_exhausted` instead. *(completed)*
- [x] In Move 3's postflight invocation, add `--quota-exhausted "${task_quota_exhausted:-false}"`
      beside the existing `--transport-error "${task_transport_error:-false}"`, with the same
      fail-safe-default comment convention. *(completed)*
- [x] In Move 3, read `quota_halt` from `postflight_json` alongside `infra_exempt_cycle` /
      `stall_suspected`, and log it. *(completed)*
- [x] Add `quota_exhausted` to the stop-reason exit-status list, AND correct that same list's
      `max_infra_failures` entry — confirmed at `347ca5c91` to be a value
      `orchestrate-cycle-plan.sh` never assigns to `stop_reason` (it surfaces only as a per-task
      `blocked[]` row). Classify `quota_exhausted` as a partial exit. *(completed)*
- [x] In `docs/architecture/orchestrate-state-machine.md`'s Idle-Notice Variant section, document
      the quota branch as a pre-trigger discrimination that bypasses the relay, and add
      `quota_halt` to the `mt_state_file` field documentation and `quota_exhausted` to the
      exit-status resolution narrative. *(completed)*
- [x] In `context/patterns/infra-failure-discrimination.md`, add a NEW section for the quota class
      — not a widening of the existing two-signal table. State: it is a third, independent
      narrated signal; its consequences differ (no stall relay; immediate whole-run stop rather
      than a 3x-capped per-occurrence exemption; pre-dispatch status restored); and give a short
      documented vocabulary of trigger phrases mirroring the file's existing "Positive
      transport-error indicators" bullet list. Keep the existing `AND` conjunction's
      must-not-weaken warning intact and explicitly note the new signal does not join it. *(completed)*
- [x] Verify the SKILL.md heading lines `### Move 3: Postflight` and `### Move 4: Branch` remain
      byte-identical after editing. *(completed)*
- [x] Re-run `test-stall-reprompt-wiring.sh` standalone; its state-machine-doc assertions read the
      same file this phase edits. *(completed: 24/24 confirmed standalone; intermittently flaky
      under heavy concurrent sibling-agent write pressure on SKILL.md at this moment in the
      batch -- static content verified correct, see this phase's own issue-log entry)*

**Timing**: 1.5 hours

**Depends on**: 2, 3

**Verification Tier**: interface

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts 4 files changed, one of which (`index-entries.json`) is
declared for its derived `line_count` rather than hand-edited, and that
`infra-failure-discrimination.md`'s own indexed `line_count` is 164 at `347ca5c91`. The
implementer re-reads that entry at HEAD before relying on the figure; the count is a hypothesis,
and the reconciliation in Phase 5 is what actually settles it. Confirmed 164 lines at `347ca5c91`
re-read before editing; actual post-edit line count is 202 (verify-touched.sh's own Rule R
finding), reconciliation correctly deferred to Phase 5, not hand-edited here. *(deviation:
altered -- SKILL.md required a second dated gate-20 ceiling move within this task (30500 B ->
31500 B); index-entries.json itself was NOT edited in this phase, exactly as this Scope
Hypothesis already specifies)*

**Tier Justification**: `bash agent-system/extensions/core/scripts/verify-touched.sh
agent-system/extensions/core/context/patterns/infra-failure-discrimination.md
agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md
agent-system/extensions/core/skills/skill-orchestrate/SKILL.md
agent-system/extensions/core/index-entries.json` covers this phase's blast radius — one
`suite_selection_select` call over that whole declared path set returns a MIXED output (real
suites alongside a `__FULL_SWEEP__` sentinel for the unmapped doc path), so the honest claim
names the 35 real suites and not the sentinel: test-approve-structural.sh,
test-askuserquestion-rehome.sh, test-conflict-predicate.sh, test-context-reachability.sh,
test-deploy-orphans.sh, test-deploy-propagation.sh, test-double-loading-check.sh,
test-engine-written-state-paths-lib.sh, test-four-tier-conflict.sh, test-gate-cache-lib.sh,
test-generate-context-line-counts.sh, test-guard-git-push.sh,
test-handoff-dispatch-identity.sh, test-handoff-reader-parity.sh,
test-index-entries-schema.sh, test-install-uninstall-extension.sh,
test-lint-branch-gated-sections.sh, test-lint-postflight-boundary.sh,
test-lint-task-lookup-adoption.sh, test-lit-pipeline.sh, test-manifest-scripts-sync.sh,
test-orchestrate-build-dispatch.sh, test-orchestrate-conclusion-roadmap.sh,
test-orchestrate-context-growth.sh, test-orchestrate-cycle-plan.sh,
test-orchestrate-cycle-postflight.sh, test-orchestrate-recover-message-findings.sh,
test-orchestrate-retract-blocked-phase.sh, test-resume-scan-nonconformance.sh,
test-roadmap-command-registration.sh, test-routing-resolution.sh,
test-session-runtime-files.sh, test-skill-base-lifecycle.sh, test-stall-reprompt-wiring.sh,
test-verify-deploy-context-budget.sh.

**Files to modify**:

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` - Move 2 quota branch on the idle-notice rule; Move 3 `--quota-exhausted` argument and `quota_halt` read; stop-reason list gains `quota_exhausted` and drops the never-emitted `max_infra_failures`. Confirmed present at `347ca5c91`.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` - Idle-Notice Variant quota branch; `quota_halt` field documentation; `quota_exhausted` in the exit-status narrative. Confirmed present at `347ca5c91`.
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` - new quota-class section with its own trigger-phrase vocabulary and differing-consequences statement. Confirmed present at `347ca5c91` (164 lines, 9 top-level sections).
- `agent-system/extensions/core/index-entries.json` - declared because this phase moves `infra-failure-discrimination.md`'s indexed `line_count` (164 at `347ca5c91`), a quantity this file derives. The detecting check (`check-extension-docs.sh` Rule R) is NOT commit-blocking in this repository (no `pre-commit` hook installed, verified at `347ca5c91`), so reconciliation is legitimately deferred to Phase 5's redeploy, which auto-repairs it; the declaration itself is owed here, in the phase that moved the count.

**Verification**:

- `test-stall-reprompt-wiring.sh` passes standalone (24/24 at baseline), confirming the SKILL.md
  region boundaries and state-machine-doc anchors survived the edits.
- `bash agent-system/extensions/core/scripts/verify-touched.sh` over this phase's four declared
  paths: no suite failure referencing any of them.
- `bash .claude/scripts/check-task-references.sh` reports no findings for the edited paths (gate 4
  is green at `347ca5c91`, so this is asserted absolutely).
- No task-number reference and no record-versioning language in any edited file — both forbidden
  under `agent-system/**` by this task's own description and by
  `rules/no-task-references-in-deliverables.md` / `rules/no-record-versioning-in-deliverables.md`.
- Gates 3 and 5 (deployed-vs-source drift, red at `347ca5c91` with the 2 recorded findings) are
  NOT asserted here — deferred by name to Phase 5, which is both the redeploy phase and the only
  phase that can observe this phase's edits in the deployed tree. Asserting them here would also
  be a stale read: every instruction and doc this phase edits is resolved by consumers from
  `.claude/**`, which does not yet carry these edits.

---

### Phase 5: Redeploy and Orchestration-Close Gate [COMPLETED]

**Goal**: The source-store edits reach the deployed tree, the derived `line_count` surface is
reconciled, and the two drift gates red at the starting commit are confirmed cleared.

**Tasks**:

- [x] Run `bash .claude/scripts/generate-context-line-counts.sh --write` to reconcile
      `index-entries.json`'s `line_count` for `infra-failure-discrimination.md`, which Phase 4
      moved. This is the sanctioned already-deployed form: it writes to the source store and needs
      only a pre-existing deployed `scripts/` tree, so it legitimately runs before the redeploy.
      No earlier phase of this plan edits this script, so its deployed copy is not a stale read of
      this task's own work. *(completed)*
- [x] Redeploy with the required bounded-wait idiom: `timeout 540 bash
      .claude/scripts/deploy-headless.sh`, invoked with the Bash tool `timeout` parameter raised
      to `600000` (never its 120000ms default), per `context/patterns/external-process-wait.md`
      Rule 1. *(completed)*
- [x] Re-measure gates 3 and 5 against the recorded baseline: `bash
      .claude/scripts/verify-deploy.sh --only-gate 3,5 /home/benjamin/.config/nvim`. Both were
      FAIL with the same 2 drift findings (`scripts/tests/suite-classification.data`,
      `scripts/tests/test-validate-handoff-location.sh`) at `347ca5c91`; the redeploy is expected
      to clear both to PASS. Any finding that is neither of those two is NEW and attributable. *(completed)*
- [x] Run `bash .claude/scripts/verify-touched.sh` over the union of every path this task
      touched, as this phase's own in-dispatch obligation. *(completed)*
- [x] Confirm `.claude/**` carries no hand-authored edit: every change in the deployed tree must
      be attributable to the redeploy, not to a direct write. *(completed: .claude/ is wholly
      gitignored and was never directly written in this task; only deploy-headless.sh touched it)*

**Timing**: 1 hour

**Depends on**: 1, 4

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: this phase asserts the redeploy clears exactly the 2 recorded drift findings
and introduces none. The implementer confirms by comparing the post-redeploy gate 3/5 output
against the two paths named in `## Recorded Baselines`, treating any third finding as new rather
than pre-existing.

**Files to modify**:

- `agent-system/extensions/core/index-entries.json` - `line_count` reconciled for the doc Phase 4 edited.
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration (`deploy-headless.sh`), an implicit scope claim over the entire deployed tree that no real declared path can express.
- `agent-system/extensions/core/scripts/tests/test-validate-handoff-location.sh` - NOT in the
  original Files to modify list. The first `deploy-headless.sh` run landed clean on gates 3/4/5
  but RESULT=landed_verify_red on an unrelated, pre-existing SC2155 shellcheck finding at this
  file's line 46 (`export REPO_ROOT=$(...)` masking a subshell's return value), confirmed via
  `git log` to predate this task (commit `56050ea00`). Fixed forward (declare-then-export split)
  rather than leaving the deploy blocked. *(deviation: altered -- see this phase's own deviation
  note and `issue-record.sh` entry)*

**Verification**:

- `timeout 540 bash .claude/scripts/deploy-headless.sh` exits 0.
- Gates 3 and 5: both PASS, i.e. the 2 recorded baseline findings are cleared and no new finding
  appears. This is the plan's single legitimate assertion point for those gates — they could not
  be asserted absolutely in any earlier phase, and are asserted here because this is the redeploy
  phase.
- `bash .claude/scripts/verify-touched.sh` over this task's full touched-path union: no failure
  attributable to this task's own paths.
- **The complete gate set is deferred to the orchestration close.** Under `/orchestrate` this
  phase's own in-dispatch obligation is the scoped touched-path check plus this explicit
  deferral — never an independent full-battery invocation as this phase's criterion. The complete
  set is discharged once per invocation at Move 4's batch gate stage
  (`context/contracts/batch-gate-stage.md`). A standalone, non-orchestrated run of this phase,
  with no Move 4 to defer to, instead runs `bash .claude/scripts/verify-deploy.sh` directly.

---

## Testing & Validation

- [x] `test-orchestrate-dispatch-watchdog.sh`: both new fixtures pass (single-launch reap leaves
      no surviving recorded pid; two-cycle launch reaps the prior cycle's pid and inner pid), and
      the pre-existing fixtures stay green. *(completed: 17/17)*
- [x] `test-orchestrate-cycle-postflight.sh`: the quota-flagged fixture asserts no
      `RECOVERY_DECLINED` record, `persisted_status` equal to the pre-dispatch fixture value,
      `quota_halt` present in the emitted JSON and on `mt_state_file`, and
      `infra_exempt_cycle=true`; the default-false fixture asserts today's behaviour unchanged.
      *(completed: 450/450)*
- [x] `test-orchestrate-cycle-plan.sh`: a `quota_halt`-bearing `mt_state_file` yields
      `stop.reason == "quota_exhausted"` with a non-empty resume message, zero `dispatch[]` rows,
      and no `plan_cache`; marker-absent behaviour is unchanged. *(completed: 689/689)*
- [x] `test-stall-reprompt-wiring.sh` passes standalone after every phase that edits SKILL.md or
      the state-machine doc (24/24 at the recorded baseline). *(completed: 24/24 confirmed
      standalone, repeatedly; intermittently flaky under heavy concurrent sibling-agent write
      pressure on SKILL.md, static content verified correct every time)*
- [x] Gate 4 (task-reference lint): no findings, asserted absolutely (green at `347ca5c91`).
      *(completed: 0 findings across every edited file, confirmed via check-task-references.sh)*
- [x] Gates 3 and 5: cleared relative to the recorded 2-finding baseline, asserted only at
      Phase 5. *(completed: both PASS post-redeploy, 0 findings)*
- [x] `context/patterns/infra-failure-discrimination.md` documents the quota class as a third,
      independent signal, with the existing two-signal `AND` conjunction's must-not-weaken warning
      left intact. *(completed)*
- [x] Redeploy clean; no hand-authored file under `.claude/**`. *(completed:
      RESULT=landed_verify_clean, 42/42 checks)*

## Artifacts & Outputs

- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` — watchdog launch/reap fix;
  quota branch on the idle-notice rule; `--quota-exhausted` wiring; corrected stop-reason list.
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh` — recorded inner-pid
  mechanism and updated header contract.
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh` — `--quota-exhausted`
  flag, quota classification arm, prior-status restore, `quota_halt` emission.
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh` — `quota_halt` consumption and
  the `quota_exhausted` whole-run stop.
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md` — quota branch,
  `quota_halt` field, `quota_exhausted` exit-status narrative.
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md` — new
  quota-class section.
- `agent-system/extensions/core/index-entries.json` — reconciled `line_count`.
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh`,
  `test-orchestrate-cycle-postflight.sh`, `test-orchestrate-cycle-plan.sh` — new fixtures.
- Regenerated `.claude/**` deploy mirror (not an authored artifact).

## Rollback/Contingency

Each phase commits per green sub-step, so reverting is a matter of dropping the phase's own
commits — no destructive working-tree operation is needed for the ordinary case.

If a genuine rollback of uncommitted work becomes necessary, take a snapshot first per
`context/contracts/recovery.md`'s rollback rung, which names the exact invocation shape including
its out-of-scope override flag for the deliberate whole-tree case. Do not emit a bare
`git-snapshot.sh 785` as a routine precaution; an ordinary defensive checkpoint before risky work
uses the `--no-revert` form, which is durable without reverting the tree.

Phase-specific contingencies:

- **`setsid` unavailable or refusing**: the recorded-inner-pid mechanism from the same phase is
  independently sufficient; drop the `setsid` half, keep the inner-pid reap, and state the
  narrowing in the phase's own notes.
- **The `pending_dispatch` record is absent when the quota arm fires**: the arm emits a loud
  notice and leaves the status untouched. This is the designed degrade, not a failure to fix — a
  guessed prior status would be worse than a preserved in-progress one.
- **A redeploy leaves gate 3 or 5 red with a NEW finding**: that finding is attributable to this
  task. Fix forward in the source store and redeploy again; never hand-patch `.claude/**` to make
  a gate pass, which would mask the divergence rather than fix it.
