# Research Report: Task #741

**Task**: 741 - Hung dispatch classification and failed-task scope release
**Started**: 2026-11-29
**Completed**: 2026-11-29
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/core source store — the deploy-freshness
notice for this run names `core` as stale in the deployed `.claude/` tree, so every finding below
was re-derived against the source store, never the deployed copy)
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- All three defects in the task description are real and independently confirmed against live
  source-store code, but defect 1's premise ("no sanctioned classification exists") is only
  half right: a sanctioned classification mechanism (`stranded_suspected` via
  `dispatch-strand-probe.sh`) already exists and already prevents a silently-dead dispatch from
  being charged to `failed_tasks` without one re-prompt — the actual gap is narrower and sits one
  layer up, in how a dispatch that the **lead itself interrupts** (rather than one that merely
  returns with nothing usable) is supposed to re-enter that mechanism, and in the dead,
  unwired `delegation_hang` error-category name that invites a different, nonexistent path.
- Defect 2 is real and unmitigated: `orchestrate-batch-admit.sh`'s cross-task collision scan reads
  only `state.json`'s per-task `.status` field for terminality and has no visibility into the
  multi-task runtime's `failed_tasks` array at all, so a task charged to `failed_tasks` (status
  untouched, still e.g. `"implementing"`) permanently and silently continues to block every
  file_scope-overlapping sibling for the rest of the invocation; the convergence-guard stop
  message that eventually fires also never names the failed task or its waiters.
- Defect 3 is real and unmitigated: the in-batch tie-break in `orchestrate-batch-admit.sh` is a
  pure ascending-`project_number`, first-admitted-wins fold with no awareness of either
  candidate's phase progress — the SAME mechanism the self-modification and absent-`file_scope`
  hazards reuse by design, so any fix must not silently regress those two tie-breakers.
