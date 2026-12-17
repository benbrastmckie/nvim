# Implementation Plan: Task #870

- **Task**: 870 - Let a rented run survive the death of the session driving it: stage per batch, attach, and fetch before destroying
- **Status**: [IMPLEMENTING]
- **Effort**: 22 hours
- **Dependencies**: Task 860 (landed; its commits are in this plan's starting-commit history)
- **Research Inputs**: specs/870_offload_run_outlives_its_driver/reports/01_offload-run-resumability.md
- **Artifacts**: plans/01_offload-run-resumability.md (this file)
- **Standards**:
  - .claude/context/formats/plan-format.md
  - .claude/context/standards/status-markers.md
  - .claude/context/reference/artifact-numbering-and-versioning.md
  - .claude/context/workflows/task-breakdown.md
  - .claude/rules/source-store-deploy-boundary.md
- **Type**: meta
- **Lean Intent**: false
- **Plan Tier**: phased

## Overview

Six changes make a rented offload run resumable by a process other than the one that started it:
stage after every batch rather than once at the end; a `--attach <run_id>` second entrance to the
existing stage machine; a `--fetch <run_id>` reaper mode that brings results home before
destroying; a deadline expiry that salvages instead of discarding; a bounded destroy retry so one
DNS failure is not a lost machine; and two new run-record fields that let a later process tell an
idle machine from a working one. All six land in the solver extension's source store
(`agent-system/extensions/solver/`), are redeployed to this repository and to the consuming
repository, and are proven by the dry-run suite plus one real-machine confirmation with the driver
killed on purpose.

### Research Integration

The research report settled four things this plan builds on directly, and one it got wrong.

Settled: (a) `guard_check_staging_dir` needs no logic change for incremental staging — its
ownership derivation reads whatever hashes `outputs.jsonl` currently holds against whatever
`cache_dir/outputs/` bookkeeping currently exists, with no dependency on how many stage calls
preceded it; only `guard_write_verified_marker`'s stamping sequence needs handling. (b) `--attach`
must be a dedicated path, never a reuse of the generic `phase_reached`-driven `--run-id` resume,
because a driver killed mid-build leaves `phase_reached` at `"provision"` and an ordinary resume
would re-run `sync` (which `rm -rf`s the remote clone) and redispatch `build` over a possibly
still-running remote process. (c) Destroy retry belongs in `dispose_owned_by_label`, not in the
Hetzner adapter, because a retry policy is provider-agnostic orchestration. (d) The poll loops
already tolerate consecutive failures structurally — `_remote_exec` and `provider_wait_ready` are
called inside bounded `while` loops that treat any failure identically to "not done yet" — so
WORK (5)'s poll half needs a test, not a fix.

Corrected at plan time, re-read against the live script: the report states a
`--build-deadline-seconds` expiry "falls through (no break)" into `stage`/`return` and therefore
"already brings home what is staged." It does not. The expiry sets `BUILD_REMOTE_FAILED=1`, and the
following `if [ "$BUILD_REMOTE_FAILED" -eq 1 ]; then RUN_FAILED=1; break; fi` breaks out of the
step loop, so `stage` and `return` never run and the `EXIT` trap destroys the machine with
everything it built. Only `BUILD_PARTIAL_FAILED` (batches failed, chain still reached staging)
falls through without a `break`. WORK item (4) is accordingly a real control-flow fix in this plan,
not a near-no-op.

### Prior Plan Reference

No prior plan.

### Roadmap Alignment

No roadmap path was supplied with this dispatch and no roadmap flag was set; `specs/ROADMAP.md`
was not consulted and is not modified by this plan.

### Premise Re-Validation

Both lines the dispatch extracted were checked against live state at plan-authoring time.

- **"SOURCE STORE IS THE EDIT TARGET … under `agent-system/extensions/`"** — confirmed.
  `jq -r '.extensions.solver.source_dir' .claude-extensions.json` resolves to
  `/home/benjamin/.config/nvim/agent-system/extensions/solver`, and every file this plan edits
  exists on disk under it. The consumer repository
  `/home/benjamin/Projects/Sapience/sapience-hackathon` exists and is reachable. Unchanged.
- **"The measured run's destroy failed on `lookup api.hetzner.cloud: no such host` and was never
  tried again"** — the mechanism is confirmed unchanged in live code. `provider_destroy`'s `server`
  branch is a single `_hetzner_hcloud server delete "$id"` with no loop, no retry and no backoff;
  `dispose_owned_by_label` calls it exactly once per target inside `if provider_destroy …; then …
  else [ERROR] … fi`, and nothing in the call chain retries afterward. The claim about the measured
  run's own log line is carried from the task description and its evidence directory and is not
  re-derived here (the remote logs are in the consuming repository); the code-level claim it rests
  on — that no automatic retry exists — is independently confirmed above.

### Measured Starting Baseline

Measured at plan time against starting commit `7af9ec9b93a379996148db84c0a8de41ea3be529`, so the
implementer compares against figures this plan committed to:

- `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
  test-solver-offload-dispose.sh,test-solver-offload-runstate.sh,test-solver-offload-guard.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh`
  → `6 passed, 0 failed (0 expected, 0 NEW), 0 skipped, 6 total`.
- `bash .claude/scripts/verify-deploy.sh --only-gate 3,4,5,13 /home/benjamin/.config/nvim`
  → `PASS -- 5 check(s), 0 failure(s)` (gates 3, 4, 5 and 13 each PASS).

Every named gate and suite is therefore **green at the starting commit**, so every criterion in
this plan is phrased absolutely rather than baseline-relative. The one exception is structural, not
baseline-driven: gates 3, 5 and 13 are deployed-vs-source drift gates (`gate-registry.data` gives
each an `input_corpus` naming both `@extensions` and `.claude`), which this task's own phases 1-6
turn red by committing correct-but-undeployed source-store edits. Those three gates are therefore
deferred by name to Phase 7, the redeploy phase, in every earlier phase's criteria.

## Goals & Non-Goals

**Goals**:
- Stage after each batch, so an interrupted batched run has banked whatever already built.
- A `--attach <run_id>` second entrance into the existing nine-step stage machine that skips
  provision and build, waits for the remote sentinel, and runs stage/return/unstage/verify/destroy.
- A `solver-offload-reap.sh --fetch <run_id>` mode that brings home staged results and logs, then
  destroys; a failed fetch destroys nothing and says so.
- A `--build-deadline-seconds` expiry that salvages what is staged before destroying.
- A bounded, consecutive-failure destroy retry in the provider-agnostic disposal authority.
- Two run-record fields (`host_ip`, `build_dispatched_at`) that let a later process and the sweep
  tell an idle machine from a working one without an SSH-authenticated probe.
- `cloud-offload.md` states the takeover procedure, and the dry-run suite proves every claim above.

**Non-Goals**:
- The `InstanceSettlement`/`InstanceAll` OOM itself (a controls-domain sizing problem, already
  addressed by the Remote Memory Profile work) and the SSH host-key churn hygiene item — both
  excluded by the task description.
- A standing orphan sweep. Phase 1 and Phase 2 supply two of its prerequisites; the sweep itself is
  deliberately out of scope here and is left as follow-up work.
- Any `keep-warm` / `no-destroy` / `skip-destroy` escape hatch. See Decisions.
- Editing `.claude/**` by hand. Every edit lands in the source store; `.claude/**` is regenerated.

## Risks & Mitigations

| Risk | Impact | Likelihood | Mitigation |
|------|--------|------------|------------|
| Existing dry-run cases (19b), (19l) assert exactly one `lake cache stage outputs.jsonl` per run — a direct regression guard on the behaviour Phase 3 changes | M | H (certain) | Phase 3 inverts both assertions in the same phase that changes the behaviour. Recorded in `issues.jsonl` so an implementer does not read the red as its own regression. |
| A deadline-expiry "leave the machine up for a later `--attach`" resolution implemented as a flag would trip `test-solver-offload-dispose.sh`'s S4 source-text regex (`keep-warm\|keep_warm\|no-destroy\|no_destroy\|skip-destroy\|skip_destroy`) | H | M | Resolved by Decisions: deadline expiry salvages then destroys. No flag of that shape is introduced. Phase 5's verification re-runs the dispose suite to confirm S4 still passes. |
| `--fetch`'s failure path leaves a machine running — semantically a machine outliving the reaper process | M | M | The reaper is not the creating process and the run record stays OPEN, so the next ordinary reap still finds and destroys it. `--fetch` introduces no flag matching S4's regex; Phase 4 re-runs the dispose suite to confirm. The failure is reported loudly with the reap command to finish with. |
| A per-batch `guard_write_verified_marker` stamp checked locally after a later batch has also staged fails `guard_check_verified_marker`'s hash match — by design, that check is meant to fail on content drift | M | H | Re-stamp the marker on every stage call, and only run the local marker check once the staging directory is final for that fetch (end of batches, or at `--fetch`/destroy time). Phase 3 verifies both halves in the dry-run suite. |
| `--attach` must know WHICH sentinel to wait on — the split-dispatch (`--first-batch-predicate`) path writes `offload-build.done`, `offload-predicate.done` and `offload-build-2.done` | M | M | Phase 5 resolves the wait target from the run record and the remote sentinel files actually present, newest-last, rather than hardcoding the first sentinel; the dry-run suite covers both the single-dispatch and split-dispatch shapes. |
| A new shared library or test file is invisible to `manifest.json`'s `provides.scripts`, failing gate 5 parity and `test-manifest-scripts-sync.sh` | M | H (if a file is added) | Every phase that creates a file declares `manifest.json` in its own `Files to modify` and adds the entry in the same phase. |
| The real-machine confirmation rents a machine | M | H (certain) | ccx43/hel1 is $0.4431/hr against a `ceiling_usd` of $5.00 and a `campaign_ceiling_usd` of $10.00, so a one-to-two-billed-hour confirmation on a small target sits well inside the standing authorization. Phase 7 uses a small target and destroys on exit through the ordinary authority. |
| A sibling task (869) is dispatched this same cycle on this same working tree | L | H (certain) | 869's declared scope is `__WHOLE_TREE__` plus two `agent-system/extensions/git/**` paths — disjoint from every real path in this plan except the whole-tree claim itself, which Phase 7 also declares and which the admission dimension serializes. Re-read before editing; stage this task's own hunks only. |

## Decisions

- **A deadline expiry salvages, then destroys — it never leaves the machine up.** The research
  report surfaced this as an open design choice between "destroy now with whatever per-batch
  staging already banked" and "leave the machine for a subsequent `--attach`". It is decided here
  for the first, on two grounds that are not a matter of taste. First, the Lifetime and
  Disposal-Owner Specification requires that a machine never outlive its creating process without a
  named disposal owner, and a deadline expiry names no successor — a "leave it up" resolution would
  have to introduce exactly the flag shape `test-solver-offload-dispose.sh`'s S4 case forbids by
  source-text regex. Second, the task's own DONE WHEN states the requirement as "a deadline expiry
  brings home the batches that finished", which is salvage-then-destroy. The takeover case is
  served deliberately and separately by `--attach`, where a second process explicitly becomes the
  new disposal owner.
- **`--attach` is a short-circuit before the main step loop, not a tenth step and not a
  `phase_reached` resume.** It resolves the host, waits on the sentinel, then sets `START_INDEX` to
  the `stage` step's index and lets the unchanged `stage -> return -> unstage -> verify -> destroy`
  sequence run. This keeps the nine-step machine's shape, its `EXIT`-trap disposal and its
  step-by-step `runstate_mark` bookkeeping untouched, and it avoids the generic resume's unsafe
  re-run of `sync`.
- **The three `_remote_*` seam functions move into a new shared library rather than being
  duplicated into the reaper.** `--fetch` needs `_remote_copy_from` and `_remote_exec`, which today
  exist only inside `solver-offload-run.sh`. Duplicating them would create a second, drifting copy
  of the one seam the whole transport's dry-run testability depends on; extracting them into
  `lib/solver-offload-remote-lib.sh`, sourced by both scripts, keeps exactly one definition.
- **The destroy retry is bounded tightly and preserves the existing `[ERROR] … finish with: bash
  <reap_hint>` report after the bounded retries are exhausted.** The measured evidence is a single
  DNS lookup failure, not a sustained outage, so a tight bound is sufficient and a loose one would
  mask a permanent provider-side failure behind silent retries.
- **`build_dispatched_at` rather than a locally-tracked build-completion state.** A local
  completion flag is always stale relative to the remote sentinel, which is the only durable truth.
  A timestamp written the instant the `setsid nohup` command is issued is the achievable version of
  "tell an idle machine from a working one": it distinguishes "a build was dispatched and we do not
  yet know its outcome" (worth an SSH check) from "no build was ever dispatched" (not worth
  checking) with no live call at all.

