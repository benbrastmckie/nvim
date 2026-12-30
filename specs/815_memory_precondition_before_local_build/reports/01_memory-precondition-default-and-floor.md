# Research Report: Task #815

**Task**: 815 - Local build safety: make the memory refusal the default and reconcile the guard ratio model with a derived absolute floor
**Started**: 2026-12-29T21:46:00Z
**Completed**: 2026-12-29T22:40:00Z
**Effort**: medium
**Dependencies**: None (both earlier blockers, tasks 817 and the PART 2 scope, are archived)
**Sources/Inputs**:
- Codebase: `agent-system/extensions/core/scripts/lake-build-guard.sh` (full read, 1334 lines)
- Codebase: `agent-system/extensions/lean/scripts/lean-sorry-census.sh` (cross-check branch)
- Codebase: `agent-system/extensions/lean/context/project/lean4/operations/multi-instance-optimization.md`, `long-builds.md`
- Codebase: `agent-system/extensions/solver/scripts/solver-offload-run.sh`, `context/project/solver/domain/cloud-offload.md`, `domain/offload-authorization.md`
- `specs/state.json` (task 815's own record, `audit_verdict`, `file_scope_removed`)
- `specs/archive/901_consolidate_open_backlog_one_pass/drafts/pre-pass-survivors.json` (the original, richer proposal text this task was filed from)
- Live machine probe: `free -g`, `/proc/meminfo`
- `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` (existing test surface, 1600 lines)
**Artifacts**: This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- The guard's current behavior matches the dispatch's "WHAT THE GUARD DOES TODAY" claims exactly
  — every cited line number (70-72, 104-106, 151, 162-163, 260-261, 307, 314, 317-322, 981,
  991/990, 1215) was re-verified against the live file and is unchanged since task creation.
- **Decision 1 (deferral default)**: flip `build` mode to defer-by-default on memory pressure,
  with an explicit `--proceed-on-pressure` opt-out. The one bounding call site that must flip
  from "deliberately silent" to "explicit opt-out" is `lean-sorry-census.sh`'s cross-check
  branch (confirmed at its current `lake-build-guard.sh build -- build` invocation); the
  `multi-instance-optimization.md` prose at the PSI-preflight bullet and the "enforceable
  mechanism" bullet both need a one-line default-direction correction.
- **Decision 2 (ratio vs. absolute floor)**: the "20 GiB" / "peak + 10 GiB" figures are not this
  repository's own measurement — they were carried in from a *different* consuming repository's
  (`sapience-hackathon`) one-off control-sweep measurement (a 62 GiB machine, one control module
  with a recorded peak of 48.6 GiB). `lake-build-guard.sh` is this agent-system's **shared**
  script, deployed into multiple consuming repositories with different machines and workloads —
  hardcoding one external repo's measured figure as this shared script's own default would
  repeat exactly the mistake the guard's own "ratios and percentages only" commitment (line 314)
  exists to prevent, just in the opposite unit. The recommended reconciliation is to add the
  absolute floor as an **opt-in, caller-supplied parameter** (new env vars / flags), leaving the
  guard's own internal ratio defaults untouched, so each consuming repository derives and
  supplies its own absolute figures from its own measurements rather than the shared script
  asserting one borrowed number for everyone.
- No existing mechanism records a per-target memory "peak" for an ordinary local `lake build`.
  The only live `peak_mem_bytes` tracking in this codebase belongs to the solver extension's
  rented-hardware runstate (`solver-offload-run.sh`), which is a different, already-authorized
  transport, not reachable from `lake-build-guard.sh`. The "peak + 10 GiB" half of Decision 2 is
  therefore a parameter a caller MAY supply (if it has its own peak data) — the guard cannot
  derive it internally today.
- There is no "cloud-default policy" wired to `lake-build-guard.sh` anywhere in this codebase. A
  refusal (`--defer-on-pressure`, exit 76) simply stops the local build; the solver extension's
  rental transport is a separate, explicitly-authorized path (`guard-local-solve.sh` /
  `solve-targets.json`) scoped to SMT-heavy builds, never auto-invoked on a guard refusal.

## Context & Scope

Task 815 is PART 1 of a two-part proposal; PART 2 (the halted-dispatch-is-unreachable rule and
detached-descendant reaper) was split off and archived as task 817, and task 815's own
`file_scope` was correspondingly narrowed (see `specs/state.json`'s `file_scope_removed`) to
exactly three files: `lake-build-guard.sh`, and, conditionally on the default flipping,
`lean-sorry-census.sh` and `multi-instance-optimization.md`. The live scope is two settled
decisions (deferral default; ratio vs. absolute floor) plus three smaller confirmations
(refusal-vs-merit-failure distinguishability, refusal cost statement, and the already-answered
concurrency question). This research round investigated both decisions against the live guard
script, the two bounding call sites, and every available record of where the task's own
"20 GiB" / "peak + 10 GiB" figures came from.

## Findings

### Codebase Patterns

**The guard's current `build`-mode pressure policy** (`lake-build-guard.sh:976-993`,
`cmd_build()`): `check_memory_pressure` (PSI `some`/`full` avg10, `MemAvailable`/`MemTotal`
ratio, swap-used ratio) runs unconditionally before the lock is even attempted. On pressure,
`DEFER_ON_PRESSURE=false` is the compiled-in default (`:1215`), so the function falls to the
`else` branch and prints one `lake-build-guard: memory pressure detected; proceeding anyway
(pass --defer-on-pressure to defer instead)` line on stderr (`:990-991`) and continues straight
into the lock/build path. Only `--defer-on-pressure` (or
`LAKE_BUILD_GUARD_...`-style env var, which does not currently exist for this flag — it is
CLI-only) makes the function `exit 76` instead, before any lock is acquired and before any
result record is written (`write_inflight_record`/`finalize_record` are never called on this
path).

**The two bounding call sites, confirmed**:
1. `lean-sorry-census.sh:218-231` (cross-check branch): invokes
   `"$GUARD_BIN" build -- build 2>&1` with no `--defer-on-pressure`, and the surrounding comment
   states the reasoning verbatim: a deferred build would silently under-count a verification
   read-out rather than fail loudly, so this call site deliberately eats the one extra
   warn-and-proceed stderr line instead. Flipping the guard's own default to defer-by-default
   would silently change this call site's behavior (it would start deferring under pressure
   unless updated) — it must gain an explicit opt-out flag at the same time the default flips,
   to preserve its documented intent of always attempting a real build for the verification
   count.
