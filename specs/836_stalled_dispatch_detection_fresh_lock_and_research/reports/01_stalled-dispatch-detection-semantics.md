# Research Report: Task #836

**Task**: 836 - Close two measured gaps in orchestrate's stalled-dispatch detection: an idle
dispatch holding a fresh lock is never flagged, and a healthy long research dispatch is flagged
as stranded.
**Started**: 2026-12-13T23:40:00Z
**Completed**: 2026-12-13T23:53:53Z
**Effort**: medium (design decision + multi-file, dependency-ordered edit)
**Dependencies**: None
**Sources/Inputs**: Codebase reading (`dispatch-strand-probe.sh`, `phase-heartbeat-lib.sh`,
`orchestrate-cycle-postflight.sh`, `orchestrate-dispatch-watchdog.sh`, `task-lock.sh`,
`reconcile-task-status.sh`, `skill-orchestrate/SKILL.md`, `orchestrate-state-machine.md`,
`handoff-schema.md`, `return-metadata-file.md`, existing test files)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- **Gap A's root cause is structural, not a tuning problem.** The Idle-Notice Variant's own
  third trigger term is gated on `dispatch-strand-probe.sh`'s heartbeat-staleness conjunction,
  and that conjunction is evaluated exactly once, synchronously, at the moment the idle
  notification arrives. Because the task-lock heartbeat only pulses at dispatch-start and at
  implementation phase transitions, a dispatch that goes idle shortly after one of those pulses
  has a fresh lock for up to `TASK_LOCK_STALE_MIN` (default 30) minutes regardless of how idle it
  actually is — so the confirming term fails at exactly the moment it is checked, and (critically)
  nothing re-checks it later: the variant only *records* the observation for a future Move 3 pass
  that a never-returning dispatch has no other path into.
- **Gap B's root cause is also structural.** Research and plan dispatches write no artifact and
  make no commit until the very end, so the probe's artifact-quiescence and commit-quiescence
  terms are *always* true for those two phases, healthy or not — the conjunction degenerates to
  bare heartbeat staleness for exactly the two phases the probe's own header says must never be
  judged on bare staleness.
- **Recommended fix for A**: replace the probe-confirmation term with a direct check against the
  dispatch's own `.return-meta.json` (not `.orchestrator-handoff.json`, which research/plan never
  write) for a terminal status at the current `dispatch_seq`; on "not yet written," force exactly
  one bounded re-check after a short, stated quiet interval, then route through the *existing*
  stop-postflight-fresh-dispatch remedy already used for `stranded_suspected` — independent of
  heartbeat age entirely.
- **Recommended fix for B**: make `dispatch-strand-probe.sh` phase-aware via a new optional
  `--phase` flag. When phase is `research`/`plan`, the probe must decline to assert `stranded`
  on the heartbeat term alone (that would be bare staleness) — it degrades to `unknown` instead,
  leaving `outer_bound_reached` (already labeled as weaker evidence) as those two phases' sole
  stall signal. This is additive and back-compatible: every existing call site that omits
  `--phase` is unaffected.
- **Scope**: five scripts, two prose docs, plus tests — spans a dependency order (the probe's new
  flag must land before any caller passes it) and has direct file-territory overlap with a
  concurrently-dispatched sibling task on `SKILL.md`. See Risks & Mitigations.

## Context & Scope

Researched the detection semantics named in the task description's "WHAT THIS TASK OWES"
paragraph: (A) why an idle dispatch holding a fresh lock is never flagged, and (B) why a healthy
long research/plan dispatch gets a false `stranded` verdict. Scope was read-only: no code was
changed. The task's own "GAP A" and "GAP B" narratives (an implementation-dispatch incident and a
measured false alarm on a research dispatch, respectively) were taken as the starting premises
and independently verified against the live scripts and docs below, per the Recorded Starting
Position's obligation to re-derive rather than trust the carried description.

## Findings

### Codebase Patterns

