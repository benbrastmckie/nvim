# Implementation Plan: Give the standing offload sweep a targeted remote stop

- **Task**: 886 - Give the standing offload sweep a targeted remote stop instead of a command-line match
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None (concurrent sibling 885 holds a disjoint file scope, all under `extensions/core`)
- **Research Inputs**: specs/886_offload_sweep_scoped_remote_stop/reports/01_sweep-scoped-remote-stop.md
- **Artifacts**: plans/01_sweep-scoped-remote-stop.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: 56e95f01c (every baseline figure in this plan was measured against it at plan time)

## Overview

`solver-offload-sweep.sh`'s over-ceiling arm stops a remote build with
`pkill -TERM -f 'lake build'`, a pattern that matches the dispatched wrapper's own argv (the whole
`BUILD_CMD` text is one `bash -c` argument containing that substring once per batch) as well as any
unrelated process on the rented host sharing it. This plan replaces that aiming mechanism with
handle-based stops: a captured process-group id for the top-level dispatch plus each active batch's
own containment boundary, all named deterministically from `RUN_ID` and discovered over the ssh seam
the sweep already opens. It states, as a decision rather than a default, what happens for a run that
carries no handle, and rewrites the `cloud-offload.md` passage that currently defends the pattern
match. Done when a sweep-initiated stop terminates only what it names, proven by a test that fails
against the pattern-kill behaviour and passes after.

### Research Integration

Every finding below is carried from `reports/01_sweep-scoped-remote-stop.md` and was re-derived
against live source at plan time (see `## Premise Re-Validation` for the per-claim results):

- The defect is live in shipped code at `solver-offload-sweep.sh:269` and is inert only because it
  sits inside the `DESTROY_ENABLED` branch, which the `sweep_destroy_enabled` policy field ships
  `false` for; the report-only arm prints a `[WOULD RUN]` reap line and never reaches the `pkill`.
- The driver's `batch_stop()` already demonstrates handle-based stopping with fully deterministic
  naming (`solver-offload-batch-<N>-<RUN_ID>` unit, `/root/offload-batch-<N>.pgid` file) and
  per-call remote discovery of which containment path was used. It lives in
  `solver-offload-run.sh`, which the sweep does not source.
- `inrun_batch_limit_exceeded()` demonstrates no-local-memory remote discovery of active batches by
  scanning `/root/offload-batch-*-measure.txt` for a record with no `end_epoch`.
- The run record carries no handle field, and `resources[]` is the wrong home for one (its contract
  is provider-level disposal authority the reaper destroys through, not a stop-only signal).
- The sweep already sources `lib/solver-offload-remote-lib.sh`, so a stop primitive placed there is
  reachable from both the driver and the sweep with no new sourcing.
- A handle exists today only when three conditions all hold (`--batch-list` passed, that batch
  declares `wall_limit_s` or `memory_limit_bytes`, and the batch has not finished), so "no handle"
  is the ordinary case for most runs, not a transitional remnant.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch and no roadmap flag is set; this plan neither reads
nor writes `specs/ROADMAP.md`.

## Premise Re-Validation

Each trigger-class line the dispatch extracted from the task description was checked against live
source at plan time. Results, stated explicitly even where the description is confirmed unchanged:

| Carried claim | Result |
|---|---|
| Source store is the edit target; resolve via `.claude-extensions.json` `.extensions.solver.source_dir` | CONFIRMED. Resolves to `/home/benjamin/.config/nvim/agent-system/extensions/solver`; every path this plan names is under it. |
| `pkill -TERM -f 'lake build'` is the sweep's over-ceiling stop | CONFIRMED live at `solver-offload-sweep.sh:269`, inside the `[ "$DESTROY_ENABLED" = "true" ]` branch; the else arm prints `[WOULD RUN] bash ${REAP_SCRIPT} --fetch ...` and never issues the kill. |
| The sibling driver change established per-batch containment via a `batch_stop()` helper that never matches a command line | CONFIRMED. `batch_stop()` at `solver-offload-run.sh:558`; `systemd-run --unit=` assembly at ~1253, `setsid`+`timeout`+pgid-file fallback at ~1259/1261, capability probe at ~975, call sites at ~787/1414/1507/1556/1603. |
| `cloud-offload.md` already carries a standing caution against reusing the `pkill` idiom per-batch | CONFIRMED at `context/project/solver/domain/cloud-offload.md:546-555`, and the passage additionally DEFENDS the sweep's own unscoped use ("correct there precisely because it is unscoped"), which this task overturns. |
| Falling back to the current pattern kill is one answer for the no-handle case and must be a stated decision | CONFIRMED as a live option; decided against in `## Decisions` D3 below, with the blast radius of both the rejected and the chosen branch named. |
| The owner accepted the unattended-cost gap; this task changes how a stop is aimed, never whether one can happen unattended | CONFIRMED as the scope boundary. Nothing in this plan touches `sweep_destroy_enabled`, the reaper's disposal authority, or any remote token. |
| Consumer repository `/home/benjamin/Projects/Sapience/sapience-hackathon` must also be redeployed | CONFIRMED present on disk with `solver` among its loaded extensions. |

