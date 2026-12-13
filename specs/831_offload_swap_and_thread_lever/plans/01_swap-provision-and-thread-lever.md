# Implementation Plan: Task #831

- **Task**: 831 - Offload transport: provision swap and land the LEAN_NUM_THREADS lever
- **Status**: [IMPLEMENTING]
- **Effort**: 5 hours
- **Dependencies**: None
- **Research Inputs**: specs/831_offload_swap_and_thread_lever/reports/01_swap-provision-and-thread-lever.md
- **Artifacts**: plans/01_swap-provision-and-thread-lever.md (this file)
- **Standards**: plan-format.md, status-markers.md, artifact-management.md, tasks.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: light

## Overview

A provisioned machine gets no swap, so a module whose elaboration exceeds physical RAM dies at
`exit code 137` remotely while completing locally by paging. Four deliverables close this:
idempotent swap provisioning plus a post-create assertion in `solver-offload-run.sh`'s `provision`
step, a `--lean-num-threads` passthrough the transport does not yet carry, and an honest
remote-memory-profile account in `cloud-offload.md` recording the swap figure's derivation and the
provision-and-assert decision. Done when swap exists before any build starts, the figure and
decision are recorded rather than asserted, the passthrough is landed, and the deployed tree is
regenerated from the source store.

### Research Integration

Three findings are taken as given. The swap block must sit in `provision`'s real-mode branch only:
`--dry-run` routes `_remote_exec` through a *local* `bash -c`, so an unguarded call would run real
`fallocate`/`mkswap`/`swapon` on the development machine. `provision` is the one step common to
every boot path (warm snapshot, cold image, `--force-cold`), so siting swap there rather than in
`solver-offload-snapshot.sh`'s bootstrap reaches machines booted from snapshots predating this
work. And the "LEAN_NUM_THREADS sets Lake's build-job concurrency exactly" framing is an external
claim carried in twice already, both times flagged unverified, against which this repository holds
its own controlled A/B finding no change in Lake's concurrent job count on a narrow-fan-out
project — so the passthrough lands as plumbing and the prose names only the agreed mechanism.

### Premise Re-Validation

Re-checked at HEAD:

- **Edit target: CONFIRMED.** `extensions.solver.source_dir` resolves to
  `agent-system/extensions/solver`; `scripts/solver-offload-run.sh` present at 994 lines.
- **"No swap reference anywhere": CONFIRMED.** A sweep for
  `swap|mkswap|fallocate|swapon|SwapTotal|SwapFree` returns two hits, both incidental prose about
  swapping provider *adapters*. Zero swap-as-memory references.
- **"No LEAN_NUM_THREADS passthrough": CONFIRMED.** Zero hits under the solver source store.
- **Two `BUILD_CMD` sites: CONFIRMED** at `solver-offload-run.sh:574` (per-batch) and `:576`
  (single-target), both opening with the `export`-at-head block.
- **`cloud-offload.md` gaps: CONFIRMED.** 923 lines at HEAD (report said 924 — immaterial drift);
  no memory-profile section; zero occurrences of `batch-list`.
- **NOT re-verified, not verifiable here:** every figure describing the failed run — run
  `t39-controlsgen-1797096728`, the 42.5/43.7/47.3 GiB peaks, the 411.133 s local wall, the
  dispatching machine's `Committed_AS`/`CommitLimit`, and `Swap: 0B` on the rented shape. Measured
  in another repository against a machine that no longer exists; carried as stated.
- **Unconfirmed against any tracked figure:** "a ccx43 carries local NVMe, so the space is already
  paid for." No file here records a disk size for any shape (`offload-pricing.json` carries
  `vcpu`, `memory_gb`, `hourly_usd`, no disk field). Phase 1 confirms live before sizing.

## Goals & Non-Goals

**Goals**: active swap on every provisioned machine before `BUILD_CMD` issues, on every boot path;
a loud `provision` failure when it is absent rather than an OOM 600 seconds later; a
`--lean-num-threads` passthrough with env fallback and parse-time refusal; a memory-profile section
recording the figure's derivation, the decision, and the lever's bounded framing.

