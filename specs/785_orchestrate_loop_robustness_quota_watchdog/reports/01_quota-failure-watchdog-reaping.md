# Research Report: Task #785

**Task**: 785 - Loop robustness: quota failures and watchdog reaping
**Started**: 2026-12-07T15:57:51Z
**Completed**: 2026-12-07T16:40:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`,
  `orchestrate-dispatch-watchdog.sh`, `orchestrate-cycle-plan.sh`, `orchestrate-unwind-dispatch.sh`,
  `orchestrate-loop-guard-init.sh`, `lake-build-guard.sh`
- `agent-system/extensions/core/context/patterns/infra-failure-discrimination.md`
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- `agent-system/extensions/core/scripts/tests/test-orchestrate-dispatch-watchdog.sh` (test pattern)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **GOAL (a) is a missing third discrimination signal, not a bug in the existing one.**
  `dispatch_was_transport_error` (the existing infra signal) is defined to be `false` whenever
  *any* subagent-authored text exists — and a dispatch that dies to a usage-limit/quota wall
  typically has already written Stage-0 early metadata (and possibly more) before the limit
  bites, so it correctly reports `transport_error=false`. That routes it straight into
  `orchestrate-cycle-postflight.sh`'s `RECOVERY_DECLINED` arm (decline_reason usually
  `STATUS_IN_PROGRESS`), which records a `RECOVERY_DECLINED` system defect — exactly the observed
  bug. A new, orthogonal narrated signal (`dispatch_quota_exhausted` or similar) is needed,
  checked *before* the `RECOVERY_DECLINED` case arm, analogous to the existing
  `META_SUPERSEDED_NOOP` carve-out which is already structured as "a separate case arm... MUST
  NOT be folded into" the RECOVERY_DECLINED arm (`orchestrate-cycle-postflight.sh:1085-1104`).
- **The "restore pre-dispatch status" mechanism already exists and is reusable, but its
  by-hand restore tool (`orchestrate-unwind-dispatch.sh`) explicitly cannot be used here.**
  `orchestrate-cycle-plan.sh` already captures `prior_status`/`prior_last_updated`/
  `prior_session_id` into each task's `pending_dispatch` record at dispatch-prepare time
  (`orchestrate-cycle-plan.sh:3936-3944`, `:4319-4327`) specifically so a prepared-but-abandoned
  dispatch can be unwound. But `orchestrate-unwind-dispatch.sh`'s own refusal gate #4 explicitly
  requires that `.return-meta.json` is **not** newer than the dispatch file — i.e. it refuses the
  moment an agent has actually started. A quota failure happens mid-dispatch, after Stage 0's
  early-metadata write, so this by-hand tool structurally cannot be the restore path. The data
  (`pending_dispatch.prior_status`) is still the right source; a **new, narrower** restore —
  modelled on the already-working `IDENTICAL DISPATCH HALT` restore filter at
  `orchestrate-cycle-plan.sh:4252-4262` — needs to live inside the postflight quota-classification
  arm itself, writing only `.status`/`.last_updated`/`.session_id` back via `state-write.sh`.
- **GOAL (b) is confirmed as two separate, independently-fixable process-management bugs**,
  both traceable to the exact snippets in `skills/skill-orchestrate/SKILL.md` and
  `orchestrate-dispatch-watchdog.sh`'s own re-exec. This codebase already has a working precedent
  for the fix (`lake-build-guard.sh`'s documented `setsid` + process-group-kill idiom).
- **Recommended approach**: thread a new narrated-LLM boolean (quota) through the same call sites
  `--transport-error` already uses; add one new early case arm in postflight; reuse (not
  reinvoke) `pending_dispatch.prior_status` for restore; add a new whole-run `stop.reason` value
  (`quota_exhausted`) consumed by Move 4's loop condition; fix the watchdog launch/reap to use a
  process group (or an explicitly recorded inner pid) and to reap any still-live prior-cycle
  watchdog before overwriting the pidfile.

## Context & Scope

Researched: the exact current code paths that (a) classify a dispatch's absent/declined outcome
as `RECOVERY_DECLINED` vs. infra-exempt, and how a quota/usage-limit idle notification could be
threaded into that same machinery without widening any existing trigger; and (b) how
`orchestrate-dispatch-watchdog.sh` is launched and reaped, to find exactly why killing its pidfile
pid leaves its `timeout` child alive, and why a new cycle's launch loses the handle on the prior
cycle's watchdog.

Not in scope (left to planning): the exact wording/shape of the harness's own idle-notification
`failureReason` field (this repo has **no existing code that parses one today** — confirmed by
exhaustive grep; see Findings below), the precise new `stop.reason` wiring inside
`orchestrate-cycle-plan.sh`'s Stage 7 terminal-check machinery (not fully traced — see Risks), and
whether `setsid` is the right primitive on this project's actual runtime vs. recording the
`timeout` child's own inner pid (both are viable; `setsid` has a working precedent in this exact
codebase, see Findings).

## Findings

### Codebase Patterns

**No existing quota/usage-limit handling at all.** `grep -rn "quota\|usage limit\|usage_limit\|rate
limit\|rate_limit\|failureReason"` across `agent-system/extensions/core/` turns up nothing
relevant — this is genuinely new ground, not a regression of an existing feature.

