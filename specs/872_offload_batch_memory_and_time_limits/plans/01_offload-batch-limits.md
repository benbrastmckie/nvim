# Implementation Plan: Task #872

- **Task**: 872 - Stop a batch that cannot finish: memory, swap and time limits
- **Status**: [IMPLEMENTING]
- **Effort**: 16 hours
- **Dependencies**: None blocking (870 and 871 already landed; downstream 883 is blocked on this)
- **Research Inputs**: specs/872_offload_batch_memory_and_time_limits/reports/01_offload_batch_limits.md
- **Artifacts**: plans/01_offload-batch-limits.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased
- **Starting commit**: e3ff083dd

## Overview

The offload transport dispatches every batch of a `--batch-list` run as one chained remote
`bash -c`, with no resource containment, no live memory sampling, and no per-batch record. This
plan gives each batch its own transient systemd unit, so a declared wall-time or memory limit is
enforced by the kernel against that batch alone and a stop never reaches the chain; adds a
per-batch memory/swap sampler plus a cgroup-anchored peak read; derives a sustained-exhaustion
thrashing verdict from the two historical runs' own memory logs and validates it against both;
wires the new checks into every driver poll site including the `--attach` loop that has none
today; and records each batch's wall time, peak memory, peak swap and outcome on the run record
in a form the consuming repository can read.

### Research Integration

Every finding in `reports/01_offload_batch_limits.md` was re-verified against the source store at
commit `e3ff083dd` before this plan was written. Carried forward and confirmed:

- `inrun_ceiling_exceeded()` has exactly four call sites (`solver-offload-run.sh:1090` dry-run
  synthetic, `:1169` first dispatch, `:1207` predicate poll, `:1243` second dispatch), and the
  `--attach` resume loop at `:638` calls it zero times. The dispatch briefing's "five distinct
  driver call sites" is therefore four existing plus one uncovered, and Phase 5 names exactly
  those five and no others. The set is complete because `grep -n 'while \[ "$(date +%s)"'`
  returns precisely four polling loops in the whole script (`:638`, `:1158`, `:1197`, `:1232`),
  and the dry-run branch at `:1090` is the synthetic stand-in for the first of them; there is no
  fifth loop and no sixth synthetic branch.
- `solver-offload-sweep.sh:269` runs `pkill -TERM -f 'lake build'`, and the dispatched parent's
  own argv is `bash -c '<BUILD_CMD>'` where `BUILD_CMD` embeds one `lake build` substring per
  batch (assembled at `:1000-1003`). The whole-chain-kill mechanism is confirmed exactly as
  described.
- The `--batch-list` validation block (`:269-302`) asserts only `.batch` numeric and `.modules` a
  non-empty array of `^[A-Za-z0-9.]+$` strings, and tolerates unrecognized keys, so new optional
  limit keys are backward compatible but presently unchecked.
- `lib/solver-offload-remote-lib.sh`'s `_remote_exec` is a local `bash -c` under `DRY_RUN=1`, so
  the whole DONE-WHEN synthetic test is achievable locally with no rental.
- `lib/solver-offload-provider-hetzner.sh` provisions `--image "ubuntu-24.04"`.
- `lib/solver-offload-runstate-lib.sh` carries no per-batch array; `solver-offload-ledger.sh`'s
  `cmd_view` (`:219`) renders strictly one row per run.
- `cloud-offload.md`'s "Remote Memory Profile" section (line 581) states the no-live-sampling gap
  in its own words and is the section to extend.

Found during this plan's own re-read, not in the report:

- **`manifest.json` is a mandatory companion surface for every new script or fixture.** The
  solver extension's `provides.scripts` array enumerates all 45 deployed script/test/fixture
  paths one by one; a new library, suite, or fixture that is not added there is simply not
  deployed, and `test-manifest-scripts-sync.sh` enforces the correspondence. Phase 1 declares
  `manifest.json` in its own `Files to modify` for this reason, and it is the only phase that
  introduces new files, so it is the only phase that touches the manifest.
- **The kernel log holds five OOM kills, not two.** `dmesg.txt` contains five
  `Out of memory: Killed process` entries, all naming `ModelCheckerMai`: the two single-module
  kills at `anon-rss:63128256kB` (60.20 GiB) and `anon-rss:63101320kB` (60.18 GiB), plus three
  from the concurrent-checker batch at `63296308kB` (60.36 GiB), `34886228kB` (33.27 GiB) and
  `31873224kB` (30.40 GiB). The two-kill reading in the task description covers only the first
  pair. Phase 6's "recorded peaks match a known allocation" assertion uses byte figures, never
  eyeballed GiB, precisely because the recovered draft's own `63.1 GiB` is the same raw KB
  divided by 1,000,000 rather than 1,048,576.
- **All five kills carry `task_memcg=/user.slice/user-0.slice/session-11.scope`.** Today a kernel
  OOM kill is attributable only to the whole SSH session, which is the direct reason a reliable
  `killed_by_kernel`-per-batch outcome needs Phase 2's per-batch unit first. This is a verified
  fact about the evidence, not an inference.
- **The load figure in the task description is low and is a point reading.** The description says
  "about 2 on 16 cores"; `recovered/offload-observations.md:79` records
  `/proc/loadavg = 3.17 3.20 3.18`, a single hand-read sample near the end of the run. Neither
  figure is a sustained average, and nothing in either run's logs supports one.

### Prior Plan Reference

No prior plan. This is the task's first planning round.

### Roadmap Alignment

No `roadmap_path` was provided in this dispatch's delegation context and no `roadmap_flag` is
set, so no roadmap consultation was performed and no roadmap phases are included.

## Goals & Non-Goals

**Goals**:

- An optional, explicitly validated per-batch wall-time and memory limit in the batch list;
  absent limits leave every existing behaviour byte-identical.
- A batch over its limit is stopped, recorded by name with the reason, and the chain continues to
  the next batch.
- Per-batch containment so a stop targets one batch's own processes, never the parent chain.
- A thrashing verdict derived from the two historical runs' memory logs, validated to fire on the
  six-hour batch and on none of the seven targets that finished.
- A durable per-batch record of wall time, peak memory, peak swap and outcome, readable by the
  consuming repository.
- `cloud-offload.md` stating what a stopped batch means and what it does not.

**Non-Goals**:

- How the consuming repository partitions batches or sizes modules. The limits are given to this
  transport, never inferred by it.
- Removing or shrinking the provisioned 32 GiB swapfile. The measured evidence runs against that:
  three targets in the clean run each used 14.5-15.8 GiB of swap and finished in under 30
  minutes. The fault is sustained thrashing, not swap in use.
- A remote self-destroy mechanism or a deletion-capable provider token on a rented machine. The
  owner has accepted that gap; nothing here introduces a local-fallback arm.