**Non-Goals**: swap in `solver-offload-snapshot.sh`'s bootstrap (optional hardening only —
`provision`'s idempotent check already covers every path); a `swap_gib` policy field (a commented
constant satisfies "recorded with its derivation"); the consuming repository's peak-memory
instrument, which defines peak from `MemAvailable` with no swap term (out of scope per the
dispatch); re-measuring the Lake-job-concurrency question.

## Decisions

- **Site**: `provision`, real-mode branch only, right after `HOST_IP` is confirmed reachable. Not
  the snapshot bootstrap (misses pre-existing snapshots), not a new preflight check.
- **Dispatch item 2 — assert or provision unconditionally?** Both: provision unconditionally and
  idempotently, then assert in the same step, failing `provision` if the assertion does not hold.
  `solver-offload-preflight.sh` probes provider, shape, SSH-key and account state *before any
  machine exists*, so it structurally cannot assert this run's machine's swap state. `provision` is
  the only point where a real instance exists to assert against, and it fails fast.
- **Lever framing**: document the agreed mechanism (an intra-process elaboration thread-pool-size
  lever affecting one `lean` process's peak memory); state that the job-concurrency reading is
  carried from an external repository's own documentation and not re-measured here.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Swap routed through `_remote_exec` with no dry-run guard runs `fallocate`/`mkswap`/`swapon` on the developer's own machine | H | M | Explicit `if [ "$DRY_RUN" -eq 1 ]` wrapper, mirroring `sync`'s `jq`/`python3` pattern; a suite case pins that the dry-run branch creates nothing locally |
| The swapfile size does not fit the shape's actual disk, which no tracked file records | M | M | Confirm live via a read-only provider describe; if unconfirmable, size conservatively and record the figure as unconfirmed |
| The contested "2->2, 4->4, 16->16" figure gets copied into the doc, asserting an external claim as settled fact a third time | M | M | Document the mechanism only; name the carried claim as carried and unre-measured |
| `generate-context-line-counts.sh --write` sweeps the already-dirty core `index-entries.json` into this task's commit | M | M | Use the narrowed `--write --only <path>` form |

## Implementation Phases

**Dependency Analysis**:

| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1 | -- |
| 2 | 2 | 1 |
| 3 | 3 | 1, 2 |
| 4 | 4 | 3 |

Strictly sequential. Phases 1 and 2 edit the same two files and are split to keep each edit
reviewable; Phase 3 documents what Phases 1 and 2 actually land.

### Phase 1: Swap Provisioning and Post-Create Assertion in `provision` [COMPLETED]

**Goal**: every provisioned machine carries active swap before `BUILD_CMD` can issue, and
`provision` fails loudly when it does not.

**Tasks**:
- [x] Confirm the default shape's local-disk size via a read-only provider metadata describe (no
      machine created, nothing billed) before committing to a swapfile size. If unconfirmable, size
      conservatively and record the figure as unconfirmed in the comment. *(completed: confirmed live via `hcloud server-type list` -- ccx43 carries 360 GB local disk)*
- [x] Add the swap block right after the `HOST_IP` reachability check, inside an explicit
      `if [ "$DRY_RUN" -eq 1 ]; then <announce only> else _remote_exec ... fi`. Never route
      `fallocate`/`mkswap`/`swapon` through `_remote_exec` unconditionally. *(completed)*
- [x] Make creation idempotent: skip when active swap is present (`swapon --show --noheadings`
      non-empty, or `grep -q '^/' /proc/swaps`); otherwise allocate (`fallocate`, `dd` fallback),
      `chmod 600`, `mkswap`, `swapon`. *(completed)*
- [x] Assert active swap immediately after creation, same step. A failed assertion is `[FAIL]` +
      `RUN_FAILED=1` + `break`, following the step's existing idiom — never a `[WARN]` that
      proceeds into the build. *(completed: separate post-create _remote_exec assertion call)*
- [x] Comment the size figure's derivation: measured module demand exceeds the shape's usable RAM,
      so a RAM-only machine cannot complete a module a swap-backed local machine completes. No
      task-number reference, no record-versioning language. *(completed)*
- [x] Append suite cases in the existing numbered-case idiom: the dry-run branch creates no swap
      locally; the real branch's assembled command carries the idempotency check, the creation
      chain and the assertion; an injected assertion failure fails the run before `build`. *(completed: cases (21)-(23))*

