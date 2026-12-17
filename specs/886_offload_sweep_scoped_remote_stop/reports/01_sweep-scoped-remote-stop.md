# Research Report

**Task**: 886 - Give the standing offload sweep a targeted remote stop instead of a command-line match
**Started**: 2026-12-17T07:22:13Z
**Completed**: 2026-12-16
**Effort**: medium
**Dependencies**: None (concurrent sibling 885 touches disjoint files — see Territory below)
**Sources/Inputs**: Codebase (`agent-system/extensions/solver/scripts/solver-offload-sweep.sh`,
`solver-offload-run.sh`, `scripts/lib/solver-offload-runstate-lib.sh`,
`scripts/lib/solver-offload-remote-lib.sh`, `scripts/tests/test-solver-offload-sweep.sh`),
`context/project/solver/domain/cloud-offload.md`
**Artifacts**: this report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The defect is confirmed exactly as described, in shipped code, and is mechanically
  verifiable (not merely inferred): `solver-offload-sweep.sh`'s over-ceiling arm runs
  `pkill -TERM -f 'lake build'` on the remote host. Because the whole dispatched `BUILD_CMD`
  text is passed as a single `bash -c '<script>'` argument, and that script embeds the literal
  substring `lake build` once per batch (`lake build -o outputs-<N>.jsonl ...`), `pkill -f`
  matches that wrapper process's own command line in addition to whatever `lake build`
  subprocess is actually executing. The call is currently **inert**: it sits inside the
  `sweep_destroy_enabled()`-gated branch, which ships `false`.
- There is a direct, load-bearing **contradiction** between this task's premise and the
  extension's own current documentation: `context/project/solver/domain/cloud-offload.md`
  (lines ~547-554) explicitly defends this exact mechanism today as *"correct there precisely
  because it is unscoped: the whole run is meant to stop, whatever is currently running"* — the
  opposite of this task's framing. This is not a reason to decline the work: on inspection, a
  precisely-scoped stop is strictly as effective for the sweep's own purpose (destroy follows
  within seconds regardless) and removes a latent hazard (an unrelated remote process whose
  command line happens to contain the substring would also die). The doc's rationale needs to be
  **replaced**, not merely supplemented — scope item 4's "states what the sweep stops and what
  it leaves running" DONE-WHEN criterion is this exact passage.
- The "harder case" language in the dispatch is accurate and the gap is **structural, not
  historical**. `--batch-list` (the only path that ever gives a batch its own containment unit
  or process group) is an opt-in CLI flag most offload invocations omit (`hooks/guard-local-solve.sh`'s
  own advice to use it is advisory, not enforced). A batch inside a `--batch-list` run also gets
  no unit/pgid unless it additionally declares `wall_limit_s` or `memory_limit_bytes`
  ("byte-identical-when-unlimited" is an explicit guarantee). The common, unbatched,
  single-invocation dispatch (`setsid nohup bash -c '${BUILD_CMD}; ...' &`) captures **no**
  PID, PGID, or unit at all today. So "no handle available" is the default case for most runs
  today, not an edge case confined to pre-fix history.
- A reusable, already-tested naming/discovery pattern exists to build on: the driver's
  `batch_stop()` (in `solver-offload-run.sh`) stops exactly one batch via a deterministic unit
  name (`solver-offload-batch-<N>-<RUN_ID>`) or a captured pgid file
  (`/root/offload-batch-<N>.pgid`), **never** by command-line match — but it lives only in
  `solver-offload-run.sh`, which the sweep does not source. `inrun_batch_limit_exceeded()`
  separately demonstrates a "no local memory" remote-discovery technique (reading
  `/root/offload-batch-*-measure.txt` for `start_epoch` with no `end_epoch`) that is exactly the
  self-sufficiency shape the sweep needs — but it only surfaces **limited** batches (those with
  a measure file), which, per the point above, are the exception.