2. `multi-instance-optimization.md` — two spots state the current opt-in contract to a human
   reader and would need a one-line correction if the default flips: the "PSI + swap preflight"
   bullet ("Under real memory pressure it either proceeds with a warning or, with
   `--defer-on-pressure`, refuses to start a new build until pressure subsides" — this sentence's
   order/framing implies warn-and-proceed is the default) and reason 3 under "Why there is no
   lean lifecycle hook" ("The guard's own PSI/swap preflight and `--defer-on-pressure` are
   directly invocable... with no lifecycle-hook plumbing required" — this still reads correctly
   after a default flip, since `--defer-on-pressure` would become the opt-OUT-FROM flag's mirror,
   but the preceding preflight bullet is the one that actually needs editing).

**No general local-build peak-memory recording exists.** A repo-wide search for
`peak_mem`/`memwatch`/"recorded peak" found exactly one live producer:
`agent-system/extensions/solver/scripts/solver-offload-run.sh` (`peak_mem_bytes`/
`peak_swap_bytes` per batch, written via `runstate_record_batch_outcome`), which is part of the
solver extension's rented-hardware offload transport — a different, already-authorized path for
SMT-heavy Lean targets, not something `lake-build-guard.sh` calls into or reads from. There is no
equivalent instrumentation for an ordinary local `lake build`.

**No "cloud-default policy" exists for general lake builds.** `grep`ing the whole codebase for
"cloud-default policy" / "cloud default policy" outside this task's own description/TODO.md
rendering returns nothing. The solver extension does have a real, authorized rental mechanism
(`domain/offload-authorization.md`, `hooks/guard-local-solve.sh`) with its own standing ceiling
and authorization ladder, but it is scoped to SMT solving specifically and is invoked by an
agent explicitly choosing that transport — never as an automatic consequence of
`lake-build-guard.sh` refusing a build.