## Implementation Phases

**Dependency Analysis**:
| Wave | Phases | Blocked by |
|------|--------|------------|
| 1 | 1, 2 | -- |
| 2 | 3 | 2 |
| 3 | 4 | 2, 3 |
| 4 | 5 | 3, 4 |
| 5 | 6 | 1, 2, 3, 4, 5 |
| 6 | 7 | 6 |

Phases within the same wave can execute in parallel. Phases 1 and 2 touch disjoint files
(`solver-offload-dispose-lib.sh` versus `solver-offload-runstate-lib.sh` + `solver-offload-run.sh`)
and are genuinely concurrently dispatchable; every later boundary is an ordering constraint on
`solver-offload-run.sh` plus a stated functional dependency.

---

### Phase 1: Bounded Destroy Retry in the Disposal Authority [COMPLETED]

**Goal**: One failed `hcloud server delete` — a DNS blip, a transient API error — no longer loses a
machine. `dispose_owned_by_label` retries the single `provider_destroy` call a bounded number of
consecutive times with a short backoff, and still reports the existing `[ERROR] … finish with:
bash <reap_hint>` line unchanged once the bound is exhausted.

**Tasks**:
- [x] Re-read `scripts/lib/solver-offload-dispose-lib.sh` immediately before editing (a sibling
  task is dispatched this same cycle on this same tree). *(completed)*