**The probe's measured conjunction** (`agent-system/extensions/core/scripts/dispatch-strand-probe.sh`):
`stranded` fires iff (1) `task-lock.sh check`'s lock_state is `held-live` or `held-stale`
(heartbeat stale), AND (2) no regular file under the task directory has moved in the stale
window, AND (3) zero commits touched the task directory in that window. `free`/`held-fresh` short-
circuits straight to `verdict=live` via the `heartbeat_fresh_or_no_lock` evidence tag — the
quiescence terms are never even evaluated when the heartbeat is fresh (lines 240-247).

**Heartbeat pulse sites are sparse, confirmed by direct read, not by the task description's
claim alone.** `phase_heartbeat_pulse()` (`scripts/lib/phase-heartbeat-lib.sh`) is called from
exactly two places repo-wide: `orchestrate-build-dispatch.sh` line 393 (`"dispatch-start"`, once,
before the Agent call) and `orchestrate-cycle-postflight.sh` line 572 (`"dispatch-end"`, once,
after the dispatch has already returned and postflight is running). The third caller,
`update-phase-status.sh`, pulses per real phase transition — but research and plan dispatches
never call `update-phase-status.sh` (that script is implementation-phase-only). Grepping the
whole core extension for `task-lock.sh heartbeat`/`session-heartbeat`/`phase_heartbeat_pulse`
turned up no `PreToolUse`/`PostToolUse` hook and no per-tool-call heartbeat mechanism of any
kind — confirmed this is not merely under-instrumented in two agents but absent as a mechanism
for research/plan entirely.

**Consequence for Gap A** (an implementation dispatch): heartbeat pulses do exist for
implementation (at each phase transition), so a dispatch that goes idle shortly after a phase
transition legitimately shows `held-fresh` for up to 30 minutes — exactly the measured window
(idle ~16 min, no file touched ~19 min, probe still reporting `live`/`held-fresh`). The Idle-
Notice Variant (`docs/architecture/orchestrate-state-machine.md`, "Idle-Notice Variant" section)
requires `dispatch-strand-probe.sh` to confirm non-live as its third trigger term, evaluated
*once*, at the moment the idle notification is handled (`SKILL.md`'s "Idle-notice rule": "confirm
via `dispatch-strand-probe.sh`, write `idle_notice_observed[t]=dispatch_seq`, proceed (no Agent
call, no awaiting)"). If term 3 fails at that moment — likely, since idle notifications arrive
promptly after a dispatch ends its turn, almost always inside the heartbeat's fresh window — the
map entry is never written. Nothing else re-evaluates it: `orchestrate-cycle-postflight.sh`'s own
`mv3_idle_hit` consumer (lines 3103-3105) only reads `idle_notice_observed` from *inside* Move 3's
per-task postflight body, and that body only runs when the drain loop processes a genuine
*completion* for the task (`SKILL.md`'s Move 3 "Drain-loop entry condition": "on EACH completion").
A dispatch that never returns — the exact GAP A scenario, ignoring its own queued Monitor
completion notices — never produces that completion event, so Move 3 never runs for it on its
own. This is the literal content of the task description's own diagnosis ("the variant defers the
work to that task's own Move 3, which an idle dispatch never reaches"), now confirmed against the
actual call graph rather than taken on faith.

**Consequence for Gap B** (a research dispatch): no phase transition ever pulses the heartbeat
mid-dispatch, so `heartbeat_age_min` simply tracks wall-clock time since `dispatch-start` for the
entire research/plan round. The measured false alarm (`heartbeat_age_min=38`, task finished 9
minutes later) is not an edge case near some threshold — it is the *expected* steady state for
any research/plan round longer than `TASK_LOCK_STALE_MIN`. Because research/plan write their
report/plan file only once, at the very end (`general-research-agent.md`'s Stage 6, after Stages
0-5 of pure reading/searching), and make no commit until the postflight-driven commit after
return, `artifact_quiescent` and `commit_quiescent` are true for the *entire* round regardless of
how much real work (the measured incident: ~35 live probe calls) is happening. The conjunction's
other two terms carry zero discriminating power for these two phases — only the heartbeat term
does any work, which is exactly "bare staleness" the probe's own header forbids.

**Existing infrastructure that already solves half of Gap A's remedy.**
`orchestrate-cycle-postflight.sh`'s handoff-recovery logic (lines ~1220-1236) already has a
`RECOVERY_DECLINED` branch that reads `.return-meta.json`'s `status` and `dispatch_seq` and
distinguishes "wrote `.return-meta.json` but never reached a terminal status" from "its
`.return-meta.json` carries a mismatched `dispatch_seq` (a stale predecessor's report)" — both by
name, both already correctly handled, once postflight runs. `scripts/lib/return-meta-status-
vocabulary.sh` already centralizes the terminal-status vocabulary this check would need. The
missing piece is not the recognition logic; it is a trigger that gets a never-returning
dispatch's task INTO that logic at all, since today only a natural completion (or a watchdog
alert *read inside* a postflight run that a completion already triggered) does so.

**The watchdog's alert is also read only inside postflight.**
`orchestrate-dispatch-watchdog.sh` polls `dispatch-strand-probe.sh` on its own clock
(`--poll-interval`, default 60s) independent of dispatch completion, and writes `stranded` or
`outer_bound_reached` (`--outer-bound`, default 3000s) to an alert file. But `SKILL.md`'s Move 3
reads that alert file only as its "first act" inside the per-task postflight body — which, again,
only runs on the drain loop's completion-triggered entry. A watchdog alert sitting in the file
for a dispatch that never completes is never read by anything.

**`.orchestrator-handoff.json` is structurally unusable as the Idle-Notice Variant's dispatch_seq
staleness check for research/plan.** `docs/architecture/handoff-schema.md`'s own rule (echoed in
every research/plan agent prompt, including this one) is that research and plan agents MUST NOT
write `.orchestrator-handoff.json` under any mode. The Idle-Notice Variant's term 2, as currently
written in `orchestrate-state-machine.md`, is "that task's handoff `dispatch_seq` is stale ... or
absent" — for research/plan this is *trivially and permanently* true (the file is either absent
or carries a stale value from a prior implementation round for the same task), independent of
whether the current research/plan dispatch is healthy. This is a second, independent defect
riding on the same variant, not previously named in the task description: term 2 of the three-
term trigger is unusable for two of the three phases it is supposed to cover. `.return-meta.json`
is the correct universal substitute — every agent across research/plan/implementation shares the
"echo `dispatch_seq` verbatim as a sibling top-level field" contract
(`context/contracts/return-meta-artifacts-template.md`'s "The `dispatch_seq` Sibling Field"
section, confirmed present in `general-research-agent.md`, `planner-agent.md`, and
`general-implementation-agent.md` alike).