**The existing infra-failure discrimination is a two-signal, narrated+mechanical conjunction**
(`context/patterns/infra-failure-discrimination.md`):
- `dispatch_was_transport_error` (narrated LLM judgment, set immediately after each Agent call
  returns): `true` **only** if the tool call returned a transport/API error with **no
  subagent-authored text at all**. Any subagent-authored text — even text describing the
  subagent's own error — forces `false`. A dispatch that died to a quota wall after writing
  Stage-0 `.return-meta.json` (the early-metadata contract every agent definition mandates) has
  subagent-authored evidence it ran, so this signal is **correctly** `false` for a quota death.
  This is why the existing mechanism cannot already be catching this case — it was never designed
  to.
- `meta_touched` (mechanical, `orchestrate-cycle-postflight.sh:1005-1011`): mtime of
  `.return-meta.json` vs. `dispatch_start_ts`.
- Classification: infra **iff** `transport_error=true AND meta_touched=false`. A documented
  narrower exemption (`infra-failure-discrimination.md` lines 76-94) also covers
  `decline_reason=STATUS_IN_PROGRESS` with neither stall nor strand record-time corroboration —
  but it is gated on `rd_transport_recoverable`, itself gated on the same `transport_error=true`
  outer AND (`orchestrate-cycle-postflight.sh:1185-1188`). A quota death never sets
  `transport_error=true`, so it never reaches this exemption either. **This confirms the observed
  bug mechanically**: decline_reason=`STATUS_IN_PROGRESS`, no corroboration, `transport_error`
  correctly `false` (the agent did write early metadata) → falls straight through to the
  `RECOVERY_DECLINED` system-defect record at `orchestrate-cycle-postflight.sh:1105-1243`.

**The `META_SUPERSEDED_NOOP` case arm is the exact structural precedent for a quota carve-out.**
At `orchestrate-cycle-postflight.sh:1084-1104`, inside the same
`case "$decline_reason" in ... esac`, `META_SUPERSEDED_NOOP` is explicitly commented "a SEPARATE
case arm from STATUS_IN_PROGRESS|STATUS_NOT_SUCCESS|META_DISPATCH_SEQ_MISMATCH below — MUST NOT be
folded into it", and explicitly skips `system-defect-record.sh`, `issue-record.sh`, and any
`rd_*` corroboration read. A quota carve-out should take the **same shape**: a value checked ahead
of (or as a sibling to) that `case` statement, bypassing the defect-recording arm entirely,
without touching `META_SUPERSEDED_NOOP`'s own unrelated detection path
(`.dispatch/<seq>.superseded.json`). Recommendation: do not try to overload `decline_reason`
itself (that is `orchestrate-recover-outcome.sh`'s own vocabulary, unrelated to what the
orchestrator observed about the Agent-tool call); instead gate the new arm on the new flag
directly, checked structurally before entering the `case` at all — mirroring how `transport_error`
and `meta_touched` are read as independent inputs rather than folded into `decline_reason`.

