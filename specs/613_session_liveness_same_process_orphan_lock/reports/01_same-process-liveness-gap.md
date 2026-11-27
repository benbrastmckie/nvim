# Research Report: Task #613

**Task**: 613 - Make session liveness distinguish a dead same-process session so an orphaned lock is reapable
**Started**: 2026-11-27T00:00:00Z
**Completed**: 2026-11-27T00:00:00Z
**Effort**: medium
**Dependencies**: None (ancestry only — tasks 272, 81, 310, all closed)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/task-lock.sh` (source-store copy; deployed at
  `.claude/scripts/task-lock.sh`)
- Codebase: `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh`
- Codebase: `agent-system/extensions/core/context/patterns/task-lock.md`
- Codebase: `agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh`,
  `test-task-lock-reap.sh`, `test-session-registry.sh`
- Codebase: `agent-system/extensions/core/scripts/command-gate-in.sh`,
  `command-gate-out.sh`, `skills/skill-orchestrate/SKILL.md`
**Artifacts**: - this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- `session_liveness()`'s `pid-alive` verdict is sound for the registry's own housekeeping
  (`session-reap`, 240-minute band) but is reused, unmodified, by two task-lock consumers
  (`cmd_check`'s `held-live` and `cmd_acquire`'s cross-task overlap escalation) whose natural
  staleness window is `TASK_LOCK_STALE_MIN` (30 min) — an 8x mismatch that lets a dead
  same-process session's frozen heartbeat read as "demonstrably live" for up to four hours.
- Two OTHER call sites never consult `session_liveness()`/the session registry at all and
  instead run a raw `kill -0 "$holder_pid"` directly against the shared `ancestor-claude` pid:
  `cmd_acquire`'s own-task stale-override branch (`task-lock.sh:1171`) and `cmd_reap`'s
  pid-liveness floor (`task-lock.sh:1474`). Neither has ANY time bound on the pid check once the
  age gate has fired — for as long as the long-lived host `claude` process keeps running, these
  two sites can never reap or override a same-process orphaned lock, regardless of how stale its
  heartbeat is. This is the literal mechanism of the reported "permanently unreapable" behavior
  and `reap`'s unreachability, documented separately below.
- Confirmed by direct inspection: `task-lock.sh reap` (the per-task lock sweep, `TASK_LOCK_REAP_MIN`
  = 120 min default) is wired into exactly one call site — `skill-refresh`'s "Reap Stale Task
  Locks" step — and is NEVER invoked from `cmd_acquire`, `cmd_heartbeat`, `cmd_release`,
  `cmd_check`, or anywhere inside `skill-orchestrate/SKILL.md`. An `/orchestrate` run has no path
  that calls it, confirming the task description's second diagnostic defect exactly as stated.
- Confirmed by direct inspection: `cmd_check` (`task-lock.sh:1351-1398`) inspects ONLY the target
  task's own `.lock` directory; it has no equivalent of `cmd_acquire`'s cross-task `file_scope`
  overlap scan or session-registry contention pass. A task with no lock of its own reports
  `free` even when `acquire` for that same task would refuse due to a DIFFERENT task's held lock
  overlapping its `file_scope` — exactly the first diagnostic defect in the task description.
- No prior documentation addresses the "dead same-process session reads as live" direction.
  `context/patterns/task-lock.md`'s existing "Keyed on `session_id`, never on `pid`" principle
  (written for `held-live`/the cross-task escalation) already names the opposite hazard (a
  foreign LIVE session being mistaken for self via pid equality) but was never extended to the
  two raw-pid call sites identified above, which still key liveness on pid alone.

## Context & Scope

Scope was the session-liveness/task-lock mechanism in
`agent-system/extensions/core/scripts/task-lock.sh` (3011 lines) and its documentation in
`agent-system/extensions/core/context/patterns/task-lock.md`: specifically, every place a
recorded pid is used as a liveness signal, and every place `session_liveness()`'s verdict feeds a
decision. The task names two diagnostic defects (misleading `check` output; `reap`'s
unreachability) that belong with the primary fix rather than as separate tasks, so both were
traced to ground alongside the liveness gap itself. Tasks 272 and 81 built the mechanism this
defect lives in (closed, no outstanding artifacts to revisit); task 310 is closed with "no
discharging artifact" per the dispatch and was not independently re-litigated here since its
closure is not this task's concern.

Out of scope (confirmed, not merely assumed): the `specs/.scope-lock/`-family mutex's own `kill
-0`-based fast path was prototyped and deliberately reverted for an unrelated reason (recorded
pid is the short-lived CLI subprocess, not the long-lived holder) — see
`task-lock.sh:799-819`. It is a related precedent for "pid-based liveness is unsound when pid
is not 1:1 with the critical section," but is a different code path with a different root cause
and is not part of this task's fix surface.

## Findings

### How a same-process session reads as `pid-alive` for up to four hours

`resolve_session_pid()` (`task-lock.sh:597-644`) walks up the process tree looking for a
process whose `comm` contains `claude`, and returns that process's pid with
`pid_source=ancestor-claude`. Every session registered from inside one interactive Claude Code
process — regardless of how many distinct `/revise`, `/orchestrate`, etc. invocations run
inside it, each with its own fresh `session_id` — resolves to the IDENTICAL pid. This is
necessary and intentional (two independent `/orchestrate` sessions sharing one Claude Code
process must not be conflated), and `context/patterns/task-lock.md`'s "Keyed on `session_id`,
never on `pid`" section already documents why a pid-equality self-exclusion would be unsafe in
the OPPOSITE direction (treating a genuinely foreign live session as self).

`session_liveness()` (`task-lock.sh:2090-2133`) computes its verdict from exactly two signals
for a given registry entry: `kill -0 $pid`, and `age_minutes(heartbeat_at)` compared against
`SESSION_REGISTRY_REAP_MIN` (default 240) and `SESSION_REGISTRY_DEAD_PID_MIN` (default 10).
`pid-alive` fires whenever the pid is numeric and alive AND the entry's own heartbeat age is
`<= SESSION_REGISTRY_REAP_MIN`. For a same-process orphaned session, the pid is *always* alive
(the host `claude` process is still running — that is the whole premise of "same process"), so
the verdict collapses to: alive until the entry's heartbeat crosses the 240-minute mark, no
matter how long ago that specific `/revise` (or other) command actually finished.

Two task-lock consumers read this exact verdict at a MUCH tighter natural timescale:

- **`cmd_check`'s `held-live`** (`task-lock.sh:1383-1393`): only reached once the holder's own
  heartbeat is already stale past `TASK_LOCK_STALE_MIN` (30 min default). It then asks
  `session_liveness()` — whose idea of "fresh" is 240 min — whether that session is still
  demonstrably alive, and reports `held-live`/exit 1 (treated as "a live session may be
  working") if so.
- **`cmd_acquire`'s cross-task overlap escalation** (`task-lock.sh:1065-1088`, "Piece 2b"): same
  shape, reached for a FOREIGN task's lock once ITS heartbeat is stale past the same 30-minute
  threshold; escalates the pre-existing "stale foreign lock: WARN and proceed" branch to an
  ABORT when `session_liveness()` says `pid-alive`.

Both sites therefore treat "has this specific session's heartbeat gone stale by more than 30
minutes" as cause for suspicion, but then let a same-process session survive that suspicion for
up to a FURTHER 210 minutes purely because the shared ancestor pid is alive — a mismatch between
the 30-minute threshold the task-lock layer actually cares about and the 240-minute threshold
`session_liveness()` was tuned for as session-registry housekeeping. This window is large enough
to plausibly span "two full cycles" of an `/orchestrate` run, matching the observed incident.

### The `/orchestrate`-visible incident requires the cross-task overlap escalation specifically

The task description's observed incident (`__WHOLE_TREE__` file_scope overlapping every held
lock) can only have gone through `cmd_acquire`'s cross-task overlap pass (`task-lock.sh:1026-
1124`), not the same-task stale-override branch, because the orphaned lock belonged to a
DIFFERENT task (the earlier `/revise` invocation's task) than the one `/orchestrate` was
acquiring. `scopes_overlap()`/`get_file_scope()` (reused from `file-footprint-overlap.md`'s
algorithm) found the orphaned lock's task_number's `file_scope` overlapping the `/orchestrate`
task's `__WHOLE_TREE__` claim at line 1054; the orphaned lock's heartbeat was stale past 30
minutes (so the fresh-overlap ABORT at line 1061 was bypassed, falling into the stale branch);
and `session_liveness()` on the orphaned session's own registry entry returned `pid-alive`
(because its heartbeat, though stale past 30 min, had not yet crossed 240 min, and the shared
ancestor pid was — and remained — alive), firing the ABORT at line 1084-1088 instead of the
WARN-and-proceed fallback at line 1090.

### Two call sites never consult the session registry at all — the genuinely unbounded case

Two `kill -0` call sites in `task-lock.sh` check the **lock holder's own recorded pid**
directly, with no reference to `session_liveness()`, the session registry, or any
heartbeat-freshness band beyond the single age gate that already ran before reaching the pid
check:

1. **`cmd_acquire`'s own-task stale-override** (`task-lock.sh:1163-1175`): once a DIFFERENT
   session's lock on the SAME task is stale past `TASK_LOCK_STALE_MIN`, this branch refuses to
   override it if `kill -0 "$holder_pid"` succeeds — permanently, for a same-process holder,
   since that pid is the shared ancestor and is alive for as long as the interactive process
   runs.
2. **`cmd_reap`'s pid-liveness floor** (`task-lock.sh:1466-1477`): once a lock is stale past
   `TASK_LOCK_REAP_MIN` (120 min default), the explicit `reap` subcommand SKIPS removing it if
   `kill -0 "$holder_pid"` succeeds — same unbounded consequence.

Both already have the `session_id` they would need to look this up correctly: `holder.json`
already records `session_id` (`task-lock.sh:1143`/`1440`), so redirecting these two checks
through `session_liveness()` keyed by that existing field — exactly the pattern `held-live` and
the cross-task escalation already use — requires no new schema field for the task-lock side.
This is the most direct explanation for "permanently unreapable": `session_liveness()`'s own
240-minute band is at least a *bounded* (if too generous) escape hatch; these two raw-pid sites
have none at all, and `cmd_reap` is the one sanctioned path meant to be "the final word that a
lock is dead" (`context/patterns/task-lock.md`'s Reap Contract section) yet cannot reach that
word for a same-process holder under any heartbeat age.

### Diagnostic defect 1 confirmed: `cmd_check`'s scope is narrower than `cmd_acquire`'s

`cmd_check` (`task-lock.sh:1351-1398`) resolves only the target task's own `.lock/holder.json`
and reports `free` immediately if that task holds no lock of its own
(`task-lock.sh:1361-1364`). It has no analogue of `cmd_acquire`'s cross-task `file_scope`
overlap scan (`find_held_locks` + `scopes_overlap`, `task-lock.sh:1043-1092`) or
session-registry contention pass (`session_contention()`, `task-lock.sh:1104-1122`). An operator
running `task-lock.sh check N` for a task with no lock of its own sees `free` even when
`task-lock.sh acquire N ...` for that same task would refuse because of a DIFFERENT task's held
lock whose `file_scope` overlaps task N's — exactly the behavior the task description reports
("check N reported free while acquire refused ... giving an operator a directly misleading
verdict"). This is a real diagnostic gap, not a misreading: `check`'s documented contract
(`context/patterns/task-lock.md`'s `check` section) only ever describes `free`/`held-fresh`/
`held-stale`/`held-live` in terms of the task's OWN lock.

### Diagnostic defect 2 confirmed: `reap` has exactly one wiring path, and it is not inside `/orchestrate`

Grepping every script and skill for `task-lock.sh reap` (as distinct from `session-reap`, a
separate subcommand with its own, already-wired, explicit-invocation-only call site in
`skill-refresh/SKILL.md`) turns up exactly one caller:
`agent-system/extensions/core/skills/skill-refresh/SKILL.md`'s "Reap Stale Task Locks" step.
`context/patterns/task-lock.md`'s own "Reap Contract" and "Consumers" sections state this
explicitly: `reap` is "reachable ONLY via this explicit subcommand," never called from
`cmd_acquire`/`cmd_heartbeat`/`cmd_release`/`cmd_check`, and is "NOT on the hourly systemd
cadence" — `claude-refresh.timer` invokes process cleanup only, not this sweep. `skill-orchestrate/
SKILL.md` has no `reap` call site at all (confirmed by a direct grep of that file alongside every
other core script). An `/orchestrate` run therefore has no mechanism, automatic or periodic,
that would ever clear a stale lock via `TASK_LOCK_REAP_MIN`'s 120-minute threshold; only an
explicit `/refresh` invocation reaches it, and (per the finding above) even that invocation
cannot remove a same-process orphaned lock because of `cmd_reap`'s own raw pid-liveness floor.

### No prior documentation or test coverage for this direction of the hazard

`context/patterns/task-lock.md` discusses pid sharing in exactly the direction the task
description names as already covered: the "Keyed on `session_id`, never on `pid`" paragraph
(written for `held-live`/Piece 2b) exists specifically to prevent a genuinely foreign LIVE
session from being treated as self via pid equality. Nothing in that document, or in
`test-task-lock-liveness.sh`'s seven cases (stale+live-registered-session,
stale+no-registry-entry, stale+corrupt-entry, stale+dead-pid, non-stale baseline, and the two
cross-task-overlap-escalation cases), exercises or asserts behavior for a dead-but-same-pid
session whose OWN heartbeat is stale well past 30 minutes yet still within the 240-minute
registry band, nor for either of the two raw-pid call sites identified above. This is a
genuine, previously unaddressed gap, not a re-derivation of already-fixed ground — consistent
with the task description's framing and with tasks 272/81/310 (ancestry, not prior coverage of
this specific defect).

One piece of existing test scaffolding is directly reusable, however: `test-task-lock-
liveness.sh`'s header (`scripts/tests/test-task-lock-liveness.sh:16-19`) already notes that its
PID-ALIVE fixtures use the test process's OWN pid (`$$`), "guaranteed alive for the suite's own
duration" — which is coincidentally the exact shape of this bug (one real OS pid shared across
multiple logical session-registry entries). A fix's test additions can follow the same
technique rather than needing new fixture machinery.

## Recommendations

- **Primary direction**: parameterize `session_liveness()` with an explicit freshness band
  (minutes) that callers supply, rather than hardcoding `SESSION_REGISTRY_REAP_MIN` for every
  consumer. `session-reap`/`session-list`/`session_contention()` keep passing
  `SESSION_REGISTRY_REAP_MIN` (240) — their housekeeping cadence is correct as-is and must not
  regress. `cmd_check`'s `held-live` and `cmd_acquire`'s cross-task overlap escalation instead
  pass a tight band proportionate to `TASK_LOCK_STALE_MIN` (the threshold that actually governs
  when these two callers start caring), so a same-process session's frozen heartbeat stops
  reading as "demonstrably live" once it is stale by task-lock timescales, not registry
  timescales. This directly answers the task description's "make `session_liveness()` return
  `pid-alive` only when the entry's own heartbeat is also fresh" candidate direction, without
  requiring a new schema field: the existing per-entry `heartbeat_at` plus a tighter,
  caller-supplied band is sufficient — no new "monotonic token" is structurally necessary, since
  the discriminator the task description is reaching for is already present (`session_id` plus
  its own, independently-updated `heartbeat_at`); what was missing was applying a timescale
  appropriate to the consumer rather than a reused housekeeping one.
- **Close the two raw-pid gaps** at `cmd_acquire`'s own-task stale-override
  (`task-lock.sh:1171`) and `cmd_reap`'s pid-liveness floor (`task-lock.sh:1474`): redirect both
  through `session_liveness()` keyed by the holder's existing `session_id` field (mirroring
  `held-live`'s already-established "keyed on `session_id`, never on `pid`" principle), using
  the same tight band as the `cmd_check`/cross-task sites. This is the fix that actually makes
  `reap` reachable and effective for a same-process orphaned lock — tightening
  `session_liveness()`'s band alone would NOT touch either of these two sites, since neither one
  calls `session_liveness()` today. A holder whose `session_id` has no registry entry at all
  (already-released, or never registered) should fall through to "not pid-alive" — i.e. eligible
  for reap/override — exactly as `held-live`'s existing "no registry entry" fallthrough already
  behaves for the other two sites, rather than the current behavior of treating a missing entry
  as irrelevant and checking the raw OS pid regardless.
- **Fix diagnostic defect 1** by giving `cmd_check` visibility into the SAME cross-task overlap
  and session-registry-contention signal `cmd_acquire` already computes — at minimum, report
  when a task that holds no lock of its own would nonetheless be refused by `acquire` due to a
  cross-task `file_scope`/session overlap, rather than silently reporting `free`. The planner
  should weigh reusing `cmd_acquire`'s existing scan logic in a read-only mode against a new,
  explicit diagnostic subcommand; either closes the "check says free, acquire refuses" gap this
  task names.
- **Fix diagnostic defect 2** by adding a `reap` (and/or `session-reap`) call at a cadence
  `/orchestrate` actually reaches — e.g. once per cycle or once per batch, analogous to the
  heartbeat refresh `skill-orchestrate/SKILL.md`'s Stage 3 cycle loop already performs — so a
  same-process orphaned lock self-heals within a single run once the pid-liveness-floor fix
  above makes `reap` capable of actually removing it. This is a scope/wiring decision for the
  planner: whether to call `reap` unconditionally every cycle (cheap, per the Reap Contract's own
  "no output on nothing-to-report" design) or gate it behind a cycle-count/time threshold to
  avoid redundant sweeps on every single cycle of a long batch.
- **Sequencing note for the plan**: the pid-liveness-floor fix (raw-pid sites) and the
  `session_liveness()` band-tightening fix are independent of each other and could in principle
  land as two phases, but both are needed together to fully close the task's "permanently
  unreapable" framing — the band fix alone leaves the two raw-pid sites unbounded, and the
  raw-pid fix alone (routing through today's unparameterized `session_liveness()`) would still
  leave up to a 240-minute window before those two sites agree the session is gone.

## Decisions

- Treated `context/patterns/task-lock.md`'s existing "Keyed on `session_id`, never on `pid`"
  principle (written for `held-live`) as the design precedent to extend to the two raw-pid call
  sites, rather than proposing an unrelated detection mechanism — the codebase has already
  rejected process-descendant walks and name-matching lookups (`bounded-build-waiter.md` Rule 2)
  as unsound for this same shared-ancestor-pid reason, so any fix must stay within the
  session-registry/`session_id` mechanism already in place.
  - **Carried-figure note**: the "reused, unmodified" and "mismatch" framing above describes
    `session_liveness()`'s CURRENT behavior as directly observed in the script at the cited line
    numbers, not a recommendation evaluated against a changed rule — no re-derive-or-mark
    obligation applies to this descriptive finding.
- Did not propose a concrete new constant name or exact band value for the tightened
  freshness window (e.g. whether it should equal `TASK_LOCK_STALE_MIN` exactly or some multiple
  of it) — this is a plan-stage decision with a direct test-fixture consequence
  (`test-task-lock-liveness.sh`'s existing cases assume specific minute offsets around the
  current 30/240 pair) better made with the full set of call sites and their test fixtures in
  view together, rather than guessed at here.
- Did not re-litigate task 310's "no discharging artifact" closure; the dispatch names it as
  ancestry only, and nothing found during this research suggests it bears on the specific
  same-process liveness gap this task targets.

## Risks & Mitigations

- **Risk**: tightening `session_liveness()`'s freshness band for `held-live`/cross-task
  escalation callers while leaving `session-reap`/`session-list`/`session_contention()` on the
  240-minute band could, if implemented by mutating the shared default rather than adding a
  parameter, silently shrink the registry's own housekeeping window and cause premature
  `session-reap` removals for a legitimately long-running batch orchestration session.
  **Mitigation**: parameterize rather than mutate the default; keep every existing
  `session_liveness()` caller's behavior byte-identical unless it explicitly opts into the
  tighter band, mirroring how `SESSION_REGISTRY_REAP_MIN` was deliberately NOT derived from
  `TASK_LOCK_REAP_MIN` for the opposite reason (a batch session legitimately outlives a single
  task's lock window).
- **Risk**: redirecting `cmd_reap`'s pid-liveness floor through `session_liveness()` could
  change behavior for the pre-existing "missing/unparseable holder.json" fallback path
  (`task-lock.sh:1448-1464`), which never populates `holder_pid` or `session_id` today and must
  keep falling through to the existing mtime-based reap/no-reap decision unchanged.
  **Mitigation**: scope the redirect strictly to the branch that already has a valid
  `holder.json` with a `session_id` field; leave the corrupt/missing-holder fallback's existing
  logic untouched, exactly as `held-live`'s existing "corrupt entry" fallthrough already does
  for the analogous case in `cmd_check`.
- **Risk**: wiring `reap` (or `session-reap`) into `skill-orchestrate/SKILL.md`'s per-cycle loop
  adds a new filesystem sweep (`find "$PROJECT_ROOT/specs" -mindepth 2 -maxdepth 3 -type d -name
  ".lock"`) to a hot path that runs once per orchestration cycle, in a repo whose `specs/` tree
  can be large. **Mitigation**: the sweep is already proven cheap enough for `/refresh`'s
  existing per-invocation use; the planner should still measure or bound the added per-cycle cost
  (e.g. only sweep every Nth cycle) rather than assume it is free, consistent with this report's
  "Sequencing note" above leaving the exact cadence as a plan-stage decision.
- **Risk (untouched sibling mechanism)**: the `specs/.scope-lock/` mutex's own documented,
  deliberately-reverted `kill -0`-based fast path (`task-lock.sh:799-819`) is a superficially
  similar pid-liveness pattern. A future reader or reviewer could mistake this task's fix as
  also applying there. **Mitigation**: this report explicitly scoped that mutex OUT (see Context
  & Scope) — it is a different code path with a different root cause (short-lived CLI-subprocess
  pid vs. long-lived holder), already analyzed and resolved on its own terms, and the plan
  should not touch it.

## Context Extension Recommendations

- **Topic**: `session_liveness()`'s freshness band is shared, unparameterized, across
  consumers with materially different natural timescales (240-min registry housekeeping vs.
  30-min task-lock staleness).
- **Gap**: `context/patterns/task-lock.md`'s "`session_liveness()`: the shared two-signal
  computation" section (and the `held-live`/cross-task-escalation sections that consume it)
  documents the verdict's mechanics and its `session_id`-keyed design principle, but does not
  call out that its ONE freshness threshold is reused across callers with an 8x timescale
  mismatch — the exact gap this task's fix closes.
- **Recommendation**: once the fix lands, extend `context/patterns/task-lock.md`'s existing
  `session_liveness()` section with a short note naming the parameterized band (or whatever
  mechanism the plan adopts) and why `session-reap`'s band and the task-lock-consumer band are
  deliberately different constants, mirroring the existing "Deliberately NOT derived from
  `TASK_LOCK_REAP_MIN`" explanation already given for `SESSION_REGISTRY_REAP_MIN` itself. This is
  a documentation follow-up for the plan/implementation phase to execute alongside the code
  change, not a new task.

## Appendix

### Search queries / commands used

- `grep -n "session_liveness\|pid-alive\|pid_source\|ancestor-claude" scripts/task-lock.sh`
- `grep -n "kill -0" scripts/task-lock.sh` (inventory of all three liveness-check call sites:
  lines 1171, 1474, 2110, plus the distinct, already-resolved scope-mutex case at line ~800-819)
- `grep -rn "task-lock.sh reap\|session-reap" scripts/*.sh context/ docs/` (confirmed `reap`'s
  sole wiring path and `session-reap`'s separate, also explicit-invocation-only wiring)
- `grep -n "session-register\|session-release" scripts/command-gate-in.sh
  scripts/command-gate-out.sh skills/skill-orchestrate/SKILL.md` (confirmed every lock-holding
  session also registers in the session registry under the same `session_id`)
- Direct reads of `task-lock.sh` lines 590-700 (`resolve_session_pid`), 1008-1240 (`cmd_acquire`
  and `cmd_acquire_retry`), 1351-1500 (`cmd_check`, `cmd_reap`), 2062-2225 (`session_liveness()`,
  `cmd_session_reap`)
- Direct reads of `context/patterns/task-lock.md`'s `held-live`, Reap Contract, and Consumers
  sections

### References

- `agent-system/extensions/core/scripts/task-lock.sh` (source-store; deployed copy at
  `.claude/scripts/task-lock.sh`)
- `agent-system/extensions/core/scripts/lib/file-scope-overlap.sh`
- `agent-system/extensions/core/context/patterns/task-lock.md`
- `agent-system/extensions/core/scripts/tests/test-task-lock-liveness.sh`
- `agent-system/extensions/core/scripts/test-task-lock-reap.sh`
- `agent-system/extensions/core/scripts/test-session-registry.sh`
- `agent-system/extensions/core/skills/skill-refresh/SKILL.md` ("Reap Stale Task Locks" step —
  `reap`'s sole call site)
- `agent-system/extensions/core/skills/skill-orchestrate/SKILL.md` (confirmed: no `reap` call
  site)
- `agent-system/extensions/core/context/patterns/bounded-build-waiter.md` (Rule 2 — process-
  descendant/name-matching liveness checks forbidden, cited precedent for why the fix must stay
  within the session-registry mechanism)