**`reconcile-task-status.sh`'s own probe consumer is a different context and correctly left
alone.** Its `held-live` demotion branch (lines 344-372) only runs at session-start
reconciliation (detecting a dead prior session's abandoned lock), not live in-flight monitoring.
A `free`/`held-stale` lock with no artifact demotes immediately without consulting the probe at
all (lines 335-339) — in that context "no artifact + dead session" is already sufficient
evidence, unlike the live-monitoring context the probe's own header is written for. This call
site should NOT be changed by this task's fix, and should not pass the new `--phase` flag; the
report calls this out explicitly so a later phase does not "fix" a context where the current
design is already correct.

### External Resources

None consulted — this is an internal orchestration-mechanism question with no external-library
or documentation component.

### Generated/Derived Companion Surfaces

None identified. `dispatch-strand-probe.sh` and `orchestrate-dispatch-watchdog.sh` are not listed
in `docs/reference/utility-scripts-inventory.md` (confirmed by grep — that inventory is scoped to
standalone, non-lifecycle scripts, and these two are lifecycle-integral). The affected prose docs
(`orchestrate-state-machine.md`, `SKILL.md`, `handoff-schema.md`) are hand-authored, not generated
from any script. The hand-written bash test files that exercise this surface
(`tests/test-dispatch-strand-probe.sh`, `tests/test-stall-reprompt-wiring.sh`,
`tests/test-reconcile-demote-stranded.sh`) are also hand-authored, not generated/derived — they
are listed here as implementation-phase follow-up work, not as a companion-surface staleness
concern.

## Recommendations

**For Gap A** — decouple the Idle-Notice Variant's confirming term from
`dispatch-strand-probe.sh` entirely, and give it a mechanism that re-arms instead of firing once:

1. Term 2 of the three-term trigger changes from "`.orchestrator-handoff.json`'s `dispatch_seq`
   is stale or absent" to "`.return-meta.json` does not yet report a terminal status (per
   `return-meta-status-vocabulary.sh`'s registry) at the current dispatch's own `dispatch_seq`" —
   this single substitution also closes the independent term-2 defect found above (handoff is
   permanently stale/absent for research/plan regardless of health).
2. Term 3 (confirmation) drops the probe dependency. On first observing terms 1+2 true, do not
   immediately conclude stall: schedule exactly one bounded re-check after a short, explicitly
   stated quiet interval (a few minutes — long enough that a dispatch genuinely seconds from
   writing its terminal status is not misclassified, short enough that the remedy below still
   lands quickly; the implementation/plan phase should pick one concrete number and record the
   reasoning, not leave it implicit). This re-check is a plain file read (`.return-meta.json`'s
   `status`/`dispatch_seq`), not a process-liveness wait, and is performed by the lead itself
   (the long-running orchestrator session), not by a dispatched subagent — so none of
   `bounded-build-waiter.md`'s or `external-process-wait.md`'s subagent-turn-ending constraints
   apply here; those disciplines govern a dispatched agent backgrounding work and ending its own
   turn, not the lead polling its own bookkeeping file.
3. If, after the quiet interval, `.return-meta.json` still lacks a terminal status at the current
   `dispatch_seq`, route through the *same* existing remedy `stranded_suspected` already
   documents: stop the dispatch, run `orchestrate-cycle-postflight.sh` for that task (forcing
   Move 3 to run even without a natural completion event — this is the piece that was missing),
   then issue a fresh dispatch at the same `dispatch_seq` via the existing one-re-prompt relay
   (`pending_stall_reprompt[]`/`stall_ledger[]`, keyed on `{task, dispatch_seq}`, unchanged). No
   new relay is needed — `orchestrate-cycle-postflight.sh` already accepts an extra-signal input
   feeding this exact path (`mv3_extra_signals`, exercised directly by
   `tests/test-stall-reprompt-wiring.sh`'s pass 4), so the only wiring change at the script layer
   is making sure the lead's manually-forced postflight run for this task carries
   `idle_notice` (or a new, more precisely-named label, since the confirming evidence is no
   longer the probe) into that signal.
4. Update `orchestrate-state-machine.md`'s "Idle-Notice Variant" section (the three-term trigger
   list and the "confirmation step is the probe" paragraph) and `handoff-schema.md`'s "idle-notice
   rule reads this same staleness" paragraph to match. Update `SKILL.md`'s "Idle-notice rule"
   bullet (the "confirm via `dispatch-strand-probe.sh`" phrase is the one sentence that most
   directly needs to change).

**For Gap B** — make the probe explicitly decline to assert `stranded` where its own conjunction
cannot discriminate healthy from unhealthy:

1. Add an optional `--phase <research|plan|implement|aux>` flag to `dispatch-strand-probe.sh`.
   Omitted (every existing call site, until updated): behavior is byte-identical to today —
   this keeps the change additive and non-breaking for `reconcile-task-status.sh`'s session-start
   consumer, which should NOT pass the flag (see Findings above).
2. When `--phase research` or `--phase plan` is given and the heartbeat-stale branch is reached
   (term 1 true), do not evaluate the quiescence terms toward a `stranded` verdict at all — return
   `verdict=unknown` with an evidence tag naming why (e.g.
   `"quiescence_vacuous_for_phase:research"`), preserving the existing "`unknown` is never
   `stranded`" invariant every consumer already relies on. This leaves `outer_bound_reached` —
   already labeled explicitly as weaker evidence in the existing design — as the sole stall signal
   for these two phases, which is honest: for research/plan there genuinely is no corroborating
   signal while healthy, so the design should say so rather than asserting a conjunction on one
   term.
3. Thread `--phase` through from the three live-monitoring call sites that have `$phase` (or an
   equivalent) already in scope: `orchestrate-cycle-postflight.sh`'s two probe calls (the early-
   capture `strand_probe_verdict` before lock release, and the `RECOVERY_DECLINED` corroboration
   call), and `orchestrate-dispatch-watchdog.sh` (which needs each polled task's phase added to
   its own per-task input — today it only receives `task:dispatch_seq` pairs from `SKILL.md`'s
   launch line; this is the one call site needing an input-shape change, not just a pass-through).
4. Consider, as a secondary/independent refinement the plan phase should explicitly accept or
   reject rather than silently adopt: a phase-aware `--outer-bound` default for the watchdog
   (research/plan rounds may legitimately run longer than a typical implementation phase before
   any stall concern is warranted) — this is explicitly optional per the task description's
   "or its threshold is phase-aware" alternative, and is not required if the `--phase` suppression
   above is adopted, since suppression already removes the false-alarm path entirely without
   needing a tuned threshold.

**Both fixes preserve the measured-conjunction principle.** Neither introduces a bare-staleness
trigger: Gap A's fix replaces the stale-heartbeat confirmation with a stale-dispatch_seq-plus-
bounded-re-check confirmation (two independent signals: notification + absence-after-interval);
Gap B's fix removes a degenerate single-signal conjunction from firing at all, rather than
loosening its threshold to paper over it.

## Decisions

- Gap A's confirming signal is `.return-meta.json`'s own terminal-status/`dispatch_seq` state,
  not `.orchestrator-handoff.json` and not `dispatch-strand-probe.sh` — decided because the
  handoff file is structurally unusable for research/plan (never written) and the probe's
  heartbeat term is decoupled from true idleness for exactly the window idle notices fire in.
- The bounded re-check in Gap A's fix is performed by the lead itself as a plain file read, not
  routed through any subagent-facing wait discipline (`bounded-build-waiter.md`/`external-
  process-wait.md` do not apply to the lead's own bookkeeping checks).
- Gap B's fix suppresses `stranded` for research/plan rather than widening or re-tuning the
  heartbeat threshold for those phases — decided because the two quiescence terms are
  structurally vacuous for those phases (true whether healthy or not), so no threshold on the
  heartbeat term alone can satisfy the conjunction principle; `outer_bound_reached` remains the
  honest fallback.
- `reconcile-task-status.sh`'s `held-live` demotion branch is explicitly OUT of scope for the
  `--phase` change — it is a session-start reconciliation context where the existing behavior is
  already correct, not a live-monitoring consumer with the same false-alarm exposure.
- The `--phase` flag on `dispatch-strand-probe.sh` is additive/optional so every unmodified call
  site keeps its exact current behavior; this bounds the blast radius of the change to the three
  call sites that are deliberately updated.

## Risks & Mitigations

- **File-territory overlap with a concurrently-dispatched sibling.** Task 809 (this same cycle)
  declares `file_scope` on `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` for
  its own concurrent research round. This task's Gap A fix also needs a small edit to `SKILL.md`'s
  "Idle-notice rule" bullet. Mitigation: at plan/implementation time, re-read `SKILL.md`
  immediately before editing (per the dispatch's own Cross-Task Territory instruction), stage and
  commit only this task's own hunk, and treat any unexpected prior change to that bullet as the
  sibling's in-flight edit rather than a surprise regression.
- **The watchdog's input shape change (adding phase to each polled task) is the one change in this
  set that is not a pure pass-through.** `SKILL.md`'s watchdog-launch line currently builds
  `$pairs` as `task:dispatch_seq` only; adding phase means either a third colon-separated field or
  a parallel lookup inside the watchdog script. Mitigation: treat this as its own phase/wave in
  the eventual plan, verified independently of the probe's own `--phase` flag (which can be
  implemented, tested, and landed first, with the watchdog wired to it in a second, dependent
  wave).
- **Picking a concrete "stated quiet interval" value for Gap A without over- or under-shooting.**
  Too short risks false-positive re-prompts against a dispatch that is genuinely seconds from
  finishing; too long reproduces a smaller version of the original 16-19-minute exposure window.
  Mitigation: the plan phase should pick one explicit number (this report recommends starting in
  the single-digit-minutes range, informed by the watchdog's existing 60s poll granularity) and
  record the reasoning inline rather than leaving it as an unstated magic number, consistent with
  this report's own non-prescriptive stance on the exact figure.
- **Scope creep risk**: the `--outer-bound` phase-aware threshold (Gap B's optional secondary
  refinement) could expand the change's surface unnecessarily. Mitigation: the plan should treat
  it as explicitly deferrable and land the `--phase` suppression alone first, since that already
  fully resolves the measured false alarm.

## Context Extension Recommendations

- **Topic**: `context/patterns/task-lock.md`'s existing "`held-live` Interpretation Is Context-
  Dependent" section documents the probe's acquisition-vs-monitoring distinction well, but has no
  equivalent subsection yet for "heartbeat coverage is phase-dependent, not just caller-dependent"
  — the same file already has a "Heartbeat Coverage Is Per-Caller, Not Repo-Wide" section
  (referenced from `phase-heartbeat-lib.sh`'s own header) that is the natural home for a short
  addendum once Gap B's fix lands, so a future reader does not have to re-derive the research/plan
  heartbeat-sparsity finding from scratch.
- **Gap**: no existing doc states, in one place, that research/plan dispatches never write
  `.orchestrator-handoff.json` AND never receive a mid-dispatch heartbeat pulse AND never move an
  artifact or commit until the end — each fact is documented separately (in three different
  files: `handoff-schema.md`, `phase-heartbeat-lib.sh`'s header, and this task's own GAP B
  narrative) but never connected as "the three structural reasons research/plan dispatches look
  identical to a stranded dispatch by every one of the probe's own signals."
- **Recommendation**: once the implementation lands, add that connecting paragraph to
  `context/patterns/task-lock.md` (or a new short pattern file it cross-references) so the next
  person tempted to "just lower the threshold" for research/plan can see why that does not work.

## Appendix

### Search Queries / Commands Used

```
grep -n "heartbeat" agent-system/extensions/core/scripts/task-lock.sh
grep -rln "phase_heartbeat_pulse|heartbeat" agent-system/extensions/core/hooks/ agent-system/extensions/core/scripts/
grep -n "phase_heartbeat_pulse|dispatch-start|dispatch-end" agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh
grep -n "dispatch-strand-probe.sh" agent-system/extensions/core/scripts/*.sh agent-system/extensions/core/skills/skill-orchestrate/SKILL.md
grep -n "Idle-Notice|idle_notice|Move 3|idle notice" agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md
grep -n "dispatch_seq" agent-system/extensions/core/agents/planner-agent.md agent-system/extensions/core/agents/general-implementation-agent.md
grep -n "dispatch-strand-probe" agent-system/extensions/core/docs/
```

### References

- `agent-system/extensions/core/scripts/dispatch-strand-probe.sh`
- `agent-system/extensions/core/scripts/lib/phase-heartbeat-lib.sh`
- `agent-system/extensions/core/scripts/task-lock.sh`
- `agent-system/extensions/core/scripts/orchestrate-build-dispatch.sh`
- `agent-system/extensions/core/scripts/orchestrate-cycle-postflight.sh`
- `agent-system/extensions/core/scripts/orchestrate-dispatch-watchdog.sh`
- `agent-system/extensions/core/scripts/reconcile-task-status.sh`
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md`
- `agent-system/extensions/core/docs/architecture/orchestrate-state-machine.md`
- `agent-system/extensions/core/docs/architecture/handoff-schema.md`
- `agent-system/extensions/core/context/patterns/task-lock.md`
- `agent-system/extensions/core/context/contracts/return-meta-artifacts-template.md`
- `agent-system/extensions/core/scripts/tests/test-stall-reprompt-wiring.sh`
