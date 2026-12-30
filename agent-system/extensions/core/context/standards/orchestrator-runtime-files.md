# Orchestrator Runtime-File Tracking Policy

## Overview

`/orchestrate` and the skills it dispatches write several small scratch files directly under
`specs/{NNN}_{SLUG}/` (and a couple under `specs/` itself, for multi-task batches). This standard
is the single canonical policy for which of those files are **git-tracked** and which are
**gitignored**, and why. It is the authority `git-staging-scope.md`, both orchestrate skills,
`handoff-schema.md`, and the verification check script all point back to — extend this table when
a new runtime file class is discovered rather than re-deriving the split ad hoc at each call site.
See `context/standards/working-tree-residue-disposition.md` for the broader policy this standard
sits inside: the full per-class disposition table covering every mechanism that can leave files
in the working tree (not only this file's own ephemeral/durable-provenance split), the structural
ruling on how each class is fixed, and the advisory detection mechanism that measures drift from
this table going forward.

## The Two-Class Split

Every runtime file falls into exactly one of two classes:

- **Ephemeral (gitignored, untracked)** — per-cycle scratch state that a resume/read site trusts
  with **no freshness check**. If a stale copy of one of these were restored from git history, it
  would silently corrupt in-flight orchestration state (a wrong `cycle_count`, a stale mutex, a
  bogus churn counter) with nothing to catch it.
- **Durable provenance (tracked)** — per-dispatch audit trail. Two distinct hazards apply here,
  and the "documented freshness gate" protects against only one of them. The **git-restoration
  hazard** (a stale copy silently reappearing from history) is fully covered by the mtime-window
  freshness gate described below. The **late-writer hazard** — a dispatch that reported once,
  woke via a self-armed watcher or an operator resume, and wrote again while still live — is
  NOT covered by mtime alone: a woken predecessor's late write carries a *newer* mtime than the
  successor's dispatch window by construction, so it passes an mtime-only check. That hazard is
  covered instead by the orchestrator-minted `dispatch_seq` identity check (see
  `docs/architecture/handoff-schema.md`), and its root cause is stated once in
  `context/patterns/dispatch-report-not-termination.md` — see that file rather than restating it
  here. With both hazards covered, tracking this file costs nothing beyond history noise and
  gains a genuine audit trail of what each dispatch did.

### Class Table

| File | Writer | Reader | Cleanup site | Disposition |
|------|--------|--------|---------------|-------------|
| `.orchestrator-loop-guard` | `skill-orchestrate` Move 1 (loop-guard init, both effort modes — the formerly-separate hard-mode engine's own Stage 2 was merged into this one and deleted) | Base-mode Move 1 resume branch: unconditional trust, see Rationale. Hard-mode Move 1 resume branch: conditional trust — a `loop-guard-staleness` detector runs first; see "Operational staleness: a second, orthogonal freshness axis" below | `rm -f` only at full-loop termination (Move 4, both effort modes); a hard-mode guard that trips the staleness detector is instead archived aside before reinitialization, see below | **Ephemeral** |
| `.orchestrator-churn-state.json` | `skill-orchestrate` Move 1 (`churn_file`, hard-mode-gated — formerly the standalone hard-mode engine's own Stage 2, since merged in and deleted) | Hard-mode convergence-policing (H6) reads; also archived aside alongside a stale loop guard, inheriting its verdict rather than deriving its own — see "Operational staleness" below | `rm -f` only at full-loop termination, alongside the loop guard; also archived aside (never deleted) when the loop guard it accompanies is found stale | **Ephemeral** |
| `.lock/` (directory, e.g. `holder.json`) | `task-lock.sh` mutex primitives (see `context/patterns/task-lock.md`) | Lock-holder checks during an in-flight dispatch | Released (removed) when the mutex is released | **Ephemeral** |
| `.drift-inspection.json` | `skill-orchestrate` Move 2's `aux_dispatch[]` drift-inspection path (formerly Stage 5a) | The same Move 2 call, immediately after the fork returns | `rm -f` only at Move 4 postflight (full-loop termination) — same timing class as the loop guard, not per-cycle | **Ephemeral** (newly identified by this audit — see note below) |
| `.orchestrator-handoff.json` | Skills when `orchestrator_mode: true` (currently: a hard-mode implementation agent's H9 wrap-up — cslib's and lean's today, since core's own is deleted; see `docs/architecture/handoff-schema.md`) | `skill-orchestrate` Move 3 (covering single-task base/hard mode and multi-task alike — formerly separate Stage 5 and Stage MT-4 sites) | Overwritten in place each dispatch cycle (static filename, never deleted) | **Durable provenance** |
| `.return-meta.json` | Every research/plan/implement dispatch's own Stage 7 postflight (base and hard mode alike; this Stage 7 is the generic skill-body postflight convention, not a `skill-orchestrate` anchor) | `orchestrate-recover-outcome.sh` fallback recovery path; `command-gate-out.sh`'s defensive status correction and `skill_validate_task_artifacts`; each single-task command's own CHECKPOINT 3 commit block (`modified_files`/staging) | `skill_cleanup()` no longer removes this file (fixed defect — see `context/patterns/skill-postflight-flow.md`'s reader table for the full history). Deletion is owned by the calling command's own last step that consumes it: each single-task command's CHECKPOINT 3 (or, for `/revise`, the step after gate-out; for `/orchestrate`, the completion branch only), each multi-task batch loop's Step 4 (per dispatched task), or `skill-spawn/SKILL.md` Stage 16 inline for the one caller with no command-level consumer. `/orchestrate`'s own multi-task path (Move 2) never deletes it at all, deliberately — see the reader table linked above. `orchestrator-postflight.sh` Stage 10 is an orphaned script with zero live call sites (see the other rows above that still mention it for historical/other-file context) and is not part of the live `.return-meta.json` cleanup path | **Durable provenance** |
| `specs/.orchestration/.orchestrator-multi-state-{session_id}.json` | `skill-orchestrate` multi-task batch dispatch (`specs/.orchestration/`, not per-task — relocated off the `specs/` root; see `specs/.orchestration/` row below) | The per-task commits issued at Move 2 (the per-task scoped commit), each scoped to its own task and session | Not explicitly cleaned up between batch runs; scratch state for one batch invocation; reaped by `scripts/reap-session-runtime-files.sh` after `ORCHESTRATOR_SESSION_REAP_MIN` (which also permanently retains the pre-relocation `specs/` root globs, so any already-stranded file from before this relocation stays reapable) | **Ephemeral**. The path carries a `{session_id}` suffix so two concurrent multi-task batches never collide on the same file. |
| `specs/.orchestration/` (directory) | `skill-orchestrate`/`orchestrate-cycle-plan.sh`/`orchestrate-cycle-postflight.sh` (`mkdir -p` on first write of either singleton above or its `.return-meta-multi-{session_id}.json` sibling) | Both singletons' own writers/readers | Never explicitly removed as a directory; emptied indirectly as its contents are reaped | **Ephemeral** (directory class, like `.lock/` — added as the 19th `runtime-file-patterns.sh` class member specifically so the directory itself is never reported as untracked in `git status`) |
| `specs/.orchestration/queue/{orchestration_id}.json` | `task-lock.sh queue-register`/`queue-heartbeat` (see `context/patterns/task-lock.md`'s Orchestration-Queue CLI section) | `task-lock.sh queue-list`/`queue-check` (the latter's in-process admission query against `commands/orchestrate.md`'s pre-dispatch gate) | Disposed by `queue-finish`/`queue-reap` **by archival into the sibling row below, never by deletion** — the live file is removed only after its archive counterpart is confirmed written | **Ephemeral**. Already covered by the pre-existing `**/.orchestration/` directory-class pattern in `scripts/lib/runtime-file-patterns.sh` (no new pattern member needed); `scripts/reap-session-runtime-files.sh`'s candidate globs are all literal, non-recursive filenames directly under `specs/.orchestration/` or `specs/`, so its sweep cannot reach this subdirectory at all — re-verified mechanically, not assumed, when this row was added. |
| `specs/.orchestration/archive/{orchestration_id}.json` | `task-lock.sh queue-finish`/`queue-reap`, moving (never copying) the record out of the sibling row above | `task-lock.sh queue-list --archived` | Never — a durable per-orchestration record, by design (D4 in `context/patterns/task-lock.md`'s Orchestration-Queue CLI section); no retention policy exists yet | **Durable provenance, but untracked** — a THIRD disposition for this one row: unlike every other **Durable provenance** row in this table, it is deliberately gitignored (covered by the same pre-existing `**/.orchestration/` directory-class pattern), since committing one JSON file per finished orchestration would add per-invocation commit noise and cross-session merge conflicts for history no consumer reads yet. |
| `specs/.orchestration/batch/{session_id}.json` | Orchestration admission in `scripts/orchestrate-cycle-plan.sh`, through `scripts/lib/batch-admission-lib.sh`, exactly once per invocation: on the first admitted cycle, when no record exists for the session. Never written per dispatch or per task, never under `--dry-run`, never on a refusal, and never when the project root is not a `git` work tree. The landing mechanism later appends to its `landing_proofs` array | Admission itself on every later cycle (the record's existence is the first-cycle marker that disarms the dirty-tree test); the landing and cleanup mechanisms | Never — a durable per-invocation record. Out of `scripts/reap-session-runtime-files.sh`'s reach, whose candidate globs are literal filenames directly under `specs/.orchestration/` or `specs/` and so cannot match inside a subdirectory | **Durable provenance, but untracked** — the same third disposition as the queue archive row above, covered by the same `**/.orchestration/` directory-class pattern (no new pattern member). See "The batch record" below for its fields. |
| `specs/.orchestration/census/{session_id}.jsonl` | `scripts/lib/deploy-baseline-lib.sh`'s `deploy_findings_census_record`, called internally from `deploy_findings_snapshot` around every `verify-deploy.sh` invocation it wraps (battery-invocation-cost-fix work) — one JSON line per snapshot entry, fail-open on any write failure | `scripts/report-battery-census.sh` (the invocation-census reader/aggregator) | Never explicitly removed; a durable per-invocation record, same as the `batch/`/`archive/` rows below. Out of `scripts/reap-session-runtime-files.sh`'s reach, whose candidate globs are the `.orchestrator-multi-state*`/`.return-meta-multi*` filename families only (literal, non-recursive, directly under `specs/.orchestration/`) and so cannot match a path one directory deeper — re-verified mechanically against that script's own candidate array, not assumed, when this row was added | **Durable provenance, but untracked** — the same third disposition as the `batch/`/`archive/` rows below, covered by the same pre-existing `**/.orchestration/` directory-class pattern in `scripts/lib/runtime-file-patterns.sh` (no new pattern member needed). The path carries a `{session_id}` suffix so two concurrent batches never collide on the same file. |
| `specs/.orchestration/full-sweep-cadence.jsonl` | `scripts/lib/full-sweep-cadence-lib.sh`'s `full_sweep_cadence_record_narrowed`, called from `scripts/orchestrate-batch-gate.sh` whenever a close narrows the suite-level Gate 8 signal in either way (`scope: "narrowed"` or `--gate8-touched` applied) — one JSON row per narrowing event, append-only, `discharged_ts`-null-until-paid | `full_sweep_cadence_is_owed`/`full_sweep_cadence_discharge`, both called from the same script at the start and end of a close respectively | Never explicitly removed; rows are stamped (discharged) in place by a later clean, truly-full close, never deleted — same append-only convention as the per-task `records/full-sweep-owed.jsonl` sibling | **Durable provenance, but untracked** — same disposition and the same pre-existing directory-class pattern as the census row above. Unlike the per-task owed ledger, this one is WHOLE-TREE and session-independent: the question it answers ("how long since the suite signal last ran unnarrowed for this repository") has no natural per-task or per-session owner. |
| `specs/.events.lock` | `scripts/events-append.sh` (`flock` guard around the append-only event store) | Itself, for the duration of a single append | Released by `flock` at the end of the append | **Ephemeral** |
| `specs/.freshness-warn-streak.json` | `scripts/check-deploy-freshness.sh` (consecutive-ignore escalation counter — see `context/patterns/regeneration-is-manual-only.md`'s "Detecting When You're Stale" Tier 1 section) | Same script, on its next invocation | Reset (file deleted) the moment a run fires no WARN (fresh or cannot-verify, collapsed identically); incremented on every WARN-firing run, capped at 999 | **Ephemeral** — a freshness-check runtime file rather than an orchestrator one; listed here because this file is the repo's single runtime-file policy home |
| `.continuation-loop-guard` / `.continuation-loop-guard.tmp` | `orchestrator-postflight.sh` for `implement` operations (its own internal continuation-retry counter, distinct from the orchestrator loop guard above; previously owned inline by the now-deleted base lifecycle implement skill) | Same resume branch | Removed at postflight (`orchestrator-postflight.sh` Stage 10 for `implement`) | **Ephemeral** |
| `.postflight-loop-guard` | Any skill importing the shared `skill_create_postflight_marker()` block (`skill-reviser`, `skill-spawn`, every extension `skill-{domain}-research`/`skill-{domain}-implementation`, etc. — their own postflight retry marker) | Same skills' own postflight | Removed at postflight (`skill_cleanup()`, `orchestrator-postflight.sh` Stage 10) | **Ephemeral** |
| `.return-meta-*.json` (suffixed variants, e.g. `.return-meta-orchestrate.json`, `specs/.orchestration/.return-meta-multi-{session_id}.json`) | Distinct from the bare `.return-meta.json` above — see "The bare-vs-suffixed distinction" below | Varies by variant. **`specs/.orchestration/.return-meta-multi-{session_id}.json` has no reader anywhere in the source store today** — it is written for collision/audit hygiene only; a future reader-adder must add the read-time `session_id` verification check together with the reader, not separately | Varies | **Ephemeral** |
| `specs/.sessions/{session_id}.json` | `task-lock.sh session-register`/`session-heartbeat` | **`hooks/guard-destructive-git.sh`'s concurrency-gated history-rewrite predicate** — its first consumer in the source store. It reads entries directly and cwd-relatively (its own `pid`+`heartbeat_at` freshness check inlined, `kill -0` plus a `HISTORY_REWRITE_LIVE_MIN`-minute window) rather than via `task-lock.sh session-list`, because that command sources `deploy-root-guard.sh` (`exit 1`s from the source store) and anchors `PROJECT_ROOT` to its own `SCRIPT_DIR` rather than the caller's cwd — both fatal for a hermetically testable, cwd-relative hook. See `context/standards/git-safety.md`'s "A Second Hazard Class" section for the full design. | `task-lock.sh session-release` at session end; `task-lock.sh session-reap` after `SESSION_REGISTRY_REAP_MIN` (or sooner via the pid-liveness-shortened `dead-pid` band, floored by `SESSION_REGISTRY_DEAD_PID_MIN`) | **Ephemeral** |
| `.dispatch/{seq}.md` | `scripts/orchestrate-build-dispatch.sh`, once per dispatch | The dispatched agent, exactly once, immediately after being pointed at it by the lead's fixed pointer prompt | Bulk `rm -rf "${task_dir}/.dispatch/"` at every loop-termination site (Move 4, both effort modes — formerly single-task Stage 8 and the per-task MT-5 equivalent) — **not** a per-dispatch `rm -f`, since this is the only per-task ephemeral entry that accumulates one file per dispatch rather than being a singleton overwritten in place | **Ephemeral** (directory class, like `.lock/` — probe a file inside it, e.g. `${PROBE_DIR}/.dispatch/1.md`) |
| `.dispatch/{seq}.superseded.json` | The receiving agent itself, when `orchestrate-check-dispatch-fresh.sh`'s consumption-time freshness precheck returns a `SUPERSEDED` verdict (per `context/contracts/dispatch-freshness-precheck.md`) — written INSTEAD of `.return-meta.json`/`.orchestrator-handoff.json`, deliberately, since those are shared per-task paths that may already hold a different, newer dispatch's authoritative record (see `return-metadata-file.md`'s explicit no-write-on-supersession note). Fields: `{dispatch_seq, phase, observed_counter, observed_status, verdict_reason, agent_type, session_id, aborted_at}` | `scripts/orchestrate-recover-outcome.sh`, checked ahead of every meta_file-based check (including `META_DISPATCH_SEQ_MISMATCH`) and only when a third positional `expected_dispatch_seq` argument is supplied — presence yields `recovered=false, reason=META_SUPERSEDED_NOOP`; `scripts/orchestrate-cycle-postflight.sh`'s matching `META_SUPERSEDED_NOOP` case arm, which records no defect, charges no infra failure, and resolves `verdict="defer"` | Same bulk `rm -rf "${task_dir}/.dispatch/"` as its `{seq}.md` sibling — no dedicated per-file cleanup, no new `runtime-file-patterns.sh` member needed: it lives inside the already-covered `**/.dispatch/` directory-class glob | **Ephemeral** (directory class, like `.dispatch/{seq}.md` immediately above — same directory, same glob, no new pattern member) |
| `specs/.deploy-lock/` (directory, `owner` file) | `scripts/deploy-headless.sh` (fail-open mutex acquired inline, deliberately without sourcing `task-lock.sh` — this script is about to overwrite the deployed copy of that very file) | Same script's own acquire block, on the next invocation (holder-declared staleness via `DEPLOY_LOCK_STALE_SEC`, default 120s; warn-and-proceed on failure, never blocking) | `rm -rf` via a `trap release_deploy_mutex EXIT` at the end of the deploy invocation that created it | **Ephemeral** (directory class, like `.lock/`) |
| `specs/.scope-lock/` (directory) | `task-lock.sh`'s `acquire_scope_mutex`/`cmd_scope_acquire` (cross-task `file_scope` overlap check, generalized `acquire_named_mutex` primitive) | Same script's own acquire loop; fails closed (nonzero) on a 5s wait-budget timeout rather than ever failing open | `release_scope_mutex` (`rm -rf`) at the end of the held critical section, or reclaimed by a waiter past the holder-declared `stale_sec` (default 10s) | **Ephemeral** (directory class, like `.lock/`) |
| `specs/.commit-lock/` (directory) | `task-lock.sh`'s `acquire_commit_mutex`/`cmd_commit_acquire`, called from `scripts/git-commit-scoped.sh` to serialize the `git add` + `git commit` pair around scoped commits — a DISTINCT mutex from `.scope-lock/` above (distinct reentrancy flag, distinct staleness/budget: 30s/15000ms vs 10s/5000ms, sized for up to `MAX_TASKS=8` concurrent committers) | Same script's own acquire loop | `release_commit_mutex` (`rm -rf`) at the end of the held critical section, or reclaimed by a waiter past the holder-declared `stale_sec` (default 30s) | **Ephemeral** (directory class, like `.lock/`) |
| `specs/{NNN}_{slug}/.decisions.lock` | `scripts/orchestrate-record-decision.sh` (`flock -x` guard around the whole read → merge → validate-merged-document → atomic `mv` sequence for that task's `.decisions.json`) | Itself, for the duration of a single invocation | Released by `flock` at the end of the invocation | **Ephemeral** — structurally identical to `specs/.events.lock` above, per-task rather than per-repo |
| `specs/{NNN}_{slug}/.issues.lock` | `scripts/issue-record.sh` (`flock -x` guard around the single append to that task's `issues.jsonl`) | Itself, for the duration of a single invocation | Released by `flock` at the end of the invocation | **Ephemeral** — structurally identical to `specs/{NNN}_{slug}/.decisions.lock` above, per-task rather than per-repo. Its sibling `specs/{NNN}_{slug}/issues.jsonl` is deliberately **not** a member of this class — see the note immediately below. |
| `specs/{NNN}_{slug}/.metrics.lock` | `scripts/dispatch-metrics.sh` (`flock -x` guard around the single append to that task's `metrics.jsonl`) | Itself, for the duration of a single invocation | Released by `flock` at the end of the invocation | **Ephemeral** — structurally identical to `specs/{NNN}_{slug}/.issues.lock` above. Its sibling `specs/{NNN}_{slug}/metrics.jsonl` is deliberately **not** a member of this class, on the same durable-provenance grounds. |
| `specs/books-evidence/.runs.lock` | `books/tool/evidence-run.sh` (the books extension's sole writer of `specs/books-evidence/runs.jsonl`, guarding its append) | Itself, for the duration of a single invocation | Released at the end of the invocation | **Ephemeral** — structurally identical to `specs/{NNN}_{slug}/.metrics.lock` above, but at a FIXED repo-level path rather than per-task. Its sibling `specs/books-evidence/runs.jsonl` is deliberately **not** a member of this class, on the same durable-provenance grounds. |
| `specs/.central-errors.lock` | `scripts/lib/central-log-lib.sh`'s `central_log_promote` function (`flock -x` guard around the bounded, single-generation-rotated append to the repository that owns the source store's `specs/central-errors.jsonl`) | Itself, for the duration of a single invocation | Released by `flock` at the end of the invocation | **Ephemeral** — structurally identical to `specs/.events.lock` above, at the same FIXED repo-level path shape rather than per-task. Its sibling `specs/central-errors.jsonl` is deliberately **not** a member of this class, on the same durable-provenance grounds. |
| `specs/books-evidence/.observations.lock` | `scripts/books-observe.sh` (the books extension's sole writer of `specs/books-evidence/observations.jsonl`, guarding its append) | Itself, for the duration of a single invocation | Released at the end of the invocation | **Ephemeral** — structurally identical to `specs/books-evidence/.runs.lock` above. Its sibling `specs/books-evidence/observations.jsonl` is deliberately **not** a member of this class: it is the evidence baseline a consuming repository reads back, and must stay tracked. |
| `specs/tmp/` (directory, e.g. `claude-tts-notify.log`) | `hooks/tts-notify.sh` and `scripts/lifecycle-notify.sh` (append-only notification log, `LOG_FILE="specs/tmp/claude-tts-notify.log"`); `scripts/state-write.sh` also stages its own private `mktemp` write-ahead and spill files here (`TMP_DIR="$PROJECT_ROOT/specs/tmp"`) | The notify hooks read their own log only to append; `state-write.sh`'s staging files are read once by the same process that wrote them, immediately before `mv` | The notify log is append-only and never cleaned up by this policy (an operator's own concern); `state-write.sh`'s staging/spill files are removed by its own `mv`/cleanup trap within the same invocation | **Ephemeral** (directory class, like `.lock/`; deliberately root-scoped — `/specs/tmp/` — rather than `**/`-prefixed, since every writer targets the `specs/` top level only, never a per-task directory) |
| `specs/.orchestrator-deploy-ledger.json` | `scripts/orchestrate-cycle-plan.sh`'s Inter-Cycle Redeploy Checkpoint, via `scripts/lib/deploy-ledger-lib.sh`'s `deploy_ledger_write` (one of the checkpoint's five outcome branches: `clean`, `pre_existing`, `filtered`, `deploy_failed`, `blocking`) | The same checkpoint, on every LATER `/orchestrate` invocation (`deploy_ledger_read` + `deploy_ledger_decide`, consulted before the checkpoint's first expensive call) | Never — a single rolling record, overwritten in place (atomic tmp+`mv`) on every write; no cleanup site removes it | **Durable, machine-local (gitignored), hash-gated on read** — see the note immediately below; this is a THIRD disposition, distinct from both Ephemeral and (tracked) Durable provenance above |
| `specs/.contention-manifest/{session_id}.json` | `scripts/orchestrate-cycle-plan.sh`'s `build_contended_manifest` (the cheap Option 3(ii) precondition of the working-tree/build isolation posture decision record — computed once per cycle over the full dispatched-task set, reusing `build_sibling_territory`'s own per-task `file_scope` + granularity classification) — `{session_id, cycle, generated_at, contended: [{path, tasks:[...], granularity}]}`; a path appearing in 2+ dispatched tasks' declared `file_scope` this cycle | `scripts/git-commit-scoped.sh`'s contended-path refusal check, per positive pathspec entry, at commit time | Overwritten in place every multi-task cycle (static per-session filename, never accumulates across cycles); actively removed (not merely left unwritten) when a cycle drops to a single dispatched task or fewer, so a stale multi-task manifest never outlives the concurrency that produced it | **Ephemeral** — no freshness gate; a git-restored or stale copy would name tasks no longer in flight, exactly the ephemeral-class hazard this table's Overview section describes. Never git-tracked (see `.gitignore`) |
| `specs/.contention-claims/<sanitized-path>/` (directory, `holder.json` + `acquire_named_mutex`'s own `claimed_at`/`stale_sec` files) | `scripts/task-lock.sh`'s `claim-acquire` (called from `scripts/git-commit-scoped.sh`'s `--task`-gated V5 contended-path refusal check) — ONE mutex directory per declared manifest path this cycle claims, reusing `acquire_named_mutex`'s exact mkdir/staleness pattern (a distinct directory name per path, not a distinct mutex family) with a zero wait budget, so an already-held claim is refused to the caller immediately rather than waited out | `git-commit-scoped.sh`'s own re-entrancy check (is the existing holder this same task?) and `task-lock.sh`'s `claim-release` | `claim-release`, called from `git-commit-scoped.sh`'s EXIT trap after a fresh claim's own commit (success or failure), or by a later claimant's stale-timeout reclaim (`CONTENTION_CLAIM_STALE_SEC`, default 1800s) — a claim this SAME invocation found already self-held (re-entrant) is deliberately never auto-released, mirroring `COMMIT_MUTEX_HELD`'s guest-caller contract | **Ephemeral** — no freshness gate; a git-restored or stale copy would misrepresent a claim no longer live, exactly the ephemeral-class hazard this table's Overview section describes. Never git-tracked (see `.gitignore`) |
| `specs/{NNN}_{slug}/untracked-backup-{ts}/` | `scripts/git-snapshot.sh`'s `--no-revert` mode (`UNTRACKED_BACKUP`): a per-invocation-timestamped copy of whatever untracked files were present at snapshot time, written because a `git diff`-based patch cannot represent untracked content | The agent or human recovering a `--no-revert` snapshot's untracked-file content, per the marker contract in that script's own header | Never explicitly cleaned up by `git-snapshot.sh` itself (the mode that writes it mutates nothing else in the working tree either); reaped on the ordinary ephemeral-class schedule once gitignored | **Ephemeral** — unlike every other member in this table, the directory NAME itself carries a per-invocation `{ts}` suffix, so its gitignore pattern (`**/untracked-backup-*/`) and tracked-file regex both use a wildcard for that suffix rather than a fixed literal. It is a literal duplicate of content that is ITSELF untracked and never deleted by the mode that writes it, so making the copy ephemeral costs no real data. Its sibling `working-progress-{ts}.patch` (`PATCH_PATH`) is deliberately **not** a member of this class — see the note immediately below. |
| `specs/.orchestration/slices/<series id>.json` and its sibling `<series id>/<slice id>.md` pull-request body files | `scripts/slice-series.sh`'s `build` subcommand: writes the series document's per-slice `commit`/`base_commit`/`base_slice`/`ref`/`state` fields in place on every invocation, and writes a slice's own body file only if absent, leaving an existing one untouched; the `defer` subcommand writes (or, under `--clear`, removes) a slice's own `open_deferred`/`open_deferred_at` fields, an operator-intent axis orthogonal to `state` | `check`/`build`/`status`/`next`/`defer`/`abandon` (each re-reads the series document fresh on every invocation; none caches it across calls) and `commands/slice.md` (drives every prompt and the continue step from it); the body file is read and edited by the operator until `commands/slice.md`'s own open step reads it to draft the pull request | The `abandon` subcommand deletes the series document and the local refs it records for a discarded series, refusing when any slice has a remote ref or a recorded `request_url`; a merged series' files are still removed by the operator by hand | **Durable provenance, but untracked** — the same third disposition as the batch record and queue archive rows above, covered by the same pre-existing `**/.orchestration/` directory-class pattern (no new pattern member needed). The series document records refs and commits that are local and unpushed until the operator's own typed `/please push` line, so a tracked series document would invite a commit between pushes that moves `HEAD` and kills a live `/please` grant. |
| `specs/{NNN}_{slug}/.plan-revised.json` | `scripts/orchestrate-build-aux-dispatch.sh`'s plan-revision arm, once per concurrent plan-revision aux dispatch | Every implementation agent, under an explicit `revised_at >= dispatch_start_ts` freshness gate (see `context/patterns/plan-revision-notification.md`) — a stale or git-restored copy is simply inert, never misread as fresh | No dedicated cleanup site; left on disk after the dispatch that wrote it, same as `.drift-inspection.json` above | **Ephemeral** — 29th `runtime-file-patterns.sh` class member, added by `context/standards/working-tree-residue-disposition.md`'s Class A disposition |
| `specs/milestones/{mid}-review-handoff.md` | `scripts/milestone-review-handoff.sh`, once per milestone whose review transitions `none` -> `prepared` | The operator, who runs `/slice` by hand against it; never read back by any script | Never — a durable review artifact the operator consumes directly | **Durable provenance** — committed by `scripts/orchestrate-conclusion-roadmap.sh`'s second, separate scoped commit (message `orchestrate conclusion: milestone review handoff`), fired after the handoff call because the file does not exist yet at the time of that script's own roadmap-regenerate commit. See `context/standards/working-tree-residue-disposition.md`'s Class B disposition. |
| `specs/goals/{gid}-review-handoff.md` | `scripts/milestone-review-handoff.sh`, once per goal whose `review` transitions `none` -> `prepared` on the goal review-readiness predicate (every member milestone review-ready) | The operator, who runs `/slice` by hand against it; never read back by any script | Never — a durable review artifact the operator consumes directly | **Durable provenance** — committed by the same second, separate scoped commit as the milestone row above: `orchestrate-conclusion-roadmap.sh` parses every `PREPARED: <path>` stdout line without distinguishing grain, so a goal path is committed by that existing parse with no change to it. The separate `specs/goals/` directory, rather than `specs/milestones/<gid>-...`, is what makes a goal-id/milestone-id collision structurally unable to overwrite a milestone's own handoff: the two id spaces carry no cross-layer uniqueness constraint. See `context/standards/working-tree-residue-disposition.md`'s Class B disposition. |
| `specs/{NNN}_{slug}/progress/phase-{P}-progress.json` | Every implementation-capable agent across every extension (`context/formats/progress-file.md`), created at phase start and updated per objective | The same dispatch mid-phase; a successor subagent after a context-exhaustion handoff (`context/patterns/subagent-continuation-loop.md`'s `continuation_context.progress_path`); a human reading a handoff's `## Current State` pointer | No dedicated cleanup site documented anywhere | **Ephemeral** — 30th member, added by this task. The one documented read site (`agents/general-implementation-agent.md`: "The progress file is the primary resume point") applies NO freshness check before trusting it, which is precisely this standard's own ephemeral test; `context/formats/issue-log.md` already states, independently, that a progress file "is itself overwritten across continuations" and routes anything worth keeping through `issue-record.sh` instead. This is the ONE member in this table whose CURRENT behaviour and CORRECT class disagreed at scale before this task: roughly 3,988 instances were already tracked (measured live at this row's own addition), because the class was never swept into the lib until now. See "The `progress/` already-tracked history: what happens to it" below for the disposition of those instances. |
| `specs/{NNN}_{slug}/.blocker-research.json` | `orchestrate-build-aux-dispatch.sh`'s blocker-research aux-dispatch arm — writes this file unconditionally every time it runs | The following cycle's `orchestrate-cycle-plan.sh`, which inlines `summary`/`root_cause`/`solution_path` into the next plan-revision hop | `rm -f` in that same consuming pass | **Ephemeral** — 31st member, added by this task. Structurally identical to `.drift-inspection.json` above: same aux-dispatch chain, consumed once then deleted, no freshness gate anywhere in it. One instance was already tracked at this row's addition (`specs/archive/372_conclusion_stage_report_block_and_caller_split/.blocker-research.json`), remediated the same way as the `progress/` instances below. |
| `specs/{NNN}_{slug}/.spawn-return.json` | `spawn-agent` | `skill-spawn`'s postflight, once, to create the tasks it describes | Explicit `rm -f` in `skill-spawn/SKILL.md` | **Ephemeral** — 32nd member, added by this task as a defense against the error path where that `rm -f` is skipped, not because an instance was found tracked (zero were, at the time this row was added). |

**`specs/{NNN}_{slug}/working-progress-{ts}.patch` is durable, not ephemeral.** Unlike its
sibling `untracked-backup-{ts}/` directory above, `git-snapshot.sh`'s own header documents this
`git diff HEAD`-produced patch file as the script's primary durable record, deliberately NOT
gitignored: it is the only record of a `--no-revert` snapshot's tracked-change diff, so it stays
tracked-eligible under the task directory for manual recovery. `scripts/git-commit-phase.sh`'s
own fixed `stage_paths` seed separately, conditionally excludes it from any single phase commit
it happens to be sitting in at commit time (see that script's own header) — a different
mechanism from gitignore coverage, since this file is deliberately not gitignored at all.

**`specs/{NNN}_{slug}/issues.jsonl` is durable, not ephemeral.** Unlike its own lock file above,
the per-task issue-capture log itself is tracked and deliberately **excluded** from this
ephemeral class — the same disposition as `.orchestrator-handoff.json` and `.return-meta.json`
in the Class Table above, and for the identical reason: it is append-only, freshness-gated
provenance that must survive across dispatches, not scratch state a git-restored copy could
silently corrupt. See `context/formats/issue-log.md` for its full field contract and lifecycle.

### The `progress/` already-tracked history: what happens to it

`specs/{NNN}_{slug}/progress/phase-{P}-progress.json` is the one member in the Class Table above
whose current behaviour and correct class disagreed at scale before this task: measured live at
commit `192535508`, roughly 3,981 instances were already tracked (and growing by roughly one per
implementation phase across the whole repository — re-measured at 3,988 a few commits later, in
this same task). The dispatch that commissioned this sweep explicitly permitted an alternative:
leave the already-tracked instances tracked while ignoring only new ones.

**That alternative was considered and rejected.** `check-runtime-file-tracking.sh`'s Check B scans
`git ls-files`, so leaving ~3,981+ instances permanently tracked would hold commit-blocking Gate
14 red indefinitely, and exempting them from Check B would require new code this standard does
not want — a per-member "grandfathered" carve-out that every future reader would have to
re-derive the reason for. The chosen disposition instead:

- **The instances already in git history are left in history.** No rewrite. `git rm --cached`
  (never `rm -f`, never `git rm` without `--cached`) removes only the index entry; the commit
  objects that ever held the file's content are untouched.
- **The index entries are removed via the existing, already-generic `init-specs.sh` Step 6
  mechanism.** No migration code was written for this: Step 6 already walks every ephemeral-class
  member's Check B regex against `git ls-files` and stages a `git rm --cached` (or `git rm -r
  --cached` for a directory-class member) for every hit, for any member — `progress` and
  `blocker-research` are handled by the exact same loop that already handled the other 29
  members, the moment they became members of the lib.
- **Working-tree copies are untouched.** Every instance stays on disk, exactly where it was, with
  the same content; only the git index entry is removed.
- **The removal and the deploy that exposes it to Step 6 are sequenced, not simultaneous** — see
  "Untracking Already-Committed Ephemeral Files" below for the full mechanical sequence (deploy
  first with `--skip-verify`, then `init-specs.sh`, then the isolated commit).

**Why this does not discard implementation history**: the design intent for this file was always
transient — `context/formats/issue-log.md` already states, independently of this standard, that a
progress file "is itself overwritten across continuations" and that anything worth keeping is
routed through `issue-record.sh` instead. Declaring it Ephemeral makes the gitignore policy match
a design intent the codebase already stated in prose; it does not change what the file was ever
for. Nothing is deleted from disk or from git history — only from the index, going forward.

### A third disposition: tools/ under a task directory (no pattern, a documented carve-out)

`specs/{NNN}_{slug}/tools/` is NOT a member of either class in the Class Table above, and this is
deliberate — the third such carve-out in this standard, alongside the deploy ledger ("A third
disposition" above) and the stray-handoff/stale-loop-guard/stale-churn-state trio ("Not classified
here" above).

**The argument**: no script, skill, or agent definition anywhere in `agent-system/extensions/`
writes a `tools/` subdirectory under a task directory — confirmed by a direct sweep, not assumed.
No such directory exists anywhere under `specs/` or `specs/archive/` today either. The one
historical instance that motivated this question
(`specs/193_improve_docs_presentation/tools/{reflow.py,before-after.md,gates-after.txt}`) was a
one-off agent choice for that task's own ad hoc scratch tooling, not a scripted mechanism with a
stable name a gitignore pattern could match — and by the time this task re-checked it, the task
number had already been reused and the directory no longer exists. A gitignore pattern for a name
nothing writes is speculative coverage, the mirror image of the "Retired conventions" section
below's own argument against a pattern for a name nothing writes *any more*: there, the convention
is dead; here, it never had a live writer to begin with. Either way, a permanent pattern addition
for a shape with no scripted producer is not warranted.

**The proportionate response** lives in `context/formats/progress-file.md`'s "Directory
Structure" section instead: a closed list of the subdirectories a task directory's own convention
sanctions, plus one sentence making explicit that any OTHER ad hoc subdirectory an agent creates
for its own scratch tooling is that agent's own responsibility to clean up or explicitly commit —
never left for an automated sweep to discover. `scripts/check-working-tree-residue.sh`'s new
tracked-shape scan (see "Closing the committed-artifact blind spot" below) would still name a
`tools/`-shaped tracked file if one ever reappears, which is the correct advisory behavior for an
unclassified, non-sanctioned shape — it is deliberately NOT suppressed by this carve-out.

### Closing the committed-artifact blind spot: the tracked-shape scan

`progress/` reaching ~3,981 tracked files unnoticed, for potentially years of task history, is
the proof of a blind spot neither existing mechanism covers: `check-runtime-file-tracking.sh`'s
Check B scans `git ls-files` but only for names ALREADY enumerated in the lib — it has nothing to
say about a name that was never added. `scripts/check-working-tree-residue.sh` classifies `git
status --porcelain` entries, which is the *uncommitted* axis — the moment a new, unclassified
artifact gets **committed**, it disappears from that axis entirely and becomes invisible to both
checks simultaneously. That is exactly how `progress/` escaped: once committed, nothing was
watching the `git ls-files` axis for an unenumerated shape.

`check-working-tree-residue.sh` now also runs an advisory **tracked-shape scan** (strictly
advisory — it never changes that script's exit status, consistent with its existing
ADVISORY-NOT-BLOCKING contract) that enumerates the distinct path shapes git tracks under
`specs/` and reports by name any shape accounted for by neither the ephemeral class (this file's
own `RUNTIME_FILE_B_REGEX` array, sourced, never re-listed) nor an explicit durable-provenance
allowlist. See `context/standards/working-tree-residue-disposition.md` for the full mechanism and
the two-axis blind-spot explanation in more detail.

### Retired conventions and Check B's coverage limit

Check B reads tracked paths under `specs/` only, where every class member is written. A
runtime-shaped path tracked elsewhere, such as a test fixture that reproduces a task directory, is
source and is not reported.

`check-runtime-file-tracking.sh`'s Check B scans only for the canonical class members named in
the Class Table above. This is a coverage limit, not a bug: a filename shape belonging to a
**retired** convention — one no writer produces any more and no reader consults — was never a
class member and never will be, so Check B has nothing to scan for and reports a clean PASS even
while a stray tracked file of that retired shape sits in the repository.

`specs/.meta-return-sess_{session_id}.json` (reversed word order from the canonical
`.return-meta-*` family) is one such retired convention: a superseded `/meta` return-file naming
scheme with zero writer and zero reader anywhere in `agent-system/` or `.claude/` today. One
instance, `specs/.meta-return-sess_1790273700_meta01.json`, was found git-tracked in this repo
(committed at `a38456608`/`f3bded704`) and was untracked via `git rm --cached` (never `rm -f` —
the working-tree copy was independently confirmed NOT gitignored by the existing
`**/.return-meta-*.json` pattern, since the reversed word order does not match it, so the
working-tree copy was deleted too in the same change).

**The deliberate decision not to add a class member for a zero-writer dead convention**: adding
`meta-return` as a 19th (or 20th) Class Table row and a matching gitignore pattern would imply an
ongoing accumulation risk to guard against, but a retired convention with no live writer cannot
accumulate anything new — the only instance possible is one already committed before the
convention was retired. A one-shot untrack, documented here, is the correct disposition; a
permanent glob/pattern addition is not.

**Manual hunt recipe** for finding a tracked instance of a retired convention's litter, since
Check B cannot: `git log --all --diff-filter=A -- '**/.{retired-name}*'` (substituting the
retired convention's own filename fragment for `{retired-name}`) surfaces every commit that
added a matching path across all branches; `git ls-files -- '**/.{retired-name}*'` then confirms
which of those additions, if any, are still tracked at HEAD.

**A second coverage limit, now closed: an enumerated member can still be unpoliced if its Check B
regex cannot match its own probe.** The `gate-cache` and `gate-lock` members both carried a
doubled-backslash regex (`/\\.gate-cache/`, `/\\.gate-lock/`) that, under `grep -E`, requires a
literal `\` character inside the matched path — a character no real `specs/.gate-cache/...` or
`specs/.gate-lock/...` path ever contains. Both members were therefore enumerated in the lib and
emitted into every gitignore block, yet invisible to Check B's tracked-file scan and to
`init-specs.sh`'s Step 6 untrack sweep the entire time — the same defect class ("in the class but
unpoliced") this whole task exists to sweep, just at the regex layer rather than the enumeration
layer. Repaired by removing the stray backslash from both regexes. `scripts/tests/test-runtime-
file-tracking.sh`'s new Case 8 (every member's `RUNTIME_FILE_PROBES` entry must match its own
`RUNTIME_FILE_B_REGEX` entry under `grep -E`) is what now makes this specific defect shape
impossible to reintroduce silently: it would have caught exactly these two members before the
repair, and reports zero failures after.

**A named follow-up, not implemented here: `.vet-findings.json`.** The cslib extension's own
`.vet-findings.json` is structurally the same shape as `.drift-inspection.json`/
`.blocker-research.json` above — no cleanup site documented, no freshness gate — but it lives
outside `agent-system/extensions/core/**`, this task's edit target. Recorded here by name so the
exclusion is explicit rather than an omission a future reader has to rediscover; the cslib
extension's own maintainers are the correct owners of whether and how to add it to its own class
enumeration.

### A third disposition: durable, machine-local, and gitignored

`specs/.orchestrator-deploy-ledger.json` does not fit either of the two classes in "The Two-Class
Split" above. It is not **Ephemeral**: unlike every other row in this table, it is deliberately
DURABLE cross-invocation memory — the whole point of the durable redeploy ledger is that it
survives between separate `/orchestrate` runs, which is the opposite of per-cycle scratch state.
It is also not (tracked) **Durable provenance**: it is gitignored, not committed. The reason it is
gitignored despite being durable is that it describes THIS machine's own local `.claude/` deploy
state — content-hashing the source-store tree currently sitting on disk here — which would be
actively misleading if committed and read back on a different clone or a different machine's
checkout. A gitignored file here does NOT mean ephemeral, freshness-blind semantics: every read
is hash-gated (`deploy_ledger_decide` compares the ledger's recorded aggregate/per-path hashes
against a freshly recomputed `deploy_ledger_hash_state`), so a stale, git-restored, or
hand-edited copy can only ever cause an extra, unnecessary redeploy — never a false skip. See
`context/patterns/batch-orchestration-guardrails.md`'s "Durable redeploy ledger" paragraph for the
full skip-rule contract, and `scripts/lib/deploy-ledger-lib.sh`'s own header for the function-level
contract.

**Not classified here (reviewed and deliberately excluded)**: `.stray-handoff-{timestamp}.json`,
and, for the identical reason, `.stale-loop-guard-{ts}.json` / `.stale-churn-state-{ts}.json`.
Both orchestrate skills' stray-handoff sweep (`docs/architecture/handoff-schema.md`'s "Handoff
Writers" section) moves a misplaced handoff aside into this timestamped name specifically to
**preserve evidence of a bug** for a human to inspect — it is diagnostic output, not per-cycle
control-flow state nothing reads back with unconditional trust. Silently gitignoring it would
suppress the very evidence the sweep exists to surface. `.stale-loop-guard-{ts}.json` and
`.stale-churn-state-{ts}.json` (written by the hard-mode `loop-guard-staleness` detector described
below) are the same shape of artifact: preserved diagnostic evidence of a superseded runtime file,
never read back by anything, never itself a control-flow input. All three are intentionally left
out of both the ephemeral and durable-provenance classes above; if any recurs often enough to need
its own policy, that policy belongs to its own sweep/detector mechanism, not this file-tracking
split.

`specs/.eager-context-snapshot-{ISO8601}.json` is the same shape of exclusion for a different
reason: it is an **opt-in, human-invoked** diagnostic snapshot with no automated writer, whose
purpose is later human diffing across two points in time. It is never a control-flow input, so it
does not fit the ephemeral rationale, and it is not a per-dispatch audit trail either, so it is
not durable provenance — same "preserve the evidence, do not gitignore it" class as the
stray-handoff/stale-guard trio above. It is deliberately left out of both classes and out of the
lib's 18-member enumeration.

### The batch record

`specs/.orchestration/batch/{session_id}.json` is the per-invocation record orchestration
admission writes under the primary tree's state directory. Its path is resolved only through
`runtime_batch_record_path` in `scripts/lib/runtime-file-patterns.sh`; the `batch/` directory is
created on demand by the writer, and the file is written tmp-file-then-rename.

| Field | Type | Content |
|-------|------|---------|
| `schema` | integer | `1` |
| `session_id` | string | the invocation's session identity |
| `orchestration_id` | string or null | the orchestration-queue identity, when the caller holds one |
| `task_numbers` | array of integers | the invocation's member tasks, so a resumed batch (which carries a new session identity) can find an earlier record by membership |
| `admitted_at` | string | ISO-8601 UTC time of admission |
| `integration_branch` | string or null | the declared `integration_branch`, or the checked-out branch when undeclared; null only when undeclared with `HEAD` detached |
| `integration_branch_declared` | boolean | whether the name above came from the declaration |
| `integration_tip_at_cut` | string or null | the 40-hex commit the integration branch pointed at on admission (the commit at `HEAD` when undeclared); null on an unborn branch |
| `worktree_isolation` | string | the isolation mode admitted under (`off`) |
| `dirty_tree_warning` | object or null | additive field: the first-cycle-computed dirty-tree warning (`{computed_at, first_cycle, replayed, count, state_territory, paths: [{path, cause}, ...]}`), or `null` when the tree was clean or only dirty inside the state territory. Written once, on the first cycle; never rewritten on a later cycle of the same invocation — see `batch_admission_evaluate`'s own doc block in `scripts/lib/batch-admission-lib.sh` |
| `landing_proofs` | array | created empty; append-only, one element per landed task |

`landing_proofs` is written only by the landing mechanism, `scripts/task-landing-verify.sh`,
under the existing `specs/.commit-lock/` mutex, and only by appending, through
`batch_admission_append_landing_proof` in `scripts/lib/batch-admission-lib.sh`. Admission creates
the array and never appends to it. A task's proof is found through the newest record whose
`task_numbers` lists the task (`batch_admission_record_for_task`), so a resumed batch reads the
proof an earlier invocation recorded. A task completed outside an admitted batch is verified the
same way and has no proof.

Each element is one landing proof: the record that a task's work was verified to be on the
integration branch, with nothing of it left in the working tree, before its completion status
was written.

| Field | Type | Content |
|-------|------|---------|
| `task_number` | integer | the landed task |
| `session_id` | string | the session identity of the invocation that verified the landing |
| `landed_at` | string | ISO-8601 UTC time of the verification |
| `integration_branch` | string | the branch the verification read |
| `commits` | array of strings | the task's attributed commits, oldest first: 40-hex non-merge commits on the integration branch whose subject follows the task's commit convention, made at or after the task's `created` time |
| `end_commit` | string | the last attributed commit that touches a path outside the state territory; the last attributed commit when none does |
| `tip_at_verification` | string | the 40-hex commit the integration branch pointed at when the predicate passed |
| `paths` | array of strings | every path the attributed commits touched, less the state territory, sorted; empty for a task whose commits touch only the state territory |
| `shared_paths` | array of strings | the members of `paths` that a commit outside the task also touched between the task's first attributed commit and its end commit. A non-empty value means the task's work in those files cannot be separated from another writer's by path |
| `phases` | array of objects | `{phase, name}` for each completed phase heading of the task's plan, `phase` a string |
| `source_store_commits` | array of objects | `{repository, commit}` for each commit the dispatch reported in a second repository; recorded, never verified here |
| `v2` | object | `{disposition, reason}`. `disposition` is `attributed` when at least one non-merge commit on the integration branch matched the task's subject convention, or `exemption` when none did but the repository's `specs/` tree is gitignored and the dispatch's own reported `modified_files` are all under `specs/` (see "Landing-verification consequence of the opt-in, and its exemption" below). An `exemption` disposition always pairs with an empty `commits` array and an empty `end_commit`. `reason` is a human-readable account of which applied. Always populated, on both dispositions |
| `v4` | object | `{disposition, reason, path_dispositions}`. `disposition` is `blob_equality` when every path of `paths` is blob-identical between the tip and `end_commit` (including vacuously, for an empty `paths`); otherwise it names the WEAKEST disposition any diverged path needed, in the order `exemption` < `pinned_anchor` < `generated_path` -- the strongest claim the proof can honestly make about the whole set. `exemption`: every net-added line of the task's own diff over the path survives verbatim at the tip, so the divergence is attributable entirely to other tasks' non-conflicting edits. `pinned_anchor`: the task's own `specs/{NNN}_{SLUG}/` tree records a `{commit, <path>, content_sha256}` pin for the path, and `git show <commit>:<path>` still hashes to the recorded digest when recomputed at verification time. `generated_path`: the path matches the repository's own `generator_owned_paths` declaration AND every structural leaf pointer of the task's version is still present at the tip. `reason` is a human-readable account of which applied and, for a divergence, which paths and offending commits it covers. `path_dispositions` is an object naming the disposition each diverged path itself took, `{}` when nothing diverged. Always populated |

A re-run for a task whose recorded `end_commit` is still its end commit appends nothing. The
reviewable unit of a task is its `commits` list, not a range: the integration branch interleaves
tasks, bookkeeping commits and other sessions' commits.

The batch-branch name and the absolute worktree path are not fields of this record. They belong
to the isolation-on path, built by `batch_worktree_creation_when_isolation_on`, and arrive as
one `isolation` object beside the fields above. That is an additive field write: no existing
field is renamed, moved or retyped, and every reader of the fields above is unaffected by the
object's presence or absence.

One record exists per invocation by construction, since the record's own existence is what
admission tests before writing. It composes with the task lock, the session registry, the
orchestration queue and the `MAX_TASKS` ceiling by touching none of them: it is a separate file
in its own subdirectory, written before any lock is acquired, and it carries batch membership
without gating it.

### The bare-vs-suffixed `.return-meta.json` distinction

**This distinction must never be collapsed.** The bare `specs/{NNN}_{SLUG}/.return-meta.json` is
the durable, per-dispatch outcome-recovery record described above and MUST stay tracked. Suffixed
variants — `specs/{NNN}_{SLUG}/.return-meta-orchestrate.json`, `specs/.orchestration/.return-meta-multi-{session_id}.json`,
round-numbered variants like `.return-meta-02.json` observed in this repo's archive — are a
different, ephemeral class: batch/scratch state or artifacts of a prior naming scheme, not the
one documented outcome-recovery contract in `docs/architecture/handoff-schema.md` and
`context/formats/return-metadata-file.md`. Keep the ignore pattern for the suffixed form (`**/.return-meta-*.json`)
even while the bare form is un-ignored — they are opposite dispositions, not the same file with a
looser glob.

### A newly-identified ephemeral class: `.drift-inspection.json`

The audit behind this standard was scoped to not assume the previously-known runtime-file names
were complete (`skills/skill-orchestrate/SKILL.md` Move 2's `aux_dispatch[]` drift-inspection path, formerly Stage 5a). `.drift-inspection.json` fits the
ephemeral rationale exactly: it has no freshness gate, and — like the loop guard — its cleanup
fires only at Move 4 postflight (full-loop termination), not between cycles, so a mid-loop
Stage 9 whole-directory `git add` can capture it while a multi-cycle run is still in flight. It is
therefore adopted into the ephemeral (gitignored) class alongside the loop guard, churn state, and
`.lock/`, consistent with (not a re-opening of) the decided two-class split — that split concerns
the two named durable files, not an exhaustive enumeration of every ephemeral name.

## Rationale: the freshness-gate asymmetry

The two classes are not an arbitrary grouping — they track a real, verifiable difference in how
each file is read back.

The loop guard is read completely unconditionally in **base mode**
(`skill-orchestrate/SKILL.md` Move 1): `if [ -f "$loop_guard_file" ] && jq empty ...` resumes
`cycle_count` and `infra_failures` from whatever is on disk, with **no `session_id` comparison and
no mtime/staleness check**. Any syntactically valid guard at the expected path is trusted,
regardless of its age or which session wrote it. This sentence is scoped deliberately to base
mode and stays true there — base mode's own Move 1 resume branch in `skill-orchestrate/SKILL.md`
is unchanged and still has no gate. **Hard mode now gates**: the SAME file's Move 1, on its
hard-mode branch (formerly a separate standalone hard-mode engine's own Stage 2, since merged in
and deleted), runs a `loop-guard-staleness` detector before this same unconditional-trust read,
described in full in "Operational staleness: a second, orthogonal freshness axis" below.
`.drift-inspection.json` (trusted the instant its writer-fork returns, no independent freshness
re-check) is unaffected by either change. A committed-then-git-
restored copy of any of these is a genuine correctness hazard: it would silently resume a stale
cycle count, a stale churn history, or a stale drift signal — which is exactly the git-restoration
hazard the ephemeral/gitignored classification below protects against, a distinct hazard from the
operational staleness the new hard-mode detector addresses (see the two-axis distinction below).

The handoff has the opposite contract. `docs/architecture/handoff-schema.md` states: "**Readers
MUST check freshness.** ... Both orchestrators compare the file's mtime against
`dispatch_start_ts` ... and treat an out-of-window handoff exactly as they treat a missing one."
A restored-from-history handoff simply fails this check and is treated as absent — never silently
trusted. `.return-meta.json` has the equivalent gate at its one documented read site
(`orchestrate-recover-outcome.sh`): "A recovered outcome is fail-closed: only a present, **fresh
(within the current dispatch window)**, parseable `.return-meta.json` ... is ever treated as a
success," with the gate keyed on `meta_mtime` versus the current dispatch's `window_start_ts`.

**Ephemeral-and-ungated must be ignored; gated provenance is safe to track.** This is the
mechanism-level justification for the settled split, independent of (and consistent with) the
"durable audit trail" framing used to motivate it.

### Operational staleness: a second, orthogonal freshness axis

The ephemeral/gitignored classification above protects against exactly one hazard: a **git-
restored** stale copy of the loop guard, churn state, or drift-inspection file silently
reappearing on disk and being trusted. That classification stays correct and is unchanged by this
section.

There is a second, independent hazard it does **not** cover: a loop guard that is **genuinely
present on disk, never touched by git at all**, but simply superseded — written by an earlier,
now-obsolete line of work on the same task directory (a stale `max_cycles` from a since-edited
skill file, a `plan_version` from a plan that has since been revised) or just old enough that no
orchestration cycle has touched it in a very long time. Neither hazard subsumes the other: a file
can be git-clean and operationally stale, or git-restored and operationally current (immediately
after restoration, before any cycle runs). Both are live and both need a gate; this section
documents the second one, which hard mode alone implements today.

**Three OR-combined signals** (any one tripping is sufficient — each is independent evidence the
guard predates the live line of work), checked by the `loop-guard-staleness` detector inserted
into `skill-orchestrate/SKILL.md` Move 1's hard-mode branch (formerly a separate standalone
hard-mode engine's own Stage 2, since merged in and deleted), immediately before the pre-existing
`if [ -f "$loop_guard_file" ] && jq empty ...` resume branch:

1. **Schema/version drift**: `guard.max_cycles != $MAX_CYCLES`. `MAX_CYCLES` changes only when the
   skill file itself is edited (e.g. the base-to-hard-mode bump from 5 to 13), so a mismatch means
   the guard predates the currently-running skill definition.
2. **Plan-lineage drift**: `guard.plan_version != <current latest plans/*.md basename>`, evaluated
   **only when both sides are non-empty and neither is the literal string `none`** — a missing or
   absent value is never itself evidence of staleness, it just means the check does not apply
   (e.g. a guard written before this field existed, or a task with no `plans/` directory yet). The
   latest-plan basename changes only when a plan artifact is actually written, so a mismatch means
   the guard predates the current plan revision.
3. **mtime-age backstop**: `now - mtime(guard) > ORCHESTRATOR_LOOP_GUARD_STALE_DAYS` days, default
   **7**, env-overridable. The guard is rewritten by the per-cycle Stage 3b update, so its mtime
   tracks last *cycle activity*, not creation — seven days means no orchestration cycle touched it
   across an entire working week, far outside any plausible conversational-resume gap and
   comfortably below the observed 13-day failure this detector was built to catch. It is a
   backstop, not the primary gate: the two drift signals above catch a superseded guard regardless
   of age. Note that `ORCHESTRATOR_SESSION_REAP_MIN`'s 4-hour default is deliberately **not** a
   usable anchor for this threshold — it protects a much shorter-lived class of file (the in-flight
   session registry), not a guard meant to survive across conversational turns spanning days.

**Why not gate on `session_id` equality (the explicitly rejected design)**: `session_id` is
regenerated on *every* `/orchestrate` invocation regardless of whether any work actually
progressed, so a gate keyed on it would flag every legitimate conversational resume — a 100%
false-positive rate by construction, and directly contrary to the loop guard's whole purpose of
surviving across conversational turns (this repo's Move 1 comments already document exactly this
non-gating rationale for the churn file's own observational `session_id` tracking). All three
chosen signals above are structurally different from `session_id` in the property that matters:
none of them changes merely because a new invocation started. `MAX_CYCLES` changes only when the
skill file itself is edited; the latest-plan basename changes only when a plan artifact is
actually written; mtime advances only on a real cycle's Stage 3b update. An ordinary
cross-conversational-turn resume — same skill version, same plan, a guard touched within the last
`ORCHESTRATOR_LOOP_GUARD_STALE_DAYS` days — trips none of the three signals, by construction, even
though it always carries a brand-new `session_id`.

**On detection**: the tripped guard (and its lifecycle-coupled churn-state file, see below) is
**archived aside, never deleted**, with a loud named notice identifying which signal tripped and
where each file was preserved — the same "preserve the evidence" shape the pre-existing
stray-handoff sweep in this same file already uses for a misplaced handoff (see the Class Table's
stray-handoff exclusion note above). A fresh guard is then initialized at cycle 0 by the
pre-existing, unmodified fresh-init branch, which the archive naturally falls through to (the
`[ -f "$loop_guard_file" ]` test is false once the stale file has been moved aside). Never silently
trust a stale guard and never silently reset it without saying so.

**`.orchestrator-churn-state.json` inherits the loop guard's verdict** rather than deriving an
independent staleness signal of its own. This is justified by the Class Table's already-documented
1:1 lifecycle coupling between the two files: both are hard-mode-only, both are created in the same
Move 1 block, and both are removed together only at full-loop termination. The churn file has no
`max_cycles`-equivalent schema constant and no lineage field of its own to drift-check — deriving a
second, independent detector for it would be needless surface area duplicating a decision the loop
guard's verdict already makes. When the loop guard is found stale, the churn file (if present) is
archived alongside it under the same timestamp suffix, purely as a consequence of the guard's
verdict, not its own judgment.

**Base mode is explicitly out of scope.** `skill-orchestrate/SKILL.md` carries the byte-for-byte
identical unconditional-trust shape in its own Move 1 and is not changed by this detector — see
the Class Table row and Rationale paragraph above, both of which now state this asymmetry
explicitly rather than leaving it to be inferred.

### `cycle_count` semantics: per-run, not cumulative (per-run cycle-budget contract)

`cycle_count`, as read by the BATCH engine (`orchestrate-cycle-plan.sh`), is **per-task and
per-RUN — it resets to zero at the start of every `/orchestrate` invocation, and is never seeded
from or flushed to this durable guard file for budgeting purposes.** This supersedes an earlier
design (the "cumulative across invocations, by design" contract this section used to document)
whose own operator-typed continuation override (an authorization flag to reset the counter and
continue) is now WITHDRAWN end to end: there is no override any more, because there is no
cross-invocation counter left to override. The budget exists to bound work WITHIN one run (e.g.
a single hard, long-running proof or implementation); re-running `/orchestrate` is the explicit,
ordinary way to continue past an exhausted per-run budget — nothing special-cased, nothing
flag-gated.

The field `cycle_count` itself is left alone in the guard file's own JSON schema: never read,
never written by the batch engine any more, but not deleted or migrated either — an old guard
file predating this change needs no special handling, and any OTHER caller wanting to persist a
`cycle_count` for its own purposes (e.g. a future single-task resume) keeps working against
`orchestrate-loop-guard-init.sh --flush` unchanged. `test-session-runtime-files.sh` Case 3, which
protected the OLD cumulative-across-invocations contract, is inverted (not merely updated) to
assert the new per-run contract instead — a fresh session must start at `cycle_counts = 0`
regardless of what the durable file's `cycle_count` says.

**What DOES still cross invocations**: `dispatch_seq_counter` (Defect A; must never repeat a
value within a task across separate runs) is durably seeded (via `--seed`, read-only peek, taking
the max of the durable value and whatever the in-session counter already holds) and durably
flushed (via the NEW `orchestrate-loop-guard-init.sh --flush-seq` form) at every dispatch_seq mint
site in the batch engine — both the main per-task dispatch loop and the aux_dispatch[] emission
loop. This is the one piece of per-task state whose cross-run persistence is load-bearing: unlike
the cycle budget, a repeated `dispatch_seq` would let a new run's dispatch file silently collide
with (overwrite) a prior run's still-live one.

**Loop-guard-staleness detector disposition**: the 3-signal `loop-guard-staleness` detector
(schema/lineage/age mismatch, hard mode only — see above) is now MOOT for budgeting purposes in
the batch engine, because nothing about `cycle_count` is trusted for budgeting across invocations
any more — there is no cumulative counter left for a stale guard to corrupt. The detector itself
is unchanged and still fires for its own original purpose (protecting `detected_defects`,
`plan_version`, and the churn-state coupling described above); this is a scoping note about what
it no longer needs to protect, not a change to its own mechanics.

**Asymmetry note, retained for history**: the OLD design's "Asymmetry decision" (why budget
exhaustion was never folded into the 3-signal staleness detector as a fourth signal) is now
vacuous — there is no budget-exhaustion override left to fold in or keep separate. Recorded here
only so a reader following an old cross-reference to this subsection is not left wondering where
that paragraph went.

**Guard lifecycle is otherwise unchanged.** The loop guard is still `rm -f`'d only at full-loop
termination (see the Class Table row above); a partial exit leaves the guard fully in place,
exactly as before. Its ongoing job, post-this-change, is `dispatch_seq_counter` durability and
whatever else a future single-task resume needs from it — not per-task cycle budgeting.

### `pending_dispatch`: the durable, cross-invocation half of "do not charge for a read"

`pending_dispatch` — `{seq: int, phase: string, forced: bool, dispatch_file: string,
recorded_at: string, prior_status: string, prior_last_updated: string, prior_session_id: string,
prior_dispatch_seq_counter: int}` or absent — is a field on this same guard file, written by
`orchestrate-loop-guard-init.sh --record-pending` at the same charge site that durably flushes
`dispatch_seq_counter` (via the NEW `--flush-seq` form; see above — this site no longer touches
durable `cycle_count` at all, per the per-run cycle-budget contract), and cleared by
`--clear-pending` (called unconditionally by `orchestrate-cycle-postflight.sh` on every outcome —
success, failure, defer, off-schema all count — since reaching postflight at all is proof the
recorded dispatch was consumed). It is unconditionally carried forward like
`dispatch_seq_counter`/`detected_defects`/`plan_version`/`max_cycles` above — there is no
budget-reset override any more to specially clear it early.

The read side lives in `orchestrate-cycle-plan.sh`'s live per-task dispatch loop, immediately
before the in-session `cycle_counts[t]` increment: if a seeded `pending_dispatch` (read via
`orchestrate-loop-guard-init.sh --seed`, which now also returns this field) matches the freshly
composed row in `(phase, forced)` AND its recorded `dispatch_file` still exists on disk (proof no
postflight ever ran to consume it), the composition reuses the recorded `seq` and skips both the
in-session `cycle_counts[t]` increment and the durable `--flush-seq` call — this is a replay of
an already-charged, never-consumed dispatch, not a genuinely new cycle. This closes the specific
failure chain a live
`/orchestrate` run reproduced: a defect that let one invocation dispatch nothing while still
charging a cycle left that charge permanently stranded, since the NEXT invocation started from a
fresh, unrelated `mt_state_file` (keyed by a new `session_id`) with no way to see it — the durable
guard file, not the ephemeral multi-state file, is this mechanism's source of truth. Its
IN-SESSION counterpart — replaying an unconsumed COMPOSITION (the whole plan, not one task's
row) within the same `mt_state_file` — is `plan_cache`, a separate field on the multi-state file
itself; see `orchestrate-cycle-plan.sh`'s own header for that mechanism's full contract.

**The four `prior_*` fields** are the pre-dispatch pre-image captured at record time (never on a
replay — a replay reuses the existing record verbatim, since the current status is now the
in-flight one, not the pre-dispatch one): `prior_status`/`prior_last_updated`/`prior_session_id`
are this task's state.json entry as read immediately before the preflight status write that
overwrote them; `prior_dispatch_seq_counter` is the durable `dispatch_seq_counter` as it stood
before this charge's own `--flush-seq` call. They exist solely so
`scripts/orchestrate-unwind-dispatch.sh` (see `docs/architecture/orchestrate-state-machine.md`'s
"Unwinding an Unconsumed Dispatch" subsection) can restore a task to its exact pre-dispatch state
when a prepared dispatch is never issued (no agent call, no postflight). A `pending_dispatch`
record written before this task existed lacks these fields; the unwind script refuses to act on
such a legacy record rather than guessing.

## Consumer Repo Setup

**This is now automatic.** `scripts/init-specs.sh` — called from every command/skill/agent that
can be the first thing to touch `specs/` in a fresh consumer repo (`/task` create mode, `/review`
follow-up task creation, `skill-fix-it`, `skill-project-overview`, `skill-spawn`,
`meta-builder-agent`, and defensively at `/orchestrate`'s entry) — writes a managed, sentinel-
delimited block into that repo's `specs/.gitignore` on its first run, generated from
`runtime_specs_ignore_block()` (see "A sixth site" below). Because `specs/.gitignore`'s patterns
are matched relative to `specs/` itself, this single file gives FULL ephemeral-class coverage —
including `specs/.sessions/` (a `**/`-prefixed pattern matches at its own `.gitignore`'s root
too, not only at deeper nesting; verified live: `**/.sessions/` inside `specs/.gitignore` ignores
`specs/.sessions/*` directly). This supersedes an earlier limitation: `specs/.sessions/` used to
require the repo-root `.gitignore` specifically, because the only *other* delivery mechanism at
the time — `copy_category("root_files", ...)`, which deploys `root-files/` into the consumer's
`.claude/` directory, not the repo root (see `context/guides/loader-reference.md`) — could not
reach a `specs/`-rooted pattern (it would resolve to `.claude/specs/.sessions/`, matching
nothing real). `init-specs.sh` sidesteps that limitation entirely by writing `specs/.gitignore`
directly, a path `root_files` could never reach.

`init-specs.sh` also untracks (`git rm --cached`, never a working-tree delete) any ephemeral-class
file git already tracks under `specs/`, staging the removal for the caller's own scoped commit —
see "Untracking Already-Committed Ephemeral Files" below.

**No manual step is required** for a repo that only ever creates tasks through the wired call
sites above. The repo-root `.gitignore` block below is retained as an optional
belt-and-braces/legacy path — useful if a consumer repo wants ephemeral-class patterns visible at
the repo root too, or if `specs/` was bootstrapped some other way before this policy existed — not
because anything still depends on it. To add it anyway, place the following block in the consumer
repo's **own root** `/.gitignore` **by hand**:

```gitignore
# Ephemeral orchestrator runtime state: per-dispatch scratch, mutex directories, and loop
# guards. Ignored because these have no freshness gate on read — a git-restored copy would
# silently corrupt in-flight cycle/churn state. See
# agent-system/extensions/core/context/standards/orchestrator-runtime-files.md for the full
# two-class policy and rationale. Deliberately does NOT include .orchestrator-handoff.json or
# .return-meta.json — those are durable, freshness-gated provenance and MUST stay tracked.
# Canonical source: agent-system/extensions/core/scripts/lib/runtime-file-patterns.sh
# (runtime_ignore_block()) -- this block is generated from that lib and pinned to it by
# tests/test-runtime-file-tracking.sh Case 3; do not hand-edit the pattern list here.
**/.lock/
**/.orchestrator-loop-guard
**/.continuation-loop-guard
**/.orchestrator-churn-state.json
**/.postflight-loop-guard
**/.orchestrator-multi-state*.json
**/.drift-inspection.json
**/.return-meta-*.json
**/.events.lock
**/.sessions/
**/.freshness-warn-streak.json
**/.dispatch/
**/.deploy-lock/
**/.scope-lock/
**/.commit-lock/
**/.errors.lock
**/.decisions.lock
**/.issues.lock
**/.metrics.lock
**/.central-errors.lock
/specs/tmp/
**/.orchestrator-deploy-ledger.json
**/.orchestration/
**/.runs.lock
**/.observations.lock
**/.gate-cache/
**/.gate-lock/
**/untracked-backup-*/
**/.plan-revised.json
**/progress/
**/.blocker-research.json
**/.spawn-return.json
```

Run `check-runtime-file-tracking.sh` afterward to confirm coverage (see "Verification" below).

### Automatic-wiring decision record

Three decisions made while wiring `init-specs.sh` into the codebase, recorded here so a future
reader does not re-litigate them:

- **Deploy does NOT call `init-specs.sh`.** `deploy-headless.sh` and the extension loader's
  `manager.resync_all`/`manager.load` are strictly `.claude/`-scoped today — they never touch
  `specs/` at all. `specs/` bootstrap is a task-lifecycle concern (triggered by the first attempt
  to create a task), not a deploy concern (triggered by a redeploy, which can happen with zero
  tasks ever created, or many times across a repo's life with no relationship to when `specs/`
  should be initialized). `.syncprotect`'s documented scope is hand-edited `.claude/**`/root
  files being skipped during a resync — it has no defined relationship to `specs/` either way,
  so calling `init-specs.sh` from deploy would be introducing a new, undocumented scope-crossing
  rather than extending an existing one. The six command/skill/agent call sites (plus the
  defensive `/orchestrate` site) already cover every documented first-touch path without deploy's
  involvement.
- **`command-gate-in.sh` is NOT wired.** It reads `specs/state.json` to look up an **existing**
  task by number (confirmed live: `grep -c next_project_number command-gate-in.sh` is `0` — it
  never reads that field at all). By the time any command reaches gate-in, a task already exists,
  so `specs/` is already bootstrapped by construction; gate-in is not a viable first-touch choke
  point.
- **Coordination with `move_session_state_files_out_of_specs_root`**: that task (if/when
  undertaken) will relocate some of today's `specs/`-root session-state files elsewhere, editing
  the same `scripts/lib/runtime-file-patterns.sh` and this standards file. Whichever of the two
  efforts lands second must re-check that the generated `specs/.gitignore` (via
  `runtime_specs_ignore_block()`) still covers every relocated path — a stale pattern list would
  silently stop ignoring a file it used to cover.

### Single source of truth (scope decision record)

This block, `scripts/check-runtime-file-tracking.sh`'s two internal lists (Check A's probe array
and Check B's tracked-file-regex array), and both deploy-harness test fixtures
(`scripts/tests/test-deploy-orphans.sh`, `scripts/tests/test-deploy-propagation.sh`) are five
sites that must agree on the same 18-member class. Before this decision, they were three
hand-maintained enumerations plus two fixtures claiming (falsely, by the time this was audited)
to "mirror" this markdown block by hand — the exact shape that let `.deploy-lock/`,
`.scope-lock/`, `.commit-lock/`, `.errors.lock`, and `.dispatch/` drift out of sync across the
sites in mutually inconsistent ways.

**Decision**: the two script-internal lists and both test fixtures now derive mechanically from
`scripts/lib/runtime-file-patterns.sh` — one canonical record (gitignore pattern, Check A probe
path, Check B regex, directory-class flag) per class member, sourced directly by
`check-runtime-file-tracking.sh` and by both fixtures when they seed a scratch repo's
`.gitignore`. This markdown block is the one site that *cannot* mechanically derive from the lib
(a markdown fenced block cannot `source` a bash file), so it is instead **pinned** to the lib: 
`scripts/tests/test-runtime-file-tracking.sh` Case 3 extracts this fenced block verbatim and
asserts it is byte-identical to the lib's `runtime_ignore_block()` output, failing loudly if a
future edit changes one without the other.

**Reasoning**: the lib was proportionate here because the mechanical consumers (a lint script and
two test fixtures) already shared an identical pattern-list shape, and the drift was actively
live in this repo's own history at audit time (Check A's probe list and Check B's regex list
inside the *same* script already disagreed on `.dispatch/`) — the maintenance-in-triplicate shape
was demonstrably the root cause, not a theoretical risk. Any future class member is added to the
lib once; the markdown block is regenerated from `runtime_ignore_block()` and the doc-sync test
catches a forgotten regeneration.

**This gitignore coverage is the primary, sufficient control.** The staging-narrowing described in
`git-staging-scope.md` is defense-in-depth for a repo that has not yet applied this block — it
does not replace it. A repo with full coverage above is protected purely by gitignore, regardless
of what any automated `git add` stages.

**A sixth site, added by the consumer-bootstrap work**: `scripts/lib/runtime-file-patterns.sh`
also exports `runtime_specs_ignore_block()`, a `specs/`-relative rewrite of the same 18-member
class (root-scoped patterns converted from repo-root form to `specs/`-relative form; `**/`-prefixed
patterns pass through unchanged). Its sole writer is `scripts/init-specs.sh`, which uses it to
populate the managed block of a fresh consumer repo's `specs/.gitignore` — see "Consumer Repo
Setup" below. Unlike the five sites above, this one needs no doc-sync pin of its own: it is
mechanically derived from `RUNTIME_FILE_PATTERNS` (the same array `runtime_ignore_block()` reads),
never a hand-written second list, so there is nothing for it to drift against.

## Ignore Posture for `specs/`: Ephemeral Class by Default, Whole-Tree Only by Explicit Opt-In

**The default, in every posture**: `scripts/init-specs.sh` writes exactly one managed block, to
`specs/.gitignore`, containing the 32-member ephemeral class (`runtime_specs_ignore_block()`,
described under "Consumer Repo Setup" above). This is true whether or not anything is tracked
under `specs/` yet — `init-specs.sh` writes no block of any kind to the consumer's own
**repo-root** `.gitignore`. Durable task provenance — `specs/state.json`, `specs/TODO.md`,
`specs/archive/state.json`, and every report, plan, and summary under a task directory — stays
tracked by default in every repository this script bootstraps, because nothing ignores `specs/`
itself unless a consumer deliberately applies the whole-tree opt-in below by hand.

**Why the repo root is the only placement that could ignore the whole tree**: a `.gitignore` rule
only ever governs paths at or below the directory it lives in — it cannot ignore its own parent.
A rule confined to `specs/.gitignore` can make every file *inside* `specs/` match a pattern, but
it cannot make `git check-ignore -q -- specs` report the `specs` directory itself as ignored,
because that check is evaluated from a level `specs/.gitignore` has no reach to. Only a
`.gitignore` at or above the repo root can do that, and `scripts/lib/specs-ignore-lib.sh`'s
`specs_tree_is_gitignored()` — the predicate the commit-path tracked/ignored gate consults —
checks exactly that. This mechanics fact is why the opt-in runbook below writes to the repo root
and nowhere else.

**Whole-tree ignore is an affirmative, hand-applied opt-in, never automatic.** No script in this
system writes a `/specs/` rule to any repository's repo-root `.gitignore` on its own initiative.
A consumer that wants its whole `specs/` tree ignored — so task state stays local to the working
copy, is shared by every branch checked out in it, and never appears in a pull request — applies
the runbook below by hand, with full awareness of the durability and landing-verification
consequences stated after it.

**Opt-in runbook — ignoring the whole `specs/` tree by hand**:

```bash
# 1. If specs/ is already tracked, untrack it first (working-tree copies are untouched):
git rm -r --cached specs/
# Commit that removal as its own scoped step before continuing (never folded into other work).

# 2. Write the managed block directly to the repo-root .gitignore (append if the file already
#    exists; create it if not):
cat >> .gitignore <<'EOF'
# BEGIN managed block: specs-tree-ignore
# Whole specs/ tree ignored by explicit choice: task management state stays local to this
# working copy, shared by every branch checked out in it, and never appears in a pull request.
# Applied by hand -- no script writes this block automatically. See
# agent-system/extensions/core/context/standards/orchestrator-runtime-files.md for the posture
# split, the durability consequence, and the landing-verification consequence of this choice.
/specs/
# END managed block: specs-tree-ignore
EOF
```

A repository that already tracks `specs/` and takes no action here is unaffected: `init-specs.sh`
never writes to a repo's root `.gitignore`, in either posture, so the tracked posture persists
indefinitely without further action.

**The inner block's disposition once the opt-in is applied**: `specs/.gitignore`'s ephemeral-class
managed block (described under "Consumer Repo Setup" above) is written unconditionally regardless
of posture — `init-specs.sh`'s Step 5 does not consult the repo-root file at all. Once the opt-in
above is applied, the inner block is functionally inert while the root-level `/specs/` line
stands, because the whole tree is already ignored and nothing reaches the more specific, narrower
rule underneath it. It regains effect the moment a consumer removes the root-level line to track
`specs/` again (see "Reversing the opt-in" below) — at that point only the inner, narrower rule
governs, and the inner block's 32-member ephemeral coverage is exactly what keeps per-dispatch
scratch state out of the newly-tracked tree.

**Durability of an ignored `specs/` tree**: a consumer that applies the opt-in above should weigh
this consequence first. **If the specs tree is gitignored**, task state, reports, plans, and
summaries exist only on this working copy's disk. No commit, branch, or repository preserves
them. Losing or discarding this working copy loses all of it, with no git history to recover
from. This project does not provide, and does not recommend adopting, a mechanism to back up an
ignored specs tree — a sibling repository, an archive branch, or a sync tool each either
reintroduces the cross-branch or cross-repository overhead the ignored posture exists to avoid,
or is a host-level concern this project cannot verify or configure. If `specs/` durability matters
for a given repository, leave it tracked; the tracked posture carries its own git history for
free and needs no such mechanism.

**Landing-verification consequence of the opt-in, and its exemption.**
`scripts/task-landing-verify.sh`'s V2 attribution check requires a non-merge commit on the
integration branch whose subject starts with the task's own commit-subject convention. In a
repository where the whole `specs/` tree is gitignored, a task whose only deliverables lie under
`specs/` can produce no such commit — every positive pathspec under `specs/` is gitignored, so
nothing is ever staged there to commit under that subject. V2 grants a narrow, recorded
EXEMPTION for exactly this case instead of refusing: the pass is granted when all of the
following hold — `specs_tree_is_gitignored` (`scripts/lib/specs-ignore-lib.sh`) reports the tree
ignored; the dispatch's own return metadata reports a non-empty `modified_files` list; every
normalized entry in that list lies under `specs/`; and no entry was dropped during
normalization. The grant is ATTESTED from that report, not independently OBSERVED — by
construction there is no commit for any later check to read — so a dishonest or buggy report
naming only `specs/` paths while the dispatch actually touched something outside it is the one
way the exemption could be granted wrongly; see `scripts/task-landing-verify.sh`'s own header for
the full residual and for why a whole-tree corroboration and a `file_scope`-based test were both
weighed and rejected as its remedy. The landing proof records the exemption distinctly
(`v2.disposition == "exemption"`, `commits: []`, `end_commit` the empty string), never as an
ordinary attributed pass. A task whose entire deliverable lies under a wholly-ignored `specs/`
tree now completes with no grant and no override. The remedy below — reversing the opt-in —
stays available, and is still the right choice whenever durability or citability matters for a
repository's `specs/` tree: the exemption removes only the landing-specific consequence of
keeping the opt-in, never the two costs the next paragraph names.

**Amended by** context/standards/orchestrator-runtime-files.md, 2026-12-23: the repository owner
reversed the ruling that withheld this exemption; the exemption above and the "Reversing the
opt-in" paragraph below state the current design.

**Reversing the opt-in — when it still matters.** The whole-tree ignore posture carries two costs
that only reversing it removes: first, a task ledger (`specs/state.json`, `specs/TODO.md`) that
exists only on one working copy's disk is one `git clean -fdx` away from total, unrecoverable
loss, with no commit anywhere to restore it from; second, an artifact produced under the
all-ignored posture (a report, a probe, a generated file) stays uncitable from any tracked
document that depends on it, because the artifact itself was never committed. Refusing a task's
completion write removes neither cost — the ledger is exactly as undurable with the task held at
`implementing` as with it `completed` — so the V2 exemption above is granted regardless of
whether either cost applies to a given repository; the durability warning belongs where the
posture is chosen, not at the landing checker. A consumer for whom either cost matters reverses
the opt-in using the same two-step procedure shown above (untrack, then commit under the task's
own subject convention) — for one task's `specs/`-only deliverables, or for the whole tree — and
may re-apply the opt-in afterward if it still wants the tree ignored going forward.

## Untracking Already-Committed Ephemeral Files

If any ephemeral-class file was committed before this policy was applied (as observed live in
other consumer repos), untrack it while leaving it on disk:

```bash
git rm --cached specs/{NNN}_{SLUG}/.orchestrator-loop-guard
git rm -r --cached specs/{NNN}_{SLUG}/.lock/
```

`git rm --cached` (and its `-r` form for directories) removes the file from git's index only —
the working-tree copy is untouched, so an in-flight orchestration reading that file is never
disrupted by the untracking operation itself.

**Explicit prohibition: never run this against `.orchestrator-handoff.json` or
`.return-meta.json`.** They are the per-dispatch audit trail this policy is built to keep; the
`check-runtime-file-tracking.sh` script (Check C) actively verifies they are NOT ignored and
never suggests untracking them.

## Forward-Only Migration Note

Adopting this policy in a repo whose root `.gitignore` previously ignored
`.orchestrator-handoff.json`/`.return-meta.json` (a reversal, not a fresh addition) makes every
existing on-disk file of those two classes newly stageable the moment the ignore lines are
removed — but it does **not** retroactively backfill git history. A task directory that never
receives another commit keeps its existing handoff/return-meta files untracked indefinitely; only
future writes to directories that get a future commit are picked up. This is the accepted,
intentional shape of the migration: no bulk backfill commit is created as part of applying this
policy.

## Verification

`scripts/check-runtime-file-tracking.sh` (see that script's header for the full contract) proves
three things from any consumer repo root:

1. Every ephemeral pattern above actually ignores a representative path (`git check-ignore -q`).
2. No ephemeral-class file is currently tracked (`git ls-files` scan; prints the exact
   `git rm --cached` remediation if one is found).
3. `.orchestrator-handoff.json` and `.return-meta.json` are **not** ignored — POSTURE-AWARE as of
   the fresh-repo default above: under the whole-tree-ignored posture
   (`specs_tree_is_gitignored()` true), this third check is SKIPPED (named, not silent, exit
   status unaffected) because durable provenance under an ignored `specs/` is ignored right along
   with everything else, making the "provenance is not ignored" assertion inapplicable by
   construction. Under the tracked posture, the check runs exactly as before. See
   `context/standards/git-staging-scope.md`'s "Per-Operation Contract: Tracked vs. Gitignored
   `specs`" section for the staging-side half of this same posture split.

   **This remains a two-way split, not three**, even though a repository can force-add specific
   files (a state file, a specific handoff record) into a `specs/` tree that is otherwise wholly
   ignored. That mixed shape is not a distinct third posture requiring its own branch: it is a
   variant WITHIN the whole-tree-ignored posture, and `specs_tree_is_gitignored()` answers it
   correctly (returning true) by design — it consults `git check-ignore --no-index`, which
   answers purely from `.gitignore` pattern-matching against the `specs` path itself and never
   consults the index, so one or more tracked exceptions beneath the tree cannot flip its
   verdict. (An index-aware check would wrongly answer "not ignored" the instant any path beneath
   `specs/` is tracked, routing the mixed shape into the wrong branch — this was a real,
   now-fixed defect in this predicate, not a hypothetical.) `path_is_gitignored()`, by contrast,
   stays index-aware on purpose, since callers of THAT function need to know a single path's own
   tracked state, not the tree's overall posture.

## Related Documentation

- `context/standards/git-staging-scope.md` — the staging-narrowing defense-in-depth layer
- `docs/architecture/handoff-schema.md` — the handoff's own freshness-gate contract and outcome-channel design
- `context/patterns/task-lock.md` — the `.lock/` mutex primitives
- `scripts/check-runtime-file-tracking.sh` — the verification check
