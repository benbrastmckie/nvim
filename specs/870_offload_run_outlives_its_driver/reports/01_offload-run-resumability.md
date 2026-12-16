# Research Report: Task #870

**Task**: 870 - Let a rented run survive the death of the session driving it: stage per batch, attach, and fetch before destroying
**Started**: 2026-12-16T13:59:00Z
**Completed**: 2026-12-16T14:40:00Z
**Effort**: 1 week
**Dependencies**: Task 860
**Sources/Inputs**:
- Evidence logs and recovered artifacts under the consuming repository's
  `specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
- `agent-system/extensions/solver/scripts/solver-offload-run.sh`, `solver-offload-reap.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-{runstate,guard,dispose,provider,provider-hetzner}-lib.sh`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh`
**Artifacts**:
- This report
**Standards**: report-format.md, subagent-return.md

## Executive Summary
- All six WORK items have a precise, already-identified home in the existing transport; none
  require new architecture, only extending the nine-step stage machine
  (`preflight -> provision -> sync -> build -> stage -> return -> unstage -> verify -> destroy`)
  that `solver-offload-run.sh` already implements.
- The transport already has a partial re-entry mechanism (`--run-id` resume, driven by
  `phase_reached`) that `--attach` can build on rather than duplicate — but a naive reuse of that
  mechanism is unsafe for the actual failure mode this task is fixing: a driver dying mid-`build`
  leaves `phase_reached` at `"provision"`, so an ordinary resume would re-run `sync` (which does
  `rm -rf` on the remote repo clone) and re-dispatch a fresh `build` on top of a possibly
  still-running remote process.
- The run record (`run.json`) has a real, specific gap behind WORK item (6): it never persists
  the host IP (always re-resolved live via `provider_wait_ready`) and has no field distinguishing
  "build dispatched, not yet confirmed done" from "build step fully completed." This is why a
  hand-written watcher script, not a supported path, had to exist to answer "is this machine
  still working."
- `provider_destroy` (Hetzner adapter) and `dispose_owned_by_label` (the shared disposal
  authority) have **zero** retry logic today — a single failed `hcloud server delete` call is
  reported and never retried automatically. This is the literal mechanism behind "the measured
  run's destroy failed on `lookup api.hetzner.cloud: no such host` and was never tried again."
- `lake cache stage` is called exactly once, baked into the tail of the assembled remote
  `BUILD_CMD`/`BUILD_CMD_2` string, after the batch loop (or merge segment) completes — confirmed
  directly in the script text, matching the dispatch's description of item (1) exactly.
- The existing "Lifetime and Disposal-Owner Specification" in `cloud-offload.md`, and its
  machine-checked guard (`test-solver-offload-dispose.sh`'s S4 case), do **not** block `--attach`:
  the invariant forbids a no-destroy/keep-warm escape hatch, not a second entry point that still
  destroys through the same `dispose_owned_by_label` authority on its own exit. `--attach` changes
  who the current disposal owner is, never whether one exists at the end.

## Context & Scope

The task asks for six WORK items against the solver extension's cloud-offload transport, aimed at
making a rented run resumable by a *different* process than the one that started it, motivated by
a real incident (a driver's Fable quota death 45 minutes into an offload run, recovered only by
two hand-written stand-in scripts, costing $7.0896 over 16 billed hours for one usable module of
four). This report investigates, for each WORK item, where in the real codebase the change
belongs, what already exists that can be reused, and what would have to be built. It also
confirms that the task's stated edit target (`agent-system/extensions/solver/` in this
repository, redeployed via `deploy-headless.sh` to the consuming repository) is correct and that
no stub or in-progress work for `--attach`/`--fetch` exists yet (`grep` for both found nothing).

Out of scope, per the dispatch's own "Not in scope" framing in the recovered draft: the
`InstanceSettlement`/`InstanceAll` OOM itself (a controls-domain pinning/sizing problem, already
handled by the memory-profile work documented in `cloud-offload.md`'s "Remote Memory Profile"
section) and the SSH host-key churn hygiene item. These are both accurately excluded by the task
description and this report does not re-open them.

## Findings

### Codebase Patterns