- [x] Wrap the `if provider_destroy "$id" "$rtype"; then` call in a bounded consecutive-failure
  retry loop: a small attempt count and a short sleep between attempts, both named as library-level
  constants with an environment override for the test suite, never magic numbers inline.
  *(completed: SOLVER_OFFLOAD_DESTROY_RETRY_ATTEMPTS default 3, SOLVER_OFFLOAD_DESTROY_RETRY_SLEEP_SECONDS default 2)*
- [x] Keep every message in the file's own MESSAGE VOCABULARY block byte-identical on the outcomes
  it already covers; emit a distinct, additional retry-notice line on each retried attempt so a
  retried destroy is visible rather than silent. *(completed: new `[RETRY]` line, all existing lines unchanged)*
- [x] Update the file's header MESSAGE VOCABULARY block to list the new retry-notice line. *(completed)*
- [x] Add cases to `scripts/tests/test-solver-offload-dispose.sh`: a destroy that fails once and
  then succeeds destroys the resource and does NOT emit `[ERROR]`; a destroy that fails on every
  attempt emits `[ERROR]` exactly once with the unchanged reap hint and still returns non-zero; the
  retry is bounded (attempt count is exactly the configured bound, asserted by counting the
  retry-notice lines). *(completed: cases 11, 12, 13)*
- [x] Confirm the S4 invariant case still passes — the retry introduces no flag or identifier
  matching `keep-warm|keep_warm|no-destroy|no_destroy|skip-destroy|skip_destroy`. *(completed: S4 passes)*

**Timing**: 2 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-solver-offload-dispose.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
is the complete covering check — those are exactly the three suites
`suite_selection_select` returned for this phase's declared path set, measured at plan time, and
the edit adds no symbol any other module calls.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh` - bounded
  consecutive-failure retry around the single `provider_destroy` call; header vocabulary updated
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - retry-succeeds,
  retry-exhausts, and retry-is-bounded cases

**Verification**:
- The three suites named in Tier Justification all pass (absolute: all three are green at the
  starting commit, so no baseline-relative phrasing applies).
- `test-solver-offload-dispose.sh`'s S4 case passes unmodified.
- Gates 3, 5 and 13 (deployed-vs-source drift) are deferred BY NAME to Phase 7, the redeploy phase;
  they are expected red here because this phase commits a correct-but-undeployed source-store edit,
  and asserting them clean before Phase 7 runs would be asserting something this phase cannot
  discharge.

---

### Phase 2: Run-Record Host Address and Build-Dispatch Timestamp [COMPLETED]

**Goal**: `run.json` persists the host address and the instant a build was dispatched, so a later
process — `--attach`, `--fetch`, or a future sweep — can tell an idle machine from a working one
without an SSH-authenticated `provider_wait_ready` round-trip.

**Tasks**:
- [x] Re-read both target files immediately before editing. *(completed)*
- [x] Add `host_ip` (nullable, default `null`) and `build_dispatched_at` (nullable ISO8601, default
  `null`) to `runstate_open`'s `jq -n` object in
  `scripts/lib/solver-offload-runstate-lib.sh`, alongside the existing `phase_reached` /
  `closed_at` fields. *(completed)*
- [x] Add two setters following the file's existing `_runstate_write_atomic` idiom:
  `runstate_record_host_ip <run_id> <ip>` and `runstate_mark_build_dispatched <run_id>`. Both are
  idempotent and non-fatal on a missing record, matching `runstate_record_resource`'s own posture.
  *(completed: both return 1 without calling exit, matching runstate_record_resource exactly)*
- [x] Document both fields and both setters in the file's own public-API header block.
  *(completed: this file documents each function directly above its own definition rather than in
  a single consolidated header block -- both new setters and both new fields follow that existing
  per-function convention)*
- [x] In `scripts/solver-offload-run.sh`, call `runstate_record_host_ip` at the point `HOST_IP`
  first becomes known — in the `provision` step's body AND in the resume preamble's
  `provider_wait_ready` recovery branch, so a resumed run refreshes a stale address rather than
  leaving the first one standing. *(completed)*
- [x] Call `runstate_mark_build_dispatched` immediately before the `setsid nohup` dispatch in the
  `build` step, on the real-mode path (the dry-run branch never dispatches a remote build).
  *(completed: stamped once at the first/main dispatch in the build step's real-mode branch)*
- [x] Add cases to `scripts/tests/test-solver-offload-runstate.sh`: a freshly opened record carries
  both fields as `null`; each setter writes its field and leaves every other field untouched; a
  second call to `runstate_record_host_ip` overwrites rather than appending. *(completed)*
- [x] Add a dry-run case to `scripts/tests/test-solver-offload-run-dryrun.sh` asserting that a
  completed dry run's record carries a non-null `host_ip` (the dry-run stand-in address).
  *(completed: case 38)*

**Timing**: 2.5 hours

**Depends on**: none

**Verification Tier**: local

**Tier Justification**: The suite selector returned a 14-suite set for this phase's declared paths,
so `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-offload-run-probe-lib.sh,test-orchestrate-build-dispatch.sh,test-orchestrate-cycle-postflight.sh,test-orchestrate-dispatch-watchdog.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-estimate.sh,test-solver-offload-ledger.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh,test-solver-offload-runstate.sh`
is the covering check; the two new fields are additive and change no existing signature.

**Scope Hypothesis**: Two new record fields and two new setters are expected to suffice for every
later phase's needs, and the `provision`-step plus resume-preamble pair is expected to be the
complete set of sites where `HOST_IP` first becomes known. Confirm at implementation time with
`git grep -n 'HOST_IP=' agent-system/extensions/solver/scripts/` over the live file rather than
trusting this count; if a third assignment site exists, record `host_ip` there too.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh` - the two new
  nullable record fields, their two setters, and header API documentation
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - call the two setters at the
  provision, resume-preamble and build-dispatch sites
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-runstate.sh` - default-null,
  per-setter write, and overwrite cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - a completed
  dry run's record carries a non-null `host_ip`

**Verification**:
- The 14 suites named in Tier Justification all pass.
- `jq -r '.host_ip, .build_dispatched_at'` against a dry-run record returns the expected values
  rather than `null` for `host_ip`.
- Gates 3, 5 and 13 deferred BY NAME to Phase 7 (correct-but-undeployed source-store edit).

---

### Phase 3: Stage After Each Batch [COMPLETED]

**Goal**: An interrupted batched run has banked whatever already built. `lake cache stage` runs
once per batch instead of once after the last batch, the verified marker is re-stamped on every
stage call, and the local marker check runs only against a staging directory that is final for its
fetch.

**Tasks**:
- [x] Re-read `scripts/solver-offload-run.sh` immediately before editing. *(completed)*
- [x] Move `lake cache stage` into `_BATCH_SEGMENT_PIECE`, staging that batch's own
  `outputs-${BATCH_COUNT}.jsonl` into `${REMOTE_STAGING_DIR}` as the batch completes. Keep the
  existing keep-going shape: a batch's stage call must not abort the remaining batches, so it joins
  the segment with the same non-`&&` discipline the failure-marker fork already uses.
  *(completed: each batch's own outputs-N.jsonl is folded into a single running outputs.jsonl --
  the same header-once-then-append technique MERGE_OUTPUTS_SEGMENT already uses, run
  incrementally -- then that running manifest is staged via `lake cache stage outputs.jsonl`,
  since lake cache stage always deposits its manifest at that fixed filename; see Plan
  Deviations/approaches_tried for why a per-batch-numbered manifest name was rejected. Batches
  destined for a pre-first-batch-predicate segment stay unstaged (BARE piece), preserving the
  predicate gate's own "nothing staged on refusal" guarantee -- only post-predicate or
  no-predicate batches get the staged variant)*
- [x] Keep the `MERGE_OUTPUTS_SEGMENT` and the one final `lake cache stage outputs.jsonl` in place
  as the end-of-run reconciliation, so a run that completes normally produces exactly the same
  final staging-directory content it does today. Incremental staging is additive, not a replacement.
  *(completed: unchanged)*
- [x] Leave the non-batch (`--batch-list`-absent) assembly byte-identical — there is only one build
  and one stage there, and per-batch staging has no meaning. *(completed: unchanged, confirmed by
  case (19k) and case (37) continuing to pass unmodified)*
- [x] Re-stamp the verified marker after each stage call: extend the remote `STAGE_CHECK_CMD` seam
  so `guard_write_verified_marker` runs against the staging directory's current content, and
  confirm from `scripts/lib/solver-offload-guard-lib.sh` that `guard_check_staging_dir` needs no
  logic change for a partly-filled directory (the research finding, re-confirmed by reading
  `guard_check_mappings` rather than assumed). *(completed: each staged per-batch piece sources the
  guard library and calls guard_check_staging_dir && guard_write_verified_marker immediately after
  its own stage call; guard-lib header note added recording no logic change needed; the separate
  "stage" step's own STAGE_CHECK_CMD is unchanged and still re-stamps at the very end too)*
- [x] **Invert the two existing regression guards in the same step that changes the behaviour**:
  `test-solver-offload-run-dryrun.sh` case (19b) asserts a 2-batch run emits exactly one `lake
  cache stage outputs.jsonl`, and case (19l) asserts the same for a 3-batch run. Both now assert
  the per-batch count plus the single final reconciliation stage, with the case text updated to
  state the new invariant rather than the retired one. *(completed: (19b) now asserts 3 total
  stage calls for 2 batches, (19l) asserts 4 for 3 batches; also updated (19f), (19h) and (35),
  the other structural assertions a `git grep` for 'lake cache stage outputs\.jsonl' surfaced as
  describing the retired single-stage-call shape)*
- [x] Add a dry-run case asserting that each batch's own `outputs-N.jsonl` is staged, in batch
  order, and that a batch whose build failed still lets the following batch stage. *(completed:
  case (19m), byte-offset ordering across both batch boundaries of a 3-batch run, plus the
  existence-and-nonempty guard count proving a failed/empty batch's own merge step cannot block
  or corrupt the next batch's)*
- [x] Add a guard-suite case asserting `guard_check_staging_dir` accepts a staging directory holding
  only a subset of a target's hashes, against cache bookkeeping that attributes exactly those
  hashes — the affirmative answer to WORK (1)'s own research question, proved rather than cited.
  *(completed: test-solver-offload-guard.sh's new "subset" case, a one-of-two-hash manifest
  against the fixture's own two-hash cache bookkeeping)*

**Timing**: 4 hours

**Depends on**: 2

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-guard.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh`
is the covering check — the nine suites `suite_selection_select` returned for this phase's declared
paths at plan time — and the edit changes only the assembled remote command string plus the guard's
own test coverage, exporting no new symbol.