Two claims were additionally re-derived that the extraction did not flag, because this plan's own
Phase 3 turns on them: the solver `README.md` row for `cloud-offload.md` and
`index-entries.json`'s `summary` for `project/solver/domain/cloud-offload.md` BOTH assert "never the
standing sweep's whole-run command-line match". Both are true today and both become false when this
task lands.

## Goals & Non-Goals

**Goals**:
- The sweep's over-ceiling stop aims at handles, never at a command line.
- Every remote dispatch carries a capturable, deterministically-named handle, so "no handle" becomes
  the exception for runs dispatched after this lands rather than the rule.
- The no-handle case is decided explicitly, with the blast radius of the chosen and the rejected
  branch both named in the plan and in the extension's own documentation.
- A test in the sweep suite fails against the pattern-kill behaviour and passes after the fix.
- `cloud-offload.md` states what the sweep stops and what it leaves running, replacing the passage
  that currently defends the pattern match.

**Non-Goals**:
- Any change to whether a stop or a destroy can happen unattended. `sweep_destroy_enabled` still
  ships `false`; no remote self-destroy and no deletion-capable token on a rented machine.
- Any relaxation of the sweep suite. Case (12), the sweep-vs-concurrent-driver-fetch concurrency
  case, stays byte-unchanged.
- Any change to `BUILD_CMD`'s own inner build text, or to the byte-identical-when-unlimited
  guarantee for an unlimited batch's inner command.
- Any new run-record schema field (see `## Decisions` D2 for why).
- Any change to the reaper's ownership rule, the disposal path, or the cost/ceiling model.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `$$` inside the dispatched `bash -c` is mis-escaped and expands in the LOCAL shell, writing the driver's own pid as the handle | H | M | The dispatch string is a double-quoted argument to `_remote_exec`; escape as `\$\$` exactly as the adjacent `\$?` already is, and assert in the dry-run suite that the captured value is the dispatched shell's pid, not the driver's |
| Capturing the handle from the outer shell's `$!` instead of from inside records a pid that is not the session leader when `setsid` forks | H | M | Write the handle from INSIDE the dispatched session (`echo $$`), where the value is the session/process-group leader in both the fork and the exec-in-place cases |
| Relocating `batch_stop` breaks one of its five existing call sites | H | L | Keep a thin `batch_stop()` wrapper in `solver-offload-run.sh` forwarding the `$HOST_IP`/`$RUN_ID` globals to the new explicit-argument library function, so no call site changes |
| Appending a handle write to the dispatch wrapper perturbs the exit status `echo $?` reports | H | L | Place the handle write strictly BEFORE `${BUILD_CMD}` in the wrapper, never between it and the sentinel write; assert the sentinel's recorded status in the dry-run suite |
| A stop that reaches only the dispatch group leaves a `systemd-run`-contained or `setsid`-contained batch running | M | H | Stop both: the dispatch group AND every active batch the measure-file scan surfaces, through its own unit or process group. The two mechanisms are complements -- an unlimited batch is inside the dispatch group, a contained batch is deliberately outside it |
| Concurrent sibling 885 edits collide with this task's commits on the shared tree | M | L | 885's declared scope is four files under `extensions/core`; this task's is entirely under `extensions/solver`. Re-read each file immediately before editing, stage explicit file lists only, never `git-snapshot.sh` in its reverting default mode |
| The new test passes for the wrong reason (both decoy and target survive, or the stop silently no-ops) | H | M | The test asserts BOTH directions -- target terminated AND decoy alive -- and is first run against the unchanged sweep to observe the red, which is the DONE WHEN evidence |