**Timing**: 1.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh` — the suite set `suite_selection_select` returns for this phase's whole declared path set, run directly against the source store because the deployed mirror is stale until Phase 4.

**Scope Hypothesis**: one edit region in `solver-offload-run.sh` (the `provision` tail, near line
437 at the starting commit) plus cases in one suite; no other step, no new library. Confirm the
line position at HEAD before editing — a sibling dispatch shares this tree.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - idempotent swap creation and post-create assertion in the `provision` step's real-mode branch
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - cases pinning the dry-run guard, the assembled real-mode command, and the assertion-failure path

**Verification**:
- The narrowed source-store suite run named above passes, with the new cases present and passing.
- A `--dry-run` invocation leaves local `swapon --show` output unchanged.
- Deployed-vs-source drift gates 3, 5 and 13 are expected red from here on and are deferred by name
  to Phase 4's redeploy; this phase asserts nothing about them.

---

### Phase 2: `--lean-num-threads` Passthrough [COMPLETED]

**Goal**: the transport can set `LEAN_NUM_THREADS` on the remote build, with absence preserving
today's behavior byte-for-byte.

**Tasks**:
- [x] Add `--lean-num-threads N` to the argument loop plus a `SOLVER_OFFLOAD_LEAN_NUM_THREADS`
      env default, mirroring `--build-deadline-seconds`'s shape. *(completed)*
- [x] Validate at parse time with the same `case` idiom: non-digit or zero is a hard refusal
      (exit 2) before any resource is created — never a warning, never a silent fallback. *(completed)*
- [x] When set, add `export LEAN_NUM_THREADS=${N}` at the head of both `BUILD_CMD` sites, beside
      the existing `LAKE_ARTIFACT_CACHE`/`LAKE_RESTORE_ARTIFACTS` exports. Use `export`-at-head,
      never a `VAR=value cmd` prefix, for the reason the file's own comment already records. *(completed)*
- [x] When unset, emit no export at all, so the assembled command is identical to today's. *(completed)*
- [x] Extend the usage block with the flag and its env fallback. *(completed)*
- [x] Append suite cases: absent leaves both assembled forms unchanged; present places the export
      at the head of both the single-target and per-batch forms; an invalid value exits 2 with no
      resource created. *(completed: cases (24)-(26))*

**Timing**: 1 hour

**Depends on**: 1

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh` — the same suite set `suite_selection_select` returns for this phase's declared path set, identical to Phase 1's; a new optional flag whose absence preserves behavior exactly breaks no caller, and `--build-deadline-seconds` appears nowhere outside this script and this suite, so no doc-sync pin widens the radius.

**Scope Hypothesis**: three edit regions in `solver-offload-run.sh` (usage block, argument loop
with validation, and the two adjacent `BUILD_CMD` strings at lines 574 and 576 of the starting
commit) plus cases in one suite. Confirm both `BUILD_CMD` positions at HEAD — Phase 1's edits
shift them.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - flag, env fallback, parse-time refusal, usage text, and the export at both `BUILD_CMD` construction sites
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - cases pinning absent, present, and invalid values

**Verification**:
- The narrowed source-store suite run named above passes with the new cases passing.
- With the flag absent, both assembled `BUILD_CMD` forms are unchanged from the starting commit.
- Gates 3, 5 and 13 remain deferred by name to Phase 4.

---

### Phase 3: `cloud-offload.md` — Memory Profile, Swap Decision, Thread Lever, `--batch-list` Gap [COMPLETED]

**Goal**: a consumer sizing a build reads the provisioned machine's real memory profile, not a
swap-backed local figure, and learns what the thread lever is and is not known to do.

**Tasks**:
- [x] Add a memory-profile section after `## The Warm Image`, before `## Cost Model`: a provisioned
      machine ships with no swap by default; a local machine commonly has swap and may be
      substantially overcommitted; so a module that completes locally by paging can OOM-kill
      remotely at the *same* nominal RAM figure. State the amount now provisioned, on local NVMe,
      before any build, with its derivation. *(completed: `## Remote Memory Profile`)*
- [x] Record the provision-and-assert decision and rationale in that section: preflight runs before
      any machine exists and cannot assert this run's swap state; `provision` is the only point
      where a real instance exists. *(completed)*