**Provenance of "20 GiB" / "peak + 10 GiB"** (`specs/archive/901_.../drafts/pre-pass-survivors.json`,
the richer pre-consolidation text this task's description was condensed from): "The heaviest
control in that module had a recorded peak of 48.6 GiB against 62 GiB of local memory, so the
margin is thin by measurement rather than by caution. A batch of six left 17.8 GiB available
before the module was extended... earlyoom acts under 6.2 GiB." and "The consuming repository's
own plan now states a precondition -- read `MemAvailable` and free swap, refuse under 20 GiB,
and for a control whose recorded peak exceeds 20 GiB require peak plus 10 GiB -- and derives
those thresholds from the measurements above. That is one plan. The next plan, in this
repository or another, starts again from nothing." This confirms, in the proposal's own words,
that the 20 GiB / peak+10 rule is **one specific consuming repository's own plan**, derived from
**that repository's own** measured peak (48.6 GiB) and machine (62 GiB) — carried into this
agent-system task as the motivating example for "the guard belongs where local builds are
already funnelled," not as a universal constant this shared script should assert for every
consumer. (Coincidentally, this very development machine also reports 62 GiB total memory via
`free -g`/`/proc/meminfo` today, but that is this session's own machine, not a confirmed property
of every repository this guard is deployed into — `lake-build-guard.sh` is this agent-system's
shared source-store script, deployed via `.claude-extensions.json`'s `source_dir` mechanism to
potentially many consuming repositories on potentially different hardware.)

**The guard's own design principle already explains why a borrowed absolute number is the wrong
shape for an internal default**: line 314's comment — "never hardcoded byte/GB constants --
ratios and percentages only" — exists precisely so the guard's thresholds scale with whatever
machine it happens to run on. A single absolute GiB floor hardcoded as a *default* would
either be too strict on a small machine (refusing every build) or too permissive on a very large
one, exactly the problem ratios were adopted to avoid. But the *reason* the task's own
derivation is absolute (not a percentage of MemTotal) is also sound on its own terms: the
quantity being bounded — "does enough RAM remain for one Lean elaboration job to finish without
driving the machine into swap" — is a property of the **workload** (how much RAM one `lean`
process needs), not of the **machine's total installed capacity**. A ratio of MemTotal answers a
different question (general system-wide stress, which legitimately scales with machine size,
exactly what the existing `MEM_AVAILABLE_RATIO_THRESHOLD`/`SWAP_USED_RATIO_THRESHOLD`/PSI checks
already measure well). The two are complementary signals, not substitutes for one another: the
existing ratio checks say "the whole system is under stress"; the new floor says "this specific
job's own uncontested memory headroom is below what that job class needs regardless of the
machine's size."

### External Resources

No external (web) research was needed — every open question resolved against this codebase's
own code, prose, and task-archive history, which is authoritative here.

### Generated/Derived Companion Surfaces

None identified. `lake-build-guard.sh` has no generated/derived companion file; its test suite
(`tests/test-lake-build-guard.sh`) is hand-authored, not generated, and would be extended by hand
during implementation, not regenerated.

## Recommendations

1. **Flip the default, add an explicit opt-out.** Change `DEFER_ON_PRESSURE` to default `true` in
   `build` mode, and add an opt-out flag (e.g. `--proceed-on-pressure`, mirroring the existing
   flag-naming convention) that restores today's warn-and-proceed behavior. This directly answers
   Decision 1 and is a small, local change (`cmd_build`'s preflight branch plus the `main()`
   argument-parsing block and `print_help`).
2. **Update the one bounding call site to opt out explicitly.** Add `--proceed-on-pressure` (or
   equivalent) to `lean-sorry-census.sh`'s `"$GUARD_BIN" build -- build` invocation, with a
   one-line comment update explaining that this call site intentionally always attempts a real
   build for its verification read-out, now as an explicit opt-out rather than an implicit
   no-op. No behavior changes at this call site; only the flag needed to preserve it changes.
3. **Update `multi-instance-optimization.md`'s PSI-preflight bullet** to state the new default
   (defer-by-default, with the opt-out flag named) rather than describing warn-and-proceed as the
   default. Leave reason 3 under "Why there is no lean lifecycle hook" as-is; it already reads
   correctly regardless of which flag is the default vs. the opt-out.