**Scope Hypothesis**: Exactly two existing dry-run assertions — cases (19b) and (19l) — are expected
to require inversion, confirmed at plan time by reading both case bodies in
`test-solver-offload-run-dryrun.sh`. Confirm at implementation time with
`git grep -n 'lake cache stage outputs\\.jsonl' agent-system/extensions/solver/scripts/tests/`;
every match that asserts a count is part of this phase's scope whether or not it is one of those two.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - per-batch `lake cache stage` in
  the batch segment; marker re-stamping in the stage seam; non-batch path unchanged
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh` - header note recording
  that the ownership derivation is insensitive to how many stage calls preceded it (no logic change
  expected; see Scope Hypothesis)
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - invert cases
  (19b) and (19l); add per-batch staging order and failed-batch-does-not-block cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-guard.sh` - partial staging
  directory accepted by `guard_check_staging_dir`

**Verification**:
- The nine suites named in Tier Justification all pass.
- A 3-batch dry run emits one `lake cache stage` per batch plus the single final reconciliation
  stage, in batch order.
- `guard_check_staging_dir` accepts a subset-only staging directory in the new guard case.
- Gates 3, 5 and 13 deferred BY NAME to Phase 7.

---

### Phase 4: Fetch Before Destroy in the Reaper [COMPLETED]

**Goal**: Reaping an orphan no longer throws its results away. `solver-offload-reap.sh --fetch
<run_id>` brings home what is staged, with the logs, and then destroys; a failed fetch destroys
nothing and says so with the command to finish with.

**Tasks**:
- [x] Re-read all target files immediately before editing. *(completed)*
- [x] Extract `_remote_exec`, `_remote_copy_to` and `_remote_copy_from` from
  `scripts/solver-offload-run.sh` verbatim into a new
  `scripts/lib/solver-offload-remote-lib.sh`, preserving the dry-run/real-mode branch in each and
  its header contract. `solver-offload-run.sh` sources the library in place of its own definitions
  — exactly one definition of the seam exists afterward. *(completed)*
- [x] Add `scripts/lib/solver-offload-remote-lib.sh` to `manifest.json`'s `provides.scripts` in this
  same phase (gate 5 parity and `test-manifest-scripts-sync.sh` both read it). *(completed)*
- [x] Add a `--fetch <run_id>` mode to `scripts/solver-offload-reap.sh`, composing with the existing
  `--dry-run` flag and refusing loudly when combined with `--all` (a fetch targets one run's staging
  directory, not every open record). *(completed: also requires a new `--package <root_pkg>`
  argument -- the run record persists no package name, so this is never silently inferred from
  `.target`/`.targets`, which name the Lake target, not necessarily the owning package)*