- Fixing the consuming repository's `state_constraint`/pinning defect behind the two 60 GiB
  module kills.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| `systemd-run` per-batch units unavailable or unusably restricted on the provisioned image | H | M | Phase 2 ships a read-only capability probe at provision time and a complete `setsid` process-group + `timeout(1)` + `/proc/meminfo` fallback that satisfies containment, wall-limit and sampling without systemd; the probe's verdict is recorded on the run record so a later reader knows which path ran |
| Copying the `pkill -TERM -f 'lake build'` idiom for a per-batch stop recreates the whole-chain kill | H | M | Every per-batch stop routes through the batch's own unit (`systemctl stop`) or its own process-group id (`kill -- -PGID`); no per-batch code path may match by command line, and Phase 7 records the hazard as a standing caution |
| A transient unit's cgroup disappears before its peak can be read | M | H | Phase 2 omits `--collect` so the unit lingers in an inactive state, and Phase 3 reads `MemoryPeak`/`MemorySwapPeak`/`Result` via `systemctl show` before an explicit `systemctl reset-failed`; the sampler's own stream is the independent fallback figure |
| A thrashing threshold tuned to two runs overfits one incident | M | M | The measured margins are wide (150 s/90 s worst sustained in the clean run vs 4210 s/7630 s in the thrashing batch); Phase 1 sets 900 s, roughly 6x above the clean run's worst and 4.7x below the thrashing batch's worst, and records both margins in the library's own header |
| A malformed limit key passes the permissive `jq` shape check and never enforces | M | H | Phase 2 extends the existing refusal-first validation block with explicit type and range checks, hard-refusing before any resource is created |
| `stopped_at_limit` and `killed_by_kernel` are conflated once anything runs concurrently | M | M | Phase 4 defines `stopped_at_limit` as requiring a declared limit in force on that batch and `killed_by_kernel` as an OOM kill with no declared limit; neither is ever inferred from timing, and the per-batch unit name is the attribution anchor |
| A `--wait`-ed unit loses the chain's exports and working directory | M | H | Phase 2 passes `--working-directory` and an explicit `--setenv` for each of `PATH`, `LAKE_ARTIFACT_CACHE`, `LAKE_RESTORE_ARTIFACTS` and the optional `LEAN_NUM_THREADS`, and the dry-run suite asserts their presence in the assembled command text |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 1, 2 |
| 3 | 4 | 3 |
| 4 | 5 | 1, 3, 4 |
| 5 | 6 | 2, 5 |
| 6 | 7 | 1, 2, 3, 4, 5, 6 |

Phases within the same wave can execute in parallel. Phases 1 and 2 are the only parallel pair:
Phase 1's territory is entirely new files plus the manifest, Phase 2's is
`solver-offload-run.sh` and its dry-run suite, and neither reads the other's output. Every
later wave is a genuine chain: the measurement needs the unit to measure, the record needs the
measurement, the enforcement wiring needs the record to write into, the integration test needs
the composed path, and the documentation and redeploy need all of it.

**Baseline measured at the starting commit** (`e3ff083dd`), before any phase runs:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-manifest-scripts-sync.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-ledger.sh,test-solver-offload-sweep.sh`
  → `5 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 5 total`. The load-bearing suite set is
  green at the starting commit, so every phase below may phrase an absolute pass criterion
  against its own selected suites.
- `bash .claude/scripts/verify-deploy.sh --skip-slow` → **DEFERRED**, not green and not red: a
  `batch-gate-pending` marker exists for this live orchestration, so an unfiltered invocation
  declines to run the complete gate set at all. No phase below therefore phrases an absolute
  claim over the full battery; Phase 1's and Phase 7's `full` obligations are discharged in
  dispatch by the scoped touched-path check and deferred by name to the orchestration close.

---

### Phase 1: Memory/swap sample-stream library and the thrashing verdict [COMPLETED]

**Goal**: One new library owning both halves of the sample-stream contract -- the remote
sampler that writes it and the driver-side verdict that reads it -- with the thrashing threshold
derived from, and validated against, both historical runs' own memory logs.

**Tasks**:

- [x] Copy both historical memory logs into the extension's own fixture directory as
      `tests/fixtures/offload/mem-ph8-clean.log` (589 samples) and
      `tests/fixtures/offload/mem-ph9-thrash.log` (5395 samples), from
      `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase8-run-evidence/remote-mem.log`
      and `.../phase9-run-evidence/remote/mem.log`. Both are three-column
      `epoch MemAvailable_KB SwapFree_KB` at a 10-second cadence; the fixture makes the
      validation offline and durable rather than dependent on another repository's notes tree.
      *(completed: line counts confirmed 589/5395 at copy time)*
- [x] Write `scripts/lib/solver-offload-memwatch-lib.sh` following the sibling-library discipline
      already stated in `solver-offload-remote-lib.sh`'s header: sourced only, sets no shell
      options, never calls `exit`. *(completed)*
- [x] `memwatch_sampler_snippet <out_path> <cadence_s> [cgroup_path]` -- emits the shell text for
      a background sampler loop. It MUST write the three historical columns first, in that order,
      so the fixtures above and every live stream share one format; a fourth and fifth column
      (`memory.current` and `memory.swap.current` read from `<cgroup_path>`, or `-` when no
      cgroup path is given) are appended, never interleaved. *(completed: smoke-tested under
      `eval` to confirm it actually runs, not just that the text looks right)*
- [x] `memwatch_thrash_verdict <sample_file> [avail_kb_threshold] [swapfree_kb_threshold]
      [sustain_s]` -- computes, over the three leading columns only, the longest unbroken run of
      samples satisfying `MemAvailable < avail_kb_threshold` AND `SwapFree < swapfree_kb_threshold`
      simultaneously, and prints a verdict plus that duration. Returns a distinct status for
      "thrashing" versus "not thrashing"; never exits. *(completed)*
- [x] Set the defaults to `avail < 1 GiB`, `swapfree < 20 GiB`, `sustain >= 900 s`, and record the
      derivation in the library header: the clean run's worst sustained figures are 150 s and 90 s
      and the thrashing batch's are 4210 s and 7630 s, so 900 s sits roughly 6x above the clean
      run's worst and 4.7x below the thrashing batch's worst. State the margins as margins, not as
      a tuned fit. *(deviation: altered -- per this phase's own Scope Hypothesis, recomputed the
      actual figures from the copied fixtures via `memwatch_thrash_verdict` itself rather than
      carrying the plan's prose estimate: the AND-combined (avail<1GiB AND swapfree<20GiB),
      whole-file longest sustained run is 50 s for ph8 and 7704 s for ph9, not 150/90 or
      4210/7630 -- those prose figures were evidently per-condition (avail-only/swap-only) and/or
      a sub-window of the thrashing run rather than the AND-combined whole file. 900 s sits
      ~18x above the clean run's 50 s worst and ~8.6x below the thrash run's 7704 s worst; margins
      recorded as margins in the library header, not as a tuned fit)*
- [x] Record in the same header, plainly, that the CPU-low clause the task description names
      CANNOT be validated against these two logs: the thrashing run holds exactly one hand-read
      `/proc/loadavg` sample (`3.17 3.20 3.18`) and the clean run holds none. The sampler emits a
      cgroup-derived CPU column for future corroboration; the shipped verdict decides on sustained
      memory and swap exhaustion alone, and the header says so rather than implying a three-clause
      test was checked. *(completed)*
- [x] Write `scripts/tests/test-solver-offload-memwatch.sh` asserting: the verdict fires on the
      ph9 fixture with a sustained duration above 900 s; the verdict does NOT fire on the ph8
      fixture; both fixtures' own longest-run figures match the numbers recorded in the header; a
      sampler snippet built with a cgroup path names that path and one built without emits `-` in
      the two trailing columns; a malformed or empty sample file yields "not thrashing" and a
      stated reason rather than a crash. *(completed: 11 assertions, all green)*
- [x] Add `lib/solver-offload-memwatch-lib.sh`, `tests/test-solver-offload-memwatch.sh`,
      `tests/fixtures/offload/mem-ph8-clean.log` and `tests/fixtures/offload/mem-ph9-thrash.log`
      to `manifest.json`'s `provides.scripts` array, in its existing sorted position.
      *(completed: test-manifest-scripts-sync.sh green)*

**Timing**: 3 hours

**Depends on**: none

**Verification Tier**: full

**Tier Justification**: This phase edits `manifest.json`'s `provides.scripts` array, the
deploy file-copy surface every consumer repository's `.claude/` tree is regenerated from, which
no suite subset covers -- `suite_selection_select` over this phase's whole declared path set
returns 48 suite basenames alongside the sentinel for exactly that reason.

**Scope Hypothesis**: The fixture sample counts (589 and 5395) and the four sustained-run figures
(150 s, 90 s, 4210 s, 7630 s) are read from the research report and from a `wc -l` of both source
logs at plan time. The implementer MUST recompute all four durations from the copied fixtures with
the library's own `memwatch_thrash_verdict` before writing them into the header, and MUST use the
recomputed values if they differ -- the header's numbers and the test's assertions come from one
computation, never from this plan's prose.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-memwatch-lib.sh` - new: sampler
  snippet emitter and thrashing verdict
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-memwatch.sh` - new: fixture
  replay suite
- `agent-system/extensions/solver/scripts/tests/fixtures/offload/mem-ph8-clean.log` - new:
  copied clean-run sample stream
- `agent-system/extensions/solver/scripts/tests/fixtures/offload/mem-ph9-thrash.log` - new:
  copied thrashing-run sample stream
- `agent-system/extensions/solver/manifest.json` - register all four new paths in
  `provides.scripts`

**Verification**:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-memwatch.sh,test-manifest-scripts-sync.sh`
  passes absolutely (both suites were green or newly-created against a green baseline at
  `e3ff083dd`).