- The run record (`run.json`, `scripts/lib/solver-offload-runstate-lib.sh`) has no field at all
  for an active batch/dispatch handle. `batches[]` is append-only **on completion**
  (`runstate_record_batch_outcome`), never populated for an in-flight batch. `resources[]` is
  the disposal-authority list (provider resources the reaper destroys) — the wrong place to
  carry a stop-only handle, a different concept entirely.
- The sweep's own test suite (`scripts/tests/test-solver-offload-sweep.sh`) never seeds a fake
  remote process at all; its "(8) over its ceiling, destroy enabled" case asserts only on
  stdout text and the resulting run-record/notify state, not on what the `pkill` line actually
  targets. The `_remote_exec` dry-run seam (`bash -c "$*"` run **locally**) makes a real,
  scoping-sensitive test straightforward to add: spawn two local background processes — one
  whose argv contains the literal substring `lake build` (simulating the dispatch wrapper) and
  one holding the batch's own captured pgid/unit — and assert only the latter dies. The
  concurrency case (test 12, sweep vs. a concurrent driver `--fetch`) is unrelated to this
  mechanism and must stay as-is per scope item 3.

## Context & Scope

Researched what it takes to replace `solver-offload-sweep.sh`'s unscoped, pattern-matching
remote stop with a targeted one, per the task's four scope items: (1) give the sweep a targeted
stop and say what handle it uses and where it comes from; (2) decide, as a stated decision, what
happens when no handle is available; (3) preserve (not weaken) the sweep test suite, including
its concurrency case; (4) update `cloud-offload.md` to state what the sweep stops and leaves
running. Scope explicitly excludes the unattended-cost gap (no remote self-destroy token) — not
touched here.

The edit target is the source store
(`agent-system/extensions/solver/` under `.claude-extensions.json`'s
`.extensions.solver.source_dir`), per `rules/source-store-deploy-boundary.md`; a redeploy via
`deploy-headless.sh` (local `.claude/`, and the Sapience-hackathon consumer repository named in
the dispatch) is part of implementation, not research.

## Findings

### Codebase Patterns

**The defect, confirmed live.** `scripts/solver-offload-sweep.sh`'s "still building, over its
ceiling" branch:

```bash
_remote_exec "$HOST_IP" "pkill -TERM -f 'lake build' || true" >/dev/null 2>&1
sleep 2
if bash "$REAP_SCRIPT" --fetch "$run_id" --package "$root_package"; then ...
```

`BUILD_CMD` (assembled in `solver-offload-run.sh`) is dispatched as
`setsid nohup bash -c '${BUILD_CMD}; echo $? > ${REMOTE_SENTINEL}' ... &`. When `ps` reports that
process's command line, it is the **entire `BUILD_CMD` text verbatim** (a `bash -c` argument),
which contains the literal substring `lake build` once per batch segment
(`elan run ... lake build -o outputs-<N>.jsonl --package ...`), or once for the whole-target
case. `pkill -f PATTERN` matches against each process's full command line, so this call matches
both the wrapper process and any literal `lake build` child — verified by reading the exact
assembly and dispatch code, not inferred. The call sits inside the `DESTROY_ENABLED` branch
(`solver_offload_sweep_destroy_enabled()`, which reads `sweep_destroy_enabled` from
`offload-policy.json`, shipped `false`); with it false or `--report-only`, the sweep prints
`[WOULD RUN] bash ${REAP_SCRIPT} --fetch ...` instead and never calls `_remote_exec` with the
`pkill` line at all. Confirmed inert today, exactly as the dispatch states.

**The sibling driver fix this task builds on.** `batch_stop()` in `solver-offload-run.sh`:

