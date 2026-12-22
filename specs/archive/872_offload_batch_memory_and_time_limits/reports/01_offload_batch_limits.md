# Research Report: Task #872

**Task**: 872 - Stop a batch that cannot finish: memory, swap and time limits
**Started**: 2026-12-17T03:48:51Z
**Completed**: 2026-12-17T04:04:53Z
**Effort**: large (new transport-level mechanism touching the remote build dispatch, the
batch-list schema, the run record, and the standing sweep)
**Dependencies**: None blocking; downstream task 883 (replay-gate-follows-batch-list) is itself
blocked on 872
**Sources/Inputs**:
- Codebase: `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
  `solver-offload-sweep.sh`, `lib/solver-offload-runstate-lib.sh`, `lib/solver-offload-ledger.sh`,
  `lib/solver-offload-remote-lib.sh`, `context/project/solver/domain/cloud-offload.md`,
  `context/project/solver/domain/offload-policy.json`
- Evidence: `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/{remote,recovered}/` and that repository's `docs/costs.md`
**Artifacts**:
- This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The offload transport has **no mechanism today that samples memory, swap, or CPU while a
  remote build runs** — `cloud-offload.md`'s own "Remote Memory Profile" section says this in so
  many words. The `mem.log`/`dmesg.txt` evidence this task was pointed at was captured by a
  hand-run, ad hoc SSH polling loop set up during the live incident, not by anything in
  `solver-offload-run.sh`. Any per-batch peak-memory/peak-swap recording this task adds has to
  build that sampling from nothing; I am not asserting which mechanism the plan should pick (see
  Decisions and Risks below), but cgroup v2 accounting via `systemd-run --scope` is the strongest
  candidate the codebase's own facts point toward, unverified live.
- A `--batch-list` run dispatches **all batches as one chained remote process** (one
  `nohup bash -c '<batch1 ; batch2 ; ... >'`), polled by exactly three driver-side loops plus a
  synthetic dry-run check — all four already share one `inrun_ceiling_exceeded()` call. A
  **fifth** poll site, the `--attach` resume path (`solver-offload-run.sh` lines ~635-650), calls
  none of them today and would need the same treatment.
- The existing pattern-based kill in `solver-offload-sweep.sh` (`pkill -TERM -f 'lake build'`)
  matches the *parent* driver shell too, because the assembled `BUILD_CMD` text it dispatches
  literally contains the substring `lake build` once per batch — this is almost certainly the
  "kill by name pattern... took down the whole chain" incident the task description names, and
  it is why a per-batch stop needs its own process group or cgroup rather than a name match.
- Measured evidence **does not settle in favor of removing swap** — it settles against it. Three
  targets in the clean run (`t28-ph8-1797346976`) used 14.5-15.8 GiB of swap each and finished in
  20-28 minutes; the thrashing run's fourth batch sustained near-total memory+swap exhaustion
  continuously for over an hour (up to 4210s/7630s runs of consecutive low-memory/low-swap
  samples) across a ~6-hour death. The discriminator in the measured logs is **sustained
  duration of exhaustion**, not the amount of swap used.
- The recovered draft's own peak-memory figure ("63.1 GiB anon-rss") appears to mix decimal GB
  with binary GiB against the kernel's own log; the kernel's `anon-rss:63128256kB` is 60.2 GiB
  (binary), matching the consuming repository's own `docs/costs.md` figure exactly. This matters
  directly for this task's own DONE-WHEN criterion about recorded peaks matching a known
  allocation.
- No per-batch outcome is persisted anywhere today: a batch's failed-module text is read from
  the remote and printed to stderr only, never written into the run record. `solver-offload-ledger.sh view` renders one row per *run*, never per batch.

## Context & Scope

The task asks for four capabilities layered onto the existing `--batch-list` mechanism in
`solver-offload-run.sh` (added across the two preceding tasks in this batch, 870 and 871):

1. An optional per-batch wall-time and memory limit in the batch list, stopping only the batch
   that exceeds it and letting the chain continue.
2. A thrashing test (memory exhausted + swap heavy + CPU low, sustained) derived from two
   specific historical runs' own memory logs, tuned to catch the run that thrashed for six hours
   and to leave alone the seven targets that finished.
3. Per-batch process-group/cgroup isolation so a kill targets one batch, not the whole chain.
4. A durable, consuming-repository-readable record of each batch's wall time, peak memory, peak
   swap, and how it ended.

Explicitly out of scope: how the consuming repository partitions batches or sizes models (i.e.
the `total_weight` constant in its own `offload-batch-list.jsonl` generator), and the SF-1
pinning/`state_constraint` defect behind the `InstanceSettlement`/`InstanceAll` OOM kills (the
recovered draft already carves this out as "Not in scope here", and this task's own framing
agrees — it is a controls-module sizing problem, not an offload-infrastructure one).

I re-read every script named in the team's briefing at current HEAD rather than from the
draft's description, per the dispatch's own instruction, and the three predecessor tasks'
(870/871) changes are reflected in every finding below (bounded destroy retry, `host_ip`/
`build_dispatched_at`/`root_package`/`ceiling_usd_in_force` record fields, the BARE/STAGED
per-batch staging split, the `--attach`/deadline-salvage behavior, the `--offload-ceiling`
in-run check, the candidate-record exclusion, and the standing sweep/timer).

## Findings

### Codebase Patterns

**One remote process per run, not per batch.** In `solver-offload-run.sh`'s `build` step
(~lines 955-1050), every line of a `--batch-list` file is read into one assembled shell-command
string (`BATCH_BUILD_SEGMENT`, or the `_1`/`_2` split halves when `--first-batch-predicate` is
also given) and dispatched as a **single** `setsid nohup bash -c '...'` background process on the
remote (line ~1150). Each batch's own piece inside that string is
`lake build -o outputs-${BATCH_COUNT}.jsonl ... || echo "batch ${BATCH_COUNT}: ..." >> ${REMOTE_FAILED_MODULES_FILE}`
followed (per batch, since 870) by an incremental merge-into-`outputs.jsonl` + `lake cache stage`
+ guard-marker piece. The driver-side poll loops never see a batch boundary directly — the only
batch-scoped artifact visible mid-run is `offload-failed-modules.log`, appended to only on
*failure*, and only readable by polling the remote over SSH.

**Four call sites already share one in-run check; a fifth does not.** `inrun_ceiling_exceeded()`
(solver-offload-run.sh:437-456, added in task 871) is called from exactly four places: the
dry-run synthetic path (line 1090) and the three real poll loops — first dispatch (line 1169),
predicate poll (line 1207), second dispatch (line 1243) — each inside a `while [ "$(date +%s)"
-lt "$deadline" ]; do ... sleep 15; done` loop. Any new per-batch limit check has to be added at
the same four sites to have the same reach the ceiling check already has. A **fifth** poll loop,
the `--attach` resume path (`ATTACH_DEADLINE`/`ATTACH_SENTINEL` loop, lines ~635-650), calls
`inrun_ceiling_exceeded` **zero** times today — it was not covered by task 871 either, and a
per-batch limit (or the ceiling check itself) would need to be added there too for an attached
run to be bounded the same way a fresh one is.

**The pattern-kill hazard is real and already in the codebase.** `solver-offload-sweep.sh:269`
runs `_remote_exec "$host_ip" "pkill -TERM -f 'lake build' || true"` when a run's own ceiling is
exceeded — deliberately killing the *whole* build there, which is correct for that case (the run
itself is over budget). `pkill -f` matches against a process's full command line. The dispatched
parent process's own command line is literally `bash -c '<BUILD_CMD>'`, and `BUILD_CMD` contains
the substring `lake build` once per batch (it is assembled by concatenating each batch's own
`lake build -o outputs-N.jsonl ...` piece). So `pkill -f 'lake build'` matches not only whichever
`lake build` subprocess is currently running, but the **parent shell orchestrating every batch**,
because the parent's own argv contains that substring too. This is the mechanism, not merely an
analogy, behind the task description's "A kill by name pattern has already taken down the whole
chain once, because the parent shell's command line held the pattern." A per-batch stop that must
leave the chain running for the *next* batch cannot reuse this `pkill -f` idiom as-is; it needs a
kill scoped to the one batch's own process group or cgroup, confirming WORK item (3) is a
precondition for a working (1), not an independent nice-to-have.

**No continuous remote sampling exists.** `cloud-offload.md`'s own "Remote Memory Profile" section
states plainly: "this transport does not currently sample memory WHILE the remote build runs,
only once, afterward, as part of the build step's unconditional evidence capture," and names
exactly what would be needed — "periodic `free`/`/proc/meminfo` sampling across the remote
build's own duration, which this transport would need to add" — before any job or module limit
could be justified by measurement. The only continuous memory/swap trace that exists anywhere in
this codebase's history is the `/root/mem.log` file referenced by the two evidence runs' own
`poll.sh` scripts (`$SSH 'cat /root/mem.log' > ...`) — a file that `solver-offload-run.sh` never
writes. It was started by hand against the live incident, outside the transport, and is gone
with the destroyed machine; nothing in this repository re-creates it. The one CPU/load reading
in the evidence (`/proc/loadavg` ≈ 3.17 on a 16-vCPU shape) is likewise a single point-in-time
read taken by hand near the end of the thrashing run, not a trace, and the clean run's evidence
(`phase8-run-evidence/`) carries no CPU/load data of any kind, continuous or otherwise.

**No per-batch outcome is recorded durably.** `FAILED_MODULES_TEXT` (solver-offload-run.sh:1305)
is read from the remote's `offload-failed-modules.log` and only ever printed to stderr
(line 1342); it is never passed to any `runstate_record_*` call. `lib/solver-offload-runstate-lib.sh`
has one additive-merge pattern (`runstate_record_host_ip`, `_root_package`,
`_ceiling_in_force`, `_predicate_refusal`, each a small `jq` merge into `run.json` via
`_runstate_write_atomic`) but no per-batch array field exists yet.
`scripts/solver-offload-ledger.sh view` renders exactly one row per run (its own header: "a
one-row-per-run view"); there is no per-batch row-rendering anywhere in the ledger today.

**The batch-list schema has room for optional fields without breaking today's validation.**
`--batch-list`'s line-by-line `jq -e` check (solver-offload-run.sh:288-294) only asserts that
`.batch` is a number and `.modules` is a non-empty array of alphanumeric-and-dot strings; it does
not reject unrecognized extra keys. An optional `wall_limit_s`/`memory_limit_bytes` (or similar)
key on a batch object would pass today's validation silently, which means it is backward
compatible to add — but the validation itself will need its own explicit check added for the new
keys (type/range, refuse-before-any-resource-exists), matching the existing refusal-first
philosophy the rest of that block already enforces; it must not be added as a field nobody
checks.

**The warm image is Ubuntu 24.04** (`lib/solver-offload-provider-hetzner.sh:154`,
`--image "ubuntu-24.04"`), which ships a kernel well past the versions that added cgroup v2's
`memory.peak`/`memory.swap.current` accounting files and carries systemd by default, making
`systemd-run --scope -p MemoryMax=... -p RuntimeMaxSec=...` a plausible, well-established
mechanism for per-batch memory+wall-time enforcement *and* isolation (satisfying WORK items 1
and 3 together), with `memory.peak`/`cpu.stat` on the same scope's cgroup as a candidate
continuous-measurement source (satisfying WORK item 4's peak-memory/peak-swap need without a
hand-rolled polling loop). **This has not been verified live against the actual provisioned
image in this research pass** — doing so would mean renting a machine, which this research did
not do. The plan should treat it as the leading candidate to validate cheaply (e.g. a read-only
`cat /sys/fs/cgroup/cgroup.controllers` and a short-lived `systemd-run --scope` probe during an
otherwise-necessary provision step), with the existing poll-loop-based `/proc/meminfo` sampling
as the documented fallback if it is unavailable.

**Dry-run already stands in for the remote.** `lib/solver-offload-remote-lib.sh`'s `_remote_exec`
runs `bash -c "$*"` locally under `DRY_RUN=1`. This is why this task's own DONE-WHEN criterion
("a test with a synthetic memory hog shows the batch stopped at its limit and the next batch
built") looks achievable entirely locally, following the existing test suite's own convention
(every `test-solver-offload-*.sh` file drives `solver-offload-run.sh --dry-run`), without
renting a real machine for the test itself.

**The two runs' memory logs do discriminate thrashing from heavy-but-progressing swap use, using
memory and swap alone.** I computed, from the raw `mem.log` samples (10-second cadence,
columns are `epoch`, `MemAvailable` KB, free-swap KB):

| Run / window | Longest unbroken run with `MemAvailable < 1 GiB` | Longest unbroken run with free-swap `< 20 GiB` (swap used `> ~12 GiB`) | Outcome |
|---|---|---|---|
| ph8, builds 4-6 (`ReachThreePhases`/`Counter`/`Reach`, ~98 min sampled) | 150 s | 90 s | all three finished, 1210-2933 s each |
| ph9, batch 4 (`live-guarded`, ~6h02m) | 4210 s (≈70 min) | 7630 s (≈127 min) | all three concurrent checks eventually OOM-killed |

The clean run's heavy-swap builds oscillate — memory and swap recover repeatedly as the build
progresses through phases — while the thrashing run's fourth batch sits pinned near exhaustion
continuously for well over an hour at a stretch. A threshold built on *sustained* low-available-
memory and low-free-swap (tens of minutes, not seconds) separates these two historical cases
cleanly using only the memory/swap columns that exist in both logs. The task description's own
third clause, "CPU low," cannot be checked against this same pair of logs: ph9 has exactly one
hand-read `/proc/loadavg` sample for the whole run, and ph8 has none at all. A CPU-low clause is
reasonable future corroboration (and falls out for free once a batch has its own cgroup, via
`cpu.stat`), but it is not something this research can validate against the two cited runs'
*existing* logs, and the plan should say so rather than imply it was checked.

**Peaks, and a unit-conversion discrepancy worth fixing before it propagates.** The kernel's own
`dmesg` entries give the two single-process OOM kills exactly:
`anon-rss:63128256kB` and `anon-rss:63101320kB`, both of which are **60.2 GiB** (dividing by
1,048,576, the binary KiB-per-GiB figure) — matching the consuming repository's own
`docs/costs.md` ("killed by the kernel after 1229 s: one process at 60.2 GiB resident" /
"killed the same way after 1209 s, at the same 60.2 GiB"). The recovered draft's own
`offload-observations.md` (D12) instead reports "63.1 GiB anon-rss," which is the same raw KB
figure divided by 1,000,000 (decimal GB) rather than 1,048,576 (binary GiB) — a unit mixup, not
a second measurement. This changes D12's own "~30% over the 48.6 GiB prediction" to closer to
~24% using the correct, kernel-verified figure (60.2 / 48.6 ≈ 1.24). This task's own DONE-WHEN
criterion ("the recorded peaks match a known allocation") is exactly the kind of check that would
catch this class of error if a synthetic test asserts an exact GiB/byte figure against a known
allocation size rather than an eyeballed log read — worth calling out explicitly so whichever
mechanism is built reports bytes (or consistently-based GiB) rather than re-deriving this mixup.

### External Resources

No external web research was needed or performed; every mechanism discussed above (cgroup v2
accounting files, `systemd-run --scope` resource limiting, `pkill -f` command-line matching
semantics) is drawn from general, well-established Linux/systemd behavior already assumed
elsewhere in this codebase (e.g. the existing `setsid nohup` dispatch pattern, the existing
`pkill -f` use in `solver-offload-sweep.sh`), not from a new source consulted for this task.

### Generated/Derived Companion Surfaces

None identified. This task's anticipated edits are confined to the solver extension's own
source-store scripts/libraries, its batch-list schema, its run record, and its own
`cloud-offload.md` documentation — no generator/companion-surface coupling applies.

## Recommendations

- Treat WORK items (1) and (3) as one piece of plan work, not two: a per-batch wall-time/memory
  limit cannot be enforced *and* stopped without taking down the chain unless the batch already
  runs in its own process group or cgroup. Evaluate `systemd-run --scope -p MemoryMax=<bytes>
  -p RuntimeMaxSec=<seconds>` per batch first (it gives enforcement, isolation, and a continuous
  accounting source in one mechanism), with a cheap, no-rental-cost capability probe before
  committing to it, and a documented `/proc/meminfo`-polling fallback if the probe fails.
- Build the thrashing test (WORK item 2) on sustained duration of low-available-memory AND
  low-free-swap as the core, measurable-today signal (the table above gives concrete historical
  numbers to tune a threshold against: must exceed ph8's 150s/90s ceilings by a solid margin,
  must trigger well before ph9's multi-hour death). Treat a CPU-low clause as a secondary,
  corroborating signal to add once per-batch cgroup accounting exists (`cpu.stat`), and say
  explicitly in the plan that the historical logs cannot validate the CPU-low clause on their
  own, rather than silently dropping it or silently asserting it was checked.
- Extend `inrun_ceiling_exceeded`'s four call sites (the three real poll loops plus the dry-run
  synthetic branch) with the new per-batch check, and additionally add it (or at least the
  existing ceiling check, which is itself currently missing there) to the `--attach` resume
  poll loop at solver-offload-run.sh lines ~635-650 — an attached run is unbounded today in a way
  a fresh run no longer is since task 871.
- Record a new additive, per-batch array field on the run record (mirroring the existing
  `runstate_record_*` jq-merge pattern), carrying at minimum `{batch, modules, wall_s,
  peak_mem_bytes, peak_swap_bytes, outcome}` with `outcome` drawn from the four states the task
  names (`built`, `failed`, `stopped_at_limit`, `killed_by_kernel`). Distinguishing
  `killed_by_kernel` from `stopped_at_limit` reliably needs a per-batch-scoped signal (a cgroup
  path a kernel OOM-kill's `task_memcg` field would name, once batches run in their own scope) —
  today's dmesg entries are attributed only to the whole SSH session's cgroup
  (`task_memcg=/user.slice/.../session-N.scope`), which only happened to be unambiguous in the
  evidence because batches ran strictly sequentially; do not assume that holds once anything
  is concurrent.
- Add the new batch-list fields as optional keys validated explicitly (type/range, hard refusal
  before any resource is created) rather than merely tolerated by the existing permissive `jq`
  shape check.
- Update `cloud-offload.md`'s "Remote Memory Profile" section (the section that already states
  the no-sampling gap this task closes) with the new sampling mechanism and the stopped-batch
  semantics this task's own DONE-WHEN criterion requires, rather than creating a new section —
  it is already the section a future reader would check first.
- Record the `pkill -f` substring-matching hazard against an assembled multi-batch `BUILD_CMD` as
  a standing caution in `cloud-offload.md` near the sweep description, independent of whether the
  plan fixes it immediately for the sweep's own whole-run-stop use — a future caller reusing that
  idiom per-batch would reintroduce exactly this incident.

## Decisions

- **Swap stays.** The measured evidence from both cited runs supports the task description's own
  framing, not the recovered draft's D10 sketch: three of the clean run's targets needed 14.5-15.8
  GiB of swap each to finish successfully in under 30 minutes; removing swap would have turned
  those into kernel OOM kills. The thrashing/non-thrashing distinction in the data is sustained
  duration of exhaustion, not presence of swap use — any limit or test this task adds must decide
  from progress (duration), not from swap being in use at all.
- **The SF-1 pinning/`state_constraint` defect stays out of scope**, exactly as the recovered
  draft already carved it out ("Not in scope here") and as this task's own OUT OF SCOPE line
  confirms (how the consuming repository sizes or pins its own modules is not this task's
  concern) — the per-batch limit and thrashing test are infrastructure safeguards against *any*
  oversized module, not a fix for this specific module's sizing.
- **No peak-memory/peak-swap measurement mechanism is asserted as already working.** I did not
  find, and am not inventing, an existing way this transport measures a live peak on the remote
  today; every figure in the evidence above (mem.log, dmesg, the single loadavg read) came from
  an ad hoc investigation script outside the transport. The plan must pick and build a real
  mechanism; this report's "Recommendations" names the strongest candidate and the honest
  fallback rather than presenting either as settled.

## Risks & Mitigations

- **Risk**: copying the existing `pkill -TERM -f 'lake build'` idiom for a per-batch stop would
  recreate the whole-chain-kill incident, because the parent dispatch's own command line contains
  the same substring. **Mitigation**: route every per-batch kill through a dedicated process
  group or cgroup captured at that batch's own dispatch time (see Recommendations); never match
  by name against a command line that itself contains every batch's text.
- **Risk**: committing to `systemd-run --scope`/cgroup v2 accounting without checking it against
  the actual provisioned image could silently fail (e.g. no delegated cgroup controller, a
  restricted `PrivateUsers`/`DynamicUser` interaction) partway through implementation.
  **Mitigation**: a cheap, no-additional-cost capability probe during the provision step (which
  already creates a real machine for the run at hand), with the `/proc/meminfo`-polling fallback
  documented and ready rather than discovered under time pressure.
- **Risk**: a thrashing-test threshold tuned only to the two cited runs risks overfitting to one
  incident. **Mitigation**: the sustained-duration margins found here are wide (150s/90s vs.
  4210s/7630s — roughly 28-85x), leaving generous room to set a threshold that is unlikely to be
  right at the boundary for either historical case; the plan should still state the threshold's
  own margin explicitly rather than picking a number adjacent to either extreme.
- **Risk**: adding optional batch-list fields without updating the existing `jq` validation would
  let a malformed limit pass silently (parsed as present but never type/range-checked), then fail
  confusingly later, inside an already-running remote build, or never enforce at all.
  **Mitigation**: extend the existing refusal-first validation block explicitly for the new keys,
  matching its own documented "ANY failure here is a hard refusal... before any resource is ever
  created" contract.
- **Risk**: distinguishing `stopped_at_limit` from `killed_by_kernel` in the per-batch outcome
  record needs a per-batch-attributable signal that does not exist until batches have their own
  cgroup. **Mitigation**: treat WORK item (3)'s isolation as a prerequisite for a reliable WORK
  item (4) outcome field, not merely for the kill-scoping half of item (1); do not ship an
  outcome classifier that infers "which batch" from timing alone once anything can run
  concurrently.

## Context Extension Recommendations

- **Topic**: remote resource-limit enforcement mechanisms for the offload transport.
- **Gap**: `cloud-offload.md` documents the ceiling/cost model and the no-continuous-sampling gap
  in detail, but carries no guidance yet on cgroup/systemd-scope-based per-process resource
  containment as a pattern for this transport specifically (as distinct from the general
  Lean/Mathlib-facing `resource-limits.md`, which is about solver-internal `rlimit`/`tlimit`, a
  different layer entirely, and should not be confused with this one).
- **Recommendation**: once the plan settles on a mechanism, document it in `cloud-offload.md`'s
  "Remote Memory Profile" section (not a new file) alongside the stopped-batch semantics the
  DONE-WHEN criterion requires — this keeps the one section a future reader already checks for
  "does this transport watch memory" as the single source, rather than splitting it across a new
  pattern file.

## Appendix

### Search queries / commands used

- `grep -n "mem.log\|/proc/meminfo\|SwapFree\|MemAvailable\|nohup\|while true" solver-offload-run.sh`
- `grep -n "inrun_ceiling_exceeded" solver-offload-run.sh` (confirmed exactly 4 call sites, plus
  the fifth, uncovered `--attach` poll loop found by reading lines 600-655 directly)
- `grep -n "pkill\|command line held\|kill by name" agent-system/extensions/solver/` (found the
  sweep.sh `pkill -f 'lake build'` site)
- `awk` sustained-run-length computations against both runs' raw `mem.log` files (10-second
  cadence), windowed against the wall-clock boundaries `docs/costs.md` records for each build/
  batch, reported in the table under Findings above.
- Read in full: `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
  `solver-offload-sweep.sh` (ceiling-exceeded branch), `lib/solver-offload-runstate-lib.sh`,
  `lib/solver-offload-remote-lib.sh`, `context/project/solver/domain/cloud-offload.md`'s "Remote
  Memory Profile" and "Lifetime and Disposal-Owner Specification" sections,
  `context/project/solver/domain/offload-policy.json`,
  `context/project/solver/patterns/resource-limits.md` (confirmed not applicable — solver-internal
  `rlimit`/`tlimit`, a different layer).
- Read in full, per the dispatch's own instruction: the evidence repository's
  `phase9-run-evidence/recovered/offload-observations.md` and `solver-offload-resilience-draft.md`,
  `phase9-run-evidence/remote/dmesg.txt` and `mem.log`, `phase8-run-evidence/remote-mem.log`, and
  the consuming repository's `docs/costs.md` sections covering both `t28-ph8-1797346976` and
  `t28-ph9-1797356625`.

### References

- `agent-system/extensions/solver/scripts/solver-offload-run.sh`
- `agent-system/extensions/solver/scripts/solver-offload-sweep.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-ledger.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- `agent-system/extensions/solver/context/project/solver/domain/offload-policy.json`
- `/home/benjamin/Projects/Sapience/sapience-hackathon/docs/costs.md`
- `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/`
- `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase8-run-evidence/`
