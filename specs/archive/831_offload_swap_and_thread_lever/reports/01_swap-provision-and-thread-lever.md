# Research Report: Task #831

**Task**: 831 - Offload transport: provision swap and land the LEAN_NUM_THREADS lever
**Started**: 2026-12-12T19:28:00Z
**Completed**: 2026-12-12T19:55:00Z
**Effort**: medium
**Dependencies**: None
**Sources/Inputs**: Codebase (agent-system/extensions/solver/scripts/*, context/project/solver/domain/cloud-offload.md), prior task records (specs/826, specs/827, specs/archive/097), offload-policy.json, offload-pricing.json
**Artifacts**: - specs/831_offload_swap_and_thread_lever/reports/01_swap-provision-and-thread-lever.md
**Standards**: report-format.md, subagent-return.md

## Executive Summary

- Edit target confirmed: `agent-system/extensions/solver/scripts/solver-offload-run.sh` (994
  lines) is the source-store file to change; the deployed `.claude/scripts/` mirror must never be
  hand-edited. `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` is
  the matching domain doc.
- No existing swap/mkswap/fallocate/swapon reference exists anywhere under
  `agent-system/extensions/solver/`, confirming the dispatch's own grep claim. The correct,
  single site to add idempotent swap provisioning is the `provision` step's real-mode branch
  (after `provider_wait_ready` confirms SSH, before the step loop reaches `sync`/`build`),
  guarded so it never executes under `--dry-run` (which routes `_remote_exec` to a *local*
  `bash -c` — unconditionally wiring swap creation through that seam would run real `fallocate`/
  `mkswap`/`swapon` commands on the local development machine).
- No `--lean-num-threads` flag or `LEAN_NUM_THREADS` export exists in `solver-offload-run.sh`
  today. The natural insertion point is beside the existing `LAKE_ARTIFACT_CACHE`/
  `LAKE_RESTORE_ARTIFACTS` exports at both `BUILD_CMD` construction sites (single-target and
  per-batch), following the same `export ... &&`-at-the-head-of-the-shell pattern already used
  there (never a `VAR=cmd` prefix, which would not reach the later `lake cache stage` call).
- **Important caveat surfaced, not previously flagged at this sharpness**: the dispatch
  description's claim that "LEAN_NUM_THREADS on the lake process sets Lake's build-job
  concurrency exactly (2->2, 4->4, 16->16) against a fixed default of 8" is not this repository's
  own measurement. It traces to an external document (`sapience-hackathon/docs/offload.md`),
  carried into this repository's own records twice already (`specs/826` Finding 10,
  `specs/827`), **both times explicitly flagged `[CARRIED-UNVERIFIED]`** — neither prior report
  re-ran the claim here. This repository separately holds its own **internally-verified
  falsification** of the structurally similar claim (`specs/archive/097`): a controlled A/B
  against a different, narrow-fan-out Lean project found LEAN_NUM_THREADS changed a single
  `lean` process's own internal elaboration thread-pool size (confirmed: thread count did
  change) but did **not** change Lake's own concurrent-job count (stayed at 1 in both arms,
  with an explicit caveat that a narrow dependency fan-out may not have given Lake an
  opportunity to show more). The two findings are not strictly contradictory (different
  projects, different fan-out widths, and both agree on the *intra-process thread-pool*
  mechanism), but the dispatch's phrasing drops the carried-unverified flag and presents a
  specific numeric claim (`2->2, 4->4, 16->16`, "fixed default of 8") as settled. See
  Recommendations and Risks below for how to land the passthrough without re-asserting a
  figure this repository has not itself re-measured.
- `cloud-offload.md` (924 lines) currently has no memory-profile section and no mention of
  `--batch-list`/`--emit-batches` either — the latter gap was already flagged in `specs/827`'s
  own Context Extension Recommendations and is still open; it is adjacent enough to this task's
  own item 4 (document the memory profile) that the same edit pass can close both.

## Context & Scope

Scoped by the dispatch to `agent-system/extensions/solver/scripts/solver-offload-run.sh` and
`agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` (source store;
redeploy via `deploy-headless.sh` after editing). Four concrete deliverables: (1) swap
provisioning on every provisioned machine before any build starts; (2) a recorded decision on
whether swap presence becomes an asserted precondition; (3) a `LEAN_NUM_THREADS` passthrough;
(4) an honest memory-profile statement in `cloud-offload.md`. Verification is
`scripts/tests/test-solver-offload-run-dryrun.sh` (no live API call; `--dry-run` on the real
transport bills one hour and must not be used for verification).

## Findings

### Codebase Patterns

**The nine-step transport and its dry-run seam.** `solver-offload-run.sh` runs
`preflight -> provision -> sync -> build -> stage -> return -> unstage -> verify -> destroy`,
each step marked via `runstate_mark` so a re-invocation with the same `--run-id` resumes at the
first incomplete step (`solver-offload-run.sh:293-360`). `--dry-run` changes *only* the
remote-operation seam — `_remote_exec`/`_remote_copy_to`/`_remote_copy_from`
(`solver-offload-run.sh:183-216`) — routing every "remote" command through a local `bash -c` (or
`cp -a`/`rsync` for transfer) instead of real `ssh`/`scp`/`rsync`. `provider_create`/
`provider_wait_ready` and the rest of the fourteen-function provider contract are still called
for real (against a stub under test), so an injected adapter failure stays observable under
`--dry-run`. This is the load-bearing constraint for where swap provisioning can safely live: any
command placed inside the real-mode-only branch of a step is never exercised under `--dry-run`
and the existing convention for install/bootstrap commands (the `jq`/`python3`
existence-and-install calls in the `sync` step, `solver-offload-run.sh:468-481`) is to put them
*only* in the `else` (real) branch of an explicit `if [ "$DRY_RUN" -eq 1 ]; then ... else ... fi`,
never behind `_remote_exec` unconditionally — exactly the shape swap provisioning must follow,
since `fallocate`/`mkswap`/`swapon` run on the *caller's own machine* under dry-run if routed
through `_remote_exec` without that guard.

**The provision step is the one step every invocation runs through, regardless of warm or
cold boot.** `solver-offload-run.sh:381-443`: it resolves `SERVER_ID`/`HOST_IP` whether booting
from a fingerprint-matching snapshot, a `--force-cold` cold image, or (on resume) recovering an
already-known server. It already captures one load-bearing signal here — `MemAvailable` from
`/proc/meminfo`, read once at provision time (`solver-offload-run.sh:393-399`,
`runstate_record_load`) — "a single snapshot explaining memory pressure at run start, never a
continuous trace." Swap provisioning belongs immediately after `HOST_IP` is confirmed reachable
(after the `provider_wait_ready` call at line 437), inside the real-mode branch only, because:
(a) it is the one place common to every boot path (warm snapshot, cold image, `--force-cold`),
satisfying the dispatch's "every provisioned shape inherits it" requirement without duplicating
the logic into `solver-offload-snapshot.sh --create`'s separate bootstrap; (b) a fingerprint-
matching snapshot taken *before* this feature lands has no swapfile already on its disk image,
so baking swap creation only into the snapshot's own cold-build bootstrap
(`solver-offload-snapshot.sh:217-222`) would silently skip every machine booted from an
already-existing stale snapshot; (c) it runs "after boot and before BUILD_CMD issues" exactly as
the dispatch requires, since `build` is the next step after `provision`/`sync`.

**`solver-offload-snapshot.sh`'s own cold-build bootstrap (`solver-offload-snapshot.sh:217-222`)**
is the *other* place a fresh base image is touched (`apt-get install build-essential curl git
ca-certificates unzip jq` + the elan installer), paid once per snapshot. It is not the right
*sole* site for swap (see (b) above), but it is a reasonable *additional* site to also create
swap in, since every snapshot this script creates becomes the disk image every future warm-boot
clones — doing it there too makes the warm path cheap (swapfile pre-allocated on disk,
`swapon` reactivated by `provision`'s idempotent check rather than a fresh `fallocate`). This is
optional hardening, not required to satisfy the dispatch's "before any build starts" bar, since
`provision`'s own idempotent check-then-create already guarantees swap exists on every path.

**`--force-cold`'s cold image has no elan** (`solver-offload-run.sh:415-421`, explicit comment:
"A cold image has no elan... the build step's BUILD_CMD... will fail unless bootstrapped out of
band"). Swap creation has no such dependency — `fallocate`/`mkswap`/`swapon` are base-OS
operations, independent of the Lean toolchain — so it is unaffected by this existing limitation
and should run unconditionally on every boot path, warm or cold.

**`BUILD_CMD` construction, two sites, same export pattern.** Both the single-target path
(`solver-offload-run.sh:576`) and the per-batch path (`solver-offload-run.sh:574`) build one
shell command string beginning `export PATH=... && export LAKE_ARTIFACT_CACHE=true && export
LAKE_RESTORE_ARTIFACTS=true && cd ${REMOTE_REPO_DIR} && ...`. The file's own comment at
`solver-offload-run.sh:491-497` explains *why* these are `export`-at-the-head rather than a
`VAR=value cmd` prefix: a prefix form scopes the assignment to the one command it precedes
(`lake build`), so the later `lake cache stage` in the same chain would never see it.
`LEAN_NUM_THREADS`, if adopted, must follow the identical `export`-at-the-head shape for the same
reason — though unlike `LAKE_ARTIFACT_CACHE`, it only needs to be visible to the `lake build`
invocation(s), not to `lake cache stage`, so correctness does not strictly require it, but
consistency with the existing idiom (one block of exports at the head) is the simpler, less
error-prone shape and avoids a second construction pattern in the same string.

**Existing CLI-flag/env-var-fallback precedent to copy.** `--build-deadline-seconds N` /
`SOLVER_OFFLOAD_BUILD_DEADLINE_SECONDS` (`solver-offload-run.sh:67-70, 96, 110, 122-128`) is the
closest precedent for a new `--lean-num-threads N` flag: positive-integer validation at parse
time (reject non-digit or zero, mirroring lines 122-128), a matching
`SOLVER_OFFLOAD_LEAN_NUM_THREADS` env-var default, and a `[WARN]`-style advisory (mirroring the
existing `--batch-list`-at-bare-default warning, `solver-offload-run.sh:584-586`) is optional but
not required.

**The `--batch-list` refusal contract is the closest precedent for strict input validation**
(`solver-offload-run.sh:129-168`): absent is unchanged default behavior; present means every line
must validate or the whole invocation refuses before any resource is created, never a silent
fallback. A `--lean-num-threads` value should refuse (exit 2, before any resource is created) on
a non-positive-integer value, the same posture `--build-deadline-seconds` already takes.

**The policy-file precedent** (`lib/solver-offload-policy-lib.sh`,
`context/project/solver/domain/offload-policy.json`) shows the established pattern for a
durable, git-tracked default that a per-invocation flag can override — `default_shape`,
`ceiling_usd`, `campaign_ceiling_usd`. A `swap_gib` (or similarly named) policy field is one
option for making the 32 GiB figure configurable without a code change, consistent with this
precedent, though the dispatch's own scope item 1 only requires the figure be *recorded with its
derivation*, not necessarily made policy-configurable — a hardcoded constant with a comment
citing the measurement satisfies the letter of the requirement; a policy field is a nice-to-have.

**ccx43's own numbers**: `offload-pricing.json` confirms `vcpu: 16`, `memory_gb: 64`,
`hourly_usd: 0.4431` for `ccx43`/`hel1` (matching the dispatch's "64 GB / 61 GiB usable").
No disk-size figure is tracked anywhere in this repository's own files (`offload-pricing.json`
carries no disk field, and no other domain doc states Hetzner's ccx43 local-NVMe size) — the
dispatch's own claim that "a ccx43 carries local NVMe, so the space is already paid for" is
asserted, not cross-checked against a tracked figure here. The implementation should confirm
live (`hcloud server-type describe ccx43` or the provider adapter's own `provider_server_types`
output) that the requested 32 GiB swapfile fits comfortably against the instance's actual local
disk before relying on it, since nothing in this codebase currently records that number.

### External Resources

None consulted — this is a pure codebase/prior-task-record research task with no external
documentation dependency (swap creation via `fallocate`/`mkswap`/`swapon` and the
`LEAN_NUM_THREADS` environment variable are both already-known mechanisms within this codebase's
own prior research; no new web research was needed).

### Generated/Derived Companion Surfaces

None identified. `solver-offload-run.sh` and `cloud-offload.md` are both hand-authored source
files; neither is generated by a script this task's edits would make stale, and neither renders
from the other.

## Recommendations

1. **Swap provisioning site**: inside `solver-offload-run.sh`'s `provision` step, immediately
   after the existing `HOST_IP="$(provider_wait_ready "$SERVER_ID" 300)"` success check
   (`solver-offload-run.sh:437-441`), add a real-mode-only (`[ "$DRY_RUN" -eq 1 ]` skips it
   entirely — never routed through `_remote_exec` unconditionally) idempotent block via
   `_remote_exec "$HOST_IP" "..."`: check for existing active swap (`swapon --show --noheadings`
   or `grep -q '^/' /proc/swaps`) and skip if already present; otherwise
   `fallocate -l 32G /root/offload-swapfile && chmod 600 /root/offload-swapfile && mkswap
   /root/offload-swapfile && swapon /root/offload-swapfile` (fall back to `dd` if `fallocate`
   is unsupported on the filesystem, mirroring the kind of defensive fallback this script already
   uses for other possibly-missing tools). Treat a failure here as a `[FAIL]`/`RUN_FAILED=1`
   (see Recommendation 2), not a `[WARN]`.
2. **Decision on item 2 (preflight assertion vs. unconditional provisioning)**: provision
   unconditionally (idempotent create-if-absent, as above) and **assert immediately afterward**
   that swap is active (re-check `/proc/swaps` or `swapon --show`), failing the `provision` step
   outright if the assertion does not hold, rather than adding a separate up-front
   `solver-offload-preflight.sh` check. Rationale: `solver-offload-preflight.sh`'s own checks all
   run *before* any machine exists (it probes provider/shape/SSH-key/account state, never a
   specific booted instance — `scripts/solver-offload-preflight.sh:16-23`), so it structurally
   cannot assert anything about *this run's* machine's swap state; the only point in the
   transport where a real instance exists to assert against is inside `provision` itself, which
   is exactly where creation already needs to happen. This also keeps the fix self-contained to
   one step rather than spreading it across two scripts, and fails fast (at `provision`, long
   before the 600+ second build the dispatch's own incident describes) rather than failing only
   at the OOM-kill the dispatch is closing. Record this decision, with this rationale, in
   `cloud-offload.md`'s new memory-profile section (Recommendation 4).
3. **`LEAN_NUM_THREADS` passthrough — mechanical plumbing only, not a re-assertion of the
   contested concurrency claim.** Add `--lean-num-threads N` (optional; absent means "do not
   export the variable at all," preserving today's behavior exactly, the same "absent is
   unchanged" posture `--batch-list` and `--build-deadline-seconds` both use) with
   `SOLVER_OFFLOAD_LEAN_NUM_THREADS` as the env-var fallback. Validate as a positive integer at
   parse time (refuse, exit 2, before any resource is created — mirror
   `solver-offload-run.sh:122-128`'s exact shape). When set, add `export LEAN_NUM_THREADS=${N}`
   to the head of both `BUILD_CMD` construction sites (`solver-offload-run.sh:574` and `:576`),
   alongside the existing `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` exports. Document it in
   `cloud-offload.md` as **"an intra-process elaboration thread-pool-size lever with a direct
   effect on one `lean` process's peak memory"** — a framing every source cited in this report
   agrees on — rather than repeating the dispatch's own "sets Lake's build-job concurrency
   exactly (2->2, 4->4, 16->16)" framing, which is the specific, numbered claim that carries the
   unresolved-provenance caveat below. Cite the carried-unverified status plainly rather than
   silently dropping it a third time.
4. **`cloud-offload.md` memory-profile section**: add a new section (after "The Warm Image" reads
   naturally) stating plainly: a provisioned machine ships with **no swap by default** —
   `Swap: 0B` is this transport's own measured baseline on a fresh `ccx43` — while a local
   development machine commonly runs with swap enabled and may be substantially overcommitted
   (`Committed_AS` exceeding `CommitLimit`), so a module that completes locally by paging can
   OOM-kill on a rented machine at the *same* nominal RAM figure. State that this transport now
   provisions N GiB of swap (the figure actually landed, with its derivation: module demand
   measured to exceed the ccx43's 61 GiB usable RAM) on local NVMe before any build, and record
   the item-2 decision (provision-and-assert, not preflight-only) with its rationale. While
   making this edit, also close the pre-existing, still-open gap `specs/827` already flagged:
   `cloud-offload.md` does not yet document the `--batch-list` contract at all (confirmed absent
   in the 924-line file read for this report) — a short paragraph under "The Run Script" naming
   the flag, its JSON-Lines shape, and its refusal contract would close that gap in the same
   edit pass, since both are about sizing a build against a provisioned machine's real memory
   profile.

## Decisions

- **Swap-provisioning site**: `provision` step of `solver-offload-run.sh`, real-mode-only,
  immediately after `HOST_IP` is confirmed reachable — not `solver-offload-snapshot.sh`'s
  bootstrap (which would miss every pre-existing snapshot) and not a new preflight check (which
  runs before any machine exists). See Recommendation 1.
- **Item 2 (assert vs. provision-unconditionally)**: provision unconditionally, idempotently,
  and assert immediately after creation inside the same step — rather than adding a
  `solver-offload-preflight.sh` precondition. See Recommendation 2 for the full rationale.
- **`LEAN_NUM_THREADS` documentation framing**: land the passthrough as mechanical plumbing and
  document it by the mechanism every available source agrees on (intra-process thread-pool
  size / peak-memory lever), not by the external, twice-carried-unverified "(2->2, 4->4, 16->16)
  against a fixed default of 8" job-scheduler-concurrency figure. See the Risks entry below for
  the full citation trail.

## Risks & Mitigations

- **Risk: the dispatch's own stated justification for `LEAN_NUM_THREADS` ("Measurement elsewhere
  established that LEAN_NUM_THREADS on the lake process sets Lake's build-job concurrency exactly
  (2->2, 4->4, 16->16) against a fixed default of 8") is not an independent measurement by this
  repository.** It traces to `sapience-hackathon/docs/offload.md` (an external, different
  repository), surfaced into this repository's own records at `specs/826_offload_replay_
  artifact_pinning/reports/01_offload-replay-artifact-pinning.md` Finding 10 and the Decision
  Table row 5 — **both explicitly marked `[CARRIED-UNVERIFIED]`**, meaning neither report re-ran
  the claim here — and discussed again (still as an external, cited claim) in
  `specs/827_offload_run_refuse_and_bound/reports/01_offload-run-refuse-and-bound.md`. This
  repository separately holds `specs/archive/097_lake_build_concurrency_memory_guard/reports/
  01_lake-build-guard-research.md`, an internally-run, controlled A/B against a real Lean project
  that **falsified** the structurally similar claim ("LEAN_NUM_THREADS governs Lake's build
  job/concurrency count") on that project: maximum concurrent descendant `lean` processes stayed
  at exactly 1 under both `LEAN_NUM_THREADS=1` and `LEAN_NUM_THREADS=8`, while a single `lean`
  process's own internal thread count *did* respond to the value — leading that report to
  conclude the variable is "an intra-process elaboration thread-pool size, not a job-count
  lever," with `agent-system/extensions/core/scripts/lake-build-guard.sh` itself now carrying
  that conclusion as a recorded "dead end" it deliberately never implements
  (`lake-build-guard.sh:73-78`). The archived report's own caveat (a narrow/chained dependency
  fan-out may not have given Lake the opportunity to show real concurrency) means the two
  findings are not strictly incompatible — but the dispatch's phrasing, if copied verbatim into
  `cloud-offload.md` or a commit message, would re-assert a specific external figure as this
  repository's own settled fact for the third time running, without ever having re-run it here.
  **Mitigation**: land the passthrough (Recommendation 3) without repeating the "(2->2, 4->4,
  16->16)"/"job-scheduler concurrency" framing; document the variable by the mechanism every
  source (including the dispatch's own corroborating item (c), which already concedes
  LEAN_NUM_THREADS does not explain the measured OOM) agrees on instead. If a future task wants
  to settle the job-scheduler-concurrency question definitively, `specs/archive/097`'s own
  conclusion already states the remedy: a fresh, recorded experiment on a wide-fan-out module
  graph, not a citation carried a third time.
- **Risk: swap creation routed through `_remote_exec` without the dry-run guard would run real
  `fallocate`/`mkswap`/`swapon` on the local development machine**, since `_remote_exec` under
  `--dry-run` executes its argument via a local `bash -c` rather than SSH
  (`solver-offload-run.sh:185-192`). Mitigation: Recommendation 1 places the whole swap block
  inside an explicit `if [ "$DRY_RUN" -eq 1 ]; then <skip or print-only> else _remote_exec ...
  fi`, mirroring the existing pattern the `sync` step already uses for its own install
  commands (`solver-offload-run.sh:458-483`) — never calling `_remote_exec` for this purpose
  unconditionally.
- **Risk: a fingerprint-matching snapshot created before this feature lands has no swapfile
  pre-allocated on its disk image.** Siting swap creation only in
  `solver-offload-snapshot.sh`'s cold-build bootstrap (as opposed to `provision`) would silently
  skip every machine booted from such a stale, already-existing snapshot — exactly the shape
  that produced the original incident (a provisioned machine with no swap). Mitigation:
  Recommendation 1's site (inside `provision`, on every boot path) does not depend on the
  snapshot's own disk contents; it creates the swapfile fresh each time, guarded by its own
  idempotency check so a future snapshot that *does* already carry one pays almost nothing extra.
- **Risk: a 32 GiB swapfile may not fit the ccx43's actual local-NVMe disk headroom**, which no
  file in this repository currently records (see Codebase Patterns above — `offload-pricing.json`
  carries no disk-size field). Mitigation: confirm the instance's actual disk size live
  (`provider_server_types`/`hcloud server-type describe ccx43`) before or during implementation,
  rather than trusting the dispatch's "space is already paid for" claim as a tracked fact.

## Context Extension Recommendations

- **Topic**: cloud-offload memory-sizing contracts.
- **Gap**: `cloud-offload.md` documents the fingerprint, the run script's nine steps, the cost
  model, and the cross-machine-freshness mechanism in exhaustive detail, but says nothing about
  the provisioned machine's own memory/swap profile, and still does not mention the `--batch-list`
  flag at all (a gap `specs/827` already flagged and that remains open going into this task).
- **Recommendation**: Recommendation 4 above closes both gaps in one edit pass; a future reader
  consulting `cloud-offload.md` alone (without this task's or `specs/827`'s own artifacts) should
  be able to learn both how to bound a whole-target build's module set (`--batch-list`) and how
  the transport now accounts for the gap between a swap-backed local machine and a swapless
  rented one.

## Appendix

- Searches/greps used: `find`/`grep` across `agent-system/extensions/solver/` for
  `swap|swapon|swapfile|mkswap|fallocate|dd if=`, `LEAN_NUM_THREADS` (repo-wide), `2->2|4->4|16->16`
  across `specs/` (located the three carrying reports: `specs/826`, `specs/827`,
  `specs/archive/097`).
- Files read in full or substantially: `agent-system/extensions/solver/scripts/
  solver-offload-run.sh` (994 lines), `agent-system/extensions/solver/scripts/
  solver-offload-snapshot.sh` (first 260 of 289 lines), `agent-system/extensions/solver/scripts/
  solver-offload-preflight.sh` (first 120 of 242 lines), `agent-system/extensions/solver/context/
  project/solver/domain/cloud-offload.md` (924 lines, full), `agent-system/extensions/solver/
  context/project/solver/domain/offload-policy.json`, `.../offload-pricing.json`,
  `agent-system/extensions/core/scripts/lake-build-guard.sh` (header/dead-ends section),
  `agent-system/extensions/core/scripts/tests/test-lake-build-guard.sh` (LEAN_NUM_THREADS
  assertion case), `specs/826_offload_replay_artifact_pinning/reports/
  01_offload-replay-artifact-pinning.md` (Finding 10, Decision Table row 5),
  `specs/827_offload_run_refuse_and_bound/reports/01_offload-run-refuse-and-bound.md`
  (Recommendations/Decisions/Risks sections), `specs/archive/
  097_lake_build_concurrency_memory_guard/reports/01_lake-build-guard-research.md` (full
  LEAN_NUM_THREADS experiment section).
- `.claude-extensions.json` consulted for `extensions.solver.source_dir` ->
  `agent-system/extensions/solver`, confirming the edit target per
  `rules/source-store-deploy-boundary.md`.