- Recommended approach: treat all three as narrow, additive changes to already-existing
  machinery (the stall/strand signal pair, the `failed_tasks` bookkeeping, and the
  `orchestrate-batch-admit.sh` fold's `$overlaps`/`$hit` selection) rather than new subsystems;
  see Recommendations below for the specific insertion points.

## Context & Scope

Researched three loop-control defects named in the task description, all located in the
cycle-plan/postflight pair of `/orchestrate`'s multi-task engine:

1. Classification of a dispatch the lead stops because its agent hung.
2. A `failed_tasks` member continuing to block file_scope-overlapping siblings for the rest of
   the run, and the convergence-guard stop message not naming the blocker.
3. The in-batch file_scope tie-break preferring task number over implementation progress.

Scope was source-code and documentation reading only (research phase); no code was changed.
Every script/doc cited below was read from `agent-system/extensions/core/` (the source store),
not `.claude/` (the stale deployed mirror flagged in this dispatch's deploy-freshness notice).

## Findings

### Defect 1 — Lead-stopped hang classification

**What already exists.** `scripts/dispatch-strand-probe.sh` classifies one task's in-flight
dispatch as `live`/`stranded`/`unknown` from a measured three-way conjunction: heartbeat
staleness (`task-lock.sh check` reports `held-live` or `held-stale`), artifact quiescence (no
file under the task directory, excluding `.lock/`/`.dispatch/`, newer than the quiescence
threshold), and commit quiescence (zero commits touching the task directory in that window).
`orchestrate-cycle-postflight.sh` captures this verdict **early**, before its own WORK (j) step
releases the per-task lock (`scripts/orchestrate-cycle-postflight.sh:2501-2521`), and uses it to
set `stranded_suspected=true` (`:2710-2746`) whenever no usable outcome was recovered. This is a
distinct, phase-agnostic sibling of the commit-gated `stall_suspected` signal
(`:2660-2708`, for an abandoned-wrap-up after real committed work). Both are **advisory only**:
`skill-orchestrate/SKILL.md`'s Move 3 (`:286-307`) reads them and, when either fires and the
`{task, dispatch_seq}` pair has not already been re-prompted once, routes the task into
`pending_stall_reprompt[]`/`stall_ledger` instead of `failed_tasks`; Move 4 (`:351-355`) drains
that queue with exactly one batched re-prompt per `dispatch_seq`, re-runs postflight, and only
then applies ordinary verdict handling. The postflight script's own inline remedy comment for
`stranded_suspected` (`:2746`) is explicit: *"the lead routes this into the existing one-re-prompt
relay (same mechanism as stall_suspected) — stop this dispatch, run postflight, then issue a
fresh dispatch at the same dispatch_seq. Do NOT charge this to failed_tasks without that
re-prompt."* This sentence already describes the exact scenario in the task description
(a dispatch the lead stops because it hung) and already names the correct remedy — but it lives
only in a script comment several thousand lines deep, never promoted into `SKILL.md`'s own Move
3 prose where the lead actually reads its operating instructions.

**What is genuinely missing.** Two real gaps remain even though the receiving mechanism works:

1. **The error-category name is a dead end.** `rules/error-handling.md:11` lists
   `delegation_hang` - "Subagent not responding" as an Operational Error, but a repo-wide search
   (`agent-system/extensions/core/`) finds **zero** other occurrences of the string
   `delegation_hang` anywhere in scripts, skills, or docs. It is not wired to
   `stranded_suspected`, not referenced from `issue-record.sh`'s class enum usage, and not
   mentioned in `SKILL.md`. A reader who follows `error-handling.md`'s own taxonomy to find out
   what to do about a hang finds a labeled bucket with no behavior behind it, while the actual
   behavior lives under an unrelated name (`stranded_suspected`) the taxonomy never points to.
2. **The `--transport-error` narration boundary is not documented against this specific trigger.**
   `task_transport_error` (the flag `SKILL.md:234-240` passes to postflight as
   `--transport-error`) is, per `context/patterns/infra-failure-discrimination.md:39`, "narrated
   LLM judgment" set `true` **only if the tool call itself returned a transport/API-layer error
   with no subagent-authored text at all** — a materially different condition from "the lead
   decided, after polling, that the dispatch had gone silent long enough to stop it itself." The
   task description's own framing ("the same event passed as `--transport-error true` would have
   been an infra-exempt retry") is correct: nothing in `SKILL.md` or
   `infra-failure-discrimination.md` tells the lead this is the WRONG flag for a self-initiated
   stop, so a lead reasoning informally from "no response = like a transport failure" could
   plausibly misclassify it, which would misroute it into the `MAX_INFRA_FAILURES` counter
   instead of the stall/strand re-prompt relay (two different budgets, two different remedies).

   This gap is sharpened by an architectural mismatch worth naming for the plan phase: Move 3's
   own comment states dispatches are processed "After ALL Agent calls from Move 2 complete
   (never interleaved with dispatch)" (`SKILL.md:223`), i.e. the documented model assumes every
   `Agent` call in a cycle returns (successfully, with a failure, or with a transport error)
   before postflight ever runs for that row. A dispatch the lead must affirmatively **stop**
   (via whatever mechanism ends a non-returning tool call) does not fit that model at the moment
   of the stop — there is no documented instruction for what the lead does differently in that
   moment, only for what postflight computes once invoked. In practice this resolves cleanly
   because `dispatch-strand-probe.sh`'s signals are read from disk/git/lock state, not from the
   Agent call's own return value, so running postflight after a lead-initiated stop produces the
   same `stranded_suspected` signal as running it after a natural empty return — but `SKILL.md`
   never says so explicitly, leaving the lead to either guess correctly (today's stranded path)
   or guess wrong (`--transport-error true`, or a bare `failed_tasks` charge with no re-prompt).

**Conclusion for defect 1**: the receiving/classification mechanism does not need to be built —
it exists and is already correctly gated (commit- or heartbeat-conjunction, one re-prompt,
idempotent per `dispatch_seq`). What is missing is (a) an explicit sentence in `SKILL.md`'s Move
3 stating that a dispatch the lead stops for apparent hang is handled by letting postflight run
and reading `stranded_suspected` exactly as for any other no-outcome dispatch, and explicitly
is NOT a `--transport-error true` case; and (b) resolving the dangling `delegation_hang` name —
either retire it from `error-handling.md`'s enum (nothing implements it) or repoint it as a
documentation alias for the `stranded_suspected`/`dispatch-strand-probe.sh` mechanism so the
taxonomy and the implementation agree.

### Defect 2 — `failed_tasks` membership does not release scope claim

**Confirmed root cause.** `orchestrate-batch-admit.sh`'s cross-task comparison set is built
directly from `state.json`'s `.active_projects[]`, filtered only by
`((($t.status // "") | is_terminal) | not)` (`scripts/orchestrate-batch-admit.sh:1003-1009`).
`is_terminal` is the ordinary completed/abandoned/expanded check
(`scripts/lib/task-classification-lib.sh:57`); it has no knowledge of the multi-task runtime's
`failed_tasks` array (`$mt_state_file`'s `.failed_tasks[]`), which is a same-invocation
bookkeeping list maintained entirely inside `orchestrate-cycle-plan.sh`/
`orchestrate-cycle-postflight.sh` and is never written back into `state.json`'s `.status` field —
by design: `orchestrate-cycle-plan.sh:1799` itself documents a failed task as "excluded... by
failed_tasks from earlier this session... permanent for the rest of this session", while its own
`state.json` status stays exactly what it was (e.g. `"implementing"`), because `failed_tasks`
membership is a same-run scheduling fact, not a task-lifecycle transition.

The consequence: `orchestrate-batch-admit.sh` is invoked with `admit_args` that carry only
`--invocation-count`, `--session-id`, and optionally `--phase-map`
(`scripts/orchestrate-cycle-plan.sh:2080-2081`) — **no `failed_tasks` list is ever passed in**.
So a task N already charged to `failed_tasks` this run still appears, every subsequent cycle, as
a live, non-terminal peer in the comparison set, and any sibling whose declared `file_scope`
overlaps N's gets `defer_reason: "file_scope_collision"` with
`reason: "file_scope overlap with non-terminal task #N (not in this batch)..."`
(`scripts/orchestrate-batch-admit.sh:1143`) on every cycle for the rest of the invocation, even
though N will never be dispatched again this session (`orchestrate-cycle-plan.sh`'s own
`eligible_tasks` construction already permanently excludes `failed_tasks` members at
`:1809`/`:1827`/`:1930` — the exclusion is applied to the failed task itself, never propagated to
what it was blocking).

**Convergence-guard message confirmed generic.** `convergence_guard_evaluate()`
(`scripts/orchestrate-cycle-plan.sh:2374-2387`) fires `stop_reason="convergence_guard"` after
three consecutive zero-dispatch cycles with a non-empty `eligible_tasks` set, with this exact
message (`:2381`):

> "$new_counter consecutive cycles with zero dispatched tasks; likely an acquire-time lock
> conflict (another session holds the task lock), an orchestrate-build-dispatch.sh failure, an
> identity-seq mismatch, the identical-dispatch halt, an H1 hard-mode phase-selection refusal, or
> an unresolvable project_name — or, less likely since it is deferred upstream of this guard, a
> tie-breaker defect. Pass --allow-self-modifying only if the tie-breaker itself is confirmed
> broken."

This message enumerates six candidate causes, none of which is "every remaining eligible task is
deferred because it overlaps a task already in `failed_tasks`." The task description's
paraphrase ("names a tie-breaker defect, a deploy checkpoint, or a session chain") is close but
not verbatim — the live text names a lock conflict, a build-dispatch failure, an identity-seq
mismatch, the identical-dispatch halt, an H1 refusal, an unresolvable project name, or (as the
least-likely residual) a tie-breaker defect; it does not mention a deploy checkpoint at this call
site. The substance of the gap is unchanged either way: the message is a closed list of
mechanism-level causes and never reads or echoes `defer_ledger` to attribute the actual stop to
the specific failed task and the specific tasks waiting on it, even though `defer_ledger` entries
with `defer_reason: "file_scope_collision"` naming exactly that task number already exist on disk
by the time this message is composed.

**Two independently viable remedies**, matching the task description's own framing:

- **(a) Release the scope claim.** Pass the current `failed_tasks` list into
  `orchestrate-batch-admit.sh` (new flag, e.g. `--failed-tasks "<csv>"`) and exclude those task
  numbers from the `$comparison_set` fold outright — a failed task stops claiming territory the
  moment it is charged, symmetric with how it already stops being a dispatch candidate itself.
  This is the more complete fix: it also prevents the convergence guard from ever needing to fire
  for this specific cause, since the previously-blocked siblings become admittable the very next
  cycle.
- **(b) Keep the deferral, fix the message.** Leave the comparison set as-is (accepting that a
  failed task still "occupies" its declared paths for the rest of the run) but make
  `convergence_guard_evaluate()`'s stop message (and/or the Move 5 consolidated-output renderer
  that already has `defer_ledger` in hand per `orchestrate-batch-results-template.md`) walk
  `defer_ledger` for `defer_reason == "file_scope_collision"` entries whose `colliding_task_number`
  is itself in `failed_tasks`, and name both the failed task and every task deferred on it by
  number.

The task description frames these as alternatives ("Either... or..."); nothing found during this
research makes one strictly dominant — (a) removes the symptom at its source but changes
observable scheduling behavior (a previously-blocked sibling becomes dispatchable mid-run); (b)
is a pure diagnostics improvement with no behavior change but leaves the stranding itself intact.
Recommend (a) as the primary fix with (b)'s message-naming folded in regardless, since
`defer_ledger` attribution is cheap and valuable even once (a) ships — a future failed task this
fix does not cover (e.g., one excluded by a `--transport-error` infra-exemption path rather than
the ordinary `failed_tasks` charge) would still benefit from a message that names it.

### Defect 3 — In-batch tie-break ignores implementation progress

**Confirmed root cause.** For an in-batch overlap, `orchestrate-batch-admit.sh`'s fold only lets
a peer block candidate `$c` when
`$other_num < $c and ((($acc.results[($other_num|tostring)].decision) // "admit") == "admit")`
(`scripts/orchestrate-batch-admit.sh:1020-1024`) — i.e. the fold visits candidates in strictly
ascending `project_number` order, and whichever overlapping candidate was admitted *first* (the
lower task number) blocks every higher-numbered overlapping candidate, unconditionally. This is
the SAME "ascending-project_number-first-match determinism" the file's own comments name
explicitly as the convention for the self-modification tie-breaker (`:92-94`, "the LOWEST... among
THIS cycle's candidates") and the absent-`file_scope` tie-breaker (`:494-495`), and
`context/patterns/batch-orchestration-guardrails.md:322` documents the self-modification variant
of this same convention as deliberate design ("admits exactly one self-modifying candidate — the
lowest task number — every cycle").

Critically, `is_in_flight` (researching/planning/implementing;
`scripts/orchestrate-batch-admit.sh:781`) IS computed and IS read in this same fold
(`:1037`, `in_flight: (($other.status // "") | is_in_flight)`) — but only to decide the
**cross-batch** branch (whether a non-terminal task outside this cycle's candidate set blocks via
`$hit` or merely earns an `idle_overlap_advisory`, `:1033-1036`). It is never consulted for the
**in-batch** branch at all. So a task mid-implementation (status `"implementing"`, `in_flight`
true) and a task merely planned (status `"planned"`, `in_flight` false) that are BOTH eligible
candidates in the same cycle and overlap on one file are resolved purely by which one has the
lower task number — exactly the scenario in the task description (a task at 5 of 20 implementation
phases deferred in favor of a lower-numbered, not-yet-implementing task).

No phase-progress field (such as a phase count or "N of M phases complete") exists in
`state.json`'s schema at all — `status` is the only per-task progress signal available to
`orchestrate-batch-admit.sh`, and it only distinguishes the five coarse lifecycle stages
(researching/planning/implementing/etc.), not progress within `implementing`. A fix that "prefers
the task already implementing" is therefore naturally expressible as: among in-batch overlapping
candidates, prefer whichever has `is_in_flight == true` (i.e., already mid-phase, status
`implementing`/`planning`/`researching` from a PRIOR dispatch this task, as opposed to a fresh
`not_started`/`planned`/`researched` candidate about to start its first dispatch of that kind)
over ascending-task-number as the primary key, falling back to ascending-task-number only when
both or neither candidate is in-flight (preserving the existing determinism for the common case
where neither task has started yet). This reuses the SAME `is_in_flight` predicate already
computed in this exact fold for the cross-batch branch, so it is a narrow, local change to the
`$hit`-selection expression rather than a new subsystem — but it must be scoped carefully: the
identical ascending-`project_number`-first-match convention is reused, by the file's own
documentation, for the self-modification and absent-`file_scope` tie-breakers (`:92-94`, `:494-
495`); any change to the shared `$overlaps`/`first`-selection shape must preserve those two
tie-breakers' existing (and separately load-bearing — see `batch-orchestration-guardrails.md:322`'s
"converge... in at most N cycles by construction" guarantee) behavior, or scope the new
progress-aware ordering strictly to the `file_scope_collision` branch alone.

## Recommendations

- **Defect 1**: add an explicit sentence to `SKILL.md`'s Move 3 stating that a dispatch the lead
  stops because it appears hung (observed via whatever polling/liveness mechanism the lead used,
  not a transport/API error) is handled by running postflight for that row exactly as for a
  naturally-returned empty dispatch, reading `stranded_suspected` (never setting
  `--transport-error true` for this case, which is reserved for an actual transport/API-layer
  failure with no subagent-authored text at all per `infra-failure-discrimination.md`). Resolve
  `delegation_hang` in `rules/error-handling.md`: either delete the unimplemented enum entry or
  repoint its one-line description at `stranded_suspected`/`dispatch-strand-probe.sh` by name so
  the taxonomy and the implementation do not diverge.
- **Defect 2**: thread the multi-task runtime's `failed_tasks` list into
  `orchestrate-batch-admit.sh` (new flag) and exclude those task numbers from its comparison set,
  releasing their scope claim for the remainder of the invocation; additionally make
  `convergence_guard_evaluate()`'s stop message (or the Move 5 renderer that already has
  `defer_ledger`) name any `failed_tasks` member a live `defer_ledger` entry is still blocked on,
  by number, rather than only listing generic mechanism-level causes. Implement the message fix
  regardless of whether the scope-release fix ships, since it is valuable on its own and cheap
  given `defer_ledger` is already populated.
- **Defect 3**: in `orchestrate-batch-admit.sh`'s in-batch overlap resolution, prefer an
  overlapping candidate with `is_in_flight == true` over one that is not, before falling back to
  the existing ascending-`project_number`-first-match order; scope this change narrowly to the
  `file_scope_collision` branch so the self-modification and absent-`file_scope` tie-breakers'
  documented "lowest task number wins, converges in at most N cycles" guarantees are not
  altered.
- A single planning pass can address all three together, since all three touch
  `orchestrate-cycle-plan.sh`/`orchestrate-batch-admit.sh`/`orchestrate-cycle-postflight.sh` and
  `skill-orchestrate/SKILL.md` as a cluster; recommend one plan covering all three rather than
  three separate plans, given the shared file footprint and the risk of two independent changes
  to the same fold colliding.

## Decisions

- Verified against the source store (`agent-system/extensions/core/`), not the deployed
  `.claude/` tree, per this dispatch's deploy-freshness notice naming `core` as stale.
- Treated the task description's specific numeric/quote details (the convergence-guard message
  wording, the "deploy checkpoint" phrase) as unverified claims to re-derive rather than accept;
  the live message differs slightly from the paraphrase (no literal "deploy checkpoint" mention
  at this call site) without changing the substance of the defect.

## Risks & Mitigations

- **Risk**: changing `orchestrate-batch-admit.sh`'s shared `$overlaps`/`$hit` fold for defect 3
  could regress the self-modification or absent-`file_scope` tie-breakers, which reuse the same
  ascending-first-match convention by explicit design. **Mitigation**: scope the progress-aware
  preference to the `file_scope_collision` branch only (see Findings above); the plan phase
  should add/extend test coverage mirroring `scripts/tests/test-orchestrate-cycle-plan.sh`'s
  existing self-modification and file_scope_collision fixtures to pin both the new behavior and
  the unchanged behavior of the other two tie-breakers.
- **Risk**: releasing a failed task's scope claim (defect 2, option (a)) changes observable
  scheduling — a sibling that was deferred may now dispatch mid-run. **Mitigation**: this is the
  intended effect (recovering the 18 unused cycles of budget the task description reports), but
  the plan phase should confirm no downstream consumer relies on a failed task's `file_scope`
  staying claimed for the rest of the run (none was found in this research pass, but
  `orchestrate-batch-admit.sh`'s comparison set is read by multiple call sites and a full grep for
  other consumers of the non-terminal comparison set should be part of plan-phase verification).

## Context Extension Recommendations

- **Topic**: `delegation_hang` / hang-classification cross-reference.
- **Gap**: `rules/error-handling.md`'s Operational Errors enum names `delegation_hang` with no
  implementation anywhere in the codebase, while the actual, working mechanism
  (`stranded_suspected` / `dispatch-strand-probe.sh`) lives undocumented from that taxonomy's
  point of view.
- **Recommendation**: either remove the dead enum entry or add a one-line pointer from
  `error-handling.md` to `stranded_suspected`'s mechanism, so a future reader following the
  error-category taxonomy lands on the real remedy instead of a name with nothing behind it.

## Appendix

- Search queries/greps used: `delegation_hang`, `transport_error`/`transport-error`, `hang`/`hung`
  (narrow word-boundary pass), `watchdog`, `stall_suspected`/`stranded_suspected`,
  `HANDOFF_STALE_OR_ABSENT`, `file_scope overlap with non-terminal task`, `consecutive_no_dispatch_cycles`/
  `stop_reason`, `is_in_flight`/`is_terminal`, `tie-break`/`tie breaker`, `current_phase`/
  `phases_completed` (schema check — none found).
- Files read in full or in relevant part: `rules/error-handling.md`,
  `skills/skill-orchestrate/SKILL.md` (Moves 2-4), `scripts/orchestrate-cycle-postflight.sh`
  (handoff-staleness gates, early strand-probe capture, `stall_suspected`/`stranded_suspected`
  blocks), `scripts/orchestrate-dispatch-watchdog.sh`, `scripts/dispatch-strand-probe.sh` (header),
  `scripts/orchestrate-batch-admit.sh` (header, self-modification tie-breaker, in-batch/cross-batch
  fold, file_scope_collision branch), `scripts/orchestrate-cycle-plan.sh` (`failed_tasks`
  bookkeeping, `admit_args`, `convergence_guard_evaluate`), `commands/orchestrate.md`,
  `context/patterns/infra-failure-discrimination.md`, `context/patterns/system-defect-discrimination.md`,
  `context/patterns/batch-orchestration-guardrails.md`.