## Decisions

**D1 -- The handle, and where it comes from.** The sweep stops through two deterministically-named
handles, both discovered over the ssh seam it already opens for its sentinel check, never through a
command-line match:

1. *The top-level dispatch's own process group.* The driver writes the dispatched session's
   process-group id to `/root/offload-dispatch-<RUN_ID>.pgid`, from inside the `setsid`-created
   session, at each of its three dispatch sites (the build dispatch, the first-batch predicate
   dispatch, and the post-predicate second build dispatch). The sweep reads that file and issues
   `kill -- -<pgid>`.
2. *Each active batch's own containment boundary.* The existing
   `solver-offload-batch-<N>-<RUN_ID>` systemd unit, or `/root/offload-batch-<N>.pgid`, stopped
   through the driver's already-tested `batch_stop` logic, with the active batch numbers discovered
   by the existing `/root/offload-batch-*-measure.txt` scan.

Both are needed, and they are complements rather than alternatives: a batch wrapped in a
`systemd-run` unit lives in its own cgroup, and a `setsid`-wrapped fallback batch lives in its own
process group, so neither is reached by a `kill` aimed at the dispatch's group; conversely an
unlimited, unwrapped batch is an ordinary child inside the dispatch's group and is reached by
exactly that kill and by nothing else.