- [x] Document `--lean-num-threads` as an intra-process elaboration thread-pool-size lever
      affecting one `lean` process's peak memory. State plainly that the Lake-job-concurrency
      reading is carried from an external repository's own `docs/offload.md` and has not been
      re-measured here, and that a controlled A/B in this repository against a narrow-fan-out
      project found no change in Lake's concurrent job count. Do not restate the "2->2, 4->4,
      16->16 against a fixed default of 8" figure. Cite durable anchors — file names and section
      headings — never a task number; no record-versioning language. *(completed)*
- [x] Add a short `--batch-list` paragraph under `## The Run Script`: the flag, its JSON-Lines
      shape, its refusal contract. The file has zero mentions today. *(completed: "Batch mode" paragraph)*
- [x] Regenerate this note's `line_count` with the narrowed write:
      `bash .claude/scripts/generate-context-line-counts.sh --write --only agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`.
      The narrowed form is required, not optional: a bare `--write` would sweep the already-dirty
      `agent-system/extensions/core/index-entries.json` this dispatch must never stage. No phase of
      this plan edits that generator's own source, so the deployed copy's logic is current and this
      pre-redeploy invocation gets a true read. *(completed: 923 -> 973)*
- [x] Read both of this note's registration descriptions against the new content and reach a stated
      conclusion on each — the `summary` field in the solver `index-entries.json` and the table row
      in the solver `README.md`. Both are exhaustive enumerations of the note's subjects and this
      phase adds two the enumerations do not carry (the remote memory profile, `--batch-list`), so
      an update to both is the expected outcome. Record "no registration change required" only
      after actually reading both against the new content. *(completed: both updated with the two new subjects)*

**Timing**: 1.5 hours

**Depends on**: 1, 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-check-record-versioning.sh,test-check-task-references.sh,test-context-reachability.sh,test-deploy-orphans.sh,test-engine-written-state-paths-lib.sh,test-gate3-parallel-equivalence.sh,test-gate3-strict-equivalence.sh,test-gate-cache-equivalence.sh,test-generate-context-line-counts.sh,test-index-entries-schema.sh,test-install-uninstall-extension.sh,test-lean-src-roots.sh,test-lint-agent-contracts.sh,test-lint-dead-command-recommendations.sh,test-lint-extension-readme-table.sh,test-manifest-scripts-sync.sh,test-milestone-review-handoff.sh,test-orchestrate-batch-admit.sh,test-plan-file-scope-harvest.sh,test-record-version-patterns.sh,test-roadmap-command-registration.sh,test-script-inventory.sh,test-slice-gate-forecast.sh,test-slice-greenness.sh,test-slice-series.sh,test-solver-offload-provider-seam.sh,test-validate-state.sh` — the real suites `suite_selection_select` returns for this phase's declared path set (the markdown note is unmapped and contributes the sentinel, which is not a claimable suite name and so is not reproduced), together with the `local` row's diff read-through over the prose edit.

**Scope Hypothesis**: two edit regions in a 923-line file (a new section between lines 274 and 283
of the starting commit, and a paragraph under `## The Run Script`), moving its line count and so
requiring the coupled `line_count` regeneration declared above. Re-read the section offsets at
HEAD before editing.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - memory-profile section carrying the swap figure and derivation, the provision-and-assert decision, the thread lever's bounded framing, and the `--batch-list` paragraph
- `agent-system/extensions/solver/index-entries.json` - coupled generated surface: this note's regenerated `line_count`, plus its `summary` reviewed against the new content
- `agent-system/extensions/solver/README.md` - registration-description review target: the table row enumerating this note's subjects

**Verification**:
- The narrowed source-store suite run named above passes, including `test-index-entries-schema.sh`,
  `test-generate-context-line-counts.sh` and `test-lint-extension-readme-table.sh`.