**The nine-step stage machine and its resume mechanism** (`solver-offload-run.sh:429-460` for
`STEPS`/`step_index`, `:378-408` for the resume preamble). Each step calls `runstate_mark` on
completion; `phase_reached` is a last-write-wins pointer. Re-invoking the script with the same
`--run-id` sets `START_INDEX = step_index(phase_reached) + 1` and begins there. Crucially,
`:386-408` already handles the one thing a resumed invocation needs that a fresh one does not:
re-resolving `HOST_IP` from the recorded server id via `provider_wait_ready`, because that
variable is normally only ever set inside the `provision` step's own body. This was itself fixed
after a live incident ("an earlier version of this script resumed straight into `build` with
`HOST_IP` still empty"), confirming the transport's authors already anticipated out-of-band
resumption as a real need, just not yet as a public, driver-independent flag.

**Why plain resume is unsafe for this task's actual failure mode.** The build step only calls
`runstate_mark "$RUN_ID" "build"` at line 990, *after* its local poll loop observes the remote
sentinel file (`REMOTE_SENTINEL`, written by the backgrounded `setsid nohup bash -c '...; echo $?
> sentinel'` at line 836). A driver killed mid-poll (exactly the measured incident) never reaches
line 990, so `phase_reached` is still `"provision"`. A plain `--run-id` resume from `"provision"`
would start at `"sync"` (`:590`, `_remote_exec "$HOST_IP" "rm -rf ${REMOTE_REPO_DIR} && ..."`),
destroying the already-cloned remote repo the in-flight (or already-finished) build used, and
would then re-dispatch a brand new `build` command — racing against, or discarding, whatever the
orphaned remote build already produced. WORK item (2)'s own framing ("skips provision and build,
waits for the remote sentinel") is precisely the correction needed: `--attach` must be a distinct
code path that jumps straight to polling the existing sentinel (reusing the exact poll loop at
`:842-864`) rather than reusing the generic `phase_reached`-driven `START_INDEX` resume.

**WORK (1) — stage per batch.** Confirmed directly in the assembled remote command strings.
Non-batch mode (`:757`): `... && lake build -o outputs.jsonl --package P T && ... && lake cache
stage outputs.jsonl $REMOTE_STAGING_DIR` — one build, one stage, chained with `&&`. Batch mode
(`:752`/`:754`): the per-batch loop (`:707`, `_BATCH_SEGMENT_PIECE`) runs `lake build -o
outputs-${N}.jsonl ... || echo ... >> failed-modules.log` KEEP-GOING per batch, but the
`MERGE_OUTPUTS_SEGMENT` (`:742`) that concatenates all `outputs-N.jsonl` into one `outputs.jsonl`,
and the single `lake cache stage outputs.jsonl $REMOTE_STAGING_DIR`, both run exactly once, after
every batch has been attempted. This matches the task description's defect exactly: "an
interrupted run has nothing staged" until the very end, regardless of how many batches already
succeeded.

**WORK (1)'s own research question — does `guard_check_staging_dir` accept a partial stage?**
Traced in `lib/solver-offload-guard-lib.sh`. The guard's mechanism (`guard_check_mappings`) reads
`<staging_dir>/outputs.jsonl` line by line and, for each `[hash, cacheFile]` record, checks
whether `<cache_dir>/outputs/<root_pkg>/<hash>.json` exists — i.e. whether the *remote's own*
Lake cache bookkeeping (populated incrementally as each module is actually built) already
attributes that hash to the root package. This check has **no dependency on how many stage calls
preceded it or how much of the target has been built** — it validates whatever hashes are
*currently* in `outputs.jsonl` against whatever bookkeeping *currently* exists under
`cache_dir/outputs/`. A staging directory containing only batch 1's and batch 2's hashes (batches
3-4 not yet run) passes exactly the same way a complete one does, because every hash it does
contain is already real, already-built, already-attributed content. This settles the research
question affirmatively: moving `lake cache stage outputs-N.jsonl $REMOTE_STAGING_DIR` inside the
per-batch loop (so the staging directory accumulates incrementally — `lake cache stage` appends
into an existing target directory rather than replacing it, per Lake's own documented behavior)
needs no change to the guard at all. The one caveat: `guard_write_verified_marker` stamps a
sha256 of `outputs.jsonl` *at the moment it is called*; if staging happens per batch, the marker
must be re-stamped after each stage call (or once, after the last stage call that will run before
destruction) so it always matches the staging directory's current content — this is a sequencing
detail for implementation, not a guard-logic change.

**WORK (2) — attach.** As established above, the correct shape is not "resume from
`phase_reached`" but a dedicated flag that: (a) resolves `HOST_IP` the same way the existing
resume preamble does (`provider_wait_ready` off the recorded server id, falling back to the
label query per the dispatch's own phrasing, since `provider_list_owned` is always available even
when the record's id was never resolved — see WORK (6) below for why the record alone cannot
always supply the id); (b) skips `sync` and does **not** redispatch `BUILD_CMD` — it jumps
directly into the existing poll loop (`:842-864`) against the sentinel files that are either
already written (build finished while nobody was watching) or will be shortly (build still
running); (c) falls through into the unchanged `stage -> return -> unstage -> verify -> destroy`
steps. This is additive to the existing step-dispatch `for` loop, not a rewrite of it: it can be
expressed as a new synthetic resume point (e.g. `RESUME_FROM="attach-wait"`) that `step_index`
recognizes specially, or as a short-circuit before the main loop that performs the wait and then
sets `START_INDEX` to the `stage` step's index. Either way, the nine-step machine itself does not
change shape.

**WORK (3) — fetch before destroy.** Confirmed: `solver-offload-reap.sh` contains no `rsync`,
`scp`, or any reference to `REMOTE_STAGING_DIR`/staging transfer at all (`grep` for `_remote_copy`
and `rsync` in the reaper returns nothing). The only transfer logic anywhere in the extension is
`_remote_copy_from` inside `solver-offload-run.sh` itself (`:291-299`), called from the `return`
step (`:1031`). `--fetch <run_id>` therefore needs to borrow that same function (or the `return`
step's body directly) plus the `stage`/`unstage` steps' guard calls, exactly as the recovered
draft's F1 sketches, and exactly as the hand-written `ph9-fetch-reap.sh` stand-in already did by
hand (remote guard -> rsync -> local marker check -> `lake cache unstage` under the existing
`flock` -> `solver-offload-reap.sh <run_id>` for the actual destroy). The **ordering invariant**
the draft calls load-bearing is already structurally respected by the existing script's own
step order (`stage` and `return` both run, and both can fail-closed, strictly before `destroy` is
ever reached in the main loop) — `--fetch` inside the reaper needs to reproduce that same
ordering explicitly, since the reaper today has no steps at all, only `dispose_owned_by_label`.

**The reaper's `run_id` IP-resolution gap, confirmed.** The draft's "open question for research"
— whether `_remote_copy_from` can get a `HOST_IP` for an orphaned run whose `run.json` never
received a resolved id — is answered by the same mechanism WORK (2) uses:
`runstate_get_resources` plus `provider_wait_ready` when an id is known, and
`provider_list_owned "$label"` (already unconditionally queried by `dispose_owned_by_label`) when
it is not — Hetzner's `server list --selector` returns the id even for a record whose local id
was never captured. Nothing new needs to be invented here; `--fetch` can resolve `HOST_IP`
through the identical path `do_destroy`/`dispose_owned_by_label` already use to find resources to
destroy, just reading the IP off the found server before destroying it rather than after.

**WORK (4) — the deadline.** Confirmed at `:857-864`: when `BUILD_DEADLINE_SECONDS` expires with
neither sentinel value observed, the run is recorded `BUILD_REMOTE_FAILED=1` and falls through
(no `break`) to `runstate_mark "$RUN_ID" "build"` and on into `stage -> return -> unstage ->
verify`. **This already brings home what is staged** under the *non-batch* path, because in that
path the single `lake cache stage` call is baked into `BUILD_CMD` itself and only completes if
`lake build` already finished — so a deadline-expiry case under non-batch mode means `stage` never
actually populated anything remote-side to fetch (the chain never reached `&& lake cache stage`),
and the local `stage` step's guard call (`:1013`) will legitimately refuse an empty/absent
staging directory. Under **batch mode**, this already works correctly in the sense that whatever
batches *did* complete before the deadline will have had their outputs captured by WORK (1)'s
per-batch staging (once implemented) — the deadline-expiry path and the per-batch-staging path
are the same mechanism from two different triggers (impatience vs. driver death), and WORK (1)
is therefore also most of WORK (4)'s fix. The piece WORK (4) adds beyond WORK (1): the remote
`setsid nohup` build process is **not killed** when the local deadline fires — only the local poll
gives up. That remote process keeps running and keeps staging additional batches after the local
side has already moved on to `stage`/`return`/`destroy`, which would destroy the machine out from
under a build that is, from the remote's perspective, still legitimately working. This is the
same race `--attach` exists to prevent, approached from the opposite direction — a deadline
expiry should arguably hand off to the `--attach` wait rather than proceeding straight to
`destroy`, or should make an explicit choice (documented, not implicit) between "destroy now with
whatever is staged so far" and "leave the machine for a later `--attach`."

**WORK (5) — network loss.** Two structurally distinct mechanisms, confirmed as different:

1. **Polling tolerance is already correct for the build-wait and readiness-wait loops.**
   `_remote_exec` (`:268-275`) and `provider_wait_ready` (`provider-hetzner.sh:206-234`) are
   called inside bounded `while` loops that treat *any* failure (DNS, transient SSH drop, a
   not-yet-ready port) identically to "not done yet" and simply `sleep` and retry until the
   deadline — there is no first-failure-abort anywhere in these loops today. The dispatch's own
   corroborating evidence ("Watcher logged `ssh miss 1/5 (transient?)` at 21:27 and recovered")
   was observed in the **hand-written stand-in script**, not in the production transport — the
   production transport's poll loops already have this property structurally, by never
   distinguishing failure from "still waiting." No change is needed here; WORK (5)'s poll-loop
   half may already be satisfied by the existing code, pending the dry-run suite's explicit test
   of a seeded single network failure (the task's own "Done When" criterion), which would newly
   *verify* rather than *fix* this.
2. **Destroy has zero retry, confirmed as the real gap.** `provider_destroy` (Hetzner adapter,
   `provider-hetzner.sh:261-275`) is a single `_hetzner_hcloud server delete "$id"` call with no
   loop, no retry, no backoff. `dispose_owned_by_label` (`dispose-lib.sh:218-230`) calls it exactly
   once per target and reports `[ERROR] ... finish with: bash <reap_hint>` on failure — it never
   retries itself, and nothing else retries it automatically afterward (a human or a future
   scheduled sweep must re-invoke the reaper by hand). This is the literal mechanism behind "The
   measured run's destroy failed on `lookup api.hetzner.cloud: no such host` and was never tried
   again": there is no automatic retry anywhere in the call chain. The fix belongs in
   `dispose_owned_by_label`'s destroy call (provider-agnostic: a bounded N-consecutive-failure
   retry with a short backoff around the single `provider_destroy` call), not in the
   Hetzner-specific adapter, consistent with the adapter-seam design documented in
   `cloud-offload.md`'s "The Adapter Seam" section (only `provider-hetzner.sh` may name the
   provider; a retry policy is provider-agnostic orchestration, not a provider capability).

**WORK (6) — the record.** Two concrete, confirmed gaps in `run.json`'s schema
(`lib/solver-offload-runstate-lib.sh`):
- **No host address is ever persisted.** `runstate_record_resource` stores only `{type, value,
  id_known}` — `value` for a `server` resource is the provider-assigned *id*, never its IP.
  `HOST_IP` is re-resolved live, every time, via `provider_wait_ready` (a real, billable-latency
  API round-trip plus an authenticated SSH probe) from that id. A process that wants to know "is
  this machine reachable" without attaching the full weight of `provider_wait_ready`'s SSH-auth
  requirement currently cannot — there is no cheap, local answer.
- **No "build ended" signal independent of the driver's own poll.** `phase_reached` only reaches
  `"build"` when the driving process's own local loop happens to observe the sentinel
  (`:845-854`); the remote sentinel file itself is the only durable truth, and it is only
  reachable by live SSH. A record field such as `build_dispatched_at` (written the instant the
  `setsid nohup` command is issued, `:836`, before the poll loop even starts) would let a later
  process (a sweep, `--attach`, `--fetch`) distinguish "a build was dispatched and we don't yet
  know its outcome" (worth an SSH check) from "no build was ever dispatched for this run" (not
  worth checking) without any live call at all — this is a narrower, achievable version of the
  task's "distinguish an idle machine from a working one" than attempting to track build
  completion state purely locally, which would always be stale relative to the remote sentinel
  regardless of what is recorded.

### Generated/Derived Companion Surfaces

The deployed `.claude/` mirror in this repository and in the consuming repository
(`/home/benjamin/Projects/Sapience/sapience-hackathon`) is regenerated from this source store via
`deploy-headless.sh` — any edit under `agent-system/extensions/solver/` landing in this task's
implementation phase forces a redeploy to both locations, exactly as the task description already
states. No other generated/derived surface was identified: `offload-pricing.json`/`.md` are
hand-maintained rate-card data, not generated from the scripts; the test suite
(`scripts/tests/test-solver-offload-*.sh`) is hand-authored and will need new cases added
directly (`--attach`, `--fetch`, per-batch staging, destroy-retry, deadline-then-fetch, network
seeded failure) rather than regenerated from anything.

## Decisions

- **`--attach` is a new, dedicated resume path, not a reuse of the generic `phase_reached`-driven
  `--run-id` resume.** The generic resume is correct for a run that completed each step in order
  under one continuous driver and is merely being continued after a clean restart between steps;
  it is unsafe for the actual failure mode (driver dies mid-`build`) because it would re-run
  `sync` (destructive `rm -rf` on the remote clone) and redispatch `build` on top of a possibly
  still-running remote process. `--attach` must short-circuit directly into the existing
  sentinel-poll loop.
- **Destroy retry belongs in `dispose_owned_by_label`, not in the Hetzner adapter.** This keeps
  the fix provider-agnostic, consistent with the fourteen-function adapter-seam contract that
  restricts provider-naming knowledge to exactly one file.
- **WORK (1) (stage per batch) and WORK (4) (deadline brings home what is staged) are the same
  underlying mechanism triggered two different ways** (driver death vs. deadline impatience), and
  should be designed together even if implemented as separate, batchable file-scope changes
  against the same script.
- **The guard (`guard_check_staging_dir`) needs no logic change for incremental staging** — its
  ownership check is structurally insensitive to how many stage calls preceded it. Only the
  verified-marker's re-stamping sequence needs explicit handling.

## Recommendations

1. **Batch F1+F2 (fetch-before-destroy, stage-per-batch) as one implementation group**, as the
   recovered draft itself proposes, since they share `solver-offload-run.sh`/`solver-offload-reap.sh`
   file territory and neither is independently useful without the other (fetch of an empty
   staging dir vs. staged artifacts nothing can retrieve).
2. **Batch F3+F4 (attach, deadline-then-fetch) together**, since both touch the same `build` step
   poll-loop machinery and the deadline fix is largely downstream of the per-batch staging fix.
3. **Treat destroy-retry (WORK 5's real gap) and the record schema additions (WORK 6) as a third,
   smaller group**, landing in `dispose-lib.sh` and `runstate-lib.sh` respectively — both are
   narrow, mechanical additions with no interaction with the batch/attach machinery above, and
   both are prerequisites a standing orphan sweep (the draft's F5, explicitly deferred by the
   draft pending F1's existence) would need later.
4. **Write the dry-run test suite's four scenarios (driver killed at each stage, `--attach`
   completion, `--fetch` completion, a failed fetch destroying nothing, a deadline expiry bringing
   home finished batches, a seeded single network failure changing no outcome) before or alongside
   the implementation**, per the task's own "Done When" criterion — `test-solver-offload-run-dryrun.sh`
   already exercises every existing step this way and is the natural home for the new cases.
5. **Update `cloud-offload.md`'s "The Run Script" section with the takeover procedure** (how an
   operator or a later session uses `--attach`/`--fetch` after a driver death) as the task's "Done
   When" criterion requires, and cross-reference the existing "Lifetime and Disposal-Owner
   Specification" section to make explicit that `--attach` does not introduce a no-destroy escape
   (see Risks below) — the specification's own text should be the place a future reader confirms
   this, not something re-derived from the test suite alone.

## Risks & Mitigations

- **Risk**: `--attach` could be read as conflicting with the "Lifetime and Disposal-Owner
  Specification"'s invariant that no escape hatch lets a machine outlive its creating process
  without a named disposal owner. **Mitigation**: it does not conflict — `--attach` is a *second*
  process becoming the new disposal owner (its own `EXIT` trap still routes through
  `dispose_owned_by_label`), not a mechanism that avoids destruction. `test-solver-offload-dispose.sh`'s
  S4 case only forbids a `keep-warm`/`no-destroy`/`skip-destroy`-named flag and verifies
  `dispose_owned_by_label` routing — `--attach`/`--fetch` match neither pattern and should route
  through the identical destroy authority, so the existing guard should continue to pass
  unmodified. This should be confirmed, not merely assumed, once the flags exist.
- **Risk**: incremental per-batch staging changes when `guard_write_verified_marker` is stamped,
  and a marker stamped after batch N but checked locally after batch N+1 has also staged would
  fail `guard_check_verified_marker`'s hash-match check (by design — that check is supposed to
  fail on any content drift). **Mitigation**: re-stamp the marker on every stage call (cheap, a
  single sha256 of the current `outputs.jsonl`), and only run `guard_check_verified_marker`
  locally after the staging directory is known final for that fetch (end of batches, or at
  `--fetch`/destroy time) — never check a marker against a staging directory expected to still
  grow.