- The ph9 fixture's reported sustained duration exceeds 900 s and the ph8 fixture's does not,
  asserted in the suite rather than read by eye.
- The complete gate set is deferred by name to the orchestration close; this phase's own
  in-dispatch obligation is the scoped suite pass above plus
  `bash .claude/scripts/verify-touched.sh` over its declared paths once a redeploy exists
  (Phase 7). No absolute full-battery claim is made here: `verify-deploy.sh --skip-slow` returns
  DEFERRED at the starting commit.

---

### Phase 2: Per-batch limit contract, containment, and enforcement [COMPLETED]

**Goal**: Each batch runs inside its own kernel-enforced resource boundary, with optional
wall-time and memory limits declared in the batch list and refused loudly before any machine
exists if malformed.

**Tasks**:

- [x] Extend the `--batch-list` validation block (`solver-offload-run.sh:269-302`) with explicit
      checks for two new optional keys, `wall_limit_s` and `memory_limit_bytes`: when present each
      must be a positive integer; `memory_limit_bytes` must additionally be at least 1 GiB.
      Anything else is a hard refusal (`exit 2`) before any resource is created, matching that
      block's own stated contract. Absent keys change nothing. *(completed)*
- [x] Add a provision-step capability probe: a read-only
      `cat /sys/fs/cgroup/cgroup.controllers; systemctl --version` plus one short-lived
      `systemd-run --unit=solver-offload-probe-$$ --service-type=exec --wait -p MemoryMax=64M
      --collect -- /bin/true`. The probe runs on a machine the run already needed, so it adds no
      rental cost. Its verdict selects the enforcement path for the whole run and is recorded.
      *(completed: verdict written to a plain remote marker file /root/offload-containment-mode
      rather than the run record, so a build-step reached by a resumed, later process recovers
      it with one cheap remote read -- see the phase's own code comments for the rationale.
      Added a SOLVER_OFFLOAD_TEST_CONTAINMENT_MODE test-only override, matching this script's
      existing SOLVER_OFFLOAD_DRY_RUN/SOLVER_OFFLOAD_LEAN_NUM_THREADS env-var convention, since
      neither a real systemd-run unit nor a real write to /root is available on a developer's
      own test-running machine)*