4. **Resolve Decision 2 by adding an opt-in, caller-supplied absolute floor, not a hardcoded
   default.** Add two new parameters to `lake-build-guard.sh`'s `preflight`/`build` modes:
   - An absolute `MemAvailable` floor (e.g. `--min-available-gib N` /
     `LAKE_BUILD_GUARD_MIN_AVAILABLE_GIB`), compared directly against `/proc/meminfo`'s
     `MemAvailable` in GiB, independent of and in addition to the existing ratio check (pressure
     is detected if EITHER signal fires — this is an additive OR, not a replacement).
   - An optional caller-supplied "target peak" (e.g. `--target-peak-gib N` /
     `LAKE_BUILD_GUARD_TARGET_PEAK_GIB`): when set and the value exceeds the floor above, the
     effective floor becomes `peak + 10` (the "+10 GiB" buffer constant itself should also be a
     named, overridable default — e.g. `LAKE_BUILD_GUARD_PEAK_BUFFER_GIB`, default 10 — rather
     than inlined, so a future consumer with a different measured buffer need not patch the
     script).
   Leave both unset by default (no behavior change for a caller that does not opt in), which is
   itself the correct default: the guard has no basis today for asserting any specific absolute
   figure for an arbitrary consuming repository's arbitrary workload. A specific consumer (this
   nvim repo's own `lean4` extension work, or `sapience-hackathon`'s own wrapper) supplies its own
   measured figure via the new flags/env vars; `lake-build-guard.sh` itself stays
   workload-agnostic, exactly matching the spirit (not merely the letter) of line 314's
   commitment — the commitment is against the guard *asserting* an unexamined round number as its
   own default, not against a unit of measure. Amend line 314's comment to read something like
   "internal defaults are ratios/percentages only; an absolute floor, when one is needed, is
   supplied by the caller from that caller's own measured workload, never invented here" so a
   future reader sees the carve-out is deliberate, not an erosion.
5. **Make the refusal distinguishable from a build failure in the record — already true, confirm
   and document it.** `--defer-on-pressure` (or its renamed opt-out counterpart) exits 76 BEFORE
   any lock is acquired and before any result record (`build-guard.result`) is written at all —
   a caller later reading `result` mode on that same invocation's target sees either no record
   (exit 23, if none exists yet) or a prior unrelated record, never a "state=complete,
   exit_status=76" entry, because `76` is the guard's own `build`-mode exit code, read by the
   caller's own un-piped `"$?"`, and is structurally incapable of colliding with `result` mode's
   own exit-code band (0/20/21/22/23/24/77) for a build failure on its merits. No code change is
   needed for this point; the implementation plan should simply record this confirmation (e.g. a
   one-line addition to the header's EXIT CODES section cross-referencing `result` mode's
   disjoint band) rather than treating it as still open.
6. **State the refusal's cost plainly: it stops, it does not rent.** Record, at the point the
   default-flip lands (header comment and/or `multi-instance-optimization.md`), that a refusal
   under this guard today always means "the local build did not start"; there is no cloud-default
   routing for general local builds. If a future task wants a refusal to trigger the solver
   extension's rental transport for Lean targets specifically, that is new, separate scope (a new
   integration point between `lake-build-guard.sh`'s exit-76 path and
   `solver-offload-preflight.sh`/`solver-offload-run.sh`'s own authorization ladder) — out of this
   task's edit targets and not attempted here.
7. **Timing verification is cheap and should be a real implement-phase check, not asserted.**
   The new absolute-floor comparison is pure arithmetic against values `check_memory_pressure`
   already reads from `/proc/meminfo` — no new file reads, no new subprocess calls. The
   before/after invocation-to-build-start timing check the task's "DONE WHEN" asks for should
   show no measurable regression; confirm this with a handful of timed `preflight`/`build`
   invocations above and below both the ratio and the new absolute thresholds during
   implementation, rather than assuming it from the arithmetic alone.
8. **Concurrency stays answered; no new work.** The guard's own header (lines 70-72) already
   records, confirmed still accurate, that Lake 5.0.0 exposes no `-j`/`--jobs` and that Lean's own
   thread flag is not forwarded by Lake. Nothing in this research changes that; it is listed here
   only to confirm the "do not re-open it" instruction was honored.