- **Risk**: a deadline expiry under WORK (4) destroying a remote build that is still legitimately
  running (since the local deadline firing does not stop the remote `setsid nohup` process).
  **Mitigation**: this is a genuine design decision this report surfaces but does not resolve —
  implementation should decide explicitly between "destroy now, taking only what per-batch
  staging already banked" and "leave the machine for a subsequent `--attach`," and document the
  choice, rather than let the current implicit behavior (destroy regardless) stand unexamined.
- **Risk**: a bounded destroy-retry inside `dispose_owned_by_label` could mask a *permanent*
  provider-side failure (not merely a transient DNS blip) behind repeated silent retries, delaying
  the `[ERROR] ... finish with: bash <reap_hint>` operator signal. **Mitigation**: bound the retry
  count and interval tightly (the task's own evidence is a single DNS lookup failure, not a
  sustained outage) and preserve the existing `[ERROR]`/reap-hint reporting after the bounded
  retries are exhausted, unchanged.

## Context Extension Recommendations

- **Topic**: `solver-cloud-offload` (already covered by `cloud-offload.md`).
- **Gap**: none significant — the existing context file already documents the nine-step machine,
  the disposal-owner specification, and the adapter seam in enough depth that this task's six
  WORK items map onto named sections of it directly (confirmed above). The one addition this
  report recommends is covered under Recommendation 5 (the takeover procedure), which is already
  named as part of this task's own "Done When" criterion rather than a separate context gap.