- [x] Primary path -- for each batch, wrap the existing `_BATCH_SEGMENT_PIECE_BARE` build command
      in `systemd-run --unit=solver-offload-batch-<N>-<RUN_ID> --service-type=exec --wait
      --working-directory=<REMOTE_REPO_DIR> --setenv=PATH=... --setenv=LAKE_ARTIFACT_CACHE=true
      --setenv=LAKE_RESTORE_ARTIFACTS=true [--setenv=LEAN_NUM_THREADS=...]
      [-p MemoryMax=<memory_limit_bytes>] [-p RuntimeMaxSec=<wall_limit_s>] -- <build command>`.
      Omit `--collect` so the unit survives its own exit long enough for Phase 3 to read its
      accounting properties. The failure-marker fork, the per-batch merge, the `lake cache stage`
      call and the guard-marker piece stay exactly where 870 put them, outside the unit.
      *(deviation: altered -- the wrapped build command is never embedded as literal text inside
      a second `bash -c '...'` quote level nested within BUILD_CMD's own outer single-quote
      dispatch wrapper (`$(tr -d '[:space:]' ...)`'s existing quote-balance budget is already the
      one this script hand-verifies; nesting a second independently-quoted layer inside that is
      not something to verify by inspection, and a remote file write during local assembly would
      be a real, eager side effect even under --dry-run's own local stand-in). Instead the inner
      `cd DIR && elan run ...` command is base64-encoded once, locally, into a quote-free payload
      and decoded+run remotely via `bash -c 'echo <payload> | base64 -d | bash'` -- functionally
      identical, verified end-to-end via the dry-run suite's own captured command text. Triggered
      PER BATCH by that batch's own declared keys, never by batch-list-wide presence, which is
      what keeps a batch declaring neither key byte-identical to e3ff083dd's assembled text
      -- confirmed directly in dry-run case (55))*
- [x] Fallback path -- when the probe fails, wrap the same build command in
      `setsid timeout --signal=TERM --kill-after=30 <wall_limit_s>` and capture the resulting
      process-group id to a per-batch file. `memory_limit_bytes` cannot be kernel-enforced on this
      path; the run emits one explicit `[WARN]` naming the batch and the unenforced limit rather
      than silently proceeding as if it were enforced. *(completed: the SAME base64-decode
      payload wraps on this path too, so both paths share one inner-command construction)*
- [x] Add a per-batch stop helper used by both paths: `systemctl stop <unit>` on the primary path,
      `kill -- -<PGID>` on the fallback. Neither may match by command line. Leave
      `solver-offload-sweep.sh:269`'s whole-run `pkill -TERM -f 'lake build'` untouched: killing
      everything is correct for a whole-run ceiling stop, and the hazard is the idiom's reuse
      per-batch, which this helper exists to prevent. *(completed: `batch_stop()`, defined beside
      `inrun_ceiling_exceeded`/`batch_stop`'s own driver-side helpers, for Phase 5 to call;
      `solver-offload-sweep.sh:269` left byte-for-byte untouched, confirmed by diff)*
- [x] Extend `scripts/tests/test-solver-offload-run-dryrun.sh`: a batch list with valid limits
      assembles a command naming the unit, both limit properties, the working directory and all
      four exports; a batch list with no limit keys assembles a command byte-identical to today's;
      each malformed limit shape (`0`, negative, non-numeric, `memory_limit_bytes` under 1 GiB)
      exits 2 with no resource created; the fallback path's assembled command names `timeout` and
      emits the unenforced-memory warning. *(completed: 8 new cases, (49)-(56), all green;
      "byte-identical when no limit keys anywhere" is asserted as absence-of-wrapping-marker
      rather than a literal cross-invocation diff, since each invocation mints its own unique
      scratch-directory paths by construction, independent of this phase's own edits)*

**Timing**: 3.5 hours

**Depends on**: none

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-local-solve.sh,test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-sweep.sh`
is the selector's exact output over this phase's declared path set and covers every caller of the
changed assembly and validation surfaces.

**Scope Hypothesis**: This phase assumes the per-batch unit mechanism works on the provisioned
Ubuntu 24.04 image; nothing in this repository has verified it live, and this plan does not
assert it. The capability probe is the confirmation, and the fallback path is a required
deliverable of this phase rather than a contingency to design later -- the implementer ships both
paths whether or not a live probe ever runs during implementation.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - limit-key validation, the
  provision-step probe, per-batch unit/process-group wrapping, the per-batch stop helper
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - assembly,
  refusal and fallback-shape assertions

**Verification**:

- The selected suite set named in the Tier Justification passes absolutely (green at `e3ff083dd`).
- A batch list with no limit keys produces a dry-run command string byte-identical to the one the
  same fixture produces at `e3ff083dd`, asserted by diffing the two captured strings.

---

### Phase 3: Per-batch measurement -- sampler wiring and cgroup peak capture [COMPLETED]

**Goal**: Each batch's wall time, peak memory and peak swap are measured on the remote and
brought home, with the measurement's attribution limits stated rather than implied.

**Tasks**:

- [x] Copy `lib/solver-offload-memwatch-lib.sh` to the remote alongside the existing guard-library
      copy (`solver-offload-run.sh:946-953` already establishes this exact pattern) and source it
      inside the assembled build command. *(completed: same dry-run/real if-else split as
      REMOTE_GUARD_LIB verbatim)*
- [x] Start one sampler per batch before the batch's unit and stop it after, writing
      `/root/offload-batch-<N>-mem.log` via `memwatch_sampler_snippet` at a 10-second cadence --
      the same cadence as both historical logs, so a live stream and a fixture are interchangeable
      inputs to the verdict. Pass the batch unit's own cgroup path so the two trailing columns are
      populated on the primary path. *(completed: triggered on the SAME per-batch condition as
      Phase 2's own containment -- see this phase's own header comment in solver-offload-run.sh
      for why an unlimited batch gets neither; verified end-to-end with a local execution, not
      only a dry-run text check, confirmed under "Verification" below)*
- [x] After each batch's `--wait` returns, and before any `systemctl reset-failed`, read
      `systemctl show <unit> --property=MemoryPeak --property=MemorySwapPeak --property=Result
      --property=ExecMainStatus` into `/root/offload-batch-<N>-measure.txt` together with the
      batch's own start and end epoch. Then `systemctl reset-failed <unit>` so repeated runs do
      not accumulate units. *(deviation: altered -- the read and the attribution-limits logic
      live in a new library function, `memwatch_measure_batch` (Phase 1's own
      solver-offload-memwatch-lib.sh, extended here rather than hand-rolled inline, per this
      task's own "Copy... and source it" instruction immediately above), which reads
      MemoryPeak/MemorySwapPeak/Result (never ExecMainStatus -- not needed once Result already
      distinguishes success from a timeout/OOM kill) and writes a NORMALIZED key=value file
      (source=, peak_mem_bytes=, peak_swap_bytes=, result=) rather than raw systemctl text, so
      Phase 4's reader has one format regardless of which containment path ran.
      `systemctl reset-failed` runs after the read, primary path only, exactly as specified)*
- [x] On the fallback path, derive the peak from the sampler stream's own minimum
      `MemAvailable`/`SwapFree` instead, and mark the measurement file with its source so a reader
      never mistakes a sampled figure for a kernel high-water mark. *(completed: the SAME
      memwatch_measure_batch also covers the primary path's own cgroup-properties-unreadable
      fallback, not only the containment-fallback path -- see its own header)*
- [x] Copy both per-batch files into `REMOTE_EVIDENCE_DIR` in the existing best-effort evidence
      block (`solver-offload-run.sh:1289`), beside `controls-regen.log` and `pins.log`, so they
      ride home in the same fetch and are preserved by `runstate_preserve_evidence`. *(completed:
      looped over LIMITED_BATCH_NUMS, empty and therefore a no-op when no batch declared a
      limit)*
- [x] Record the attribution limits in the measurement file's own header and in the code comment:
      `MemoryPeak` is a kernel-maintained high-water mark for the batch's cgroup **as a whole**,
      not per-process and not per-module, so it cannot say which module in a batch peaked; the
      sampler's figure is a 10-second-cadence sampled maximum that can miss a shorter spike; and
      machine-wide pressure from outside the batch's cgroup is not attributed to the batch.
      *(completed: in memwatch_measure_batch's own library header)*
- [x] Extend `scripts/tests/test-solver-offload-run-dryrun.sh` to assert the sampler start/stop and
      the `systemctl show` read appear once per batch in the assembled command, in that order, and
      that the measurement file names its own source on both paths. *(completed: cases (57)-(60),
      plus two new unit cases in test-solver-offload-memwatch.sh for memwatch_measure_batch
      itself; also fixed a pre-existing stub-tree gap this phase's own work exposed --
      test-solver-offload-run-dryrun.sh's stub-copy list never copied
      solver-offload-memwatch-lib.sh at all, which silently emptied the sampler/measure text in
      every dry-run case until added)*

**Timing**: 2.5 hours

**Depends on**: 1, 2

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-local-solve.sh,test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-sweep.sh`
is the selector's exact output over this phase's declared path set and covers every consumer of
the build-command assembly and the remote probe.

**Scope Hypothesis**: `MemoryPeak` and `MemorySwapPeak` are asserted here as readable systemd unit
properties on the provisioned image's systemd version; this is unverified live. The implementer
MUST confirm both properties are non-empty in the probe added in Phase 2 and fall back to the
sampler-derived figure, marked as such, when either is absent -- never record an empty property as
a zero peak.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - memwatch copy, per-batch
  sampler wiring, property read, evidence-directory collection
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-probe.sh` - collect the
  per-batch measurement and sample files into the evidence directory
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - sampler and
  measurement-read assembly assertions

**Verification**:

- The selected suite set named in the Tier Justification passes absolutely.
- A dry-run with a three-batch list produces exactly three sampler start/stop pairs and three
  measurement reads, asserted by count rather than by eye.

---

### Phase 4: Per-batch run record and its consuming-repository-readable form [COMPLETED]

**Goal**: Every batch's wall time, peak memory, peak swap and outcome land on the run record as
structured data the consuming repository can read into its cost table.

**Tasks**:

- [x] Add `runstate_record_batch_outcome <run_id> <batch> <modules> <wall_s> <peak_mem_bytes>
      <peak_swap_bytes> <outcome> <measurement_source>` to
      `lib/solver-offload-runstate-lib.sh`, following the existing `jq`-merge-plus-
      `_runstate_write_atomic` pattern that `runstate_record_root_package` and
      `runstate_record_ceiling_in_force` already use. It appends to a new `batches[]` array rather
      than overwriting: a batch re-run on a resume appends a second entry, visible as the retry it
      was, matching `runstate_mark`'s own `steps[]` reasoning. *(completed: also refuses an
      outcome outside the four-value vocabulary rather than recording it silently)*
- [x] Fix the `outcome` vocabulary to exactly four values and define each so the two kill classes
      cannot be conflated: `built` (the unit's `Result=success`); `failed` (`Result=exit-code`, a
      build error); `stopped_at_limit` (`Result=timeout`, or an OOM kill **with a declared limit in
      force on that batch**); `killed_by_kernel` (an OOM kill with **no** declared limit in force).
      The distinction rests on the declared limit and the batch's own unit, never on timing -- all
      five kills in the historical evidence share one session-scope `task_memcg`, which is exactly
      why timing-based attribution must not be used. *(completed: a new
      `runstate_classify_batch_result <declared_limit_in_force> <systemd_result>` classifier
      implements this exact table and is wired into the driver's own post-build loop, added
      below the originally-planned task list since the plan's own task bullets name the setter
      and the vocabulary but not the call site that actually classifies and invokes it -- see
      "Deviations" in this phase's own summary for the full account)*
- [x] Record `measurement_source` alongside the peaks (`cgroup-peak` or `sampler-min`) so a
      consumer can tell a kernel high-water mark from a sampled maximum without reading this
      plan. *(completed)*
- [x] Add a `batches <run_id>` subcommand to `solver-offload-ledger.sh` emitting one JSON object
      per batch in batch order -- `{batch, modules, wall_s, peak_mem_bytes, peak_swap_bytes,
      outcome, measurement_source}` -- deliberately JSON Lines rather than the padded columns
      `cmd_view` prints, because the consuming repository reads this into a cost table rather than
      a terminal. Leave `cmd_view`'s one-row-per-run rendering untouched. *(completed)*
- [x] Extend `scripts/tests/test-solver-offload-runstate.sh`: the setter appends rather than
      replaces; a second call for the same batch yields two entries; a missing `run.json` returns
      non-zero without writing; each of the four outcome values round-trips. *(completed: also
      covers runstate_classify_batch_result's own five branches and an invalid-outcome refusal)*
- [x] Extend `scripts/tests/test-solver-offload-ledger.sh`: `batches` emits valid JSON Lines in
      batch order; a run with no `batches[]` emits nothing and exits zero; `view` output is
      unchanged. *(completed)*
- [x] *(added, not in the plan's own task list)* Wire the driver's own post-build loop
      (`solver-offload-run.sh`, the "build" case, right after the evidence-collection block) to
      read each LIMITED batch's own measurement file back from the remote, classify its outcome
      via `runstate_classify_batch_result`, and call `runstate_record_batch_outcome` -- without
      this call site the setter and the ledger subcommand exist but nothing on the real driver
      path ever calls them, and Phase 6's own DONE-WHEN criteria (a batch's recorded outcome)
      would have nothing to assert against. `declared_limit_in_force` is always "1" for a batch
      this loop reaches, since LIMITED_BATCH_NUMS (Phase 2/3's own per-batch trigger) names
      exactly the batches that ever got a unit to classify at all.

**Timing**: 2.5 hours

**Depends on**: 3

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-offload-run-probe-lib.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-sweep.sh`
is the selector's exact output over this phase's declared path set and covers every reader of the
run record and the ledger.

**Files to modify**:

- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` -
  `runstate_record_batch_outcome` and the `batches[]` array
- `agent-system/extensions/solver/scripts/solver-offload-ledger.sh` - the `batches` subcommand
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - setter
  assertions
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-ledger.sh` - subcommand
  assertions

**Verification**:

- The selected suite set named in the Tier Justification passes absolutely.
- `solver-offload-ledger.sh batches <run_id>` output parses as JSON Lines under
  `jq -e` for every line, asserted in the suite.

---

### Phase 5: The in-run per-batch check at all five driver poll sites [COMPLETED]

**Goal**: A batch over its limit, or thrashing, is stopped from the driver side at every poll
site -- including the `--attach` resume loop, which today performs no in-run check of any kind --
and whatever already staged comes home.

**Tasks**:

- [x] Add `inrun_batch_limit_exceeded()` beside `inrun_ceiling_exceeded()` (`:437`). It fetches
      the current batch's sample log with one `_remote_exec cat` -- the same cheap per-poll
      pattern the sentinel checks already use -- feeds it to `memwatch_thrash_verdict`, and
      separately compares the batch's elapsed wall time against its declared `wall_limit_s`. It
      returns a distinct status per reason and prints a `[FAIL]` line naming the batch and the
      reason, mirroring `inrun_ceiling_exceeded`'s own posture. *(deviation: altered -- made
      SELF-SUFFICIENT rather than reading this process's own local LIMITED_BATCH_NUMS/
      LIMITED_BATCH_WALL_LIMIT arrays: it discovers the currently active batch and its declared
      wall_limit_s purely from the remote's own measurement files (active = `start_epoch=`
      present, `end_epoch=` absent; `wall_limit_s=` is now written to the measure file at batch
      start for exactly this reason). This is what lets the SAME function also work correctly
      from the `--attach` resume loop, which has none of this process's own local bookkeeping
      available to it at all)*