**The restore-pre-dispatch-status mechanism already exists for a different purpose and is the
right data source, but its own tool refuses exactly the case we need.**
`orchestrate-cycle-plan.sh` already captures, for every non-replay dispatch, a `pending_dispatch`
record (`orchestrate-loop-guard-init.sh --record-pending`) carrying `prior_status`,
`prior_last_updated`, `prior_session_id`, and `prior_dispatch_seq_counter`
(`orchestrate-cycle-plan.sh:3936-3944`, record built at `:4319-4327`). This is read back by the
**working, tested** `IDENTICAL DISPATCH HALT` restore at `orchestrate-cycle-plan.sh:4252-4262`:

```bash
_idh_restore_filter='(.active_projects[] | select(.project_number == $num)) |= (
  .status = $status
  | (if $lu == "" then del(.last_updated) else .last_updated = $lu end)
  | (if $sid == "" then del(.session_id) else .session_id = $sid end)
)'
bash "$SCRIPT_DIR/state-write.sh" "$_idh_restore_filter" --session-id "$session_id" \
  --argjson num "$t" --arg status "$_pd_prior_status" --arg lu "$_pd_prior_last_updated" \
  --arg sid "$_pd_prior_session_id" --regen-todo
```

This is the exact filter shape GOAL (a)'s "task keeps its pre-dispatch status" needs — it is
already proven, already uses the sanctioned writer (`state-write.sh`) and already regenerates
`TODO.md`. However, the **dedicated** by-hand recovery script,
`orchestrate-unwind-dispatch.sh`, is explicitly documented as never invoked automatically
(header: "This is a BY-HAND tool only... never invoked automatically by the orchestrate loop"),
and its refusal gate #4 is unconditional: "Neither the task's `.return-meta.json` nor
`.orchestrator-handoff.json` is newer than the dispatch file... A dispatch an agent has started...
must NEVER be unwound." A quota-killed dispatch has, by construction, already written
`.return-meta.json` (Stage 0), so gate #4 refuses it outright, and the tool is by-hand-only
regardless. **Conclusion**: reuse the `pending_dispatch.prior_status` *data*, not the unwind
*script*. The postflight quota arm should read the task's own
`.orchestrator-loop-guard`'s `pending_dispatch.prior_status`/`prior_last_updated`/
`prior_session_id` directly (same read `orchestrate-unwind-dispatch.sh` performs,
minus its refusal gates) and apply the same restore filter shown above, scoped to
*status/last_updated/session_id only* — never touching `dispatch_seq_counter`, the lock, or the
dispatch file, since (unlike an unwind) postflight still needs those for its own bookkeeping.

**The final postflight JSON schema (`orchestrate-cycle-postflight.sh:3014-3063`) is the one
contract point `skill-orchestrate/SKILL.md`'s Move 3 reads from** (`dispatch_status`,
`persisted_status`, `verdict`, `halt`, `infra_exempt_cycle`, `report_missing`,
`stall_suspected`, `stranded_suspected`). A new quota classification needs to surface through
this same emit (both the `user_decision_json != "null"` and the plain branch, which are
byte-for-byte parallel except for the `user_decision` key) — a new field (e.g. `quota_halt`,
carrying `{reset_hint, model}` or similar) is the natural extension point, consumed by
SKILL.md's Move 3 loop exactly where it already reads `infra_exempt_cycle`/`stall_suspected`
(`skills/skill-orchestrate/SKILL.md:232-238`).

