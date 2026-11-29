# Research Report: Task #737

**Task**: 737 - Make Move 4's batch gate stage non-blocking
**Started**: 2026-11-25
**Completed**: 2026-11-25
**Effort**: large (multi-point design question, four load-bearing dependents, concurrency hazard)
**Dependencies**: None declared
**Sources/Inputs**: Codebase read of `agent-system/extensions/core` (source store), empirical
process-tree experiment against the live harness, cross-reference against the open
`bounded_waiter_load_sizing_and_output_capture` record's text in `specs/TODO.md`
**Artifacts**: - `specs/737_nonblocking_move4_batch_gate/reports/01_nonblocking-move4-batch-gate.md`
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The gate's four load-bearing dependents (consolidated output, owed-sweep discharge, red-close/
  status-binding, return metadata) do NOT all fail the same way once the gate is detached. Two
  (owed-sweep discharge, open-close-obligation discharge) already live entirely inside
  `orchestrate-batch-gate.sh`'s own body and survive detachment for free. One
  (close-status-binding) breaks silently today because it is a *separate* script Move 4 calls
  once, synchronously, immediately after the gate — a detached gate finishing later never gets a
  second call. One (consolidated output / return metadata) needs a new three-way discriminator,
  not a two-way one.
- **Empirically confirmed** (not assumed): a plain foreground `cmd >log 2>&1 & disown` process is
  reparented away from the launching Bash-tool process within ~1 second and is structurally
  outside the harness's own process tree from that point on; `TaskStop` against a harness-tracked
  `run_in_background: true` task kills the entire process tree it tracks (wrapper shell + child).
  The detachment mechanics MUST use the plain-foreground-`&`-plus-`disown` form, never
  `Bash(run_in_background: true)` — this is already the system's standing prohibition
  (`bounded-build-waiter.md`'s MUST NOT bullet), and this task's own measurement is now direct
  confirmatory evidence for it, not merely a policy restated.
- `scripts/orchestrate-close-status-bind.sh` must be invoked by the detached
  `orchestrate-batch-gate.sh` itself, at the tail of its own run, not left as Move 4's separate
  synchronous next step — otherwise a red-close discovered after Move 4's foreground pass has
  already run close-status-bind (and found nothing to bind) never demotes the implicated task at
  all, which is a correctness regression, not merely a reporting gap.
- A newly identified hazard, not named in the dispatch: backgrounding removes the natural
  serialization blocking provided. Two `/orchestrate` invocations whose implement phases both
  land before the first one's detached gate finishes can now launch two overlapping, unnarrowed
  `verify-deploy.sh` batteries against the same tree. This is not a wholly new contention class
  (only Gate 8 of ~30 gates is mutex-protected by `specs/.gate-lock` even today, and the capture/
  confirm/flaky-drop pipeline already exists to absorb ambient-load noise) — but backgrounding
  materially raises its likelihood, and the existing batch-gate-pending marker is the cheapest
  available signal to prevent a second detached launch from starting at all while a sibling's
  marker is still live.
- `close_battery_obligations`, the field `orchestrate-cycle-plan.sh` already writes at the start
  of every invocation (Move 1), is **never read or rendered anywhere today** — the "Open close
  obligations" sub-result the template already renders is driven entirely by
  `batch_gate.close_obligations_*`, computed fresh inside Move 4's own `orchestrate-batch-gate.sh`
  run, not by this earlier field. The dispatch's own suggested direction ("surfacing a completed
  detached gate's result at the next invocation's cycle-plan, via that same roster") requires
  actually wiring this already-written, currently-dead field into the template for the first time
  — it is not merely "reuse an existing render," it is "finish wiring a half-built mechanism."

## Context & Scope

Researched: what currently happens, mechanically, at Move 4's batch gate siting in
`skills/skill-orchestrate/SKILL.md`, and what each of the four named dependents actually reads
and when, so the implementation plan can state — rather than discover mid-implementation — what
changes and what does not when the gate's own `orchestrate-batch-gate.sh` invocation stops
blocking Move 4.

**Explicitly out of scope** (per the dispatch's own Scope Discipline): deleting, optimizing,
demoting, or narrowing any suite or gate; touching Mechanism A
(`orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` directive, confirmed read and
unchanged — see Findings). The complete gate set still runs, in full, exactly once per
invocation; only *when the orchestrator blocks on it* changes.

**Sequencing constraint carried forward, not re-litigated**: `context/contracts/batch-gate-stage.md`
and `index-entries.json` are also declared territory of the open
`bounded_waiter_load_sizing_and_output_capture` record (confirmed present in `specs/TODO.md`,
migrated from the BimodalLogic repository as its former #892). That record's own verify
criterion #6 reads: *"`batch-gate-stage.md`'s complete-gate-set prescription no longer directs a
bound and a single call that the loaded case is measured to exceed; whichever resolution research
chose is recorded with its reason."* This is direct textual confirmation, independent of the
dispatch's own framing, that the other record is waiting on THIS record's resolution before it
can state its own verify criterion concretely. This record must land first; no code change here
should be deferred pending that record's own landing.

## Findings

### Mechanism A is confirmed untouched

Read `orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` emission block (the per-phase
narrowing directive composed into a dispatch file ahead of `## Plan`). It names the scoped
narrowing invocations (`run-all.sh --only`, `verify-deploy.sh --only-gate N --skip-unchanged`)
and is emitted unconditionally for every `implement`-phase dispatch when
`batch_gate_deferral_flag=true`. Nothing in this task's objective (changing when Move 4's own
*unnarrowed* battery blocks) requires touching this directive's composition logic, its siting, or
its consumption scan. Confirmed read; no further action needed here beyond this record.

### The exact siting and idiom in use today

`skills/skill-orchestrate/SKILL.md`'s Move 4 section states the batch gate stage runs via "Same
nohup/pid-capture/bounded-kill-0/`timeout 600000` idiom as Move 3's dispatch-plan wait above" —
i.e. today's call is already a *detach-with-a-blocking-waiter* shape:

```bash
bg_log="specs/.orchestration/.batch-gate-${session_id}.log"
nohup bash .claude/scripts/orchestrate-batch-gate.sh --session "$session_id" \
  --state-file "$mt_state_file" >"$bg_log" & echo $! > "$bg_log.pid"
pid=$(cat "$bg_log.pid")
timeout 540 bash -c 'while kill -0 "$1" 2>/dev/null; do sleep 10; done' _ "$pid"
# repeat the bounded kill-0 wait (tool timeout 600000) if still running at the deadline
```

The gate script itself is **already** launched detached (`nohup ... &`); what currently blocks
Move 4 is the `timeout 540 ... kill -0` loop immediately following it, repeated across however
many 540s-bounded Bash-tool calls it takes for the writer to die. **The change this task needs is
therefore not "detach the gate" (already true) but "stop re-issuing the bounded `kill -0` wait and
instead return control to Move 4 immediately after launch."** This reframes the implementation
surface: it is a few-line excision (drop the wait loop, keep the launch) plus everything the four
dependents below require to tolerate `batch_gate` arriving late — not a rewrite of the
launch mechanics.

### Empirical confirmation: detachment mechanics

Ran a live experiment against this harness (not assumed from documentation):

1. `Bash(run_in_background: true)` with `sleep 90` returned a task id. `ps` showed the harness
   spawned a dedicated wrapper `bash` process (its own session leader, `SID == PGID == PID`),
   with `sleep` as its direct child, both still alive while the task was tracked.
2. Calling `TaskStop` against that task id killed **both** the wrapper bash and the `sleep` child
   — the entire tracked process tree, confirmed by a subsequent `ps -p` on both PIDs returning
   nothing.
3. A plain foreground Bash call running `nohup sleep 90 >log 2>&1 & disown; echo $!` returned
   immediately (the call completed as soon as the backgrounding `&` returned control — no task id
   was issued, confirming the harness does not track this as a background task at all).
4. One second later, the nohup'd `sleep` process's own `ps` row showed its `PPID` had already
   changed from the (now-exited) wrapper bash's PID to `1339` — a local subreaper, not the
   wrapper, not the harness's own driving process (`4761`). It had been reparented away from the
   entire harness-launched process tree before any session-level action was taken against it.

This directly confirms the dispatch's own framing: a harness-tracked background task
(`run_in_background: true`) is killed root-and-branch on `TaskStop` (and, by the same mechanism,
is the shape `wrap-up.md` already requires a dispatching agent to tear down before reporting
done); a `nohup ... & disown`'d process launched from an ordinary foreground Bash call is
reparented away immediately and is **structurally outside** the process tree any harness-level
action (a `TaskStop`, or the orchestrating session itself exiting) can reach, because nothing
in that tree names its PID. This settles the dispatch's "confirm empirically" instruction: the
detached gate's own script launch is already using the correct, survives-session-end form
(`nohup ... &` from a plain foreground Bash call); what currently re-attaches a dependency on the
session's own liveness is the subsequent bounded `kill -0` *wait*, not the launch — removing that
wait is what this task actually needs to do, and the launch form needs no change.

### Point (1): Consolidated output needs a three-way discriminator, not a two-way one

`context/patterns/orchestrate-batch-results-template.md`'s "Batch Gate Stage Result" section is
documented as "Rendered only when `batch_gate` is present on `mt_state_file`." Today this is a
clean two-way signal: `batch_gate` absent means the trigger condition never fired (no
`implement`-phase dispatch this invocation — nothing was ever owed), and `batch_gate` present
means the (synchronously completed) battery's full result is ready to render.

Once the gate stops blocking Move 4, "absent at render time" becomes **ambiguous** between that
same no-op case and a brand-new case: an implement dispatch *did* occur, the battery *was*
launched, and it simply hasn't finished yet. The template cannot tell these apart from
`batch_gate` alone.

The batch-gate-pending marker is the exact pre-existing signal that already distinguishes them,
because `orchestrate-cycle-plan.sh` writes it under the **identical** trigger condition
(`.implement_agents` non-empty) `orchestrate-batch-gate.sh`'s own no-op check reads, and the
marker is removed only at the gate's own discharge point (end of its body, after `batch_gate` is
written). So the renderer's existing binary check should become a three-way read ahead of this
session's own Move 5 render:
- no marker for this session ever existed → omit the whole section, byte-identical to today;
- marker exists (this session's own, not yet removed) → render a stated "battery running detached
  for this batch; result lands in this task's own `records/` and the next invocation's
  consolidated output" line, naming where the result will actually surface;
- `batch_gate` key present (a fast, already-finished detached run, or a later invocation picking
  up a finished prior one) → render exactly as the template renders today.

This is a decision for the plan to state explicitly (marker-presence as the discriminator), not a
mechanism this research record builds.

### Point (2): Owed-sweep discharge already survives backgrounding, confirmed by inspection

The owed-sweep discharge block (`orchestrate-batch-gate.sh` lines ~298-336) runs entirely inside
the same script invocation that computes `gate_exit_code`, with no dependency on the orchestrating
session still being alive — it reads `$mt_state_file`'s own `.task_numbers`, resolves each task's
`records/full-sweep-owed.jsonl` directly off disk, and stamps/reports based solely on
`gate_exit_code` and `$dry_run`, both local to this process. Combined with the empirical
confirmation above (the process launching this body is immune to the orchestrating session's own
exit), this discharge fires correctly whether the gate finishes in one second while Move 4 is
still rendering, or forty minutes later with the orchestrating session long gone. **No change
needed to this block for backgrounding to work**; the only residual timing risk is the
`reap-session-runtime-files.sh` cleanup window for `mt_state_file` itself (default
`ORCHESTRATOR_SESSION_REAP_MIN = 240` minutes, invoked only from `/refresh` and `/todo`, never
automatically from `skill-orchestrate`) — a detached gate that somehow ran past that window could
have its target file removed out from under its final write. Given the measured incident still
running past 28 minutes with no stated upper bound, this is a real, if distant, residual hazard
worth naming in the plan (e.g. a loud, named warning if `mt_state_file` is unexpectedly missing
at the gate's own write point, rather than a bare `jq`/`mv` failure).

### Point (2b, same section): Open Close Obligations discharge is likewise self-contained

The "Open Close Obligations" block (lines ~338-390) that removes every *stale foreign* marker and
discharges the close-battery-red rows it names is sited in the same script body, gated on the
same local `gate_exit_code`/`dry_run`, reading `batch_gate_marker_roster` directly off disk. Same
conclusion as above: already detachment-safe by construction, no code change required for this
sub-mechanism specifically.

### Point (3): Red-close/status-binding is the one dependent that actually breaks, and the break is a correctness regression, not a timing nuance

Today, `skills/skill-orchestrate/SKILL.md`'s Move 4 runs `orchestrate-batch-gate.sh` and then,
**as an immediate second foreground step** ("no bounded-waiter idiom needed — sub-second"), runs
`scripts/orchestrate-close-status-bind.sh`, which reads `batch_gate.close_red_roster` from the
*same* `mt_state_file` the first script just wrote and demotes any qualifying `[COMPLETED]` task
to `[PARTIAL]` via `skill_postflight_update`.

Once the gate detaches, this second step still runs immediately after the (now-instant) launch
call — but at that moment `batch_gate.close_red_roster` does not exist yet
(`orchestrate-close-status-bind.sh`'s own no-op branch: "`batch_gate.close_red_roster` is empty…
nothing to bind"). **If nothing else changes, this demotion mechanism silently stops firing for
every red close discovered after detachment — it does not merely report late, it never runs
again for this session.** This is the dispatch's "sharpest correctness question," and the finding
above is the explicit, concrete mechanism by which it goes wrong if left unaddressed.

The fix this research identifies (for the plan to adopt or reject, not something this record
builds): `orchestrate-close-status-bind.sh` must be invoked a **second time** — by the detached
`orchestrate-batch-gate.sh` itself, at the very tail of its own body, immediately after it writes
`close_red_roster` into `mt_state_file` (the same adjacency Move 4 already relies on today, just
relocated inside the now-detached script rather than split across two separately-scheduled Move 4
steps). This is safe because `completed_tasks` in `mt_state_file` is stable by the time any
`implement`-phase cycle for this session has finished — nothing mutates it after this session's
own Move loop ends — so a later read by the detached gate's own tail call yields the identical
membership test a synchronous read would have produced. The script's own four-way gate
(`gate_exit_code` nonzero, attributed set non-empty, not `--dry-run`, task in `completed_tasks`)
needs no change; only the **call site** moves, and a double-invocation across the two paths (one
immediate, one from the detached tail) is already safe by construction — the roster is empty on
the immediate call under the new design (nothing to bind, logs the no-op as today) and populated
only on the detached tail call, so there is no double-demotion risk to guard against separately.

**Visibility gap, distinct from the correctness fix above**: even with the demotion itself fixed,
a task that silently flips from `[COMPLETED]` to `[PARTIAL]` in `specs/state.json` after this
session's own consolidated output has already been shown and the session may have ended leaves
the operator with no notification *from this session* that it happened. The only way an operator
learns of it under the proposed fix is TODO.md/state.json itself showing `[PARTIAL]` later, or
the task's own `records/close-battery-red.jsonl`. This is exactly the gap the dispatch's own
"Existing Rails" paragraph points at for a NEXT invocation to surface — see Point (4)/Recommendations.

### Point (4): Return metadata should be absent-with-a-pending-marker, not backfilled — and the marker-roster render path this depends on is currently dead code

`.return-meta-multi-${session_id}.json` is written exactly once, at the end of this session's own
Move 4, and nothing in this codebase ever revisits or rewrites it afterward (confirmed: no
grep hit for a second writer against this filename pattern anywhere outside
`orchestrate-cycle-postflight.md`'s/`orchestrate-state-machine.md`'s description of the single
write). "Backfilling" it after the detached gate finishes would therefore require inventing a
wholly new mechanism — a second writer against a file every other part of this system treats as
write-once — for no benefit over the alternative: leave it exactly as it is today (`batch_gate`
simply absent from `metadata` when the trigger fired but the detached run had not yet written
back), and let the **marker roster** carry the "still owed" signal forward, the same way it
already does for a crashed session. **Decision for the plan: absent-with-a-pending-marker; never
backfilled.**

This is where the dispatch's own suggested direction — "surfacing a completed detached gate's
result at the NEXT invocation's cycle-plan, via that same roster, is the candidate worth costing
first" — needs one correction to its framing: it describes this as *reusing* an existing render
path, but inspection shows the specific field named for this purpose
(`close_battery_obligations`, written unconditionally by `orchestrate-cycle-plan.sh` at the start
of every invocation from `batch_gate_marker_roster`, filtered to `stale == true`) is **never read
by the template or by anything else** — a full-repository grep for `close_battery_obligations`
outside `orchestrate-cycle-plan.sh` and its own one-line contract-prose mention in
`batch-gate-stage.md` returns nothing. The "Open close obligations" sub-result the template
*does* render today is driven entirely by `batch_gate.close_obligations_found_count` and its
siblings — figures `orchestrate-batch-gate.sh` computes **fresh, from its own direct call to
`batch_gate_marker_roster`**, inside the *same* invocation whose own Move 4 is running. It does
not read the earlier `close_battery_obligations` field at all. So the plan's job here is not
"wire the existing render to the existing field" — it is "finish wiring a field that was written
but never consumed," which is a materially bigger (though still small) piece of work than the
dispatch's phrasing implies, and worth the plan sizing it as such rather than as a reuse of an
already-working path.

### A hazard the dispatch did not name: detachment removes the natural serialization that blocking provided

`verify-deploy.sh`'s own header is explicit that **only Gate 8's `run-all.sh` invocation is
bracketed by the repo-scoped `specs/.gate-lock` mutex — the other ~29 gates are never serialized**,
and a concurrent second full invocation already contends there today (fail-open, with the gate's
own contention-detection annotation absorbing some of the signal). Today this risk is bounded in
practice because Move 4 *blocks* — an operator cannot realistically start a second
`/orchestrate` batch whose own implement phase lands while the first batch's Move 4 is still
visibly running, because nothing has reported back yet. Once Move 4 returns control immediately,
that natural throttle disappears: a second invocation's own implement phase can land, and its own
Move 4 can launch a second detached `orchestrate-batch-gate.sh`, while the first invocation's
detached gate is still running — two full, unnarrowed `verify-deploy.sh` batteries now
concurrently contending over the same working tree, for real (not merely as a pre-existing
theoretical edge case).

The batch-gate-pending marker is the cheapest already-existing signal to prevent this, and using
it this way requires no new mechanism: before a second invocation's Move 4 *launches* its own
detached gate, it can check `batch_gate_marker_is_pending` (or scan the roster) for a
**non-stale** marker belonging to a *different* session, and — if one exists — skip launching a
second detached run entirely, deferring to the first session's own in-flight battery to discharge
both sessions' obligations once it completes (mirroring exactly how the existing "Open Close
Obligations" discharge already treats a *stale* foreign marker's task numbers, just extended to a
*live* foreign marker's task numbers as the trigger to **not launch a redundant second run** in
the first place, rather than to discharge after the fact). This is a decision the plan must make
explicitly; it was not named in the dispatch and does not yet have a documented resolution
anywhere in this codebase.

### Owed-sweep / close-battery-red `records/` discharge confirmed scoped to the launching session only, consistent with the proposed fix

`orchestrate-close-status-bind.sh`'s own header states it reads `batch_gate.close_red_roster`,
which is attribution computed from *this invocation's own* `.task_numbers` and
`invocation_modified_files` — never from a foreign stale marker's own `task_numbers`. This is
already true today, independent of this task's change: a foreign crashed session's own implicated
task gets its `close-battery-red.jsonl` row *discharged* (stamped) by a later clean close, but
never gets a *close-status-bind* pass run against it by that later session (no attributed finding
set was computed for it in the later run). The fix proposed under Point (3) above — relocating
the bind call inside the detached script's own tail, scoped to its own originating session's
`completed_tasks` — stays inside this exact, already-existing scope boundary; it does not expand
close-status-bind's reach to cover foreign sessions' tasks, and should not.

### Carried-figure re-derivation

The dispatch text marks two figures `MEASURED, CARRIED-UNVERIFIED, re-derive first`:

- "Gate 8's own battery in that run selected roughly 210 suite files." **Re-derived**: this
  repository's own deployed tree (`.claude/scripts/tests/test-*.sh`) currently holds 212 such
  suite files (the source-store core extension alone holds 184; the deployed count folds in every
  other loaded extension's own suites, matching `run-all.sh`'s own documented deployed-mode
  discovery). This is consistent with, and confirms as currently accurate, the carried "roughly
  210" figure — re-derived, not merely repeated.
- "the Move 4 gate was still running past 28 minutes of wall clock" / "actual implementation
  dispatch took about 10 minutes." **Not re-derivable**: this is a report of a specific historical
  incident run that cannot be replayed from this research session. Retained here as
  `CARRIED-UNVERIFIED`, source: this task's own dispatch description (`.dispatch/1.md`).

## Recommendations

- Keep the gate's launch mechanics exactly as they are today (`nohup bash orchestrate-batch-gate.sh
  ... &` from a plain foreground call, confirmed detachment-safe by direct measurement); the
  change is removing the subsequent bounded `kill -0` wait loop from Move 4 so control returns
  immediately after launch, never `Bash(run_in_background: true)`.
- Relocate the `orchestrate-close-status-bind.sh` call: have `orchestrate-batch-gate.sh` invoke it
  itself at the tail of its own body (immediately after `close_red_roster` is written into
  `mt_state_file`), rather than leaving it as Move 4's separate synchronous next step. Keep Move
  4's own immediate call too (now a guaranteed no-op under the new design, logging as such) only
  if the plan judges the redundant call harmless and worth keeping for symmetry with a
  same-invocation fast-finishing gate; otherwise drop it and rely solely on the detached tail
  call.
- Use the batch-gate-pending marker (not `batch_gate`'s mere presence) as the three-way
  discriminator the consolidated-output template needs: no-marker-ever → omit section;
  session's-own-marker-still-present → render the "battery running detached, result lands later"
  line; `batch_gate` present → render as today.
- Leave `.return-meta-multi-${session_id}.json` exactly as a write-once file: `batch_gate` absent
  when the detached run has not finished at write time, never backfilled.
- Wire `close_battery_obligations` (or extend `batch_gate.close_obligations_*`'s existing render
  to also read the earlier, currently-dead field) into the template's rendering path at the NEXT
  invocation, sizing this as "finish an unwired mechanism," not "reuse a working one" — size the
  plan phase accordingly.
- Add an explicit non-stale-foreign-marker check before a Move 4 launches its own detached gate,
  to prevent two unnarrowed `verify-deploy.sh` batteries running concurrently over the same tree —
  a hazard this research identified as a direct consequence of removing Move 4's own blocking
  throttle, not named in the dispatch.
- Name, in the plan, the residual (low-probability, previously theoretical) hazard of
  `reap-session-runtime-files.sh`'s 240-minute window colliding with an unusually long-running
  detached gate's own final write to `mt_state_file`; a loud named warning on an unexpectedly
  missing target file is sufficient mitigation, not a mechanism change.

## Decisions

- Mechanism A (`orchestrate-build-dispatch.sh`'s `## Batch Gate Deferral` directive) is confirmed
  out of scope and requires no change; this record does not touch it.
- The detachment mechanics (launch form) require no change — already correct and now empirically
  confirmed; only the subsequent blocking wait is removed.
- `.return-meta-multi-${session_id}.json` stays write-once: `batch_gate` absent-with-a-pending-
  marker is the chosen shape over backfilling, settling the dispatch's open question (4).
- `orchestrate-close-status-bind.sh`'s own four-way gate condition is unchanged; only its call
  site (and call count) changes to include a detached-tail invocation.

## Risks & Mitigations

- **Risk**: leaving `orchestrate-close-status-bind.sh` as Move 4's only call site silently retires
  the completed→partial demotion for every red close discovered after detachment.
  **Mitigation**: the relocation to the detached script's own tail, described above.
- **Risk**: two concurrent detached batteries over one tree once Move 4's natural throttle is
  removed. **Mitigation**: the non-stale-foreign-marker pre-launch check proposed above, reusing
  existing marker infrastructure rather than a new lock.
- **Risk**: an operator or a future reader assumes "surfacing at the next invocation" is already
  working because `close_battery_obligations` exists in the state file. **Mitigation**: this
  report records explicitly that the field is currently write-only/dead, so the plan sizes the
  wiring work correctly rather than discovering the gap mid-implementation.
- **Risk**: an unusually long-running detached gate outlives the `reap-session-runtime-files.sh`
  240-minute window and loses its own write target. **Mitigation**: named in Recommendations; a
  loud warning on a missing target file at the gate's own final write point, not a mechanism
  redesign (the measured incident's observed 28+ minute runtime is still well inside this margin).
- **Risk**: this record and the open `bounded_waiter_load_sizing_and_output_capture` record both
  touch `batch-gate-stage.md` and `index-entries.json` concurrently. **Mitigation**: already named
  by the dispatch and confirmed independently via that record's own verify-criterion text in
  `specs/TODO.md`; this record must land (plan + implement) before that one resumes work against
  the same files.

## Context Extension Recommendations

- **Topic**: the `close_battery_obligations` field's actual (non-)consumption state.
  **Gap**: `context/contracts/batch-gate-stage.md`'s "Open Close Obligations" section states the
  field is read "by the consolidated-output renderer," which is not accurate today — the renderer
  reads `batch_gate.close_obligations_*` instead, computed independently. **Recommendation**: once
  the plan either wires this field in or formally supersedes it with the detached-gate design, the
  contract file's own prose should be corrected to state which field is actually live, so a future
  reader does not re-discover this gap the way this research did.
- **Topic**: `bounded-build-waiter.md`'s canonical idiom vs. this stage's actual current
  implementation. **Gap**: the pattern document's "Canonical Idiom" section does not mention that
  Move 4's batch gate stage already launches its subject process detached via plain `nohup ... &`
  (not via `run_in_background: true`) and that the *wait*, not the *launch*, is the sole blocking
  element being removed by this task. **Recommendation**: once this task lands, consider adding
  the batch gate stage as a second "Conforming Example" distinct from `lake-build-guard.sh`,
  specifically illustrating a canonical-idiom launch whose *wait* was later removed by design
  (rather than by defect) — a shape the pattern document does not currently discuss.

## Appendix

Search queries / commands used:
- `jq -r '.extensions.core.source_dir' .claude-extensions.json` — resolved the source-store edit
  target.
- `find . -iname "*batch-gate*"`, `find . -iname "*orchestrate-batch*" -o -iname
  "*orchestrate-close-status-bind*" -o -iname "*orchestrate-cycle-plan*"` — located every file
  this record's territory touches.
- Direct reads: `context/contracts/batch-gate-stage.md`, `scripts/orchestrate-batch-gate.sh`,
  `scripts/lib/batch-gate-marker-lib.sh`, `scripts/orchestrate-close-status-bind.sh`,
  `skills/skill-orchestrate/SKILL.md` (Move 3/Move 4 sections), `context/patterns/
  bounded-build-waiter.md`, `context/patterns/orchestrate-batch-results-template.md` (Batch Gate
  Stage Result section), `scripts/orchestrate-cycle-plan.sh` (marker + obligations-roster write
  block), `scripts/reap-session-runtime-files.sh` (reap window), `scripts/verify-deploy.sh`
  (entry guard, `specs/.gate-lock` scope, gate numbering).
- Live empirical test: `Bash(run_in_background: true)` + `TaskStop` against a `sleep 90`, a
  parallel plain-foreground `nohup sleep 90 & disown`, `ps -o pid,ppid,pgid,sid,stat,comm` on both
  across time, confirming reparenting and tracked-task-kill behavior respectively.
- `grep -rl "bounded_waiter_load_sizing_and_output_capture" specs/` and a read of the matching
  `specs/TODO.md` section — cross-referenced the sequencing/territory-sharing claim independently.
- `find .claude/scripts/tests -maxdepth 1 -name "test-*.sh" | wc -l` (212) and the source-store
  core-only equivalent (184) — re-derived the carried "~210 suite files" figure.