## Decisions

- **Deferral default flips to `true` in `build` mode**, with an explicit opt-out flag at both the
  guard and the one bounding call site (`lean-sorry-census.sh`). The `multi-instance-optimization.md`
  PSI-preflight bullet is corrected to match.
- **The absolute floor is implemented as an opt-in, caller-supplied parameter pair** (a GiB floor
  plus an overridable peak-buffer constant), never as a new hardcoded internal default — this is
  the reconciliation between the task's absolute-floor derivation and the guard's ratios-only
  commitment on internal defaults. The commitment's own comment is amended at the site to record
  this as a deliberate, bounded carve-out rather than leaving the two in silent tension.
- **No cloud-default routing is built or assumed.** A refusal stops the local build; routing to
  rented hardware remains the solver extension's own separate, already-authorized mechanism,
  unconnected to this guard.
- **The exit-76-vs-result-mode distinguishability requirement is already met**; the plan should
  record/document this rather than add new mechanism.

## Risks & Mitigations

- **Cross-task file contention on `lake-build-guard.sh`.** `specs/state.json`'s own
  `audit_verdict.verdicts_detail` for task 815 records two other tasks with an `overlaps-open`
  verdict against this same file: task 670 (`two_root_contract_dispatch_and_commit_scripts`) and
  task 533 (`lake_build_guard_stale_replay_env_lean_file`). Neither appears in the live
  `active_projects` array read during this research round (their current status could not be
  confirmed from `state.json` alone), so the implement phase should re-check both task numbers'
  current status immediately before editing, per the territory-contract discipline already
  described in this task's own dispatch history, rather than assume the overlap is stale.
- **Borrowing the "20 GiB" figure as a default would quietly misfire on a different machine or
  workload.** Mitigated by Recommendation 4 (opt-in, caller-supplied, never a hardcoded default).
- **The peak-buffer rule ("peak + 10 GiB") has no data source today.** Mitigated by making it an
  optional caller-supplied input; the guard does not need to invent peak-tracking infrastructure
  to satisfy this task's edit-target list, which names only `lake-build-guard.sh` and the two
  conditional lean files.
- **A default flip changes behavior for any OTHER, undiscovered caller of `build` mode beyond the
  one bounding call site named in the task.** A repo-wide grep for other `lake-build-guard.sh
  build` invocations should be re-run at plan/implement time to confirm `lean-sorry-census.sh` is
  genuinely the only caller needing an opt-out update; this research round found no other
  caller, but a plan-phase re-check costs little and closes this residual risk cheaply.

## Context Extension Recommendations

- **Topic**: shared source-store scripts receiving a workload-specific absolute constant from a
  task description.
- **Gap**: no existing standard states "a shared, cross-repository script must never adopt one
  consuming repository's own measured constant as its own internal default" as a general rule —
  this research round had to re-derive it from first principles and from this task's own
  provenance trail.
- **Recommendation**: consider adding a short subsection to
  `context/standards/source-store-deploy-boundary-narrative.md` (or a new standard) naming this
  pattern explicitly, since `lake-build-guard.sh` is unlikely to be the last shared script to
  receive a task description carrying one consumer's own measured figure as if it were a
  universal constant.

## Appendix

- Search queries used: `grep -rln "cloud-default policy"`, `grep -rln "peak_mem\|memwatch"`,
  `grep -rn "20 GiB\|20GB\|20 GB"`, `jq -r '.active_projects[] | select(.project_number==...)'`,
  `grep -n "GiB\|GB\b"` over the lean4 operations docs.
- References: `agent-system/extensions/core/scripts/lake-build-guard.sh`,
  `agent-system/extensions/lean/scripts/lean-sorry-census.sh`,
  `agent-system/extensions/lean/context/project/lean4/operations/multi-instance-optimization.md`,
  `agent-system/extensions/lean/context/project/lean4/operations/long-builds.md`,
  `agent-system/extensions/solver/scripts/solver-offload-run.sh`,
  `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`,
  `agent-system/extensions/solver/context/project/solver/domain/offload-authorization.md`,
  `specs/archive/901_consolidate_open_backlog_one_pass/drafts/pre-pass-survivors.json`,
  `specs/state.json` (task 815's own record).