**The idle-notice path (Move 2 "Idle-Notice Variant") is the wrong relay for a quota death and
must be bypassed, not extended.** `orchestrate-state-machine.md:1614-1651` describes the existing
three-term trigger (idle notification + stale/absent dispatch_seq + `dispatch-strand-probe.sh`
confirmation) that feeds `idle_notice_observed` → the **same** `pending_stall_reprompt[]` relay
`stall_suspected`/`stranded_suspected` already share, i.e. it schedules exactly one re-prompt /
re-dispatch. GOAL (a) explicitly forbids this for a quota death ("no stall re-prompt — it would
hit the same limit"). This means the orchestrator's own narrated judgment, on observing an idle
notification, must branch on the failureReason **before** falling into the existing idle-notice
write at Move 2 (`skill-orchestrate/SKILL.md:221-223`) — a quota-classified idle notification
should never populate `idle_notice_observed` at all; it should set the new
`dispatch_quota_exhausted` signal instead and let Move 3's postflight call carry it through
`--quota-exhausted true`, parallel to today's `--transport-error "${task_transport_error:-false}"`
argument (`skill-orchestrate/SKILL.md:225-226` area).

**Watchdog process-management bug (GOAL b), confirmed by direct code reading.**
`orchestrate-dispatch-watchdog.sh:280-311`: the top-level invocation (no
`_WATCHDOG_INTERNAL_SWEEP_LOOP`) runs, as a **foreground**, non-exec'd child call:

```bash
timeout "$OUTER_BOUND" bash "${BASH_SOURCE[0]}" --session ... "${TASK_PAIRS[@]}"
rc=$?
```

`skill-orchestrate/SKILL.md:211-215` launches this whole script backgrounded and captures the
*outer* script's own pid:

```bash
nohup bash .claude/scripts/orchestrate-dispatch-watchdog.sh ... &
watchdog_pid=$!
echo "$watchdog_pid" > "specs/.orchestration/.watchdog-pid-${session_id}"
```

So `watchdog_pid` names only the **outermost** bash process, which is itself blocked waiting on
`timeout` (its own child), which itself is waiting on the internal sweep-loop `bash "$0"` (its own
child, i.e. the outer script's grandchild). In a non-interactive script, these three processes
sit in the **same** process group (no job-control pgid separation happens for a plain foreground
pipeline), but the reap at `skill-orchestrate/SKILL.md:408-410` ("if the pidfile ... names a still
-live pid, `kill` it") sends a signal to that single pid only — bash's default disposition for
SIGTERM while blocked in `wait()` on a foreground child is to die without forwarding the signal to
that child's own process group. The result: the outer bash process dies, but `timeout` (and the
sweep-loop bash underneath it) is **not** a child of PID 1 — it is simply orphaned and keeps
running, polling every `--poll-interval` (default 60s) until its own `--outer-bound` (default
3000s / 50 minutes) elapses on its own. This matches GOAL (b)'s description exactly.

**This codebase already has a working precedent for the fix.** `scripts/lake-build-guard.sh`'s own
header (lines 125-132) documents precisely this failure shape for an analogous situation (a bash
guard script blocked on its own `lake` child) and the accepted remedy: launch under `setsid` so
the guard process becomes its own process-group leader (pgid == its own pid), then signal the
**group** (not just the pid) to get prompt termination of the whole chain — "killing only the
shell while its `lake` child is still running leaves bash blocked in `wait()` until that child
dies on its own" is verbatim the same bug GOAL (b) describes for the watchdog. `kill -0 <pid>` is
the already-standard liveness check (`lake-build-guard.sh`'s own "WAITING ON AN IN-FLIGHT GUARDED
BUILD" section, and `test-orchestrate-dispatch-watchdog.sh`'s own fixture style never uses
`ps`/`pgrep`).

**Recommended fix for GOAL (b), launch side** (`skill-orchestrate/SKILL.md:211-215`): launch under
`setsid` so `watchdog_pid` (still `$!` immediately after the backgrounded `&`) is simultaneously
the process's pid **and** its pgid:

```bash
nohup setsid bash .claude/scripts/orchestrate-dispatch-watchdog.sh --session "$session_id" \
  --alert-file "$alert_file" $pairs \
  >"specs/.orchestration/.watchdog-${session_id}.log" 2>&1 &
watchdog_pid=$!
echo "$watchdog_pid" > "specs/.orchestration/.watchdog-pid-${session_id}"
```

**Recommended fix, reap side** (`skill-orchestrate/SKILL.md:408-410`): signal the group, not the
bare pid:

```bash
if [ -f "specs/.orchestration/.watchdog-pid-${session_id}" ]; then
  old_pid="$(cat "specs/.orchestration/.watchdog-pid-${session_id}")"
  if [ -n "$old_pid" ] && kill -0 "$old_pid" 2>/dev/null; then
    kill -- "-$old_pid" 2>/dev/null   # negative pid == whole process group under setsid
  fi
  rm -f "specs/.orchestration/.watchdog-pid-${session_id}"
fi
```

**Recommended fix for the "reap prior-cycle watchdogs at each new launch" half of GOAL (b)**: the
reap snippet above is currently prose-sited only once, at the END of the whole run (Move 4, just
before Move 5's conclusion — confirmed by reading the full Move 4 section,
`skill-orchestrate/SKILL.md:343-411`: the reap sits after the batch-gate/roadmap-update stages,
which only fire once the multi-cycle loop is about to exit). Each cycle's own Move 2 (`:203-216`)
launches a brand-new watchdog and **unconditionally overwrites** the single pidfile path
`specs/.orchestration/.watchdog-pid-${session_id}` (note: no per-cycle suffix in the filename —
every cycle in one run shares the same pidfile path), with no reap of whatever pid was already
recorded there from the previous cycle. Across an N-cycle run, cycles 1..N-1's watchdog processes
are never explicitly reaped at all — each one is only bounded by its own `--outer-bound` default
(50 minutes), and only the pid belonging to the LAST cycle is ever reaped by Move 4's end-of-run
snippet. Fix: insert the identical reap-if-live snippet immediately **before** the `nohup setsid
...` launch line at Move 2, i.e. reap-then-launch at every cycle's dispatch-watchdog site, not
only once at the very end.

### External Resources

Not applicable — this is a pure codebase mechanics task; the GOAL text is entirely in terms of
this repository's own existing orchestration primitives. No external library/documentation
research was needed or performed.

### Generated/Derived Companion Surfaces

None identified. `.claude-extensions.json`'s `coupled_generated_surfaces` (if present) was not
consulted as load-bearing here because the whole edit surface (`orchestrate-dispatch-watchdog.sh`,
`orchestrate-cycle-postflight.sh`, `infra-failure-discrimination.md`, and the prose inside
`skill-orchestrate/SKILL.md` and `orchestrate-state-machine.md`) are hand-authored source-store
files, not generated from another source; redeploy via `deploy-headless.sh` is the only
regeneration step this task's own file_scope implies (mirroring in `.claude/**`), already named
explicitly in the task description.

## Recommendations

1. **New narrated signal, not a widened existing one.** Add `dispatch_quota_exhausted`
   (narrated-LLM judgment, same timing discipline as `dispatch_was_transport_error`: set
   immediately when the orchestrator observes an idle notification whose `failureReason` names a
   usage/rate/quota limit — exact matching vocabulary, e.g. "usage limit", "rate limit", "quota
   exceeded", is a planning decision, not a research one, since no such field exists in this
   codebase today to pattern-match against). Thread it into `orchestrate-cycle-postflight.sh` as a
   new `--quota-exhausted true|false` flag, parsed alongside `--transport-error`
   (`orchestrate-cycle-postflight.sh:370`, `:390`).
2. **Bypass the idle-notice relay entirely for a quota classification.** At Move 2's Idle-Notice
   Variant site (`skill-orchestrate/SKILL.md:221-223`), branch: a quota-classified idle
   notification must never write `idle_notice_observed`, must never reach
   `pending_stall_reprompt[]`, and must not wait for `dispatch-strand-probe.sh` confirmation at
   all (retrying would just hit the limit again — the three-term trigger's whole point, bounding
   a *spurious* idle notice, does not apply once the failureReason itself already names the
   cause).
3. **New postflight case arm, sited like `META_SUPERSEDED_NOOP`.** Check
   `dispatch_quota_exhausted=true` structurally before (or beside) the
   `case "$decline_reason" in ...` switch at `orchestrate-cycle-postflight.sh:1084`. On this path:
   skip `system-defect-record.sh`/`issue-record.sh` "orchestration defect" entirely (no
   RECOVERY_DECLINED), apply the narrow prior-status-only restore filter described in Findings
   (sourced from this task's own `.orchestrator-loop-guard`'s `pending_dispatch.prior_status`
   triple, never from `orchestrate-unwind-dispatch.sh`), and increment the existing
   `infra_failures` counter/cap machinery (same shape as the current
   `transport_error=true AND meta_touched=false` exemption at
   `orchestrate-cycle-postflight.sh:1289-1310`) so it is still bounded, auditable, and consistent
   with the existing `MAX_INFRA_FAILURES=3` precedent — even though, per Recommendation 4, a
   single quota hit should likely halt the *whole run* immediately rather than waiting for three.
4. **New whole-run stop reason, not merely a per-task block.** A quota/usage limit is an
   account/model-wide constraint, not a per-task flake — GOAL (a) says "the run stops cleanly",
   singular. Add a new `stop.reason: "quota_exhausted"` value to the existing `stop_json` contract
   (`skill-orchestrate/SKILL.md:117-125`; sibling to the documented `max_cycles`/
   `no_eligible_stuck`/`max_infra_failures`/`convergence_guard`/`all_terminal` set). The cleanest
   wiring: postflight's new quota arm (Recommendation 3) writes a `quota_halt` object (reset hint,
   model, and alternative model/effort flags — citing the documented flag set `--haiku`/
   `--sonnet`/`--opus`/`--fable` from `.claude/CLAUDE.md`'s Hard Mode section) onto
   `mt_state_file`; Move 1 of the **next** cycle (`orchestrate-cycle-plan.sh`) checks for this
   marker first and emits `stop={reason: "quota_exhausted", message: <resume line>}` immediately,
   before any further planning — the same shape the existing terminal checks already use, so Move
   4's loop condition (`skill-orchestrate/SKILL.md:345-346`) needs no change at all. This keeps
   `stop_json` the single source of truth for every halt reason, as it already is.
5. **Watchdog launch/reap fix (GOAL b)**: adopt `setsid` at the Move 2 launch site and a
   group-signal (`kill -- "-$pid"`) at every reap site, per the exact snippets given in Findings.
   Add the identical reap-if-live-before-launch snippet at Move 2 itself (not only at Move 4's
   end-of-run site) to close the prior-cycle-leak half of GOAL (b).
6. **Fixtures**: extend `scripts/tests/test-orchestrate-dispatch-watchdog.sh` (or a sibling) with
   a case that launches the *real* script (not the stubbed-probe fixture already there) under the
   fixed launch snippet, captures the pid, performs the fixed reap, and asserts — via explicit
   `kill -0` on a **recorded** child pid (never `ps`/`pgrep -f`, consistent with this suite's own
   existing discipline) — that no process in the chain survives. Add a second fixture simulating
   two consecutive "cycles" (two launches sharing one pidfile path) and asserting the first
   cycle's pid is dead after the second cycle's launch runs. For GOAL (a), extend
   `test-orchestrate-cycle-postflight.sh` with a quota-flagged invocation asserting: no
   `RECOVERY_DECLINED` record, `persisted_status` equal to the pre-dispatch status fixture value,
   and the new `quota_halt` field present in the emitted JSON.
7. **Documentation**: add the quota class to
   `context/patterns/infra-failure-discrimination.md` as a **new, separate section** (not a
   widening of the existing two-signal table — it is a third, independent signal with different
   consequences: no stall relay, immediate whole-run stop rather than a 3x-capped per-occurrence
   exemption), per the task's own DONE WHEN criterion.

## Decisions

- Reuse `pending_dispatch.prior_status` (and siblings) as the *data source* for status
  restoration; do **not** attempt to invoke or relax `orchestrate-unwind-dispatch.sh`'s refusal
  gates — that script's by-hand-only, pre-agent-start-only contract is intentional and documented,
  and loosening gate #4 would let an automated path unwind a dispatch an agent has already acted
  on, which is exactly what that gate exists to prevent.
- Model the new quota case arm on `META_SUPERSEDED_NOOP`'s existing shape (separate arm, explicit
  MUST NOT fold into `RECOVERY_DECLINED`) rather than inventing a new discrimination idiom.
- Treat a quota classification as warranting an immediate whole-run stop (new `stop.reason`),
  not merely feeding the existing per-occurrence `MAX_INFRA_FAILURES=3` cap — a quota wall binds
  for the rest of the session regardless of which task hits it next, so letting the run spend two
  more cycles discovering that again would contradict GOAL (a)'s "stops cleanly" requirement.

## Risks & Mitigations

- **Risk**: the exact shape/field name of the harness's idle-notification `failureReason` is
  external to this repository and not fully specified by anything grep-able here. **Mitigation**:
  the design above treats the parsing of "does this failureReason name a usage limit" as a
  narrated LLM judgment (identical in kind to how `dispatch_was_transport_error` is already a
  narrated judgment, not a mechanical string match) — robust to the harness's exact wording
  without requiring a brittle regex in bash. Planning should still define a short, documented
  vocabulary of trigger phrases (mirroring `infra-failure-discrimination.md`'s own "Positive
  transport-error indicators" bullet list) for consistency across dispatches.
- **Risk**: `orchestrate-cycle-plan.sh`'s Stage 7 terminal-check / `stop_json` construction was
  read only partially (confirmed `MAX_INFRA_FAILURES` is applied **per-task**, feeding
  `blocked[]`, not as a documented `stop.reason` value today — the SKILL.md comment listing
  `max_infra_failures` as a "partial exit" reason was not independently verified against the
  script's own stop-construction code before this report's token budget closed). Planning should
  re-verify exactly where/how `stop_json` is assembled in `orchestrate-cycle-plan.sh` before
  wiring the new `quota_exhausted` reason, rather than assuming the per-task pattern applies
  unchanged to a whole-run reason.
- **Risk**: `setsid`'s behavior differs subtly across whether the calling shell is already a
  process-group leader (some `setsid` implementations require `-f`/`--fork` in that case, or
  refuse outright). `lake-build-guard.sh`'s header documents the *intended* contract but its own
  launch call site uses no `setsid` in this repo's visible source — it is documented as a
  precondition the (external) caller satisfies, not exercised by a local script test.
  **Mitigation**: the recommended fixture (Recommendation 6) should run against this project's
  actual harness-invoked bash, not merely in isolation, and planning should fall back to the
  "record the inner pid" alternative GOAL (b) itself explicitly permits
  (`orchestrate-dispatch-watchdog.sh` could instead write its own `timeout` child's pid to a
  second file) if `setsid` proves unreliable in that environment.

## Context Extension Recommendations

- **Topic**: Quota/usage-limit dispatch failures.
- **Gap**: `context/patterns/infra-failure-discrimination.md` documents only the
  transport-error/meta-touched discrimination; there is no existing pattern doc for a
  narrated-signal-driven, whole-run-halting failure class.
- **Recommendation**: add a new section (or sibling pattern file) to
  `infra-failure-discrimination.md` documenting the quota class exactly as DONE WHEN requires —
  this is already named as part of this task's own scope, not a separate task.

## Appendix

### Search queries / commands used

- `jq -r '.active_projects[] | select(.project_number == 785)' specs/state.json` — task record
  and `file_scope`.
- `grep -rn "quota\|usage limit\|usage_limit\|rate limit\|rate_limit" .` — confirmed no existing
  handling.
- `grep -rln "RECOVERY_DECLINED\|stranded_suspected\|stall_suspected\|dispatch_was_transport_error" .`
  — located every consumer site.
- `grep -n "setsid\|process group\|kill -- -\|pgid\|getpgid" scripts/*.sh context/ docs/` —
  located the `lake-build-guard.sh` precedent.
- `grep -n "pending_dispatch\|record-pending\|clear-pending" scripts/orchestrate-loop-guard-init.sh`
  — confirmed the restore-data contract.
- Direct `Read` of `orchestrate-dispatch-watchdog.sh` (full file, 338 lines),
  `infra-failure-discrimination.md` (full file, 164 lines), relevant excerpts of
  `orchestrate-cycle-postflight.sh` (~1000-1300, ~2990-3063), `orchestrate-cycle-plan.sh`
  (~3920-4335), `skill-orchestrate/SKILL.md` (~69-430), `orchestrate-state-machine.md`
  (~1614-1992), `orchestrate-unwind-dispatch.sh` (header), `lake-build-guard.sh` (~100-170).

### References

- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh:280-311` (re-exec under
  `timeout`), `skills/skill-orchestrate/SKILL.md:203-216` (launch), `:408-410` (reap).
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh:1084-1243` (decline_reason
  case/RECOVERY_DECLINED), `:1289-1310` (infra-failure exemption), `:3003-3063` (final JSON
  schema).
- `agent-system/extensions/core/scripts/orchestrate-cycle-plan.sh:3936-3944`, `:4252-4262`,
  `:4319-4327` (pending_dispatch prior_* capture and the working IDENTICAL DISPATCH HALT restore).
- `agent-system/extensions/core/scripts/orchestrate-unwind-dispatch.sh:1-80` (by-hand-only
  contract and refusal gates).
- `agent-system/extensions/core/scripts/lake-build-guard.sh:125-132` (setsid/process-group
  precedent).
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md:1614-1992`
  (Idle-Notice Variant, relay field schemas).