- [x] Call it at all five sites: `:1090` (dry-run synthetic), `:1169` (first dispatch poll),
      `:1207` (predicate poll), `:1243` (second dispatch poll), and `:638` (the `--attach` resume
      loop). The `--attach` loop additionally gains the existing `inrun_ceiling_exceeded` call it
      has never had, so an attached run is bounded the same way a fresh one has been since 871.
      This is the complete set: the script contains exactly four `while [ "$(date +%s)" -lt ...`
      poll loops plus the one dry-run synthetic branch, and no other site waits on the remote.
      *(completed: also had to widen the CEILING_IN_FORCE recovery block to include
      ATTACH_MODE=1 -- without that the new inrun_ceiling_exceeded call on the attach loop would
      be reachable but permanently inert, since CEILING_IN_FORCE would never be set for an
      attach otherwise. Confirmed by grep: exactly 5 call sites)*
- [x] On a fire, stop only that batch through Phase 2's per-batch stop helper, record its outcome
      through Phase 4's setter, and let the chain continue to the next batch. Never fall through to
      the whole-run `pkill` idiom, and never set `BUILD_REMOTE_FAILED` -- a stopped batch is a
      recorded outcome, not a failed run. *(completed: `batch_stop()` lost its earlier
      `containment_mode` parameter -- it now discovers the mode itself per call by asking the
      remote whether the unit was ever loaded, since the `--attach` loop has no local mode to
      pass either. Recording is DEFERRED to Phase 4's existing post-build loop via a new
      STOPPED_BATCH_NUMS list, which that loop now consults to force outcome=stopped_at_limit
      directly rather than re-classifying from the stopped unit's own ambiguous systemd Result
      -- this avoids a double-recorded entry for the same batch. The `--attach` site stops the
      batch but does not add it to STOPPED_BATCH_NUMS/record its outcome at all: that
      bookkeeping and the post-build loop are both "build"-case-local and an attach never
      reaches either, a known limitation stated in the code comment at that call site, matching
      this script's own existing documented `--attach` caveats)*
- [x] Salvage in every stop path, matching the established behaviour 870 and 871 set: fall through
      to stage/return/unstage exactly as `CEILING_EXCEEDED` already does, never the unconditional
      break `BUILD_REMOTE_FAILED` takes. Discarding staged output is not the default here.
      *(completed by construction: the batch-limit check never breaks any poll loop and never
      sets BUILD_REMOTE_FAILED/RUN_FAILED, so the existing salvage/fall-through logic is
      reached unchanged -- no new code was needed for this bullet specifically)*
- [x] Extend `scripts/tests/test-solver-offload-run-dryrun.sh`: the new check is reachable from
      each of the five sites; a fired wall limit and a fired thrashing verdict each record the
      correct outcome and leave the staging path reachable; the `--attach` path now evaluates both
      the ceiling and the batch check. *(deviation: altered -- "leaves the staging path
      reachable" and "records the correct outcome" through a LIVE fire are covered by cases
      (63)-(65) as a DIRECT unit test of inrun_batch_limit_exceeded()'s own extracted function
      body (stubbing only _remote_exec), not through the full dry-run dispatch: BUILD_CMD is
      only ever PRINTED under --dry-run for the ordinary single/predicate-split dispatch paths,
      never actually executed, so no real measurement file this function reads from (hardcoded
      under /root/, unwritable as a non-root test user) can ever exist that way. A true
      end-to-end fire-and-record-and-stage assertion needs the SAME seam-stubbing contingency
      Phase 6's own Scope Hypothesis already names for the synthetic memory-hog test, and is
      therefore verified there instead, not duplicated here. Cases (61)-(65) cover: five-site
      reachability by count (61), the --attach loop's working ceiling+batch calls (62), a fired
      wall-limit (63), a fired thrashing verdict replaying the ph9 fixture (64), and silence
      with no active batch (65))*

**Timing**: 2.5 hours

**Depends on**: 1, 3, 4

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-guard-local-solve.sh,test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh,test-solver-offload-sweep.sh`
is the selector's exact output over this phase's declared path set and covers every caller of the
poll loops and the salvage path.

**Scope Hypothesis**: The five-site count is verified at `e3ff083dd` by
`grep -n 'inrun_ceiling_exceeded' solver-offload-run.sh` (four call sites: 1090, 1169, 1207, 1243)
and `grep -n 'while \[ "$(date +%s)"' solver-offload-run.sh` (four loops: 638, 1158, 1197, 1232).
The implementer MUST re-run both greps at HEAD before wiring, since Phases 2 and 3 shift line
numbers, and MUST reconcile any site count other than five against those two greps rather than
against this plan's prose.

**Files to modify**:

- `agent-system/extensions/solver/scripts/solver-offload-run.sh` -
  `inrun_batch_limit_exceeded`, the five call sites, the per-batch stop-and-continue path, the
  `--attach` loop's new ceiling check
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - per-site
  reachability and salvage assertions

**Verification**:

- The selected suite set named in the Tier Justification passes absolutely.
- A grep for the new helper's name returns exactly five call sites, asserted in the suite rather
  than by inspection.

---

### Phase 6: Synthetic memory-hog end-to-end test and the known-allocation peak check [COMPLETED]

**Goal**: Discharge the two measurable DONE-WHEN criteria -- a batch stopped at its limit with
the next batch building, and a recorded peak matching a known allocation.

**Tasks**:

- [x] Add a dry-run case driving `solver-offload-run.sh --dry-run --batch-list <fixture>` with a
      two-batch list: batch 1 declares a small `memory_limit_bytes` and its module build command
      is replaced, through the existing local `_remote_exec` stand-in, by a synthetic hog that
      allocates past that limit; batch 2 declares no limit and builds normally. *(completed via
      the named CONTINGENCY: `systemd-run` cannot reach the system bus as a non-root test user
      here (confirmed live: "Connection timed out" against the real bus; `--user` mode works but
      production never passes `--user`), so the fallback (setsid+timeout) containment path is
      used instead -- real, executable shell needing no systemd at all. Added
      `tests/fixtures/offload/batch-list-memory-hog.jsonl` (registered in manifest.json) with
      batch 1 declaring `memory_limit_bytes` (unenforced on fallback, per case 53b) and batch 2
      unlimited; HogModule/FastModule fake `elan`/`lake` stand-ins live under a FAKE `$HOME` (an
      ordinary PATH prefix is silently defeated by BUILD_CMD's own unconditional `export
      PATH=$HOME/.elan/bin:$PATH`), and the hardcoded `/root/...` prefix is substituted for a
      scratch directory -- the full extent of the seam-stub, no production logic rewritten. The
      real poll loop (extracted inrun_batch_limit_exceeded/batch_stop verbatim) actually runs
      concurrently and fires via THRASHING (batch 1's own mem.log pre-seeded with Phase 1's own
      ph9 fixture before the real sampler starts appending) -- a wall_limit_s-based design was
      tried first and abandoned: it raced the real `timeout` wrapper built from the exact same
      elapsed-time threshold, with no way to make the poll loop win reliably)*
- [x] Assert batch 1's recorded outcome is `stopped_at_limit`, named by batch number and reason,
      and that batch 2's is `built` -- the chain continued. This is DONE-WHEN criterion 1.
      *(deviation: altered -- batch 2 declares NO limit, so per Phase 2/3's own shared per-batch
      trigger it is never sampled or measured at all and carries no recorded outcome on the run
      record BY DESIGN (confirmed directly: cases (58)/(60) earlier in this same file). "The
      chain continued" for batch 2 is evidenced by its own build actually running and staging
      outputs-2.jsonl, checked directly, rather than a run-record outcome this scope never
      produces for an unlimited batch. Batch 1's own stopped_at_limit IS asserted via a full
      recorded outcome, case (68a))*
- [x] Assert the recorded `peak_mem_bytes` for the hog batch matches its known allocation size in
      **bytes**, within one sampler cadence's tolerance, never an eyeballed GiB figure. This is
      DONE-WHEN criterion 2, and the byte basis is deliberate: the recovered draft's own
      `63.1 GiB` is `63128256 kB` divided by 1,000,000 rather than 1,048,576, and the correct
      binary figure for that same allocation is 60.20 GiB. *(deviation: altered -- tested as an
      EXACT pass-through (not "within tolerance") against a fake `systemctl` stand-in reporting a
      known, deliberately non-round figure (209715200 bytes = 200 MiB) for MemoryPeak, isolated
      from whether a real systemd unit is reachable in this test environment at all. This tests
      the mechanism DONE-WHEN criterion 2 actually depends on: memwatch_measure_batch's
      cgroup-peak branch relays systemd's own byte figure unchanged, never rounds or converts it.
      The full hog pipeline above runs on the fallback path (sampler-min measurement, inherently
      machine-wide and noisy under concurrent system load in this environment), so an exact
      byte-level assertion was not attempted against that path's own peak_mem_bytes)*
- [x] Assert the staged output from batch 2 is still reachable after batch 1 was stopped --
      salvage, not discard. *(completed, case 68c)*
- [x] Assert a kernel-OOM-shaped result with no declared limit records `killed_by_kernel`, and the
      same result with a declared limit records `stopped_at_limit`, so the two classes are pinned
      apart by the declared limit rather than by timing. *(completed, case 70 -- end to end
      through runstate_record_batch_outcome itself, re-asserted here independently of Phase 4's
      own unit tests of the bare classifier)*

**Timing**: 2 hours

**Depends on**: 2, 5

**Verification Tier**: interface

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-preflight-shape.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-sweep.sh`
is the selector's exact output over this phase's declared path set, which is test-only and adds no
production surface.

**Scope Hypothesis**: This phase asserts the whole composed path is exercisable under
`DRY_RUN=1`, on the grounds that `_remote_exec` is a local `bash -c` stand-in there. If the
per-batch unit wrapper proves un-stubbable locally -- `systemd-run` is not usable in the test
environment -- the implementer adds
`agent-system/extensions/solver/scripts/tests/fixtures/offload/batch-list-memory-hog.jsonl` as a
fixture and stubs the wrapper at the seam rather than skipping the assertion; that contingency
path is declared below.

**Files to modify**:

- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - the
  synthetic memory-hog case and the four assertions above
- `agent-system/extensions/solver/scripts/tests/fixtures/offload/batch-list-memory-hog.jsonl` -
  contingency: a two-batch fixture, added only if the wrapper proves un-stubbable inline; if
  added, it is registered in `manifest.json`'s `provides.scripts` in the same sub-step

**Verification**:

- The selected suite set named in the Tier Justification passes absolutely.
- Batch 1 records `stopped_at_limit` and batch 2 records `built` in the same dry-run.
- The recorded peak matches the hog's known allocation in bytes.

---

### Phase 7: Documentation and redeploy [COMPLETED]

**Goal**: `cloud-offload.md` states what a stopped batch means and what it does not, the
measurement's attribution limits, and the command-line-matching hazard; both repositories carry
the regenerated tree.

**Tasks**:

- [x] Extend `cloud-offload.md`'s "Remote Memory Profile" section (line 581) -- the section that
      already states the no-live-sampling gap in its own words, and the one a reader checks first
      -- rather than opening a new section. Replace the closing "This transport still adds no such
      limit" with the mechanism now present. *(completed)*
- [x] State what a stopped batch MEANS: this batch exceeded a limit the caller declared for it, or
      sustained simultaneous memory and swap exhaustion past the stated duration; it was stopped by
      its own unit; whatever earlier batches staged is still staged and still comes home; the chain
      continued. *(completed, under "What a stopped batch MEANS")*
- [x] State what it does NOT mean, explicitly: it is not a verdict that the module is unprovable or
      the repository is misconfigured; it is not evidence the limit was correct; it says nothing
      about which module inside the batch was responsible, because the peak is a cgroup-wide
      high-water mark; and a thrashing stop is not a swap-usage verdict -- three targets in the
      clean run each used 14.5-15.8 GiB of swap and finished, and the shipped verdict decides from
      sustained duration, never from the amount of swap in use. *(completed, under "What it does
      NOT mean" -- carried forward the figure as 12-16 GiB per this phase's own re-check of the
      research report's rounding, stated as a margin, not re-measured)*
- [x] State the measurement's limits plainly: `MemoryPeak` is kernel-maintained for the batch's
      cgroup as a whole, not per-process or per-module; the sampler's figure is a sampled maximum
      at a 10-second cadence and can miss a shorter spike; the CPU-low clause named in the original
      framing is recorded but not decided on, because neither historical run's logs can validate it
      (one hand-read `loadavg` sample in the thrashing run, none in the clean run). *(completed,
      under "The measurement's own limits, stated plainly")*
- [x] Record the standing caution near the sweep description: `pkill -f 'lake build'` matches the
      parent dispatch shell too, because an assembled multi-batch `BUILD_CMD` contains that
      substring once per batch. It remains correct for the sweep's own whole-run stop and must
      never be reused for a per-batch stop; per-batch stops go through the batch's own unit or
      process group. *(completed, under "The Standing Sweep"'s own new "Standing caution" callout)*
- [x] Review this note's two registration descriptions against the rewritten content and reach a
      stated conclusion on each: the solver extension's `README.md` row for
      `context/project/solver/domain/cloud-offload.md` (confirmed present at `README.md:75` at
      plan time), and the `summary` field for `project/solver/domain/cloud-offload.md` in
      `index-entries.json` (confirmed present at plan time). Record "no registration change
      required" only after reading both against the new text. *(completed: BOTH required a
      change, not "no change required" -- README.md's row named batch mode's own module
      partition but nothing about per-batch limits, containment, or measurement, so the row's
      content cell and its review-conclusion cell were both extended; index-entries.json's
      `summary` field was likewise extended. Neither addition uses record-versioning language in
      its OWN new text, per this task's own description -- the row's pre-existing "Reviewed
      against X... Amended to add Y" entries from earlier rounds were left as found, and the new
      sentence appended states the current conclusion directly rather than narrating a delta)*
- [x] Update that same `index-entries.json` entry's `line_count` field, which records `1298` at
      plan time and matches the file's current length exactly. This phase's own edits move it, so
      the correction belongs here rather than deferred to any later reconciliation. *(completed:
      updated to 1359, the file's own `wc -l` after every edit above)*
- [x] Redeploy: `bash agent-system/extensions/core/scripts/deploy-headless.sh` in this repository,
      then `bash agent-system/extensions/core/scripts/deploy-headless.sh /home/benjamin/Projects/Sapience/sapience-hackathon`
      for the consumer, which has the solver extension loaded. *(completed: the consumer's own
      deploy landed clean (`RESULT=landed_verify_clean`, 14/14 checks). This repository's own
      deploy landed but reports its fast-gate verification red
      (`RESULT=landed_verify_red`) on a SINGLE unrelated, pre-existing defect --
      `lint-hook-registration-paths.sh` flags `hooks/guard-local-solve.sh` registered under two
      PreToolUse matchers in `agent-system/extensions/solver/settings-hooks.json`, confirmed
      verbatim present at this task's own starting commit `e3ff083dd` (introduced by an earlier,
      unrelated commit) and untouched by any phase of this task. verify-touched.sh's own scoped
      discharge over this phase's three touched paths separately confirms the only two suite
      failures in that narrower run are ALSO pre-existing (one roster-marked EXPECTED, one the
      same hetzner/hcloud leak-lint case already recorded as pre-existing in Phase 2) -- neither
      newly introduced by this task's own edits)*

**Timing**: 2 hours

**Depends on**: 1, 2, 3, 4, 5, 6

**Verification Tier**: full

**Files to modify**:

- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - the extended
  "Remote Memory Profile" section and the sweep caution
- `agent-system/extensions/solver/README.md` - registration-row review target; edit only if the
  rewritten content makes the existing row wrong
- `agent-system/extensions/solver/index-entries.json` - registration `summary` review target, and
  the `line_count` field this phase's own edits move (recorded `1298` at plan time)
- `__WHOLE_TREE__` - this phase invokes whole-tree regeneration via `deploy-headless.sh`, twice

**Verification**:

- `bash .claude/scripts/verify-touched.sh` over this phase's declared real paths passes after the
  redeploy, when the deployed mirror finally reflects the source-store edits of every earlier
  phase.
- The deployed-vs-source drift gate is discharged here rather than in any earlier phase: every
  earlier phase edits the source store only, so a clean drift result is not available until this
  redeploy lands.
- The complete gate set is owed once per orchestration invocation and is deferred by name to the
  orchestration close. It is not run as this phase's own independent criterion:
  `verify-deploy.sh --skip-slow` returned DEFERRED at the starting commit because a
  `batch-gate-pending` marker exists for this orchestration, so an absolute in-phase claim over
  the full battery is not available to make.

---

## Testing & Validation

- [ ] The thrashing verdict fires on the ph9 fixture and not on the ph8 fixture, asserted against
      both copied logs (DONE-WHEN criterion 3).
- [ ] A synthetic memory hog in batch 1 is stopped at its limit and batch 2 builds (DONE-WHEN
      criterion 1).
- [ ] The recorded peak matches the hog's known allocation in bytes (DONE-WHEN criterion 2).
- [ ] `cloud-offload.md` states what a stopped batch means and what it does not (DONE-WHEN
      criterion 4).
- [ ] A batch list with no limit keys produces a dry-run command string byte-identical to the one
      the same fixture produces at `e3ff083dd`.
- [ ] Every malformed limit shape exits 2 before any resource is created.
- [ ] The new in-run check is reachable from exactly five driver sites, the `--attach` loop among
      them.
- [ ] A stopped batch salvages: staged output from completed batches remains reachable.
- [ ] `solver-offload-ledger.sh batches <run_id>` emits parseable JSON Lines.
- [ ] `test-manifest-scripts-sync.sh` passes with every new file registered.

## Artifacts & Outputs

- `scripts/lib/solver-offload-memwatch-lib.sh` - the sampler snippet emitter and the thrashing
  verdict
- `scripts/tests/test-solver-offload-memwatch.sh` plus two fixture memory logs
- Per-batch limit keys (`wall_limit_s`, `memory_limit_bytes`) in the batch-list contract
- Per-batch systemd-unit containment with a `setsid`/`timeout` fallback and a capability probe
- `runstate_record_batch_outcome` and the run record's `batches[]` array
- `solver-offload-ledger.sh batches <run_id>` JSON Lines output
- `inrun_batch_limit_exceeded` wired at five driver poll sites
- The extended "Remote Memory Profile" section and the sweep caution in `cloud-offload.md`
- A regenerated `.claude/` tree in this repository and in the consumer

## Rollback/Contingency

Every phase is additive behind an absent-by-default batch-list key: with no `wall_limit_s` or
`memory_limit_bytes` declared, the assembled remote command is required to be byte-identical to
`e3ff083dd`'s, and Phase 2's verification asserts exactly that. Reverting any single phase
therefore returns the transport to its prior behaviour without stranding a half-enforced limit.

If the per-batch unit mechanism fails its capability probe on the real image, the fallback path
Phase 2 ships (`setsid` + `timeout` + sampler-derived peaks) carries containment, the wall limit
and the measurement; only kernel-enforced memory capping is lost, and that loss is announced by an
explicit per-batch warning rather than silently absorbed. If the probe itself proves unwritable
without a rental, the fallback path is the shipped default and the primary path stays behind the
probe, unreached -- the plan does not require a rented machine to land.

Before the first risky phase, take a defensive checkpoint with
`bash .claude/scripts/git-snapshot.sh 872 --no-revert`.