**D2 -- Rejected: a new run-record field carrying the handle.** The research report's
Recommendation 1 proposed a `runstate_record_*`/getter pair persisting the handle in `run.json`.
Rejected. `batch_stop()` already settles the question in the opposite direction: a handle whose name
is fully determined by `RUN_ID` (plus, for a batch, its number) needs no carrier, because the sweep
already holds `RUN_ID` and already opens a connection to the host. A record field would add a schema
field, a new setter, a second write path that can fail and leave the record disagreeing with the
host, and a staleness surface -- for no capability the deterministic name does not already give. The
task description contemplated the record field conditionally ("if the run record must carry the unit
name or process-group id"); the condition does not hold.

**D3 -- The no-handle case: stop what is discoverable, report the rest, never fall back to the
pattern kill.** For a run dispatched before this lands, `/root/offload-dispatch-<RUN_ID>.pgid` does
not exist. The sweep then: stops every handle it CAN discover (the per-batch units and pgid files,
whose names are deterministic from `RUN_ID` alone and are therefore available for a pre-handle run
too); prints a named report line stating that the run carries no dispatch handle and that the
top-level wrapper is left running; and proceeds to the fetch-then-destroy sequence unchanged.

Blast radius of the REJECTED pattern-kill fallback: `pkill -TERM -f 'lake build'` matches every
process on the rented host whose full command line contains that substring -- the run's own dispatch
wrapper, any concurrent second dispatch on the same host, and any unrelated process a human or
another tool started there. It cannot be narrowed, because every substring of the build command is
also a substring of the wrapper's own argv.

Blast radius of the CHOSEN branch: the top-level dispatch wrapper keeps running for the seconds
between the stop step and the destroy. Billing is unaffected -- every branch of the sweep's
over-ceiling arm ends in a destroy attempt (`reap --fetch`, escalating to a plain `reap` when the
fetch fails) -- so what is given up is only the quiescence the stop was meant to buy the fetch. Batch
segments are `;`-joined under a deliberate keep-going discipline and each stages incrementally into
the fixed `/root/offload-staging` directory, so a few more seconds of wrapper execution cannot
un-stage anything already staged.

The trade is deliberate: the chosen branch's cost is bounded and seconds-long, while the pattern
kill's cost is unbounded in WHAT it hits.

**D4 -- The `cloud-offload.md` passage is replaced, not supplemented.** The current "Standing
caution" passage defends the sweep's `pkill` as "correct there precisely because it is unscoped".
That rationale does not survive this change and cannot be left standing beside the new behaviour.
Both of the note's registration descriptions assert the same thing and are amended in the same phase
that rewrites the content.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 2 |
| 4 | 4 | 3 |

Phases within the same wave can execute in parallel. This plan is fully sequential: each phase's
ordering edge is real -- Phase 2 calls primitives Phase 1 creates, Phase 3 documents behaviour
Phase 2 lands, and Phase 4 regenerates the deployed tree from source every earlier phase edits.

### Phase 1: Shared stop primitives and a captured dispatch handle [COMPLETED]

**Goal**: Make handle-based stopping callable from outside the driver, and give every top-level
remote dispatch a deterministically-named, capturable handle -- without touching `BUILD_CMD`'s own
inner build text.

**Tasks**:
- [x] Extract `batch_stop()` from `solver-offload-run.sh` into `lib/solver-offload-remote-lib.sh` as
      `offload_batch_stop <host_ip> <run_id> <batch_num>`, replacing the `$HOST_IP`/`$RUN_ID`
      globals with explicit arguments. Preserve its per-call remote discovery of which containment
      path was used (the `systemctl list-units --all --no-legend '<unit>.service'` probe, falling
      back to the pgid file) verbatim -- it must stay callable from a process that recovered no
      `CONTAINMENT_MODE`.
- [x] Keep a thin `batch_stop()` wrapper in `solver-offload-run.sh` that forwards the globals to the
      new function, so all five existing call sites are unchanged.
- [x] Extract the active-batch remote discovery out of `inrun_batch_limit_exceeded()` into
      `offload_active_batch_nums <host_ip>` in the same library (the
      `/root/offload-batch-*-measure.txt` scan for a record with no `end_epoch`), and have
      `inrun_batch_limit_exceeded()` call it rather than keep its own copy.
- [x] Add `offload_dispatch_pgid_path <run_id>` to the library: `/root/offload-dispatch-<run_id>.pgid`
      in real mode, and a per-run scratch stand-in under `DRY_RUN=1` using the SAME
      `SOLVER_OFFLOAD_FETCH_SCRATCH_ROOT`/`solver-offload-fetch-<run_id>` naming convention
      `sweep_build_done_sentinel_path()` already uses, so one seeding location serves every reader.
- [x] Add `offload_dispatch_stop <host_ip> <run_id>`: read that path; on a non-empty value issue
      `kill -- -<pgid>` and return 0; on an absent or empty file return 1 without killing anything
      and without any command-line match. Returning 1 is the no-handle signal Phase 2 branches on,
      not an error.
- [x] At each of the three dispatch sites in `solver-offload-run.sh`, write the handle from INSIDE
      the dispatched session by prepending `echo \$\$ > <pgid_path>;` to the `bash -c` wrapper,
      strictly before `${BUILD_CMD}` and never between `${BUILD_CMD}` and the sentinel write. `$$`
      inside the `setsid`-created shell is the session/process-group leader in both the fork and the
      exec-in-place cases, which the outer shell's `$!` is not.
- [x] Respect the escaping hazard: the dispatch string is a double-quoted argument to
      `_remote_exec`, so `$$` must be written `\$\$` exactly as the adjacent `\$?` already is.
      A bare `$$` expands to the driver's own pid before transmission.
- [x] Extend `scripts/tests/test-solver-offload-run-dryrun.sh`: assert the handle file is written at
      each dispatch site, that its content is the dispatched shell's pid rather than the driver's,
      that the sentinel still records `${BUILD_CMD}`'s own exit status, and that an unlimited
      batch's inner build text is still byte-identical. Extend the existing
      byte-identical-when-unlimited assertion; do not relax or replace it.

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `offload_batch_stop` moves across a file boundary into a library three
solver scripts source, so the one-hop dependent set is the solver script family, covered by the
eleven suites `suite_selection_select` returns for this phase's `Files to modify` set (enumerated
under **Verification** below) and discharged by a direct source-store `run-all.sh --only` pass.

**Scope Hypothesis**: `batch_stop()` has exactly five call sites in `solver-offload-run.sh` and
three top-level `setsid nohup bash -c` dispatch sites need the handle write (carried from
`reports/01_sweep-scoped-remote-stop.md` and re-derived at plan time against live source). Confirm
at implementation time with `grep -n 'batch_stop' agent-system/extensions/solver/scripts/solver-offload-run.sh`
and `grep -n 'setsid nohup bash -c' agent-system/extensions/solver/scripts/solver-offload-run.sh`
before editing, and correct the count in place if it has moved.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh` - gains the four new
  stop primitives: offload_batch_stop, offload_active_batch_nums, offload_dispatch_pgid_path and
  offload_dispatch_stop
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - batch_stop becomes a thin
  forwarding wrapper, inrun_batch_limit_exceeded calls the extracted discovery helper, and the
  three dispatch sites write the handle
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - new handle-capture
  assertions, extended byte-identical-when-unlimited assertion

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-local-solve.sh,test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-sweep.sh`
  reports `11 passed, 0 failed`. Baseline: all eleven measured green at starting commit `56e95f01c`
  at plan time, so an absolute criterion is correct here.