```bash
batch_stop() {
  local batch_num="$1" unit_name pgid
  unit_name="solver-offload-batch-${batch_num}-${RUN_ID}"
  if _remote_exec "$HOST_IP" "systemctl list-units --all --no-legend '${unit_name}.service' ... | grep -q ."; then
    _remote_exec "$HOST_IP" "systemctl stop ${unit_name} ...; systemctl reset-failed ${unit_name} ..."
  else
    pgid="$(_remote_exec "$HOST_IP" "cat /root/offload-batch-${batch_num}.pgid ..." ...)"
    [ -n "$pgid" ] && _remote_exec "$HOST_IP" "kill -- -${pgid} ..."
  fi
}
```

Both the unit name and the pgid file path are **fully deterministic** from `RUN_ID` and
`batch_num` alone — no lookup table is needed to compute them, only the two inputs. `batch_stop`
discovers at call time (via a live `systemctl list-units` check) whether the primary (systemd)
or fallback (process-group) containment was actually used for that batch, so a caller does not
need to know `CONTAINMENT_MODE` in advance. This function is only ever called from
`solver-offload-run.sh` itself (the live driver process, or its `--attach` resume mode) — it is
**not** in a shared library the sweep could source directly. It is covered by
`scripts/tests/test-solver-offload-run-dryrun.sh`.

**Why a per-batch unit/pgid exists at all only sometimes.** Inside the per-batch build-loop
assembly (`solver-offload-run.sh`, around the batch segment construction):

```bash
if [ -n "$_batch_wall_limit_s" ] || [ -n "$_batch_memory_limit_bytes" ]; then
  _BATCH_UNIT_NAME="solver-offload-batch-${BATCH_COUNT}-${RUN_ID}"
  ... # systemd-run --unit=... OR setsid timeout ... & echo $! > /root/offload-batch-${BATCH_COUNT}.pgid
fi
```