## Appendix

### Search queries / investigation path

- Read both evidence directories named in the dispatch (`remote/` logs, `recovered/` observations
  and draft) before any code search, per the dispatch's own instruction.
- `jq -r '.extensions.solver.source_dir' .claude-extensions.json` to resolve the edit target.
- `find . -iname "*offload*" -type f` under the resolved source directory to enumerate the real
  implementation surface.
- Read `context/project/solver/domain/cloud-offload.md` in full for the design narrative.
- Read `solver-offload-run.sh` in full (1310 lines, in four passes) tracing: argument parsing and
  refusal contracts; the remote-operation seam and `do_destroy`/`EXIT` trap; the resume preamble;
  the `build` step's batch/merge/stage assembly and poll loop; the `stage`/`return`/`unstage`
  steps.
- Read `solver-offload-reap.sh` in full (296 lines) to confirm the absence of any fetch/transfer
  logic.
- Read `lib/solver-offload-runstate-lib.sh`, `lib/solver-offload-guard-lib.sh`,
  `lib/solver-offload-dispose-lib.sh` in full.
- Targeted reads of `lib/solver-offload-provider-hetzner.sh`'s `provider_wait_ready`,
  `provider_list_owned`, `provider_destroy` functions.
- `grep` confirmation that no `--attach`/`--fetch` stub exists anywhere in `scripts/` or `context/`.
- Read the relevant `test-solver-offload-dispose.sh` S4 invariant case to confirm `--attach`
  compatibility.

### References

- Evidence: `/home/benjamin/Projects/Sapience/sapience-hackathon/specs/028_row_settlement_verdict_charge_freshness_questions/notes/phase9-run-evidence/{remote,recovered}/`
- `agent-system/extensions/solver/scripts/solver-offload-run.sh`
- `agent-system/extensions/solver/scripts/solver-offload-reap.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-runstate-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-guard-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-dispose-lib.sh`
- `agent-system/extensions/solver/scripts/lib/solver-offload-provider-hetzner.sh`
- `agent-system/extensions/solver/scripts/tests/test-solver-offload-dispose.sh`
- `agent-system/extensions/solver/context/project/solver/domain/cloud-offload.md`