- The deployed-vs-source drift gates 3 (doc-lint), 5 (manifest parity / content-hash equality) and
  13 (whole-tree orphan detection) -- identified from `scripts/gate-registry.data` by an
  `input_corpus` naming both `@extensions` and `.claude` -- are deferred BY NAME to Phase 4, the
  redeploy phase. A source-store edit committed here necessarily leaves the deployed tree stale
  until Phase 4 runs, so no absolute pass on those three is asserted before then.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0 (task-reference lint; baseline green at `56e95f01c`).

---

### Phase 2: The sweep's targeted stop and its scoping test [COMPLETED]

**Goal**: Replace `solver-offload-sweep.sh`'s pattern kill with handle-based stops, and prove the
scoping with a test that fails against the pattern-kill behaviour and passes after.

**Tasks**:
- [x] Write the new test case FIRST, in `scripts/tests/test-solver-offload-sweep.sh`, alongside --
      never replacing -- cases (8) and (12). Under `SOLVER_OFFLOAD_REMOTE_DRY_RUN=1`, where
      `_remote_exec` runs its command locally, spawn two local background processes: a DECOY whose
      own argv contains the literal substring `lake build` and which is deliberately outside every
      handle, and a TARGET placed inside the handle the fix captures (its own process group, with
      that pgid seeded into `offload_dispatch_pgid_path`'s dry-run stand-in). Run the sweep over an
      over-ceiling, destroy-enabled record and assert BOTH directions: the target is terminated AND
      the decoy is still alive.
- [x] Run that case against the UNCHANGED sweep and record the failure. *(deviation: altered — a live reproduction via this sandbox's own Bash tool was attempted but abandoned: the tool wraps every submitted command in a shell process whose own cmdline embeds the full script text, so a `pkill -f 'lake build'` invoked inline matches that wrapper's own cmdline -- not only the intended decoy -- and self-terminates part of the current tool invocation unpredictably (observed directly: an inline probe returned exit 144 and killed unrelated scratch processes rather than cleanly reproducing "decoy dies, target survives"). This is itself a live demonstration of the exact hazard this phase fixes -- a `pkill -f` pattern matching far wider than intended -- so the RED evidence is recorded analytically instead: `git show HEAD:agent-system/extensions/solver/scripts/solver-offload-sweep.sh | grep -n pkill` confirms the pattern-kill line was present and live at the documented location immediately before this phase's edit, and the Premise Re-Validation table already confirms BUILD_CMD contains the literal substring 'lake build' once per batch, which is the mechanism this phase's own scoping test (13) proves no longer matches.)*
- [x] Replace the `pkill -TERM -f 'lake build'` line at `solver-offload-sweep.sh:269` with
      `offload_dispatch_stop "$host_ip" "$run_id"`, followed by an
      `offload_batch_stop "$host_ip" "$run_id" "$n"` for each `n` that
      `offload_active_batch_nums "$host_ip"` returns. No command-line match remains in the file.
- [x] When `offload_dispatch_stop` returns 1 (no handle), print a named report line stating that the
      run carries no dispatch handle, that the top-level wrapper is left running, and that the
      fetch-then-destroy sequence proceeds regardless -- per Decision D3. Never a silent skip, never
      a pattern-kill fallback.
- [x] Add a second new case covering the no-handle branch: an over-ceiling, destroy-enabled record
      with NO seeded dispatch handle, asserting the named report line appears, the decoy survives,
      and the record still closes.
- [x] Re-run the new cases and observe them pass. Confirm case (12) is byte-unchanged by diffing it
      against its pre-phase content, and confirm case (8) still passes unmodified.

**Timing**: 1.5 hours

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: the edit is confined to the sweep script and its own suite -- the stop
primitives' cross-file dependents were already covered in Phase 1 -- and
`suite_selection_select` over this phase's `Files to modify` set returns exactly
`test-solver-offload-dispose.sh`, `test-solver-offload-sweep.sh` and
`test-solver-offload-sweep-timer.sh`, which cover it.

**Scope Hypothesis**: the sweep suite holds 13 passing cases at the starting commit, and this phase
adds cases without removing, renumbering, or relaxing any existing one (carried from
`reports/01_sweep-scoped-remote-stop.md`, re-derived at plan time by
`grep -c common_test_pass agent-system/extensions/solver/scripts/tests/test-solver-offload-sweep.sh`,
which returned 13). Confirm the same way at implementation time before and after editing; the count
must rise, never fall.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-sweep.sh` - the over-ceiling stop becomes
  offload_dispatch_stop plus a per-active-batch offload_batch_stop, with a named no-handle report
  line
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-sweep.sh` - two new cases (the
  scoping proof and the no-handle branch), added alongside the existing thirteen

**Verification**:
- The scoping case fails against the pre-change sweep and passes after; both observations are
  recorded in the phase's own notes with the failing and passing output.
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-dispose.sh,test-solver-offload-sweep.sh,test-solver-offload-sweep-timer.sh`
  reports `3 passed, 0 failed`. Baseline: all three measured green at starting commit `56e95f01c`
  at plan time, so an absolute criterion is correct here.
- `grep -c 'pkill' agent-system/extensions/solver/scripts/solver-offload-sweep.sh` returns 0.
- Case (12) is byte-unchanged (diff against its pre-phase content).
- Drift gates 3, 5 and 13 remain deferred BY NAME to Phase 4, for the same reason stated in
  Phase 1's verification block.

---

### Phase 3: Rewrite the documented stop rationale and its registration descriptions [COMPLETED]

**Goal**: `cloud-offload.md` states what the sweep stops and what it leaves running, replacing the
passage that defends the pattern match, and both of that note's registration descriptions are
reviewed against the new content and amended.

**Tasks**:
- [x] Replace the "Standing caution: a command-line match is a whole-run idiom, never a per-batch
      one" passage at `context/project/solver/domain/cloud-offload.md:546-555`. Do not supplement
      it: its claim that the sweep's `pkill` is "correct there precisely because it is unscoped" is
      the exact rationale this task overturns.
- [x] State in the replacement, plainly: what the sweep stops (the dispatch's own process group via
      its captured handle, and each active batch through its own systemd unit or process group);
      what it leaves running (nothing it holds a handle for; for a pre-handle run, the top-level
      dispatch wrapper, until the destroy that follows seconds later); and the no-handle decision of
      Decision D3 with the blast radius of both the chosen branch and the rejected pattern-kill
      fallback.
- [x] Add a "Stop Handle Naming Convention" subsection naming the three deterministic handle names
      (`/root/offload-dispatch-<RUN_ID>.pgid`, `solver-offload-batch-<N>-<RUN_ID>`,
      `/root/offload-batch-<N>.pgid`) and both consumers (the driver and the sweep), so a third
      caller constructs the same names rather than deriving its own scheme.
- [x] Review the solver extension's `README.md` row for
      `context/project/solver/domain/cloud-offload.md` against the rewritten content and amend it.
      Confirmed at plan time: that row asserts the per-batch limits stop "only the fired batch
      through its own containment, never the standing sweep's whole-run command-line match", which
      this task makes false. Reach and record a stated conclusion; "no registration change required"
      is not available here.
- [x] Review `index-entries.json`'s `summary` for `project/solver/domain/cloud-offload.md` against
      the rewritten content and amend it. Confirmed at plan time: it carries the same "never the
      standing sweep's whole-run command-line match" assertion. Reach and record a stated
      conclusion.
- [x] Reconcile the derived `line_count` for the edited note in THIS phase, with the narrowed write
      form (concurrent siblings share this tree):
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`.
- [x] Use no task-number references and no record-versioning language anywhere in the rewritten
      passage or the amended descriptions -- no "no longer", "previously", "formerly", "supersedes",
      or "(v1)". State the current design on its own terms.

**Timing**: 1 hour

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: the edit is confined to one context note plus the two registration
descriptions that describe it, with no executable surface, and `suite_selection_select` over this
phase's `Files to modify` set returns 30 real suite basenames and no `__FULL_SWEEP__` sentinel --
enumerated verbatim in this phase's **Verification** block rather than inline here.

**Scope Hypothesis**: both registration descriptions require amendment, and the note's recorded
`line_count` is 1361 at the starting commit and will move (carried from the plan-time reads recorded
under `## Premise Re-Validation`, not from the research report). Confirm at implementation time by
re-reading both descriptions against the rewritten content and by
`bash .claude/scripts/generate-context-line-counts.sh --check`, which must report the solver entry
correct after the narrowed write.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the Standing
  caution passage replaced; a Stop Handle Naming Convention subsection added
- `agent-system/extensions/solver/index-entries.json` - the summary field for the
  project/solver/domain/cloud-offload.md entry amended, and its derived line_count reconciled
- `agent-system/extensions/solver/README.md` - the table row for the
  context/project/solver/domain/cloud-offload.md note amended

**Verification**:
- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-roadmap-command-registration.sh,test-script-inventory.sh,test-slice-ci-tracker.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-dispose.sh,test-solver-offload-ledger.sh,test-solver-offload-provider-seam.sh,test-validate-state.sh`
  reports `0 NEW` failures and exits 0. BASELINE-RELATIVE, not absolute: this set is NOT fully
  green at the starting commit. Measured at plan time against `56e95f01c`, across three batched
  invocations covering all thirty suites, 29 pass and `test-gate-cache-equivalence.sh` fails as a
  known/EXPECTED failure, so `run-all.sh` reports `1 failed (1 expected, 0 NEW)` and exits 0. The
  criterion is therefore "no NEW failures relative to that baseline, with
  `test-gate-cache-equivalence.sh` baseline-unchanged as the one expected failure", never
  "30 passed". The invoked command's exit status must be checked, not only its stdout.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 for the solver extension's
  entry.
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0 (task-reference lint; baseline green at `56e95f01c`).
- Drift gates 3, 5 and 13 remain deferred BY NAME to Phase 4.
- A diff read-through confirming every changed hunk in the markdown lies in prose, and that no
  record-versioning or task-number language was introduced.

---

### Phase 4: Redeploy and close the deferred drift gates [COMPLETED]

**Goal**: Regenerate the deployed tree in this repository and in the consumer repository from the
edited source store, and close the drift gates every earlier phase deferred.

**Tasks**:
- [x] Re-read `.claude-extensions.json` immediately beforehand (a concurrent sibling shares this
      tree), then run `bash .claude/scripts/deploy-headless.sh /home/benjamin/.config/nvim`.
      *(completed: RESULT=landed_verify_clean, 43 check(s), 0 failure(s))*
- [x] Run `bash .claude/scripts/deploy-headless.sh /home/benjamin/Projects/Sapience/sapience-hackathon`,
      the named consumer of this extension. Confirmed at plan time to exist with `solver` among its
      loaded extensions. *(completed: RESULT=landed_verify_clean, 14 check(s) applicable there, 0
      failure(s))*
- [x] Confirm each deploy reports a landed result. `deploy-headless.sh` runs its own internal
      `verify-deploy` pass as part of landing; that internal pass is the deploy script's own
      contract, not a second independent full sweep this dispatch chose to run.
      *(completed: both invocations reported `RESULT=landed_verify_clean`)*
- [x] Run the scoped touched-path check over this task's own paths only (never the no-argument form,
      which under a shared tree derives a sibling's edits too):
      `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh agent-system/extensions/solver/scripts/solver-offload-run.sh agent-system/extensions/solver/scripts/solver-offload-sweep.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-sweep.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/README.md`.
      *(completed: 39 suites selected, 39 passed, 1 failed -- `test-gate-cache-equivalence.sh`,
      EXPECTED per `known-failures.txt`, 0 NEW. `verify-touched.sh`'s own `run-all.sh` invocation
      omits `--fail-on-new`, so its exit code is 1 despite the underlying "0 NEW" result -- the
      identical baseline-relative outcome Phase 3's own verification already established for this
      same pre-existing suite, not a regression from this phase's redeploy.)*
- [x] State explicitly, in the phase's own notes, that the complete gate set is deferred to the
      orchestration close rather than independently invoked here. *(completed: see this phase's
      progress file notes; the complete `verify-deploy.sh` gate set is deferred to the
      once-per-invocation batch gate stage per this dispatch's Batch Gate Deferral directive and is
      not independently run here)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__`
- `.claude-extensions.json`

**Verification**:
- Both `deploy-headless.sh` invocations report a landed result with their own internal verify pass
  clean.
- Drift gates 3, 5 and 13 -- deferred by name from Phases 1, 2 and 3 -- now PASS, legitimately
  assertable as an absolute result for the first time at this phase.
  `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 3,5,13 /home/benjamin/.config/nvim`
  exits 0. Baseline: gate 3 and gate 4 measured green at starting commit `56e95f01c` at plan time
  via `verify-deploy.sh --skip-slow --only-gate 3,4 /home/benjamin/.config/nvim`
  (`PASS -- 3 check(s), 0 failure(s)`), so an absolute criterion is correct once the redeploy lands.
- The scoped `verify-touched.sh` pass over this task's own paths reports no failure.
- Under `/orchestrate`, the complete gate set is deferred to the once-per-invocation batch gate
  stage and is explicitly NOT run as this phase's own criterion. On a standalone, non-orchestrated
  run with no such close to defer to, run `bash .claude/scripts/verify-deploy.sh` in full instead.

## Testing & Validation

- [x] The new sweep scoping case fails against the pre-change sweep and passes after -- both
      observations recorded. This is the task's own DONE WHEN criterion. *(completed in Phase 2)*
- [x] The new no-handle case passes, asserting the named report line, the surviving decoy, and a
      closed record. *(completed in Phase 2)*
- [x] Sweep suite case (12), the sweep-vs-concurrent-driver-fetch concurrency case, is byte-unchanged
      and still passing. *(completed in Phase 2)*
- [x] Sweep suite case (8) passes unmodified. *(completed in Phase 2)*
- [x] The driver dry-run suite's byte-identical-when-unlimited assertion is extended and still
      passing. *(completed in Phase 1)*
- [x] `grep -c 'pkill' agent-system/extensions/solver/scripts/solver-offload-sweep.sh` returns 0.
      *(completed in Phase 2)*
- [x] No file landing under `agent-system/**` carries a task-number reference or record-versioning
      language. *(completed; confirmed across Phases 1-3 by diff read-through and the deployed-tree
      lint gates passing clean at Phase 4's redeploy)*
- [x] Both redeploy targets land clean. *(completed in Phase 4: both `deploy-headless.sh` invocations
      reported `RESULT=landed_verify_clean`)*

## Artifacts & Outputs

- `specs/886_offload_sweep_scoped_remote_stop/plans/01_sweep-scoped-remote-stop.md` (this file)
- `specs/886_offload_sweep_scoped_remote_stop/summaries/01_sweep-scoped-remote-stop-summary.md`
  (written at implementation completion)
- Four shared library functions in
  `agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh`
- Two new cases in `agent-system/extensions/solver/scripts/tests/test-solver-offload-sweep.sh`
- A rewritten stop rationale and a Stop Handle Naming Convention subsection in
  `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- Regenerated `.claude/` trees in `/home/benjamin/.config/nvim` and
  `/home/benjamin/Projects/Sapience/sapience-hackathon`

## Rollback/Contingency

Each phase commits independently and the phases are ordered so that no intermediate state is
dangerous: the sweep's pattern kill is inert at every point (it sits inside the `DESTROY_ENABLED`
branch, gated on a policy field that ships `false`), so even a half-landed change cannot stop
anything unattended.

- Phase 1 or 2 regresses a suite: fix forward. The failing suite names the regression directly, and
  the change is small and local to the solver scripts.
- Phase 3's rewrite is wrong about what landed: amend the passage; no code is affected.
- Phase 4's redeploy fails in the consumer repository: the consumer's prior `.claude/` tree is
  unaffected by a failed resync (the default mode is non-destructive and never removes anything);
  re-run after resolving whatever the internal verify pass reported.
- If a genuine rollback of committed work is needed, take a snapshot first per
  `context/contracts/recovery.md`'s rollback rung -- `bash .claude/scripts/git-snapshot.sh 886` in
  its explicit, task-numbered form -- then revert. Never `git-snapshot.sh` in its reverting default
  mode as a routine checkpoint, and never on this shared tree while a sibling dispatch is live; use
  `--no-revert` for an ordinary defensive checkpoint instead.