A batch that declares **neither** `wall_limit_s` nor `memory_limit_bytes` gets the bare,
unwrapped build text, "byte-for-byte" identical to the pre-containment assembly — an explicit,
tested guarantee (Phase 2's "byte-identical-when-unlimited"). This is true even when
`--batch-list` is given. And `--batch-list` itself is optional: its own header states "absent is
today's unchanged single-invocation behavior," and its one documented caller-facing guidance
(`hooks/guard-local-solve.sh`: *"Group the work ... with `--batch-list`"*) is advisory, not
enforced anywhere. So three nested conditions must all hold before a handle exists today:
`--batch-list` was passed, the specific batch declares a limit, and the run hasn't yet finished
that batch (the handle/measure-file is per-batch, not whole-run). None of the three is the
default.

**The "no local memory" discovery precedent, and its limits.** `inrun_batch_limit_exceeded()`
is explicitly built to be callable from a process with zero knowledge of what an earlier
assembly loop decided (used identically from the live poll loop and from `--attach`, which never
re-runs batch assembly):

```bash
active_nums="$(_remote_exec "$HOST_IP" "for f in /root/offload-batch-*-measure.txt; do
  [ -f \"\$f\" ] || continue
  grep -q '^end_epoch=' \"\$f\" ... && continue
  basename \"\$f\" | sed -n 's/^offload-batch-\\([0-9]*\\)-measure\\.txt\$/\\1/p'
done")"
```

This is precisely the shape the sweep needs — a pure remote-state query, no run-record field
required — but `measure.txt` is written **only** for a batch that was wrapped (i.e. only a
limited batch, per the previous finding). It would surface nothing for an unbatched run or an
unlimited batch — the common case — so this mechanism alone does not close scope item 1 for most
runs; it is reusable only as *part* of a fuller discovery/handle story, not a drop-in answer.

**The run record carries no handle field.** `scripts/lib/solver-offload-runstate-lib.sh`'s
`run.json` schema (built up by `runstate_open` plus each `runstate_record_*`/`runstate_mark`
setter) has: `run_id, label, provider, server_type, location, target_repo, target, targets,
owner, opened_at, last_updated, phase_reached, closed_at, resources[], steps[], host_ip,
build_dispatched_at, root_package, ceiling_usd_in_force`, plus additive fields
(`cost_usd`/`cost_basis`/..., `local_load_signal`, `predicate_refused`/`predicate_refusal`,
`batches[]`). None names an active unit, pgid, or "current batch number." `batches[]` is written
only by `runstate_record_batch_outcome`, called **after** a batch finishes (outcome one of
`built|failed|stopped_at_limit|killed_by_kernel`) — there is no in-flight counterpart.
`resources[]` is reserved, by its own header comment and every call site
(`runstate_record_resource "$RUN_ID" "server" ...`), for provider-level disposal resources the
reaper destroys through `provider_destroy` — a stop-only handle (something the sweep *signals*,
never *destroys through the provider*) is a different concept and does not belong there.

**The doc that will need to change.** `context/project/solver/domain/cloud-offload.md`
("Standing caution: a command-line match is a whole-run idiom, never a per-batch one") currently
states the sweep's `pkill` is *"correct there precisely because it is unscoped: the whole run is
meant to stop, whatever is currently running,"* contrasting it with the per-batch case where the
identical idiom would be a bug ("taking the whole chain down to stop one batch"). This passage
pre-dates this task and is the one the DONE-WHEN criterion in scope item 4 requires rewriting.

**Why a precise, single-batch-or-process stop is still sufficient for the sweep's "stop the
whole run" intent.** The sweep's over-ceiling sequence is stop -> sleep 2 -> fetch -> destroy.
Per-batch build segments are joined with `;` (a deliberate "KEEP-GOING" discipline, not `&&`),
so a scoped stop that kills only the active batch's own contained process does **not**, by
itself, prevent the still-live wrapper script from proceeding to the next `;`-joined segment
(its own staging/merge/guard calls for the batch just stopped, then potentially the next batch).
In practice this is immaterial: `do_fetch` (in `solver-offload-reap.sh`) reads the fixed
`/root/offload-staging` directory, which every completed batch's own segment already staged
incrementally and guard-marked; a few more seconds of the wrapper running before the machine is
destroyed outright changes nothing already staged, and the imminent `destroy` call terminates
whatever (if anything) started in that window regardless. The precise stop is exactly as
effective as the current unscoped one for billing/termination purposes, while removing the
hazard of also matching an unrelated process that happens to share the substring.

### External Resources

None consulted; this is a pure codebase/design question with no external API or library
surface.

### Generated/Derived Companion Surfaces

- `.claude/` (the deployed mirror of this source store) is regenerated by `deploy-headless.sh`
  and must be redeployed after any edit lands, per the dispatch's own instruction — to this
  repository and to `/home/benjamin/Projects/Sapience/sapience-hackathon`. No column or region
  of the deployed tree is hand-authored; the whole tree is mechanically regenerated.
- `index-entries.json` / `opencode-agents.json` under the solver extension are themselves
  build/index outputs the extension ships alongside its source, not touched by this change
  (no new skill/agent/index entry is implied by a sweep-internal fix) — confirmed by reading
  the extension's `manifest.json` and `README.md`; no regeneration step beyond the ordinary
  redeploy was identified.

## Decisions

- **The task's defect framing is correct and actionable**, notwithstanding `cloud-offload.md`'s
  current contrary rationale: the doc's "unscoped is correct for the sweep" argument was true
  only in the narrow sense that an unscoped kill happens to accomplish the sweep's goal when
  nothing else on the host matches the pattern; it is not robust, and the fix costs nothing in
  effectiveness (see Findings, "Why a precise ... stop is still sufficient"). Plan to rewrite
  that passage, not merely append to it (scope item 4).
- **The no-handle case is the common case, not a historical remnant** — any implementation must
  treat "every run, batch, or dispatch lacking a captured handle" as the live, ordinary path to
  design for, not a transitional backward-compatibility shim. This reframes scope item 2 from
  "decide the fallback for old runs" to "decide the fallback for most runs, including new ones
  dispatched without `--batch-list` or without per-batch limits."
- **`inrun_batch_limit_exceeded`'s remote-discovery technique and `batch_stop`'s deterministic
  naming are both reusable building blocks, but neither is sufficient alone** — a plan will need
  to decide (a) whether to extend per-batch containment to cover the unlimited/no-`--batch-list`
  case too (giving every dispatch, not just rate/memory-limited batches, a capturable handle),
  and/or (b) where the handle is persisted so the sweep (a separate process, no local memory)
  can find it without a live poll loop. This is a planning-level design choice this report
  does not resolve on its own — see Recommendations.
- **`resources[]` is not the right field for the new handle.** Its contract (disposal-authority
  resources the reaper destroys) does not match a stop-only signal; a plan should add a
  dedicated field via a new `runstate_record_*`/getter pair, following the existing
  `root_package`/`ceiling_usd_in_force` idiom (single current value, overwritten, not appended).
- **`batch_stop()` should move to a shared library** (e.g. alongside `_remote_exec` in
  `scripts/lib/solver-offload-remote-lib.sh`) if the sweep is to call the same logic the driver
  already tests, rather than duplicating it — the sweep does not source
  `solver-offload-run.sh` today and should not start to.

## Recommendations

1. **Extend the run record** with a field recording a stoppable handle for the currently
   outstanding dispatch — written by the driver at the point it backgrounds a remote process
   (the top-level `setsid nohup bash -c ...` dispatch, and/or each batch dispatch when
   `--batch-list` is used), following the existing single-current-value setter idiom
   (`runstate_record_ceiling_in_force` is the closest shape: one `jq` transform, overwrite not
   append). Name and exact semantics (one field vs. a small object; whether it needs a "kind"
   discriminator for unit-vs-pgid) are a planning decision, not resolved here.
2. **Give every remote dispatch — not only a declared-limit batch — a captured, deterministic
   handle** (reusing the existing `solver-offload-batch-<N>-<RUN_ID>` / pgid-file convention, or
   the top-level dispatch's own analogous name), so the "no handle" branch in the sweep becomes
   the exception rather than, as today, nearly the rule. This is the one recommendation whose
   own correctness depends on how the *existing* corpus of dispatch shapes responds to the
   changed rule (every dispatch gets wrapped, where today only limited batches are) — re-derived
   directly above in Findings ("Why a batch... is still sufficient" and the three-condition
   nesting that currently gates a handle's existence): extending containment universally does
   not change `BUILD_CMD`'s byte-identical-when-unlimited guarantee's *text* for an unlimited
   batch's own inner command, only whether that text is now wrapped one layer further out; no
   existing test asserts against the *absence* of a wrapper for the unlimited case (only against
   the unwrapped bare build text being unchanged), so this does not conflict with Phase 2's own
   contract as read.
3. **Extract `batch_stop()` into a shared lib** (`solver-offload-remote-lib.sh` is the natural
   home, already holding `_remote_exec`) so the sweep calls exactly the driver's own tested
   stop logic rather than a reimplementation.
4. **State the no-handle fallback as an explicit, named decision** (scope item 2): falling back
   to the current pattern-kill is a defensible choice *if* stated as such, with its blast radius
   named (it can match an unrelated process on the host sharing the substring, and it only
   remains inert today because `sweep_destroy_enabled` ships false) — or the fallback could be
   "report and leave up" (consistent with the "address unknown/unreachable" ruled state already
   in the sweep), trading a guaranteed stop for safety. This report does not pick between them;
   it surfaces both as live options with their blast radii named, since the task explicitly asks
   for a *stated* decision rather than a default.
5. **New test**: exploit the `_remote_exec` dry-run seam (`DRY_RUN=1` -> `bash -c "$*"` run
   locally) to spawn two background shell processes before invoking the sweep — one simulating
   the wrapper (its own argv containing the literal substring `lake build`, left deliberately
   outside whatever handle the fix captures) and one simulating the properly-scoped batch
   process (matching the new handle). Assert the wrapper survives and the scoped one does not.
   This is the test that fails against today's `pkill -f 'lake build'` and passes once the fix
   lands, satisfying the task's own DONE-WHEN wording directly.
6. **Extend, do not touch, test (12)** (the sweep-vs-concurrent-driver-fetch concurrency case):
   it exercises `do_fetch` concurrency, an orthogonal mechanism to the stop call this task
   changes; it should keep passing unmodified and a new case should be added alongside it.
7. **Rewrite the "Standing caution" passage in `cloud-offload.md`** once the handle/fallback
   design is fixed, to state plainly what the sweep now stops (the specific handle it targets)
   and what it leaves running (the parent wrapper, until destroy follows seconds later; or, for
   a no-handle run, whatever the chosen fallback decision leaves running) — this is scope item
   4's own DONE-WHEN text, verbatim.

## Risks & Mitigations

- **Risk**: wrapping every dispatch (Recommendation 2) in a containment unit could change timing
  or observable behavior for the unbatched/common path in a way existing dry-run tests do not
  currently exercise (they assert on BUILD_CMD text equality for the unlimited-batch case, not
  on the top-level dispatch's own wrapping). **Mitigation**: scope the change to add a capturable
  handle without altering the inner build command text at all (wrap one layer further out, as
  Finding/Recommendation 2 notes), and extend — not replace — the existing dry-run byte-identical
  assertions to also cover the new wrapper layer explicitly.
- **Risk**: a plan that skips stating the no-handle fallback explicitly (scope item 2) would
  silently ship either an unscoped kill or a silent no-op, both of which the task explicitly
  forbids as a "silent default." **Mitigation**: treat scope item 2 as a required, named
  decision in the plan itself, not an implementation detail folded into item 1.
- **Risk**: concurrent sibling task 885 touches
  `agent-system/extensions/core/scripts/skill-base.sh`,
  `agent-system/extensions/core/scripts/update-task-status.sh`,
  `agent-system/extensions/core/context/contracts/route-verdict.md`, and
  `agent-system/extensions/core/context/formats/return-metadata-file.md` — all under
  `extensions/core`, disjoint from every file this task touches (all under
  `extensions/solver`). No file-scope collision identified; no dependency edge needed.

## Context Extension Recommendations

- **Topic**: shared-handle naming convention for remote process containment.
- **Gap**: `cloud-offload.md` documents per-batch containment (systemd unit / process-group
  fallback) in detail but has no section naming the convention as something any OTHER caller
  (the sweep, a future tool) should reuse by constructing the same deterministic name rather
  than re-deriving its own. Once this task lands, that convention will have two consumers
  (driver and sweep) and deserves a named, citable subsection.
- **Recommendation**: after this task lands, add a short "Stop Handle Naming Convention"
  subsection to `cloud-offload.md` cross-referencing both call sites, so a third future caller
  does not reinvent the naming scheme independently.

## Appendix

- Searches: `grep -n "batch_stop\|systemd-run\|setsid\|pgid\|unit_name\|BUILD_CMD"
  scripts/solver-offload-run.sh`; `grep -n "runstate_set_field\|runstate_update"
  scripts/solver-offload-run.sh scripts/lib/solver-offload-runstate-lib.sh`; `grep -rn
  "batch-list\|solver-offload-run.sh"` across the extension for real-world usage sites; `grep -n
  "pkill\|batch_stop\|sweep"
  context/project/solver/domain/cloud-offload.md`.
- Files read in full or substantial part: `scripts/solver-offload-sweep.sh`,
  `scripts/solver-offload-run.sh` (dispatch assembly, `batch_stop`,
  `inrun_batch_limit_exceeded`, poll loops), `scripts/lib/solver-offload-runstate-lib.sh` (full),
  `scripts/lib/solver-offload-remote-lib.sh` (full), `scripts/solver-offload-reap.sh` (`do_fetch`
  region), `scripts/tests/test-solver-offload-sweep.sh` (full read of relevant cases).