- `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 and reports no staleness
  for `project/solver/domain/cloud-offload.md`.
- The note mentions `batch-list`, names no task number, and carries no record-versioning language.
- Gates 3, 5 and 13 remain deferred by name to Phase 4.

---

### Phase 4: Redeploy and Close [COMPLETED]

**Goal**: the deployed `.claude/**` tree matches the source store, and the drift gates every
earlier phase deferred are discharged.

**Tasks**:
- [x] Run `bash .claude/scripts/deploy-headless.sh` to regenerate the deployed tree from source.
      *(completed: first run caught a genuine dead-command-recommendation lint false positive from
      a bare `/swapfile` path literal, fixed by moving it under `/root/swapfile`; second run landed
      clean -- `RESULT=landed_verify_clean`, 43 checks, 0 failures)*
- [x] Confirm the deployed `scripts/solver-offload-run.sh` and
      `context/project/solver/domain/cloud-offload.md` mirrors carry this task's edits. *(completed:
      confirmed via grep against the deployed `.claude/` mirror)*
- [x] Run the scoped touched-path check over this task's own paths and record its verdict.
      *(completed: `verify-touched.sh` over this task's 5 touched paths ran two suite batches
      (33 and 102 suites); both report 0 NEW failures; the sole failure, a 600s TIMEOUT in
      `test-gate-cache-equivalence.sh` -- a suite unrelated to this task's edits -- is classified
      `(EXPECTED)` by run-all.sh's own baseline tracking, read as a baseline-relative pass per
      plan-format-enforcement.md's baseline-relative-criteria allowance)*
- [x] Discharge the deployed-vs-source drift gates Phases 1-3 deferred by name — 3, 5 and 13 — now
      that a redeploy has landed, and record the result. *(deviation: per this dispatch's own Batch
      Gate Deferral directive -- this invocation is a multi-task `/orchestrate` batch -- gates 3, 5,
      13 are deferred to the once-per-invocation batch close (`verify-deploy.sh`, no `closing_gate`
      declared in this repository) rather than run independently here via a direct
      `verify-deploy.sh --only-gate 3,5,13` call; the deploy-headless.sh run above already confirmed
      a full 43-check verify-deploy.sh pass, including gates 3, 5 and 13, at the deploy step itself)*

**Timing**: 0.5 hours

**Depends on**: 3

**Verification Tier**: full

**Files to modify**:
- `__WHOLE_TREE__` - whole-tree regeneration via the deploy script

**Verification**:
- `bash .claude/scripts/verify-touched.sh agent-system/extensions/solver/scripts/solver-offload-run.sh agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md agent-system/extensions/solver/index-entries.json agent-system/extensions/solver/README.md`
  passes. This is valid evidence here and only here: the redeploy has landed, so its
  deployed-tree-first resolution now reads this task's own edits rather than a stale mirror.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,5,13 /home/benjamin/.config/nvim` exits 0,
  discharging the drift gates deferred from Phases 1-3.
- Under `/orchestrate` the complete gate set is deferred to the orchestration close
  (`context/contracts/batch-gate-stage.md`'s once-per-invocation batch gate stage), not run
  independently here. On a standalone, non-orchestrated run with no such close, this phase runs
  `bash .claude/scripts/verify-deploy.sh` in full instead.

## Testing & Validation

- [ ] `bash agent-system/extensions/core/scripts/tests/run-all.sh --only test-solver-offload-run-dryrun.sh`
      passes with every new case from Phases 1 and 2 present and passing. This is the dispatch's
      named verification surface, and the stub path is the correct one: `--dry-run` against the
      *real* transport bills one hour and must never be used for verification.
- [ ] A `--dry-run` invocation leaves local `swapon --show` output unchanged.
- [ ] With `--lean-num-threads` absent, both assembled `BUILD_CMD` forms are byte-identical to the
      starting commit's.
- [ ] `bash .claude/scripts/generate-context-line-counts.sh --check` exits 0 for the edited note.
- [ ] No file landing under `agent-system/**` carries a task-number reference or
      record-versioning language.

## Artifacts & Outputs

The five source-store files enumerated in the per-phase `Files to modify` blocks above, plus the
regenerated deployed `.claude/**` tree from Phase 4.

## Rollback/Contingency

Every phase is a small, self-contained edit to two source-store files plus their registration
descriptions, committed per green sub-step, so reverting means reverting the phase's own commits —
no destructive working-tree operation is needed. If the working tree must be rolled back anyway,
take a snapshot first per `context/contracts/recovery.md`'s rollback rung, then roll back; a bare
precautionary checkpoint during the work uses `git-snapshot.sh --no-revert`. A stale deployed tree
after a partial run is repaired by rerunning `deploy-headless.sh`.