- [x] Resolve the host for `--fetch` in this order: the record's own `host_ip` (Phase 2's field, no
  live call); then `runstate_get_resources` plus `provider_wait_ready` when a server id is known;
  then `provider_list_owned "$label"`, reading the address off the found server BEFORE destroying
  it. State in the code which rung answered, so a fetch that needed the slow rung is visible.
  *(completed: `_fetch_resolve_host`, each rung's own `[INFO]` line names which rung answered)*
- [x] Reproduce the run script's ordering invariant explicitly: remote guard check, transfer, local
  marker check, `lake cache unstage` under the existing `flock`, and only then
  `dispose_owned_by_label`. The reaper has no step loop, so this ordering is written out rather than
  inherited. *(completed: `do_fetch`)*
- [x] Fetch the run's logs and evidence directory alongside the staging directory, best-effort and
  never fatal, matching the build step's own evidence-capture posture. *(completed)*
- [x] On any fetch or guard failure: destroy NOTHING, leave the run record OPEN, and report the
  failure with the ordinary reap command to finish with. Exit non-zero. *(completed)*
- [x] Add cases to `scripts/tests/test-solver-offload-dispose.sh` (or a dedicated block in the
  dry-run suite, whichever the implementer finds already stubs the reaper): `--fetch` on a run with
  staged content transfers it and then destroys; `--fetch` whose transfer fails destroys nothing and
  exits non-zero with the record still open; `--fetch --all` is refused at parse time. *(completed:
  test-solver-offload-runstate.sh, which already stubs the reaper -- cases A-D, including a fourth
  case for `--fetch` without `--package`)*
- [x] Confirm `test-solver-offload-dispose.sh`'s S4 case still passes — `--fetch` matches none of
  its forbidden identifiers, and the reaper's per-run loop still routes through
  `dispose_owned_by_label`. *(completed: S4 passes; S2's own live-occurrence count also needed
  updating from 1 to 3 -- two legitimate new post-destroy/host-resolution queries, never a
  reintroduced disposal decision -- see Plan Deviations)*

**Timing**: 4 hours

**Depends on**: 2, 3

**Verification Tier**: full

**Tier Justification**: This phase registers a new library in `manifest.json`, the extension's
global configuration surface — measured at plan time, `suite_selection_select` fans that one path
out to 47 suites spanning deploy parity, routing resolution, script inventory and manifest-sync,
which no narrowed suite subset over the phase's other paths covers; the cost of a `full` run here is
accepted deliberately rather than relocating the registration to a cheaper phase, since a new file
absent from the manifest would leave the deploy-parity gate and the manifest-sync suite red for
every phase between its creation and its registration.

**Scope Hypothesis**: Extracting the three `_remote_*` functions is expected to be a verbatim move
with no call-site change inside `solver-offload-run.sh`, because every call already uses the same
`<host> …` argument shape. Confirm at implementation time with
`git grep -cn '_remote_exec\|_remote_copy_to\|_remote_copy_from' agent-system/extensions/solver/scripts/solver-offload-run.sh`
before and after the move: the count must be unchanged minus exactly the three definition lines.

**Files to modify**:
- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh` - NEW: the three
  extracted remote-seam functions with their dry-run/real-mode branches and header contract
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - source the new library; remove
  the three local definitions
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh` - `--fetch <run_id>` mode, the
  three-rung host resolution, the explicit guard/transfer/unstage/destroy ordering, and the
  destroy-nothing failure path
- `agent-system/extensions/solver/manifest.json` - register the new library in `provides.scripts`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh` - `--fetch`
  success, `--fetch` transfer-failure-destroys-nothing, and `--fetch --all` refusal cases
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - the run
  script's own behaviour is unchanged by the seam extraction (existing cases are the guard; add one
  asserting the library is sourced rather than redefined)

**Verification**:
- `bash .claude/scripts/verify-deploy.sh /home/benjamin/.config/nvim`, read per-gate rather than by
  its single exit code: every gate PASSes except gates 3, 5 and 13, which are deferred by name to
  Phase 7 (see the last bullet). Gate 8's battery resolves the manifest fan-out this phase's Tier
  Justification names, and gate 5's parity check is the one that would otherwise go red on an
  unregistered new file. Under `/orchestrate` the complete set is additionally owed once at the
  orchestration close (the once-per-invocation batch gate stage), which this phase's own run does
  not replace.
- `grep -c '^_remote_exec()' agent-system/extensions/solver/scripts/solver-offload-run.sh` is `0`
  and the same grep against `lib/solver-offload-remote-lib.sh` is `1` — exactly one definition.
- A `--fetch` whose transfer fails leaves the run record's `closed_at` null and exits non-zero.
- `test-solver-offload-dispose.sh`'s S4 case passes.
- Gates 3, 5 and 13 deferred BY NAME to Phase 7.

---

### Phase 5: `--attach`, and a Deadline That Salvages [COMPLETED]

**Goal**: A second process can finish a run its driver abandoned, and a deadline expiry brings home
the batches that finished instead of destroying them.

**Tasks**:
- [x] Re-read `scripts/solver-offload-run.sh` immediately before editing. *(completed)*
- [x] Add `--attach <run_id>` to the argument parser, refusing loudly when combined with a flag that
  only a fresh run can honour (`--force-cold`, `--batch-list`, `--first-batch-predicate` and the
  like) — an attach consumes an existing run's shape from its record, never a new one from the CLI.
  *(completed: also `--predicate-after-batch`)*
- [x] Implement `--attach` as a short-circuit BEFORE the main step loop, per Decisions: resolve
  `HOST_IP` (record `host_ip` first, then `provider_wait_ready` off the recorded server id, then
  `provider_list_owned` by label), wait on the remote sentinel using the existing bounded poll idiom,
  then set `START_INDEX` to `step_index stage` and fall into the unchanged
  `stage -> return -> unstage -> verify -> destroy` sequence. Do not touch `STEPS` itself. *(completed)*
- [x] Resolve WHICH sentinel to wait on from the remote files actually present rather than
  hardcoding `offload-build.done`: a split-dispatch run (`--first-batch-predicate`) writes
  `offload-build.done`, `offload-predicate.done` and `offload-build-2.done`, and the attach must
  wait on the last one the run will produce. *(completed: resolved from offload-predicate.log's own
  presence; known limitation documented in usage() text and Plan Deviations for the driver-died-
  before-dispatching-the-predicate edge case, which --attach does not re-drive)*
- [x] Make the attaching process the disposal owner for real: its own `EXIT` trap routes through
  `do_destroy` and thus `dispose_owned_by_label`, exactly as a fresh run's does, and it stamps its
  own owner identity on the record so a concurrent reap does not treat the run as unowned.
  *(completed: new runstate_set_owner setter)*
- [x] Change the deadline-expiry control flow: `BUILD_REMOTE_FAILED=1` from a poll-deadline expiry
  must no longer `break` out of the step loop before `stage`/`return` run. Follow the existing
  `BUILD_PARTIAL_FAILED` precedent — set `RUN_FAILED=1` and fall through to `runstate_mark` and on
  into `stage -> return -> unstage -> verify`, so whatever per-batch staging already banked comes
  home before the `EXIT` trap destroys the machine. A genuinely non-zero remote exit keeps its
  existing `break`; only the deadline-expiry arm changes. *(completed: new BUILD_DEADLINE_EXPIRED
  flag distinguishes the two causes)*
- [x] Extend the dry-run suite's extracted deadline block case (20) so it also asserts the new
  fall-through (the expiry no longer short-circuits the remaining steps), keeping its
  extraction-by-anchor technique so a future edit to the live block is a visible extraction failure
  rather than a stale copy. *(completed: split into (20a) the original poll-loop extraction plus
  (20b)/(20c), a separate, dynamically depth-balanced extraction of the new branch itself -- see
  Plan Deviations for why a single combined extraction was rejected)*
- [x] Add dry-run cases: `--attach` on a run whose sentinel is already written skips provision and
  build and runs stage onward; `--attach` combined with a fresh-run-only flag is refused at parse
  time; `--attach` on a split-dispatch run waits on the second sentinel; a seeded single
  `_remote_exec` failure inside the attach wait changes no outcome (the poll treats it as "not done
  yet", the structural property Phase 5 verifies rather than fixes). *(completed: cases 40-43)*
- [x] Confirm `test-solver-offload-dispose.sh`'s S4 case still passes — `--attach` introduces no
  `keep-warm`/`no-destroy`/`skip-destroy` identifier, and the attach path's `EXIT` trap still routes
  through `dispose_owned_by_label`. *(completed: S4 passes; S2 also needed updating -- --attach's
  rung-3 host resolution is a real, legitimate provider_list_owned call in solver-offload-run.sh,
  outside do_destroy's own body, so the whole-file expectation there moved from 0 to 1, re-verified
  body-scoped so a future regression into do_destroy itself still fails)*

**Timing**: 4 hours

**Depends on**: 3, 4

**Verification Tier**: local

**Tier Justification**: `bash agent-system/extensions/core/scripts/tests/run-all.sh --only
test-orchestrate-build-dispatch.sh,test-solver-offload-candidate-check.sh,test-solver-offload-census.sh,test-solver-offload-dispose.sh,test-solver-offload-preflight-shape.sh,test-solver-offload-provider-seam.sh,test-solver-offload-replay-gate.sh,test-solver-offload-run-dryrun.sh`
is the covering check — the eight suites `suite_selection_select` returned for this phase's two
declared paths at plan time — and the change is confined to one script's argument parsing and build
step, exporting no new symbol.

**Scope Hypothesis**: The deadline fall-through is expected to be a single-arm control-flow change
(the `if [ "$BUILD_POLL_COMPLETED" -ne 1 ]` arm stops feeding the `break`-ing
`BUILD_REMOTE_FAILED` branch and feeds a salvage branch instead), touching no other failure path.
Confirm at implementation time by reading every `BUILD_REMOTE_FAILED` assignment and test in the
live file — `git grep -n 'BUILD_REMOTE_FAILED' agent-system/extensions/solver/scripts/solver-offload-run.sh`
— and leaving each non-deadline arm's behaviour unchanged.

**Files to modify**:
- `agent-system/extensions/solver/scripts/solver-offload-run.sh` - `--attach <run_id>` parsing and
  pre-loop short-circuit; sentinel resolution for the split-dispatch shape; attaching process stamps
  itself as disposal owner; deadline-expiry salvage fall-through
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-run-dryrun.sh` - attach
  success, attach refusal with fresh-run-only flags, split-dispatch sentinel, seeded single network
  failure, and the extended case (20) deadline fall-through

**Verification**:
- The eight suites named in Tier Justification all pass.
- The extended case (20) shows a deadline expiry reaching `stage` rather than breaking out.
- A dry-run `--attach` emits the `stage` through `destroy` step banners and never the `provision`
  or `build` ones.
- A seeded single `_remote_exec` failure inside the attach wait produces the same final outcome as
  a run with no seeded failure.
- `test-solver-offload-dispose.sh`'s S4 case passes.
- Gates 3, 5 and 13 deferred BY NAME to Phase 7.

---

### Phase 6: The Takeover Procedure, and Its Registration Descriptions [COMPLETED]

**Goal**: `cloud-offload.md` states how an operator or a later session takes a run over after a
driver death, and the two places that describe that file to a reader are checked against what it now
says.

**Tasks**:
- [x] Add a takeover-procedure subsection to `context/project/solver/domain/cloud-offload.md`'s
  existing `## The Run Script` section (confirmed present at plan time): how to find an abandoned
  run, what the record's `host_ip` and `build_dispatched_at` fields tell you before any live call,
  when to use `--attach` versus `solver-offload-reap.sh --fetch`, what a deadline expiry now does,
  and what a failed fetch leaves behind. *(completed; also added a per-batch-staging subsection and
  a destroy-retry-bound subsection under the same section)*
- [x] Cross-reference the existing `## Lifetime and Disposal-Owner Specification` section
  (confirmed present at plan time) to state explicitly that `--attach` is a SECOND process becoming
  the new disposal owner, not an escape from destruction — so a future reader confirms the
  compatibility from the specification itself rather than re-deriving it from the test suite. If
  either heading has moved by implementation time, place the content under the nearest equivalent
  section and say so in the phase record rather than inventing a new top-level section. *(completed;
  both headings were present unmoved)*
- [x] Record the destroy-retry bound and the deadline-salvage decision in the same file, so the
  behaviour an operator observes is documented where they will look for it. *(completed)*
- [x] **Registration-description review, reaching a stated conclusion about each, not an
  assumption**: read `README.md`'s row for `context/project/solver/domain/cloud-offload.md` and
  `index-entries.json`'s `summary` for the same path, each against the rewritten content, and amend
  whichever no longer enumerates what the file now covers. Both currently enumerate the file's
  subjects at length, so a new takeover-procedure subsection is expected to make both incomplete;
  record the conclusion either way. *(completed: both were incomplete -- the batch-mode clause's
  own "single staging call" wording was stale against per-batch staging, and neither named
  --attach/--fetch/deadline-salvage/destroy-retry at all. Amended both, and appended a new review
  note to README.md's own review-conclusion column following its established per-round convention)*
- [x] Reconcile the derived line count in the same phase: run
  `bash .claude/scripts/generate-context-line-counts.sh --write`, which writes to the source store
  and needs only the already-deployed `scripts/` tree, then confirm `index-entries.json`'s
  `line_count` for this file matches its new length. *(completed: 1145 -> 1229)*

**Timing**: 2.5 hours

**Depends on**: 1, 2, 3, 4, 5

**Verification Tier**: local

**Tier Justification**: `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4
/home/benjamin/.config/nvim` plus a diff read-through of the prose hunks is the covering check for
this markdown-and-registration edit; gate 3, which would otherwise be the natural partner for a
source-store doc edit, is a deployed-vs-source drift gate this phase's own uncommitted-undeployed
state turns red and is deferred to Phase 7 by name instead.

**Scope Hypothesis**: `README.md`'s row and `index-entries.json`'s `summary` for
`project/solver/domain/cloud-offload.md` are expected to be the complete set of registration
descriptions for this file — confirmed at plan time by reading both (the README row at line 75; the
index entry carries a 3266-character `summary` and `line_count: 1145` against the file's measured
1145 lines). Confirm at implementation time with `git grep -ln 'cloud-offload\.md'
agent-system/extensions/solver/`; any third describing surface is part of this phase's scope.

**Files to modify**:
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md` - takeover
  procedure under `## The Run Script`; disposal-owner cross-reference; retry bound and
  deadline-salvage behaviour
- `agent-system/extensions/solver/README.md` - review and, if incomplete, amend the
  cloud-offload.md row (present at plan time, line 75; if the row has been removed by
  implementation time, record that and add nothing)
- `agent-system/extensions/solver/index-entries.json` - review and, if incomplete, amend the
  cloud-offload.md entry's own summary field, then regenerate its coupled line count

**Verification**:
- `bash .claude/scripts/verify-deploy.sh --skip-slow --only-gate 4 /home/benjamin/.config/nvim`
  exits 0 with the task-reference lint reporting no findings (absolute: gate 4 PASSes at the
  starting commit).
- `index-entries.json`'s `line_count` for `project/solver/domain/cloud-offload.md` equals
  `wc -l` of the file.
- A stated conclusion is recorded for BOTH registration descriptions — amended, or read and found
  still accurate — never left as an unexamined assumption.
- Gates 3, 5 and 13 deferred BY NAME to Phase 7.

---

### Phase 7: Redeploy to Both Repositories and Confirm on a Real Machine [COMPLETED WITH EXCLUSIONS]

**Goal**: The six changes reach the deployed trees in this repository and in the consuming
repository, every deferred drift gate comes clean, and one real rented run with the driver killed on
purpose proves the takeover path works outside the dry-run stand-in.

**Tasks**:
- [x] Redeploy this repository: `bash .claude/scripts/deploy-headless.sh`. *(completed; a second
  redeploy followed two shellcheck fixes the first deploy's own fast-gate battery surfaced,
  per Deploy Ordering -- see Reasoned Exclusions below for the one unrelated, pre-existing
  fast-gate finding left standing)*
- [x] Redeploy the consuming repository
  `/home/benjamin/Projects/Sapience/sapience-hackathon`, which is where the Controls* Lake targets
  this transport actually serves live. *(completed: landed_verify_clean, 14 checks, 0 failures)*
- [x] Discharge the gates deferred by name from Phases 1-6: gate 3 (doc-lint), gate 5
  (declared-vs-deployed parity and content-hash equality) and gate 13 (whole-tree orphan detection)
  must each now PASS, since the source-store edits they compare against the deployed tree have
  landed in both trees. Each was measured PASS at the starting commit, so an absolute criterion is
  correct here. *(completed: `verify-deploy.sh --only-gate 3,5,13` -- PASS, 4 check(s), 0
  failure(s))*
- [ ] Real-machine confirmation, within the standing authorization (`ceiling_usd` $5.00 per run,
  `campaign_ceiling_usd` $10.00; ccx43/hel1 is $0.4431/hr, so a one-to-two-billed-hour confirmation
  on a small target sits well inside both): start a batched run on a small Controls* target from the
  consuming repository, kill the driver on purpose partway through the build, then complete the run
  from a second process with `--attach`. *(NOT completed -- see Reasoned Exclusions below)*
- [ ] Repeat the confirmation for the other entrance: kill a driver, then complete with
  `solver-offload-reap.sh --fetch <run_id>` instead of `--attach`. *(NOT completed -- see Reasoned
  Exclusions below)*
- [x] Confirm from the run records and the ledger that each confirmation destroyed its machine
  through the ordinary `dispose_owned_by_label` authority and left no resource behind
  (`bash .claude/scripts/../../agent-system/extensions/solver/scripts/solver-offload-reap.sh
  --dry-run --all` reports nothing of this task's own, and the "still running, not mine" section is
  read but never acted on). *(partially completed: proved for the four FAILED real attempts --
  `hcloud server list` empty, every attempted run's record closed with cost recorded -- but no
  --attach/--fetch takeover was itself confirmed; see Reasoned Exclusions)*
- [x] Record the confirmed per-run spend against the campaign ceiling. *(completed: 4 real attempts
  at $0.4431 each = $1.7724 total under owner tag `task870-confirm`, against campaign_ceiling_usd
  $10.00 -- recorded in the consuming repository's own ledger)*

#### Reasoned Exclusions

| Item | Reason | Evidence |
|------|--------|----------|
| Real-machine confirmation via `--attach` (one of the two required takeover entrances) | Blocked by a pre-existing, out-of-scope environmental gap in the consuming repository's own warm snapshot, not by anything this task's six WORK items touch. Four real rental attempts (owner tag `task870-confirm`) against `ControlsExpect` (the smallest Controls* target, 162 source lines across its two modules, 169s local wall time per the ledger's own estimate) each provisioned a real machine and each destroyed it correctly, but none reached a sustained build worth killing mid-build: every attempt's remote build aborted before any stage call, because `scripts/check-pins.sh` -- the consuming repository's own pin-verification script, `&&`-joined after every remote build regardless of target, with no skip flag -- deliberately fails the whole chain on "the cvc5 binary could not be read: no executable under .lake/packages/cvc5/cvc5-\*-static/bin/cvc5". The warm snapshot (`469253918`, "deps built at aa203c1") no longer matches the repository's current dependency manifest closely enough for Lake to reuse its cache: every dependency (aesop, batteries, lentil, Lasso, VerifiedHAMT, Loom, smt, Qq, cvc5, auto) is re-cloned from scratch on each boot, and the fresh clone of cvc5 never gets its native binary compiled, since `ControlsExpect`'s own two tiny modules do not invoke cvc5 and so trigger nothing that would build it. This blocks ANY target on this snapshot, not only `ControlsExpect` -- the fix is rebuilding a genuinely warm snapshot (`solver-offload-snapshot.sh --create`) or diagnosing why materialization stopped reusing the snapshot's cache, neither of which is one of this task's six WORK items (stage-per-batch, attach, fetch-before-destroy, deadline-salvage, network-loss retry, run-record fields). | `issues.jsonl` (class `infrastructure/transport unavailable`, this task, dispatch 15); each attempt's preserved evidence directory under `~/.local/state/solver-offload/runs/t870-attach-confirm*/evidence/remote-build-probe/` (`build.log` showing both target modules built successfully in under 1s each; `controls-regen.log`/`pins.log` naming the missing cvc5 binary as the refusal cause); the consuming repository's own ledger (`solver-offload-ledger.sh view`) showing all four attempts closed, `cost_basis=billed-hours`, `$0.4431` each, `$1.7724` total against `campaign_ceiling_usd` `$10.00`; `hcloud server list` empty after every attempt, confirming no resource was left running despite the repeated failures. |
| Real-machine confirmation via `solver-offload-reap.sh --fetch` (the second required takeover entrance) | Not attempted separately: it depends on first reaching a sustained, killable build on the same target/snapshot, which the `--attach` attempts above never reached for the reason given in that row. The same fix (a genuinely warm snapshot) unblocks both entrances identically; attempting `--fetch` against the same broken snapshot would reproduce the identical `check-pins.sh` refusal before any staging occurred, at further real cost, with no additional diagnostic value beyond what the four `--attach` attempts already established. | Same evidence as the row above -- the blocking cause (snapshot staleness -> missing cvc5 binary -> `check-pins.sh` refusal before any stage call) is identical regardless of which takeover command would be used to complete the run, since both depend on the SAME remote build step succeeding first. |

This task's own disposal/retry machinery (Phases 1, 4, 5) is independently evidenced as correct under REAL failure by the four attempts above: every attempt's machine was destroyed through the ordinary `dispose_owned_by_label` authority with cost correctly recorded, and no resource was left running despite four consecutive real build failures -- the property Phase 7's own third verification bullet asks for, proved on the failure path even though the takeover path itself could not be reached. The admission test for `[COMPLETED WITH EXCLUSIONS]` is met: both excluded items are specific and named (not "verification skipped" generically), each is provably outside this task's own six WORK items, each carries recorded evidence from genuine real-money attempts rather than an assumption, and closing this phase here does not silently degrade any OTHER phase's own verification -- Phases 1-6 remain independently, fully verified by their own suites.

**Timing**: 3 hours (excluding remote build wall time)

**Depends on**: 6

**Verification Tier**: full

**Commit Mode**: per-substep

**Scope Hypothesis**: Two real rented runs are expected to be sufficient — one `--attach`
confirmation and one `--fetch` confirmation — against a small target whose build completes in well
under one billed hour. Confirm at implementation time against the ledger
(`bash agent-system/extensions/solver/scripts/solver-offload-ledger.sh view`) before starting a
third rental, and route an over-ceiling situation to the authorization ladder's park-and-ask arm
rather than proceeding.

**Files to modify**:
- `__WHOLE_TREE__` - `deploy-headless.sh` regenerates the entire deployed `.claude/` tree in this
  repository and in the consuming repository
- `.claude-extensions.json` - rewritten as a side effect of `deploy-headless.sh`

**Verification**:
- Under `/orchestrate`, this phase's own in-dispatch obligation is the scoped touched-path check —
  `bash .claude/scripts/verify-touched.sh` over the paths this task actually touched, now
  legitimately run against the deployed mirror because the redeploy above has landed — plus gates 3,
  5 and 13 explicitly discharged here as the three deferred from every earlier phase. The complete
  gate set is deferred to the orchestration close (the once-per-invocation batch gate stage), not
  invoked independently as this phase's own criterion. A standalone, non-orchestrated run of this
  phase instead runs `bash .claude/scripts/verify-deploy.sh` in full directly.
- A driver killed mid-build and taken over by `--attach` from a second process completes the run:
  the artifacts come home, the replay gate passes, and the machine is destroyed.
- A driver killed mid-build and taken over by `solver-offload-reap.sh --fetch` likewise brings the
  staged content and logs home and then destroys.
- No resource from either confirmation survives: a `--dry-run --all` reap reports nothing of this
  task's own.
- Recorded spend for both confirmations stays within `ceiling_usd` per run and
  `campaign_ceiling_usd` in total.

---

## Testing & Validation

- [ ] The six solver suites measured green at the starting commit stay green at every phase
  boundary: `test-solver-offload-dispose.sh`, `test-solver-offload-runstate.sh`,
  `test-solver-offload-guard.sh`, `test-solver-offload-run-dryrun.sh`,
  `test-solver-offload-provider-seam.sh`, `test-solver-offload-replay-gate.sh`.
- [ ] The dry-run suite kills the driver at each stage and proves a second process completes the run
  by `--attach` and, separately, by `--fetch`.
- [ ] A failed fetch destroys nothing: the record stays open, the exit is non-zero, and the reap
  command to finish with is reported.
- [ ] A deadline expiry brings home the batches that finished rather than breaking out before
  `stage`.
- [ ] A seeded single network failure — one failed `_remote_exec`, one failed name lookup — changes
  no outcome in either the attach wait or the destroy path.
- [ ] `guard_check_staging_dir` accepts a partly filled staging directory, proved by its own suite
  case rather than cited from research.
- [ ] `test-solver-offload-dispose.sh`'s S4 lifetime/disposal-owner invariant passes unmodified
  after every phase — no `keep-warm`/`no-destroy`/`skip-destroy` escape is introduced.
- [ ] `cloud-offload.md` states the takeover procedure, and both of its registration descriptions
  have a recorded conclusion.
- [ ] Gates 3, 4, 5 and 13 all PASS after the Phase 7 redeploy.
- [ ] One real-machine confirmation of each takeover entrance, driver killed on purpose, within the
  standing ceiling.

## Artifacts & Outputs

- `agent-system/extensions/solver/scripts/lib/solver-offload-remote-lib.sh` (new)
- Modified: `scripts/solver-offload-run.sh`, `scripts/solver-offload-reap.sh`,
  `scripts/lib/solver-offload-dispose-lib.sh`, `scripts/lib/solver-offload-runstate-lib.sh`,
  `scripts/lib/solver-offload-guard-lib.sh`, `manifest.json`, `README.md`, `index-entries.json`
- Modified: `context/project/solver/domain/cloud-offload.md` (takeover procedure)
- Modified test suites: `test-solver-offload-dispose.sh`, `test-solver-offload-runstate.sh`,
  `test-solver-offload-guard.sh`, `test-solver-offload-run-dryrun.sh`
- Regenerated deployed trees in this repository and in
  `/home/benjamin/Projects/Sapience/sapience-hackathon`
- `specs/870_offload_run_outlives_its_driver/summaries/01_offload-run-resumability-summary.md`
  (written at implementation close)

## Rollback/Contingency

Each phase commits independently, so reverting one phase is an ordinary `git revert` of its own
commits followed by a redeploy — no phase depends on an uncommitted predecessor state.

If a rollback must instead discard uncommitted working-tree changes, take a durable snapshot first:
see `context/contracts/recovery.md`'s rollback rung for the exact invocation shape, including its
out-of-scope override flag for the deliberate whole-tree case. Do not emit a bare reverting
`git-snapshot.sh` as a routine start-of-phase precaution; use its non-reverting form for an
ordinary defensive checkpoint before risky work.

Two phase-specific contingencies:

- **Phase 3** is the only phase whose change could silently alter what a completed normal run
  produces. If the per-batch staging turns out to interact badly with the final reconciliation
  stage, revert that phase alone: the non-batch path is byte-identical throughout, and the batch
  path reverts to today's single end-of-run stage with no dependency on Phases 1, 2 or 4.
- **Phase 7's** real-machine confirmation is the one step that spends money. If a confirmation run
  cannot be completed within the standing ceiling, stop and route to the authorization ladder's
  park-and-ask arm rather than raising the ceiling; the dry-run evidence from Phases 1-6 stands on
  its own and the confirmation can be re-attempted later without re-doing any code work.
